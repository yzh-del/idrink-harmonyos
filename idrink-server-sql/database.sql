-- 吾饮良品数据库结构
-- 创建数据库（如果不存在）
CREATE DATABASE IF NOT EXISTS idrink_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE idrink_db;

-- 1. 用户表
CREATE TABLE IF NOT EXISTS users (
    id VARCHAR(50) PRIMARY KEY,
    phone VARCHAR(20) UNIQUE NOT NULL,
    password VARCHAR(255) NOT NULL,
    name VARCHAR(50) NOT NULL,
    level VARCHAR(20) DEFAULT '普通会员',
    points INT DEFAULT 0,
    balance DECIMAL(10, 2) DEFAULT 0.00,
    birthday DATE,
    gender VARCHAR(10),
    avatar VARCHAR(255),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 2. 分类表
CREATE TABLE IF NOT EXISTS categories (
    id INT PRIMARY KEY,
    name VARCHAR(50) NOT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 3. 商品表（使用反引号包裹desc字段，避免保留字冲突）
CREATE TABLE IF NOT EXISTS products (
    id BIGINT PRIMARY KEY,
    category_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    `desc` TEXT,
    price DECIMAL(10, 2) NOT NULL,
    image VARCHAR(255),
    tags JSON,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (category_id) REFERENCES categories(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 4. 门店表
CREATE TABLE IF NOT EXISTS stores (
    id INT PRIMARY KEY AUTO_INCREMENT,
    name VARCHAR(100) NOT NULL,
    distance VARCHAR(20),
    status VARCHAR(20) DEFAULT '营业中',
    address VARCHAR(200),
    phone VARCHAR(20)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 5. 订单表
CREATE TABLE IF NOT EXISTS orders (
    id VARCHAR(50) PRIMARY KEY,
    user_id VARCHAR(50),
    total DECIMAL(10, 2) NOT NULL,
    status VARCHAR(20) DEFAULT '制作中',
    type VARCHAR(20) DEFAULT '自提',
    address VARCHAR(200),
    payment_method VARCHAR(20),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES users(phone) ON DELETE SET NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 6. 订单项表
CREATE TABLE IF NOT EXISTS order_items (
    id INT PRIMARY KEY AUTO_INCREMENT,
    order_id VARCHAR(50) NOT NULL,
    product_id INT NOT NULL,
    quantity INT NOT NULL,
    price DECIMAL(10, 2) NOT NULL,
    FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
    FOREIGN KEY (product_id) REFERENCES products(id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;

-- 插入初始数据（少量数据）

-- 插入分类
INSERT INTO categories (id, name) VALUES
(0, '应季新品'),
(1, '吾家必喝'),
(2, '经典奶茶'),
(3, '小零食'),
(4, '鲜香果茶')
ON DUPLICATE KEY UPDATE name=VALUES(name);

-- 插入商品（每个分类多个商品，使用反引号包裹desc字段）
-- 使用 REPLACE INTO 确保所有商品都能正确插入（如果商品已存在则替换）
REPLACE INTO products (id, category_id, name, `desc`, price, image, tags) VALUES
-- 应季新品 (category_id: 0)
(101, 0, '云南·米布豆乳酪', '精选云南优质米布，搭配潮汕单丛茶的独特香气，顶部覆盖浓郁奶盖。米布Q弹爽滑，茶香醇厚回甘，奶盖绵密香甜，三种口感层次分明，带来全新的味觉体验。', 12.00, 'product101.png', '["第二杯半价"]'),
(102, 0, '桂花乌龙奶茶', '采用上等桂花与乌龙茶精心调配，桂花清香淡雅，乌龙茶底醇厚甘甜，加入新鲜牛奶调制。茶香与花香完美融合，入口顺滑，回味悠长，是秋季限定的暖心之选。', 15.00, 'product102.png', '["新品","限时"]'),
(103, 0, '草莓芝士奶盖', '选用新鲜草莓果肉，搭配清香绿茶底，顶部覆盖厚厚一层芝士奶盖。草莓酸甜多汁，茶底清爽解腻，芝士奶盖浓郁香滑，层次丰富，颜值与口感并存的人气之选。', 18.00, 'product103.png', '["人气","推荐"]'),
-- 吾家必喝 (category_id: 1)
(201, 1, '多肉葡萄冻冻', '精选优质葡萄，果肉饱满多汁，加入Q弹爽滑的冻冻，口感层次丰富。葡萄的酸甜与冻冻的清爽完美结合，每一口都能感受到满满的果肉，是夏日解暑的必选饮品。', 18.00, 'product201.png', '["人气","必喝"]'),
(202, 1, '招牌珍珠奶茶', '经典配方，传承多年。选用优质红茶与新鲜牛奶，珍珠Q弹有嚼劲，奶茶香浓顺滑。这是吾饮良品的招牌之作，每一杯都是经典的味道，温暖你的每一个时刻。', 10.00, 'product202.png', '["招牌","必喝"]'),
(203, 1, '厚芋泥芋圆奶绿', '厚实的芋泥打底，软糯香甜的芋圆，搭配清香淡雅的奶绿。芋泥绵密浓郁，芋圆Q弹有嚼劲，奶绿清爽解腻，三种口感完美融合，是芋泥控的必选单品。', 16.00, 'product203.png', '["必喝","推荐"]'),
-- 经典奶茶 (category_id: 2)
(301, 2, '珍珠奶茶', '经典中的经典，选用优质红茶与新鲜牛奶调制，珍珠Q弹有嚼劲。茶香浓郁，奶味醇厚，珍珠Q弹，简单却经典，是奶茶爱好者的入门首选。', 8.00, 'product301.png', '["经典"]'),
(302, 2, '红豆奶茶', '香甜软糯的红豆，搭配经典奶茶。红豆煮得恰到好处，入口即化，甜而不腻，与香浓的奶茶完美融合，带来温暖甜蜜的味觉享受。', 9.00, 'product302.png', '["经典"]'),
(303, 2, '布丁奶茶', '嫩滑香甜的布丁，搭配香浓奶茶。布丁入口即化，奶香浓郁，与奶茶的醇厚完美结合，口感丝滑，是喜欢布丁的朋友不容错过的经典之选。', 10.00, 'product303.png', '["经典"]'),
(304, 2, '椰果奶茶', 'Q弹爽口的椰果，搭配丝滑香浓的奶茶。椰果清甜爽脆，奶茶香浓顺滑，两种口感相互衬托，带来清爽又浓郁的独特体验。', 9.00, 'product304.png', '["经典"]'),
-- 小零食 (category_id: 3)
(401, 3, '原味鸡蛋仔', '外酥内软，经典原味。选用优质鸡蛋和面粉，经过精心烘烤，外皮酥脆，内里松软，蛋香浓郁。每一口都是童年的味道，是搭配奶茶的完美小食。', 12.00, 'product401.png', '["小食"]'),
(402, 3, '巧克力鸡蛋仔', '在经典鸡蛋仔的基础上，加入浓郁巧克力。外酥内软，巧克力香甜浓郁，与蛋香完美融合，带来双重美味的享受，是巧克力控的最爱。', 14.00, 'product402.png', '["小食","推荐"]'),
(403, 3, '香酥鸡排', '外酥内嫩，香辣可口。选用优质鸡胸肉，经过精心腌制和炸制，外皮金黄酥脆，内里鲜嫩多汁，搭配特制香辣调料，口感层次丰富，是解馋的绝佳选择。', 15.00, 'product403.png', '["小食","人气"]'),
(404, 3, '甘梅地瓜条', '选用优质地瓜，切成条状炸制，外酥内软，撒上酸甜的甘梅粉。地瓜香甜软糯，甘梅粉酸甜开胃，两种味道完美结合，是健康又美味的小食之选。', 10.00, 'product404.png', '["小食"]'),
-- 鲜香果茶 (category_id: 4)
(501, 4, '芝士莓莓', '新鲜草莓果肉，搭配清香绿茶底，顶部覆盖厚厚一层芝士奶盖。草莓酸甜多汁，茶底清爽，芝士奶盖浓郁香滑，颜值超高，口感层次丰富，是果茶中的明星产品。', 19.00, 'product501.png', '["人气","推荐"]'),
(502, 4, '满杯西柚', '选用新鲜西柚，果肉饱满多汁，搭配清香淡雅的绿茶底。西柚的酸甜与绿茶的清香完美融合，清爽解腻，是夏日里的一抹清凉，每一口都是满满的维C。', 16.00, 'product502.png', '["清爽"]'),
(503, 4, '百香果双响炮', '新鲜百香果的酸甜，搭配Q弹的椰果和珍珠，口感层次丰富。百香果香气浓郁，椰果爽脆，珍珠Q弹，三种口感在口中碰撞，带来独特的味觉体验。', 17.00, 'product503.png', '["人气"]'),
(504, 4, '柠檬蜂蜜茶', '新鲜柠檬切片，搭配天然蜂蜜和清香绿茶。柠檬的酸爽与蜂蜜的甜润完美平衡，茶底清香淡雅，口感清爽，是健康养生的首选饮品。', 13.00, 'product504.png', '["清爽","健康"]'),
(505, 4, '芒果椰椰', '新鲜芒果果肉，搭配香浓椰奶。芒果香甜多汁，椰奶浓郁顺滑，两种热带水果的完美结合，带来浓郁的热带风情，每一口都是满满的幸福感。', 18.00, 'product505.png', '["推荐"]');

-- 插入门店
INSERT INTO stores (id, name, distance, status, address, phone) VALUES
(1, '吾饮良品 (安徽宁国店)', '2.5km', '营业中', '宁国市仙霞路26号', '0563-1234567'),
(2, '吾饮良品 (市中心店)', '1.2km', '营业中', '市中心商业街88号', '0563-2345678'),
(3, '吾饮良品 (大学城店)', '3.8km', '营业中', '大学城美食街12号', '0563-3456789'),
(4, '吾饮良品 (火车站店)', '5.0km', '营业中', '火车站广场东侧', '0563-4567890')
ON DUPLICATE KEY UPDATE 
    name=VALUES(name),
    distance=VALUES(distance),
    status=VALUES(status),
    address=VALUES(address),
    phone=VALUES(phone);

-- 插入测试用户
INSERT INTO users (id, phone, password, name, level, points, balance) VALUES
('u1', '18888888888', '123456', '张三', '黄金会员', 100, 50.00),
('u2', '19999999999', '123456', '李四', '普通会员', 50, 30.00),
('u3', '17777777777', '123456', '王五', '钻石会员', 500, 200.00),
('u4', '16666666666', '123456', '赵六', '普通会员', 20, 15.00),
('u5', '15555555555', '123456', '钱七', '黄金会员', 150, 80.00)
ON DUPLICATE KEY UPDATE 
    password=VALUES(password),
    name=VALUES(name),
    level=VALUES(level),
    points=VALUES(points),
    balance=VALUES(balance);
