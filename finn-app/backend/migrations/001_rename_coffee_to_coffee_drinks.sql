-- 分类「咖啡」统一改为「咖啡饮料」
-- 若使用 SQLite 存储记账条目，在引入数据库后执行此迁移（或等价语句）。
-- 执行前请备份数据。

-- 假设表名为 entries，分类字段为 category
UPDATE entries SET category = '咖啡饮料' WHERE category = '咖啡';
