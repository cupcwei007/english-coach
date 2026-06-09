import { FastifyInstance } from 'fastify';
import { WebSocket } from 'ws';
import { verifyAccessToken } from '../../lib/jwt';
import { streamChatCompletion } from '../../lib/openai';
import { prisma } from '../../lib/prisma';
import { v4 as uuidv4 } from 'uuid';

interface WsMessage {
  type: string;
  content?: string;
}

const MAX_HISTORY_LENGTH = 20;

export async function conversationWebSocket(app: FastifyInstance): Promise<void> {
  await app.register(import('@fastify/websocket'));

  app.get('/ws/conversation/:conversationId', { websocket: true }, (socket, request) => {
    const { conversationId } = request.params as { conversationId: string };
    const url = new URL(request.url, 'http://localhost');
    const token = url.searchParams.get('token');

    if (!token) {
      socket.send(JSON.stringify({ type: 'error', message: 'Missing token' }));
      socket.close();
      return;
    }

    let userId: string;

    try {
      const payload = verifyAccessToken(token);
      userId = payload.userId;
    } catch {
      socket.send(JSON.stringify({ type: 'error', message: 'Invalid token' }));
      socket.close();
      return;
    }

    handleWebSocket(socket, userId, conversationId);
  });
}

async function handleWebSocket(
  socket: WebSocket,
  userId: string,
  conversationId: string,
): Promise<void> {
  let dbConversationId = conversationId;

  if (conversationId === 'new') {
    const conversation = await prisma.conversation.create({
      data: {
        id: uuidv4(),
        userId,
        title: 'New Conversation',
      },
    });
    dbConversationId = conversation.id;
  }

  socket.on('message', async (raw) => {
    try {
      const message: WsMessage = JSON.parse(raw.toString());

      if (message.type === 'user_message' && message.content) {
        const content = message.content;

        await prisma.message.create({
          data: {
            id: uuidv4(),
            conversationId: dbConversationId,
            role: 'USER',
            content,
          },
        });

        const recentMessages = await prisma.message.findMany({
          where: { conversationId: dbConversationId },
          orderBy: { createdAt: 'desc' },
          take: MAX_HISTORY_LENGTH,
        });

        const history = recentMessages
          .reverse()
          .filter((m) => m.role === 'USER' || m.role === 'ASSISTANT')
          .slice(0, -1)
          .map((m) => ({
            role: m.role.toLowerCase() as 'user' | 'assistant',
            content: m.content,
          }));

        let fullResponse = '';

        try {
          for await (const chunk of streamChatCompletion(history, content)) {
            fullResponse += chunk;
            socket.send(
              JSON.stringify({
                type: 'assistant_chunk',
                content: chunk,
              }),
            );
          }

          const assistantMessageId = uuidv4();
          await prisma.message.create({
            data: {
              id: assistantMessageId,
              conversationId: dbConversationId,
              role: 'ASSISTANT',
              content: fullResponse,
            },
          });

          socket.send(
            JSON.stringify({
              type: 'assistant_done',
              messageId: assistantMessageId,
            }),
          );
        } catch {
          socket.send(
            JSON.stringify({
              type: 'error',
              message: 'AI service temporarily unavailable',
            }),
          );
        }
      }
    } catch {
      socket.send(JSON.stringify({ type: 'error', message: 'Invalid message format' }));
    }
  });

  socket.on('close', () => {
    console.log(`WebSocket closed for conversation ${dbConversationId}`);
  });
}
