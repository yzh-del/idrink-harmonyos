const { query } = require('./db');

/**
 * 检查数据库中的所有用户
 * 使用方法：node check-users.js
 */

async function checkUsers() {
    try {
        console.log('🔍 检查数据库中的所有用户...\n');

        // 1. 检查用户总数
        const countResult = await query('SELECT COUNT(*) as count FROM users');
        console.log(`👤 用户总数: ${countResult[0].count}\n`);

        // 2. 显示所有用户的详细信息
        console.log('📋 所有用户列表:');
        const allUsers = await query('SELECT id, phone, name, level, points, balance, created_at FROM users ORDER BY created_at DESC');
        
        if (allUsers.length === 0) {
            console.log('   ⚠️  数据库中没有用户');
        } else {
            allUsers.forEach((user, index) => {
                console.log(`\n   ${index + 1}. 用户信息:`);
                console.log(`      - ID: ${user.id}`);
                console.log(`      - 手机号: ${user.phone}`);
                console.log(`      - 昵称: ${user.name}`);
                console.log(`      - 会员等级: ${user.level}`);
                console.log(`      - 积分: ${user.points}`);
                console.log(`      - 余额: ¥${user.balance}`);
                console.log(`      - 创建时间: ${user.created_at || '未知'}`);
            });
        }

        // 3. 检查是否有重复的手机号
        console.log('\n🔍 检查重复手机号...');
        const duplicatePhones = await query(`
            SELECT phone, COUNT(*) as count 
            FROM users 
            GROUP BY phone 
            HAVING count > 1
        `);
        
        if (duplicatePhones.length > 0) {
            console.log('   ⚠️  发现重复的手机号:');
            duplicatePhones.forEach(dup => {
                console.log(`      - ${dup.phone} (出现 ${dup.count} 次)`);
            });
        } else {
            console.log('   ✅ 没有重复的手机号');
        }

        console.log('\n✅ 检查完成！');

    } catch (error) {
        console.error('❌ 检查失败:', error.message);
        console.error('错误详情:', error);
        process.exit(1);
    }
}

checkUsers().then(() => {
    process.exit(0);
}).catch(err => {
    console.error('检查过程出错:', err);
    process.exit(1);
});

