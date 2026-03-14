/** 分类选项：仅用橙色圆点作为图标，不引入外部 icon。咖啡饮料覆盖：咖啡、奶茶、果汁、气泡水、瓶装饮料等饮品 */
export const CATEGORIES = [
  '餐饮',
  '咖啡饮料',
  '购物',
  '交通',
  '娱乐',
  '订阅',
  '健康',
  '房租',
  '日用',
  '学习',
  '宠物',
  '人情',
  '旅行',
  '数码',
  '美容',
  '运动',
  '其他',
] as const;

export type CategoryKey = (typeof CATEGORIES)[number];
