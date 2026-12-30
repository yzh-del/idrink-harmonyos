const express = require('express');
const bodyParser = require('body-parser');
const cors = require('cors');
const path = require('path');
const multer = require('multer');
const fs = require('fs');
const { query, transaction, testConnection } = require('./db');

const app = express();
const PORT = 3000;

app.use(cors());
app.use(bodyParser.json());
app.use(express.static(path.join(__dirname, 'public')));

// 配置文件上传
const storage = multer.diskStorage({
    destination: function (req, file, cb) {
        const uploadPath = path.join(__dirname, 'public', 'images');
        // 确保目录存在
        if (!fs.existsSync(uploadPath)) {
            fs.mkdirSync(uploadPath, { recursive: true });
        }
        cb(null, uploadPath);
    },
    filename: function (req, file, cb) {
        // 使用时间戳和随机数生成唯一文件名
        const uniqueSuffix = Date.now() + '-' + Math.round(Math.random() * 1E9);
        const ext = path.extname(file.originalname);
        cb(null, 'product' + uniqueSuffix + ext);
    }
});

// 文件过滤器：只允许图片文件
const fileFilter = (req, file, cb) => {
    if (file.mimetype.startsWith('image/')) {
        cb(null, true);
    } else {
        cb(new Error('只能上传图片文件！'), false);
    }
};

const upload = multer({ 
    storage: storage,
    fileFilter: fileFilter,
    limits: {
        fileSize: 5 * 1024 * 1024 // 限制文件大小为5MB
    }
});

// 启动时测试数据库连接
testConnection().catch(err => {
    console.error('数据库连接测试失败，请检查配置');
});

// 处理图片路径的工具函数
function formatImagePath(imagePath) {
    if (!imagePath) return '';
    // 如果已经是完整URL，直接返回
    if (imagePath.startsWith('http')) return imagePath;
    // 如果已经是 /images/ 开头的路径，直接返回
    if (imagePath.startsWith('/images/')) return imagePath;
    // 如果是相对路径（如 product101.png），添加 /images/ 前缀
    return '/images/' + imagePath;
}

// --- API ---

// 初始化接口：获取分类、商品、门店
app.get('/api/init', async (req, res) => {
    try {
        const categories = await query('SELECT * FROM categories ORDER BY id');
        const products = await query('SELECT * FROM products ORDER BY id');
        const stores = await query('SELECT * FROM stores ORDER BY id');

        // 处理products的tags字段（JSON转数组）和图片路径
        const productsWithTags = products.map(p => {
            let tags = [];
            if (p.tags) {
                try {
                    // MySQL JSON类型字段返回的可能是字符串或对象
                    tags = typeof p.tags === 'string' ? JSON.parse(p.tags) : p.tags;
                } catch (e) {
                    console.warn('解析商品tags失败:', p.id, e.message);
                    tags = [];
                }
            }
            return {
                ...p,
                categoryId: p.category_id,
                tags: tags,
                image: formatImagePath(p.image)
            };
        });

        res.json({
            success: true,
            categories: categories,
            products: productsWithTags,
            stores: stores
        });
    } catch (error) {
        console.error('初始化数据获取失败:', error);
        res.status(500).json({ success: false, error: '数据获取失败' });
    }
});

// 获取默认门店
app.get('/api/store', async (req, res) => {
    try {
        const stores = await query('SELECT * FROM stores WHERE status = ? ORDER BY id LIMIT 1', ['营业中']);
        if (stores.length > 0) {
            res.json({ success: true, data: stores[0] });
        } else {
            res.status(404).json({ error: "No store available" });
        }
    } catch (error) {
        console.error('获取门店失败:', error);
        res.status(500).json({ success: false, error: '获取门店失败' });
    }
});

// 获取所有门店
app.get('/api/stores', async (req, res) => {
    try {
        const stores = await query('SELECT * FROM stores ORDER BY id');
        res.json({ success: true, data: stores });
    } catch (error) {
        console.error('获取门店列表失败:', error);
        res.status(500).json({ success: false, error: '获取门店列表失败' });
    }
});

// 获取用户详情
app.get('/api/user', async (req, res) => {
    try {
        const { phone } = req.query;
        const users = await query('SELECT id, phone, name, level, points, balance, birthday, gender, avatar FROM users WHERE phone = ?', [phone]);
        if (users.length > 0) {
            res.json({ success: true, data: users[0] });
        } else {
            res.status(404).json({ error: "User not found" });
        }
    } catch (error) {
        console.error('获取用户信息失败:', error);
        res.status(500).json({ success: false, error: '获取用户信息失败' });
    }
});

// 更新用户信息
app.put('/api/user', async (req, res) => {
    try {
        const { phone, name, birthday, gender, avatar } = req.body;
        
        if (!phone) {
            return res.status(400).json({ success: false, error: '手机号不能为空' });
        }

        // 构建更新字段
        const updateFields = [];
        const updateValues = [];

        if (name !== undefined) {
            updateFields.push('name = ?');
            updateValues.push(name);
        }
        if (birthday !== undefined) {
            updateFields.push('birthday = ?');
            updateValues.push(birthday || null);
        }
        if (gender !== undefined) {
            updateFields.push('gender = ?');
            updateValues.push(gender || null);
        }
        if (avatar !== undefined) {
            updateFields.push('avatar = ?');
            updateValues.push(avatar || null);
        }

        if (updateFields.length === 0) {
            return res.status(400).json({ success: false, error: '没有需要更新的字段' });
        }

        updateValues.push(phone);

        const sql = `UPDATE users SET ${updateFields.join(', ')} WHERE phone = ?`;
        await query(sql, updateValues);

        // 返回更新后的用户信息
        const users = await query('SELECT id, phone, name, level, points, balance, birthday, gender, avatar FROM users WHERE phone = ?', [phone]);
        if (users.length > 0) {
            res.json({ success: true, data: users[0] });
        } else {
            res.status(404).json({ success: false, error: "User not found" });
        }
    } catch (error) {
        console.error('更新用户信息失败:', error);
        res.status(500).json({ success: false, error: '更新用户信息失败' });
    }
});

// 搜索接口：支持关键词搜索和智能推荐
app.get('/api/search', async (req, res) => {
    try {
        const { keyword } = req.query;
        
        if (!keyword || keyword.trim() === '') {
            return res.json({ success: true, data: [], recommendations: [] });
        }

        const trimmedKeyword = keyword.trim();
        const searchKeyword = `%${trimmedKeyword}%`;
        
        // 1. 精确匹配：商品名称包含关键词（优先级最高）
        const exactMatch = await query(
            `SELECT p.* FROM products p
             WHERE p.name LIKE ? 
             ORDER BY 
               CASE WHEN p.name LIKE ? THEN 1 ELSE 2 END,
               p.id
             LIMIT 20`,
            [searchKeyword, `%${trimmedKeyword}%`]
        );

        // 2. 描述匹配：商品描述包含关键词（排除已匹配的）
        const exactIds = exactMatch.map(p => p.id);
        let descMatch = [];
        if (exactIds.length > 0) {
            const placeholders = exactIds.map(() => '?').join(',');
            descMatch = await query(
                `SELECT p.* FROM products p
                 WHERE p.\`desc\` LIKE ? 
                 AND p.id NOT IN (${placeholders})
                 ORDER BY p.id
                 LIMIT 15`,
                [searchKeyword, ...exactIds]
            );
        } else {
            descMatch = await query(
                `SELECT p.* FROM products p
                 WHERE p.\`desc\` LIKE ? 
                 ORDER BY p.id
                 LIMIT 15`,
                [searchKeyword]
            );
        }

        // 3. 分类匹配：分类名称包含关键词（排除已匹配的）
        const allMatchedIds = [...exactIds, ...descMatch.map(p => p.id)];
        let categoryMatch = [];
        if (allMatchedIds.length > 0) {
            const placeholders = allMatchedIds.map(() => '?').join(',');
            categoryMatch = await query(
                `SELECT DISTINCT p.* FROM products p
                 JOIN categories c ON p.category_id = c.id
                 WHERE c.name LIKE ?
                 AND p.id NOT IN (${placeholders})
                 ORDER BY p.id
                 LIMIT 15`,
                [searchKeyword, ...allMatchedIds]
            );
        } else {
            categoryMatch = await query(
                `SELECT DISTINCT p.* FROM products p
                 JOIN categories c ON p.category_id = c.id
                 WHERE c.name LIKE ?
                 ORDER BY p.id
                 LIMIT 15`,
                [searchKeyword]
            );
        }

        // 4. 标签匹配：商品的tags字段包含关键词（排除已匹配的）
        // JSON_SEARCH需要完整匹配，所以我们需要先获取所有商品，然后过滤tags
        const allMatchedIds2 = [...allMatchedIds, ...categoryMatch.map(p => p.id)];
        let tagMatch = [];
        
        // 先获取所有商品（排除已匹配的）
        let allProducts = [];
        if (allMatchedIds2.length > 0) {
            const placeholders = allMatchedIds2.map(() => '?').join(',');
            allProducts = await query(
                `SELECT * FROM products 
                 WHERE id NOT IN (${placeholders})
                 LIMIT 50`,
                [...allMatchedIds2]
            );
        } else {
            allProducts = await query('SELECT * FROM products LIMIT 50');
        }
        
        // 在内存中过滤tags包含关键词的商品
        for (const product of allProducts) {
            if (tagMatch.length >= 10) break;
            
            let tags = [];
            if (product.tags) {
                try {
                    tags = typeof product.tags === 'string' ? JSON.parse(product.tags) : product.tags;
                } catch (e) {
                    tags = [];
                }
            }
            
            // 检查tags中是否有包含关键词的
            const hasMatchingTag = tags.some(tag => 
                typeof tag === 'string' && tag.includes(trimmedKeyword)
            );
            
            if (hasMatchingTag) {
                tagMatch.push(product);
            }
        }

        // 合并结果，去重
        const allResults = [...exactMatch, ...descMatch, ...categoryMatch, ...tagMatch];
        const uniqueResults = [];
        const seenIds = new Set();
        
        for (const product of allResults) {
            if (!seenIds.has(product.id)) {
                seenIds.add(product.id);
                uniqueResults.push(product);
            }
        }

        // 处理tags字段和图片路径
        const productsWithTags = uniqueResults.map(p => {
            let tags = [];
            if (p.tags) {
                try {
                    tags = typeof p.tags === 'string' ? JSON.parse(p.tags) : p.tags;
                } catch (e) {
                    console.warn('解析商品tags失败:', p.id, e.message);
                    tags = [];
                }
            }
            return {
                ...p,
                categoryId: p.category_id,
                tags: tags,
                image: formatImagePath(p.image)
            };
        });

        // 4. 智能推荐：基于搜索关键词推荐相关商品
        // 策略：如果搜索结果少于5个，推荐同分类的热门商品；否则推荐相似名称的商品
        let recommendations = [];
        
        if (productsWithTags.length < 5) {
            // 如果搜索结果少，推荐同分类的商品
            const categoryIds = [...new Set(productsWithTags.map(p => p.categoryId))];
            const resultIds = productsWithTags.map(p => p.id);
            if (categoryIds.length > 0) {
                const categoryPlaceholders = categoryIds.map(() => '?').join(',');
                let recQuery = `SELECT * FROM products WHERE category_id IN (${categoryPlaceholders})`;
                const recParams = [...categoryIds];
                
                if (resultIds.length > 0) {
                    const idPlaceholders = resultIds.map(() => '?').join(',');
                    recQuery += ` AND id NOT IN (${idPlaceholders})`;
                    recParams.push(...resultIds);
                }
                recQuery += ' ORDER BY id LIMIT 10';
                
                const recProducts = await query(recQuery, recParams);
                
                recommendations = recProducts.map(p => {
                    let tags = [];
                    if (p.tags) {
                        try {
                            tags = typeof p.tags === 'string' ? JSON.parse(p.tags) : p.tags;
                        } catch (e) {
                            tags = [];
                        }
                    }
                    return {
                        ...p,
                        categoryId: p.category_id,
                        tags: tags,
                        image: formatImagePath(p.image)
                    };
                });
            }
        } else {
            // 如果结果多，推荐名称相似的商品（基于关键词的部分匹配）
            const keywordParts = keyword.trim().split('').filter(c => c.trim() !== '');
            const resultIds = productsWithTags.map(p => p.id);
            if (keywordParts.length > 0) {
                const firstChar = keywordParts[0];
                let recQuery = `SELECT * FROM products WHERE (name LIKE ? OR \`desc\` LIKE ?)`;
                const recParams = [`%${firstChar}%`, `%${firstChar}%`];
                
                if (resultIds.length > 0) {
                    const idPlaceholders = resultIds.map(() => '?').join(',');
                    recQuery += ` AND id NOT IN (${idPlaceholders})`;
                    recParams.push(...resultIds);
                }
                recQuery += ' ORDER BY id LIMIT 8';
                
                const recProducts = await query(recQuery, recParams);
                
                recommendations = recProducts.map(p => {
                    let tags = [];
                    if (p.tags) {
                        try {
                            tags = typeof p.tags === 'string' ? JSON.parse(p.tags) : p.tags;
                        } catch (e) {
                            tags = [];
                        }
                    }
                    return {
                        ...p,
                        categoryId: p.category_id,
                        tags: tags,
                        image: formatImagePath(p.image)
                    };
                });
            }
        }

        // 如果还是没有推荐，推荐所有商品中的前10个
        if (recommendations.length === 0) {
            const resultIds = productsWithTags.map(p => p.id);
            let allQuery = 'SELECT * FROM products';
            const allParams = [];
            
            if (resultIds.length > 0) {
                const idPlaceholders = resultIds.map(() => '?').join(',');
                allQuery += ` WHERE id NOT IN (${idPlaceholders})`;
                allParams.push(...resultIds);
            }
            allQuery += ' ORDER BY id LIMIT 10';
            
            const allProducts = await query(allQuery, allParams);
            
            recommendations = allProducts.map(p => {
                let tags = [];
                if (p.tags) {
                    try {
                        tags = typeof p.tags === 'string' ? JSON.parse(p.tags) : p.tags;
                    } catch (e) {
                        tags = [];
                    }
                }
                return {
                    ...p,
                    categoryId: p.category_id,
                    tags: tags,
                    image: formatImagePath(p.image)
                };
            });
        }

        res.json({
            success: true,
            data: productsWithTags,
            recommendations: recommendations.slice(0, 8) // 最多推荐8个
        });
    } catch (error) {
        console.error('搜索失败:', error);
        res.status(500).json({ success: false, error: '搜索失败' });
    }
});

// 充值接口
app.post('/api/recharge', async (req, res) => {
    try {
        const { phone, amount } = req.body;
        await query('UPDATE users SET balance = balance + ? WHERE phone = ?', [parseFloat(amount), phone]);
        const users = await query('SELECT id, phone, name, level, points, balance FROM users WHERE phone = ?', [phone]);
        if (users.length > 0) {
            res.json({ success: true, data: users[0] });
        } else {
            res.status(404).json({ error: "User not found" });
        }
    } catch (error) {
        console.error('充值失败:', error);
        res.status(500).json({ success: false, error: '充值失败' });
    }
});

// 获取所有用户（管理员）
app.get('/api/admin/users', async (req, res) => {
    try {
        const users = await query('SELECT id, phone, name, level, points, balance, created_at FROM users ORDER BY created_at DESC');
        res.json({ success: true, data: users });
    } catch (error) {
        console.error('获取用户列表失败:', error);
        res.status(500).json({ success: false, error: '获取用户列表失败: ' + error.message });
    }
});

// 登录接口
app.post('/api/login', async (req, res) => {
    try {
        const { phone, password } = req.body;
        const users = await query('SELECT * FROM users WHERE phone = ?', [phone]);
        if (users.length === 0) {
            return res.json({ success: false, error: "用户不存在" });
        }
        const user = users[0];
        if (user.password !== password) {
            return res.json({ success: false, error: "密码错误" });
        }
        const { password: _, ...userInfo } = user;
        res.json({ success: true, data: userInfo });
    } catch (error) {
        console.error('登录失败:', error);
        res.status(500).json({ success: false, error: '登录失败' });
    }
});

// 注册接口
app.post('/api/register', async (req, res) => {
    try {
        const { phone, password, name } = req.body;
        // 检查手机号是否已注册
        const existingUsers = await query('SELECT id FROM users WHERE phone = ?', [phone]);
        if (existingUsers.length > 0) {
            return res.json({ success: false, error: "手机号已注册" });
        }
        // 创建新用户
        const userId = 'u' + Date.now();
        const userName = name || ("用户" + phone.slice(-4));
        await query(
            'INSERT INTO users (id, phone, password, name, level, points, balance) VALUES (?, ?, ?, ?, ?, ?, ?)',
            [userId, phone, password, userName, '普通会员', 0, 0.0]
        );
        const users = await query('SELECT id, phone, name, level, points, balance FROM users WHERE id = ?', [userId]);
        res.json({ success: true, data: users[0] });
    } catch (error) {
        console.error('注册失败:', error);
        res.status(500).json({ success: false, error: '注册失败' });
    }
});

// 创建订单
app.post('/api/orders', async (req, res) => {
    try {
        const { items, total, userId, type, address, paymentMethod } = req.body;

        // 处理userId：如果是'guest'或空，则设为null（游客订单）
        const validUserId = (userId && userId !== 'guest' && userId.trim() !== '') ? userId : null;

        // 余额支付扣款逻辑（游客不能使用余额支付）
        if (paymentMethod === 'balance') {
            if (!validUserId) {
                return res.json({ success: false, error: "游客无法使用余额支付，请先登录" });
            }
            const users = await query('SELECT balance FROM users WHERE phone = ?', [validUserId]);
            if (users.length === 0) {
                return res.json({ success: false, error: "用户未找到" });
            }
            if (users[0].balance < total) {
                return res.json({ success: false, error: "余额不足" });
            }
            // 扣除余额
            await query('UPDATE users SET balance = balance - ? WHERE phone = ?', [total, validUserId]);
        }

        // 使用事务创建订单和订单项
        let orderId;
        await transaction(async (connection) => {
            orderId = Date.now().toString();
            // 创建订单（游客订单user_id为null）
            await connection.execute(
                'INSERT INTO orders (id, user_id, total, status, type, address, payment_method) VALUES (?, ?, ?, ?, ?, ?, ?)',
                [orderId, validUserId, total, '制作中', type || '自提', address || '', paymentMethod || '']
            );
            // 创建订单项
            if (items && items.length > 0) {
                for (const item of items) {
                    const productId = item.product?.id || item.productId;
                    const quantity = item.quantity || 1;
                    const price = item.product?.price || item.price || 0;
                    await connection.execute(
                        'INSERT INTO order_items (order_id, product_id, quantity, price) VALUES (?, ?, ?, ?)',
                        [orderId, productId, quantity, price]
                    );
                }
            }
        });

        res.json({ success: true, orderId: orderId });
    } catch (error) {
        console.error('创建订单失败:', error);
        res.status(500).json({ success: false, error: '创建订单失败' });
    }
});

// 获取订单列表
app.get('/api/orders', async (req, res) => {
    try {
        const { userId } = req.query;
        let orders;
        // 如果提供了userId且不是'guest'，查询该用户的订单；否则查询游客订单（user_id为NULL）
        if (userId && userId !== 'guest' && userId.trim() !== '') {
            orders = await query(
                'SELECT * FROM orders WHERE user_id = ? ORDER BY created_at DESC',
                [userId]
            );
        } else {
            // 未登录用户或游客，只查询游客订单（user_id为NULL）
            orders = await query('SELECT * FROM orders WHERE user_id IS NULL ORDER BY created_at DESC');
        }

        // 为每个订单获取订单项
        const ordersWithItems = await Promise.all(orders.map(async (order) => {
            const items = await query(
                `SELECT oi.*, p.id as product_id, p.name as product_name, p.\`desc\` as product_desc, 
                 p.price as product_price, p.image as product_image, p.category_id as product_categoryId, p.tags as product_tags
                 FROM order_items oi 
                 JOIN products p ON oi.product_id = p.id 
                 WHERE oi.order_id = ?`,
                [order.id]
            );

            // 格式化订单项
            const formattedItems = items.map(item => {
                let tags = [];
                if (item.product_tags) {
                    try {
                        tags = typeof item.product_tags === 'string' ? JSON.parse(item.product_tags) : item.product_tags;
                    } catch (e) {
                        console.warn('解析订单项tags失败:', item.product_id, e.message);
                        tags = [];
                    }
                }
                return {
                    product: {
                        id: item.product_id,
                        categoryId: item.product_categoryId,
                        name: item.product_name,
                        desc: item.product_desc,
                        price: parseFloat(item.product_price),
                        image: formatImagePath(item.product_image),
                        tags: tags
                    },
                    quantity: item.quantity
                };
            });

            return {
                id: order.id,
                date: order.created_at,
                items: formattedItems,
                total: parseFloat(order.total),
                status: order.status,
                userId: order.user_id,
                type: order.type,
                address: order.address
            };
        }));

        res.json({ success: true, data: ordersWithItems });
    } catch (error) {
        console.error('获取订单列表失败:', error);
        res.status(500).json({ success: false, error: '获取订单列表失败' });
    }
});

// 管理员统计接口
app.get('/api/admin/stats', async (req, res) => {
    try {
        // 总销售额和订单数
        const salesResult = await query('SELECT SUM(total) as totalSales, COUNT(*) as totalOrders FROM orders');
        const totalSales = salesResult[0].totalSales || 0;
        const totalOrders = salesResult[0].totalOrders || 0;

        // 用户数
        const usersResult = await query('SELECT COUNT(*) as totalUsers FROM users');
        const totalUsers = usersResult[0].totalUsers || 0;

        // 商品数
        const productsResult = await query('SELECT COUNT(*) as productsCount FROM products');
        const productsCount = productsResult[0].productsCount || 0;

        // 最近订单（前10条）
        const recentOrders = await query('SELECT * FROM orders ORDER BY created_at DESC LIMIT 10');

        // 销售趋势（最近7天）
        const days = [];
        const salesTrend = [];
        for (let i = 6; i >= 0; i--) {
            const d = new Date();
            d.setDate(d.getDate() - i);
            d.setHours(0, 0, 0, 0);
            const nextDay = new Date(d);
            nextDay.setDate(nextDay.getDate() + 1);
            const dateKey = d.toLocaleDateString();
            days.push(dateKey);
            const dailyResult = await query(
                'SELECT SUM(total) as dailySum FROM orders WHERE created_at >= ? AND created_at < ?',
                [d, nextDay]
            );
            salesTrend.push(parseFloat(dailyResult[0].dailySum || 0));
        }

        // 分类统计
        const categoryResult = await query(
            `SELECT c.name, SUM(oi.quantity) as value
             FROM order_items oi
             JOIN products p ON oi.product_id = p.id
             JOIN categories c ON p.category_id = c.id
             GROUP BY c.id, c.name`
        );
        const categoryRatio = categoryResult.map(row => ({
            name: row.name,
            value: parseInt(row.value)
        }));

        res.json({
            totalSales: parseFloat(totalSales),
            totalOrders: totalOrders,
            totalUsers: totalUsers,
            recentOrders: recentOrders,
            productsCount: productsCount,
            chartData: { days, salesTrend, categoryRatio }
        });
    } catch (error) {
        console.error('获取统计数据失败:', error);
        res.status(500).json({ success: false, error: '获取统计数据失败' });
    }
});

// 更新订单状态
app.post('/api/admin/orders/:id/status', async (req, res) => {
    try {
        const { id } = req.params;
        const { status } = req.body;
        const result = await query('UPDATE orders SET status = ? WHERE id = ?', [status, id]);
        if (result.affectedRows > 0) {
            res.json({ success: true });
        } else {
            res.status(404).json({ error: "Not Found" });
        }
    } catch (error) {
        console.error('更新订单状态失败:', error);
        res.status(500).json({ success: false, error: '更新订单状态失败' });
    }
});

// 添加商品（管理员）- 支持图片上传
app.post('/api/admin/products', upload.single('image'), async (req, res) => {
    try {
        const { name, price, categoryId, desc, tags } = req.body;
        
        // 验证必填字段
        if (!name || !price || categoryId === undefined) {
            return res.status(400).json({ success: false, error: '请填写商品名称、价格和分类' });
        }

        // 使用时间戳生成ID（BIGINT可以存储）
        const productId = Date.now();
        const tagsJson = tags ? JSON.stringify(tags) : '[]';
        
        // 处理图片：如果有上传的图片，使用上传的图片；否则使用默认图片
        let imagePath = 'product1.png'; // 默认图片
        if (req.file) {
            // 使用上传的文件名（不包含路径，因为已经在public/images目录下）
            imagePath = req.file.filename;
        }
        
        await query(
            'INSERT INTO products (id, category_id, name, `desc`, price, image, tags) VALUES (?, ?, ?, ?, ?, ?, ?)',
            [productId, parseInt(categoryId), name, desc || "暂无描述", parseFloat(price), imagePath, tagsJson]
        );
        
        const products = await query('SELECT * FROM products WHERE id = ?', [productId]);
        const product = products[0];
        let parsedTags = [];
        if (product.tags) {
            try {
                parsedTags = typeof product.tags === 'string' ? JSON.parse(product.tags) : product.tags;
            } catch (e) {
                console.warn('解析商品tags失败:', productId, e.message);
                parsedTags = [];
            }
        }
        res.json({
            success: true,
            data: {
                ...product,
                categoryId: product.category_id,
                tags: parsedTags,
                image: formatImagePath(product.image)
            }
        });
    } catch (error) {
        console.error('添加商品失败:', error);
        // 如果上传了文件但插入数据库失败，删除已上传的文件
        if (req.file && req.file.path) {
            fs.unlink(req.file.path, (err) => {
                if (err) console.error('删除上传文件失败:', err);
            });
        }
        res.status(500).json({ success: false, error: '添加商品失败: ' + error.message });
    }
});

// 删除商品（管理员）
app.delete('/api/admin/products/:id', async (req, res) => {
    try {
        const productId = req.params.id;
        // 检查商品是否存在
        const products = await query('SELECT * FROM products WHERE id = ?', [productId]);
        if (products.length === 0) {
            return res.status(404).json({ success: false, error: '商品不存在' });
        }
        // 检查是否有订单关联（可选，根据业务需求决定是否允许删除）
        const orderItems = await query('SELECT COUNT(*) as count FROM order_items WHERE product_id = ?', [productId]);
        if (orderItems[0].count > 0) {
            // 如果有订单关联，可以选择阻止删除或允许删除（删除订单项）
            // 这里选择阻止删除，提示用户
            return res.json({ success: false, error: '该商品已有订单记录，无法删除' });
        }
        // 删除商品
        await query('DELETE FROM products WHERE id = ?', [productId]);
        res.json({ success: true, message: '商品删除成功' });
    } catch (error) {
        console.error('删除商品失败:', error);
        res.status(500).json({ success: false, error: '删除商品失败' });
    }
});

// 添加门店（管理员）
app.post('/api/admin/stores', async (req, res) => {
    try {
        const store = req.body;
        const result = await query(
            'INSERT INTO stores (name, distance, status, address, phone) VALUES (?, ?, ?, ?, ?)',
            [store.name, store.distance, store.status || "营业中", store.address || '', store.phone || '']
        );
        const stores = await query('SELECT * FROM stores WHERE id = ?', [result.insertId]);
        res.json({ success: true, data: stores[0] });
    } catch (error) {
        console.error('添加门店失败:', error);
        res.status(500).json({ success: false, error: '添加门店失败' });
    }
});

// 更新门店（管理员）
app.put('/api/admin/stores/:id', async (req, res) => {
    try {
        const id = parseInt(req.params.id);
        const { name, distance, status, address, phone } = req.body;
        const result = await query(
            'UPDATE stores SET name = ?, distance = ?, status = ?, address = ?, phone = ? WHERE id = ?',
            [name, distance, status, address, phone, id]
        );
        if (result.affectedRows > 0) {
            const stores = await query('SELECT * FROM stores WHERE id = ?', [id]);
            res.json({ success: true, data: stores[0] });
        } else {
            res.status(404).json({ error: "门店不存在" });
        }
    } catch (error) {
        console.error('更新门店失败:', error);
        res.status(500).json({ success: false, error: '更新门店失败' });
    }
});

// 删除门店（管理员）
app.delete('/api/admin/stores/:id', async (req, res) => {
    try {
        const id = parseInt(req.params.id);
        await query('DELETE FROM stores WHERE id = ?', [id]);
        res.json({ success: true });
    } catch (error) {
        console.error('删除门店失败:', error);
        res.status(500).json({ success: false, error: '删除门店失败' });
    }
});

app.listen(PORT, '0.0.0.0', async () => {
    console.log(`后端服务已启动: http://localhost:${PORT}`);
    // 测试数据库连接
    const connected = await testConnection();
    if (!connected) {
        console.warn('⚠️  警告：数据库连接失败，请检查配置');
    }
});
