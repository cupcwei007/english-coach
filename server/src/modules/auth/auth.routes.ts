import { FastifyInstance } from 'fastify';
import { z } from 'zod';
import * as authService from './auth.service';

const registerSchema = z.object({
  email: z.string().email(),
  password: z.string().min(6),
  nickname: z.string().min(1),
});

const loginSchema = z.object({
  email: z.string().email(),
  password: z.string().min(1),
});

const refreshSchema = z.object({
  refreshToken: z.string().min(1),
});

export async function authRoutes(app: FastifyInstance): Promise<void> {
  app.post('/api/auth/register', async (request, reply) => {
    try {
      const input = registerSchema.parse(request.body);
      const tokens = await authService.register(input);
      reply.status(201).send(tokens);
    } catch (error) {
      if (error instanceof z.ZodError) {
        reply.status(400).send({ error: 'Invalid input', details: error.errors });
        return;
      }
      if (error instanceof Error && error.message === 'Email already registered') {
        reply.status(409).send({ error: error.message });
        return;
      }
      reply.status(500).send({ error: 'Internal server error' });
    }
  });

  app.post('/api/auth/login', async (request, reply) => {
    try {
      const input = loginSchema.parse(request.body);
      const tokens = await authService.login(input.email, input.password);
      reply.send(tokens);
    } catch (error) {
      if (error instanceof z.ZodError) {
        reply.status(400).send({ error: 'Invalid input', details: error.errors });
        return;
      }
      if (error instanceof Error && error.message === 'Invalid email or password') {
        reply.status(401).send({ error: error.message });
        return;
      }
      reply.status(500).send({ error: 'Internal server error' });
    }
  });

  app.post('/api/auth/refresh', async (request, reply) => {
    try {
      const input = refreshSchema.parse(request.body);
      const tokens = await authService.refreshToken(input.refreshToken);
      reply.send(tokens);
    } catch (error) {
      if (error instanceof z.ZodError) {
        reply.status(400).send({ error: 'Invalid input' });
        return;
      }
      reply.status(401).send({ error: 'Invalid refresh token' });
    }
  });

  app.post('/api/auth/logout', async (_request, reply) => {
    reply.send({ message: 'Logged out successfully' });
  });
}
