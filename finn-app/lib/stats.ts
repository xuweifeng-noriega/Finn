import type { Entry, UserStats } from './types';

function getMonthKey(date: Date): string {
  return `${date.getFullYear()}-${String(date.getMonth() + 1).padStart(2, '0')}`;
}

/**
 * 从条目列表计算当月和上月的汇总，供 Finn 回答「这个月花的多吗」使用。
 */
export function computeUserStats(entries: Entry[]): UserStats {
  const now = new Date();
  const thisMonthKey = getMonthKey(now);
  const lastMonth = new Date(now.getFullYear(), now.getMonth() - 1, 1);
  const lastMonthKey = getMonthKey(lastMonth);

  const byMonth = new Map<string, { total: number; count: number; byCategory: Map<string, number> }>();

  for (const e of entries) {
    const amount = e.amount ?? 0;
    if (amount <= 0) continue;
    const date = new Date(e.createdAt);
    const key = getMonthKey(date);
    if (!byMonth.has(key)) {
      byMonth.set(key, { total: 0, count: 0, byCategory: new Map() });
    }
    const row = byMonth.get(key)!;
    row.total += amount;
    row.count += 1;
    const cat = e.category || '其他';
    row.byCategory.set(cat, (row.byCategory.get(cat) ?? 0) + amount);
  }

  const curRow = byMonth.get(thisMonthKey);
  const curTotal = curRow?.total ?? 0;
  const curCount = curRow?.count ?? 0;
  let topCategory = '其他';
  let topCategoryAmount = 0;
  let topCategoryPercent = 0;
  if (curRow && curRow.byCategory.size > 0 && curTotal > 0) {
    let max = 0;
    curRow.byCategory.forEach((sum, cat) => {
      if (sum > max) {
        max = sum;
        topCategory = cat;
        topCategoryAmount = sum;
        topCategoryPercent = Math.round((sum / curTotal) * 100);
      }
    });
  }

  const lastRow = byMonth.get(lastMonthKey);
  const lastTotal = lastRow?.total ?? 0;

  return {
    currentMonth: {
      total: curTotal,
      count: curCount,
      topCategory,
      topCategoryAmount,
      topCategoryPercent,
    },
    lastMonth: { total: lastTotal },
  };
}
