const mysql = require('mysql2/promise');

// 数据库配置
const dbConfig = {
    host: 'localhost',
    user: 'root',
    password: process.env.DB_PASSWORD || '111111', // 本地开发默认密码；生产环境请设置 DB_PASSWORD 环境变量
    database: 'idrink_db',
    charset: 'utf8mb4',
    waitForConnections: true,
    connectionLimit: 10,
    queueLimit: 0,
    enableKeepAlive: true,
    keepAliveInitialDelay: 0
};

// 创建连接池
let pool = null;

// 初始化连接池
function initPool() {
    if (!pool) {
        pool = mysql.createPool(dbConfig);
        console.log('✅ 数据库连接池已创建');
    }
    return pool;
}

// 初始化连接池
initPool();

// 测试数据库连接
async function testConnection() {
    try {
        const connection = await pool.getConnection();
        await connection.ping();
        console.log('✅ MySQL数据库连接成功');
        connection.release();
        return true;
    } catch (error) {
        console.error('❌ MySQL数据库连接失败:', error.message);
        console.error('请检查：');
        console.error('1. MySQL服务是否已启动');
        console.error('2. 数据库配置是否正确（db.js中的host、user、password）');
        console.error('3. 是否已执行database.sql创建数据库和表');
        return false;
    }
}

// 执行查询（返回结果）
async function query(sql, params = []) {
    if (!pool) {
        initPool();
    }
    
    try {
        const [results] = await pool.execute(sql, params);
        return results;
    } catch (error) {
        console.error('❌ 数据库查询错误:', error.message);
        console.error('SQL:', sql);
        console.error('参数:', params);
        throw error;
    }
}

// 执行查询（返回单个结果）
async function queryOne(sql, params = []) {
    const results = await query(sql, params);
    return results.length > 0 ? results[0] : null;
}

// 执行事务
async function transaction(callback) {
    if (!pool) {
        initPool();
    }
    
    const connection = await pool.getConnection();
    await connection.beginTransaction();
    try {
        const result = await callback(connection);
        await connection.commit();
        return result;
    } catch (error) {
        await connection.rollback();
        console.error('❌ 事务回滚:', error.message);
        throw error;
    } finally {
        connection.release();
    }
}

// 关闭连接池
async function closePool() {
    if (pool) {
        await pool.end();
        pool = null;
        console.log('✅ 数据库连接池已关闭');
    }
}

// 处理进程退出
process.on('SIGINT', async () => {
    await closePool();
    process.exit(0);
});

process.on('SIGTERM', async () => {
    await closePool();
    process.exit(0);
});

module.exports = {
    pool: () => pool || initPool(),
    query,
    queryOne,
    transaction,
    testConnection,
    closePool
};
