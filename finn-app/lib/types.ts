export interface Entry {
  id: string;
  userText: string;
  amount: number | null;
  currency: string;
  /** 取值见 constants/categories.CATEGORIES；历史「咖啡」已统一为「咖啡饮料」 */
  category: string;
  emotion: string;
  feedback: string;
  mood: 'normal' | 'judging' | 'calculating' | 'impressed' | 'shocked';
  insight: string | null;
  createdAt: string;
}

export type FinnMood = Entry['mood'];

/** 后端 AI 接口返回的结构（与 askFinn 一致）。category 取值见 constants/categories，含「咖啡饮料」等 */
export interface AskFinnResponse {
  intent: 'record' | 'question' | 'other';
  amount: number | null;
  currency: string;
  category: string;
  emotion: string;
  feedback: string;
  mood: FinnMood;
  insight: string | null;
}

/** 当月/上月汇总，传给后端用于回答「花的多吗」等 */
export interface UserStatsMonth {
  total: number;
  count?: number;
  topCategory?: string;
  topCategoryAmount?: number;
  topCategoryPercent?: number;
}

export interface UserStats {
  currentMonth: UserStatsMonth;
  lastMonth?: { total: number };
}
