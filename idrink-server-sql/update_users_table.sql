-- 更新用户表，添加生日、性别、头像字段
-- 如果表已存在，使用此SQL添加新字段

ALTER TABLE users 
ADD COLUMN IF NOT EXISTS birthday DATE AFTER balance,
ADD COLUMN IF NOT EXISTS gender VARCHAR(10) AFTER birthday,
ADD COLUMN IF NOT EXISTS avatar VARCHAR(255) AFTER gender;

