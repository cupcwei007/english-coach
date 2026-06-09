import { FastifyInstance } from 'fastify';
import { prisma } from '../../lib/prisma';
import { authMiddleware } from '../../middleware/auth';

export async function userRoutes(app: FastifyInstance): Promise<void> {
  app.addHook('onRequest', authMiddleware);

  app.get('/api/user/me', async (request, reply) => {
    try {
      const user = await prisma.user.findUnique({
        where: { id: request.user!.userId },
        select: {
          id: true,
          email: true,
          nickname: true,
          avatarUrl: true,
        },
      });

      if (!user) {
        reply.status(404).send({ error: 'User not found' });
        return;
      }

      reply.send(user);
    } catch {
      reply.status(500).send({ error: 'Internal server error' });
    }
  });

  app.patch('/api/user/me', async (request, reply) => {
    try {
      const body = request.body as { nickname?: string; avatarUrl?: string };
      const user = await prisma.user.update({
        where: { id: request.user!.userId },
        data: body,
        select: {
          id: true,
          email: true,
          nickname: true,
          avatarUrl: true,
        },
      });

      reply.send(user);
    } catch {
      reply.status(500).send({ error: 'Internal server error' });
    }
  });
}
