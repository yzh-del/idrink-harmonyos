const { query } = require('./db');

/**
 * 检查数据库操作是否生效
 * 使用方法：node check-database.js
 */

async function checkDatabase() {
    try {
        console.log('🔍 检查数据库状态...\n');

        // 1. 检查商品数量
        const products = await query('SELECT COUNT(*) as count FROM products');
        console.log(`📦 商品总数: ${products[0].count}`);

        // 2. 检查门店数量
        const stores = await query('SELECT COUNT(*) as count FROM stores');
        console.log(`🏪 门店总数: ${stores[0].count}`);

        // 3. 检查用户数量
        const users = await query('SELECT COUNT(*) as count FROM users');
        console.log(`👤 用户总数: ${users[0].count}`);

        // 4. 检查订单数量
        const orders = await query('SELECT COUNT(*) as count FROM orders');
        console.log(`📋 订单总数: ${orders[0].count}\n`);

        // 5. 显示最近添加的商品（按ID降序，取前5个）
        console.log('📦 最近添加的商品（前5个）:');
        const recentProducts = await query('SELECT id, name, price, created_at FROM products ORDER BY id DESC LIMIT 5');
        recentProducts.forEach((p, index) => {
            console.log(`   ${index + 1}. ID: ${p.id}, 名称: ${p.name}, 价格: ¥${p.price}`);
        });

        // 6. 显示所有门店
        console.log('\n🏪 所有门店:');
        const allStores = await query('SELECT id, name, status FROM stores ORDER BY id');
        allStores.forEach((s, index) => {
            console.log(`   ${index + 1}. ID: ${s.id}, 名称: ${s.name}, 状态: ${s.status}`);
        });

        // 7. 检查products表的id字段类型
        console.log('\n🔧 检查products表结构:');
        const tableInfo = await query('DESC products');
        const idField = tableInfo.find(f => f.Field === 'id');
        if (idField) {
            console.log(`   id字段类型: ${idField.Type}`);
            if (idField.Type.includes('int') && !idField.Type.includes('bigint')) {
                console.log('   ⚠️  警告: id字段是INT类型，可能无法存储Date.now()生成的大数字');
                console.log('   💡 建议: 执行 ALTER TABLE products MODIFY COLUMN id BIGINT;');
            } else {
                console.log('   ✅ id字段类型正确');
            }
        }

        console.log('\n✅ 检查完成！');
        console.log('\n💡 提示:');
        console.log('   - 如果商品/门店数量为0，说明数据库是空的');
        console.log('   - 如果数量有变化，说明操作是生效的');
        console.log('   - SQL文件不会自动更新，这是正常的设计');

    } catch (error) {
        console.error('❌ 检查失败:', error.message);
        console.error('请检查：');
        console.error('1. 数据库连接是否正常');
        console.error('2. 数据库配置是否正确（db.js）');
        console.error('3. 数据库是否已创建');
        process.exit(1);
    }
}

checkDatabase().then(() => {
    process.exit(0);
}).catch(err => {
    console.error('检查过程出错:', err);
    process.exit(1);
});

