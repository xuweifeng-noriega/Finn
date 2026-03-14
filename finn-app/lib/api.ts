import type { FinnMood } from './types';
import type { UserStats } from './types';

/**
 * 真实 AI API 的 base URL。
 * 在项目根目录建 .env 并写：EXPO_PUBLIC_FINN_API_URL=https://你的后端地址
 * 未设置或为空时使用 mock。
 */
const FINN_API_BASE = process.env.EXPO_PUBLIC_FINN_API_URL ?? '';

export interface AskFinnResult {
  intent: 'record' | 'question' | 'other';
  amount: number | null;
  currency: string;
  category: string;
  emotion: string;
  feedback: string;
  mood: FinnMood;
  insight: string | null;
}

async function askFinnMock(userText: string): Promise<AskFinnResult> {
  await new Promise((r) => setTimeout(r, 500));
  if (/咖啡|奶茶|果汁|饮料|饮品/.test(userText)) {
    return {
      intent: 'record',
      amount: null,
      currency: 'CNY',
      category: '咖啡饮料',
      emotion: '还好',
      feedback: '……多少钱？',
      mood: 'normal',
      insight: null,
    };
  }
  if (/饭|吃/.test(userText)) {
    return {
      intent: 'record',
      amount: 45,
      currency: 'CNY',
      category: '餐饮',
      emotion: '值得',
      feedback: '吃饭是刚需，没什么好说的。吃好了吗？',
      mood: 'normal',
      insight: null,
    };
  }
  if (/房租/.test(userText)) {
    return {
      intent: 'record',
      amount: 5000,
      currency: 'CNY',
      category: '房租',
      emotion: '必要支出',
      feedback: '房租。钱花出去了，但你有地方睡觉。值。',
      mood: 'calculating',
      insight: '这笔占你本月预估支出的62%。',
    };
  }
  return {
    intent: 'record',
    amount: null,
    currency: 'CNY',
    category: '其他',
    emotion: '还好',
    feedback: '记下来了。',
    mood: 'normal',
    insight: null,
  };
}

/**
 * 单条对话消息，用于多轮上下文。
 */
export interface FinnChatMessage {
  role: 'user' | 'assistant';
  content: string;
}

/**
 * 调用真实后端：POST /ask，body: { text?, messages?, userStats? }
 * 后端需返回与 AskFinnResult 结构一致的 JSON。
 */
async function askFinnReal(
  userText: string,
  messages?: FinnChatMessage[],
  userStats?: UserStats | null
): Promise<AskFinnResult> {
  const url = `${FINN_API_BASE.replace(/\/$/, '')}/ask`;
  const body: Record<string, unknown> =
    messages && messages.length > 0 ? { messages } : { text: userText };
  if (userStats) body.userStats = userStats;
  const res = await fetch(url, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
  });
  if (!res.ok) {
    const err = await res.text();
    throw new Error(`Finn API error ${res.status}: ${err}`);
  }
  const data = (await res.json()) as AskFinnResult;
  return data;
}

/**
 * 问 Finn：根据用户输入返回金额、分类、情绪和回复。
 * 若配置了 EXPO_PUBLIC_FINN_API_URL 则请求真实 API，否则走 mock。
 */
export async function askFinn(userText: string): Promise<AskFinnResult> {
  if (FINN_API_BASE.trim()) {
    return askFinnReal(userText);
  }
  return askFinnMock(userText);
}

const MAX_HISTORY_MESSAGES = 10;

/**
 * 带对话历史的请求：传入最近 3–5 轮 messages，可选 userStats 供回答「花的多吗」等。
 */
export async function askFinnWithHistory(
  messages: FinnChatMessage[],
  userStats?: UserStats | null
): Promise<AskFinnResult> {
  if (FINN_API_BASE.trim()) {
    const recent = messages.slice(-MAX_HISTORY_MESSAGES);
    if (recent.length === 0) throw new Error('askFinnWithHistory: messages cannot be empty');
    const lastUser = recent.filter((m) => m.role === 'user').pop();
    return askFinnReal(lastUser?.content ?? '', recent, userStats);
  }
  const lastUser = messages.filter((m) => m.role === 'user').pop();
  return askFinnMock(lastUser?.content ?? '');
}
