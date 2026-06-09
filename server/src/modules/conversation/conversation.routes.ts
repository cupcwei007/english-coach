import { FastifyInstance } from 'fastify';
import { prisma } from '../../lib/prisma';
import { authMiddleware } from '../../middleware/auth';
import { v4 as uuidv4 } from 'uuid';

export async function conversationRoutes(app: FastifyInstance): Promise<void> {
  app.addHook('onRequest', authMiddleware);

  app.get('/api/conversations', async (request, reply) => {
    try {
      const conversations = await prisma.conversation.findMany({
        where: { userId: request.user!.userId },
        orderBy: { updatedAt: 'desc' },
        select: {
          id: true,
          title: true,
          createdAt: true,
          updatedAt: true,
          _count: {
            select: { messages: true },
          },
        },
      });

      reply.send(conversations);
    } catch {
      reply.status(500).send({ error: 'Internal server error' });
    }
  });

  app.post('/api/conversations', async (request, reply) => {
    try {
      const conversation = await prisma.conversation.create({
        data: {
          id: uuidv4(),
          userId: request.user!.userId,
          title: 'New Conversation',
        },
      });

      reply.status(201).send(conversation);
    } catch {
      reply.status(500).send({ error: 'Internal server error' });
    }
  });

  app.get('/api/conversations/:id', async (request, reply) => {
    try {
      const { id } = request.params as { id: string };

      const conversation = await prisma.conversation.findFirst({
        where: {
          id,
          userId: request.user!.userId,
        },
        include: {
          messages: {
            orderBy: { createdAt: 'asc' },
          },
        },
      });

      if (!conversation) {
        reply.status(404).send({ error: 'Conversation not found' });
        return;
      }

      reply.send(conversation);
    } catch {
      reply.status(500).send({ error: 'Internal server error' });
    }
  });
}
