-- 修复商品图片路径
-- 将数据库中的图片路径更新为正确的文件名

USE idrink_db;

-- 更新所有商品的图片路径，根据商品ID匹配正确的图片文件名
UPDATE products SET image = 'product101.png' WHERE id = 101;
UPDATE products SET image = 'product102.png' WHERE id = 102;
UPDATE products SET image = 'product103.png' WHERE id = 103;
UPDATE products SET image = 'product201.png' WHERE id = 201;
UPDATE products SET image = 'product202.png' WHERE id = 202;
UPDATE products SET image = 'product203.png' WHERE id = 203;
UPDATE products SET image = 'product301.png' WHERE id = 301;
UPDATE products SET image = 'product302.png' WHERE id = 302;
UPDATE products SET image = 'product303.png' WHERE id = 303;
UPDATE products SET image = 'product304.png' WHERE id = 304;
UPDATE products SET image = 'product401.png' WHERE id = 401;
UPDATE products SET image = 'product402.png' WHERE id = 402;
UPDATE products SET image = 'product403.png' WHERE id = 403;
UPDATE products SET image = 'product404.png' WHERE id = 404;
UPDATE products SET image = 'product501.png' WHERE id = 501;
UPDATE products SET image = 'product502.png' WHERE id = 502;
UPDATE products SET image = 'product503.png' WHERE id = 503;
UPDATE products SET image = 'product504.png' WHERE id = 504;
UPDATE products SET image = 'product505.png' WHERE id = 505;

-- 验证更新结果
SELECT id, name, image FROM products ORDER BY id;

