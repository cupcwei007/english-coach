import bcrypt from 'bcryptjs';
import { prisma } from '../../lib/prisma';
import {
  generateAccessToken,
  generateRefreshToken,
  verifyRefreshToken,
} from '../../lib/jwt';
import { config } from '../../config/env';

interface RegisterInput {
  email: string;
  password: string;
  nickname: string;
}

interface AuthTokens {
  accessToken: string;
  refreshToken: string;
  expiresAt: Date;
}

export async function register(input: RegisterInput): Promise<AuthTokens> {
  const existing = await prisma.user.findUnique({
    where: { email: input.email },
  });

  if (existing) {
    throw new Error('Email already registered');
  }

  const passwordHash = await bcrypt.hash(input.password, config.bcrypt.saltRounds);

  const user = await prisma.user.create({
    data: {
      email: input.email,
      passwordHash,
      nickname: input.nickname,
    },
  });

  return generateTokens({ userId: user.id, email: user.email });
}

export async function login(
  email: string,
  password: string,
): Promise<AuthTokens> {
  const user = await prisma.user.findUnique({ where: { email } });

  if (!user) {
    throw new Error('Invalid email or password');
  }

  const valid = await bcrypt.compare(password, user.passwordHash);

  if (!valid) {
    throw new Error('Invalid email or password');
  }

  return generateTokens({ userId: user.id, email: user.email });
}

export async function refreshToken(
  refreshTokenStr: string,
): Promise<AuthTokens> {
  const payload = verifyRefreshToken(refreshTokenStr);
  return generateTokens({ userId: payload.userId, email: payload.email });
}

function generateTokens(payload: { userId: string; email: string }): AuthTokens {
  const accessToken = generateAccessToken(payload);
  const refreshToken = generateRefreshToken(payload);

  const decoded = JSON.parse(
    Buffer.from(accessToken.split('.')[1], 'base64').toString(),
  ) as { exp: number };

  return {
    accessToken,
    refreshToken,
    expiresAt: new Date(decoded.exp * 1000),
  };
}
