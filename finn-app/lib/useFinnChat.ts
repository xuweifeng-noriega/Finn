import { useCallback, useState } from 'react';
import { askFinnWithHistory, type AskFinnResult, type FinnChatMessage } from './api';
import type { UserStats } from './types';

const MAX_ROUNDS = 5;
const MAX_HISTORY_MESSAGES = MAX_ROUNDS * 2;

export interface UseFinnChatOptions {
  /** 发送前调用，返回当月/上月汇总，供后端回答「花的多吗」等 */
  getUserStats?: () => Promise<UserStats | null>;
}

export function useFinnChat(options?: UseFinnChatOptions) {
  const { getUserStats } = options ?? {};
  const [conversationHistory, setConversationHistory] = useState<FinnChatMessage[]>([]);
  const [isLoading, setIsLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const sendMessage = useCallback(async (userText: string): Promise<AskFinnResult | null> => {
    const trimmed = userText.trim();
    if (!trimmed) return null;

    setError(null);
    setIsLoading(true);

    const newHistory: FinnChatMessage[] = [
      ...conversationHistory,
      { role: 'user', content: trimmed },
    ];

    try {
      const messagesToSend = newHistory.slice(-MAX_HISTORY_MESSAGES);
      const userStats = getUserStats ? await getUserStats() : null;
      const result = await askFinnWithHistory(messagesToSend, userStats ?? undefined);

      const assistantContent = result.feedback ?? '记下来了。';
      setConversationHistory((prev) => {
        const next = [...prev, { role: 'user', content: trimmed }, { role: 'assistant', content: assistantContent }];
        return next.slice(-MAX_HISTORY_MESSAGES);
      });

      return result;
    } catch (e) {
      const message = e instanceof Error ? e.message : '请求失败';
      setError(message);
      return null;
    } finally {
      setIsLoading(false);
    }
  }, [conversationHistory, getUserStats]);

  const clearHistory = useCallback(() => {
    setConversationHistory([]);
    setError(null);
  }, []);

  return {
    conversationHistory,
    sendMessage,
    clearHistory,
    isLoading,
    error,
  };
}
