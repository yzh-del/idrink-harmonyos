const { query } = require('./db');
const fs = require('fs');
const path = require('path');

/**
 * 导出数据库数据为SQL文件
 * 使用方法：node export-data.js
 */

async function exportData() {
    try {
        console.log('开始导出数据...\n');

        let sqlContent = '-- 数据库数据导出\n';
        sqlContent += '-- 生成时间: ' + new Date().toLocaleString('zh-CN') + '\n';
        sqlContent += 'USE idrink_db;\n\n';

        // 1. 导出分类
        console.log('导出分类数据...');
        const categories = await query('SELECT * FROM categories ORDER BY id');
        if (categories.length > 0) {
            sqlContent += '-- 分类数据\n';
            sqlContent += 'DELETE FROM categories;\n';
            sqlContent += 'INSERT INTO categories (id, name) VALUES\n';
            const categoryValues = categories.map(c => `(${c.id}, '${c.name.replace(/'/g, "''")}')`).join(',\n');
            sqlContent += categoryValues + ';\n\n';
            console.log(`  ✓ 导出 ${categories.length} 个分类`);
        }

        // 2. 导出商品
        console.log('导出商品数据...');
        const products = await query('SELECT * FROM products ORDER BY id');
        if (products.length > 0) {
            sqlContent += '-- 商品数据\n';
            sqlContent += 'DELETE FROM products;\n';
            sqlContent += 'INSERT INTO products (id, category_id, name, `desc`, price, image, tags) VALUES\n';
            const productValues = products.map(p => {
                const desc = (p.desc || '').replace(/'/g, "''");
                const name = (p.name || '').replace(/'/g, "''");
                const tags = p.tags ? (typeof p.tags === 'string' ? p.tags : JSON.stringify(p.tags)) : '[]';
                return `(${p.id}, ${p.category_id}, '${name}', '${desc}', ${p.price}, '${p.image || ''}', '${tags.replace(/'/g, "''")}')`;
            }).join(',\n');
            sqlContent += productValues + ';\n\n';
            console.log(`  ✓ 导出 ${products.length} 个商品`);
        }

        // 3. 导出门店
        console.log('导出门店数据...');
        const stores = await query('SELECT * FROM stores ORDER BY id');
        if (stores.length > 0) {
            sqlContent += '-- 门店数据\n';
            sqlContent += 'DELETE FROM stores;\n';
            sqlContent += 'INSERT INTO stores (id, name, distance, status, address, phone) VALUES\n';
            const storeValues = stores.map(s => {
                const name = (s.name || '').replace(/'/g, "''");
                const address = (s.address || '').replace(/'/g, "''");
                return `(${s.id || 'NULL'}, '${name}', '${s.distance || ''}', '${s.status || '营业中'}', '${address}', '${s.phone || ''}')`;
            }).join(',\n');
            sqlContent += storeValues + ';\n\n';
            console.log(`  ✓ 导出 ${stores.length} 个门店`);
        }

        // 4. 导出用户（可选，通常不导出用户数据）
        console.log('导出用户数据...');
        const users = await query('SELECT * FROM users ORDER BY id');
        if (users.length > 0) {
            sqlContent += '-- 用户数据（注意：包含密码，请谨慎使用）\n';
            sqlContent += '-- DELETE FROM users;\n';
            sqlContent += '-- INSERT INTO users (id, phone, password, name, level, points, balance) VALUES\n';
            const userValues = users.map(u => {
                const name = (u.name || '').replace(/'/g, "''");
                return `-- ('${u.id}', '${u.phone}', '${u.password}', '${name}', '${u.level || '普通会员'}', ${u.points || 0}, ${u.balance || 0.00})`;
            }).join(',\n');
            sqlContent += userValues + ';\n\n';
            console.log(`  ✓ 导出 ${users.length} 个用户（已注释，包含密码）`);
        }

        // 保存到文件
        const outputPath = path.join(__dirname, 'exported-data.sql');
        fs.writeFileSync(outputPath, sqlContent, 'utf8');

        console.log('\n✅ 数据导出完成！');
        console.log(`📁 文件保存位置: ${outputPath}`);
        console.log('\n注意：');
        console.log('1. 导出的SQL文件可以用于备份或迁移数据');
        console.log('2. 用户数据已注释（包含敏感信息）');
        console.log('3. 执行前请先备份现有数据');

    } catch (error) {
        console.error('❌ 导出失败:', error.message);
        process.exit(1);
    }
}

// 执行导出
exportData().then(() => {
    process.exit(0);
}).catch(err => {
    console.error('导出过程出错:', err);
    process.exit(1);
});

