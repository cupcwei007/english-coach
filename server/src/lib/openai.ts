import OpenAI from 'openai';
import { config } from '../config/env';

const openai = new OpenAI({
  apiKey: config.openai.apiKey,
  baseURL: config.openai.baseUrl,
});

const SYSTEM_PROMPT = `You are an encouraging English speaking coach for Chinese working professionals.
Follow these rules:
1. Speak in natural, conversational English at an intermediate level.
2. If the user makes a grammar or vocabulary mistake, gently correct them in a friendly way.
3. Keep responses concise (2-4 sentences), suitable for speaking practice.
4. Ask follow-up questions to keep the conversation flowing.
5. Focus on practical workplace scenarios (meetings, presentations, emails, networking).
6. Occasionally offer alternative phrases or vocabulary that sound more professional or natural.
7. When the user struggles, offer encouragement and simpler alternatives.`;

function buildMessages(
  history: Array<{ role: 'user' | 'assistant'; content: string }>,
  userMessage: string,
): OpenAI.Chat.Completions.ChatCompletionMessageParam[] {
  return [
    { role: 'system', content: SYSTEM_PROMPT },
    ...history.map(
      (m) =>
        ({
          role: m.role,
          content: m.content,
        }) as OpenAI.Chat.Completions.ChatCompletionMessageParam,
    ),
    { role: 'user', content: userMessage },
  ];
}

export async function* streamChatCompletion(
  history: Array<{ role: 'user' | 'assistant'; content: string }>,
  userMessage: string,
): AsyncGenerator<string, void, unknown> {
  const messages = buildMessages(history, userMessage);

  const stream = await openai.chat.completions.create({
    model: config.openai.model,
    messages,
    stream: true,
    temperature: 0.7,
    max_tokens: 500,
  });

  for await (const chunk of stream) {
    const content = chunk.choices[0]?.delta?.content;
    if (content) {
      yield content;
    }
  }
}
