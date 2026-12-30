# 吾饮良品 —— HarmonyOS 饮品点单系统

基于 **HarmonyOS（ArkTS / ArkUI）** 的饮品点单全栈应用，**个人独立开发**：鸿蒙客户端 + Node.js/Express/MySQL 服务端，覆盖登录注册、菜单浏览、购物车结算、支付、订单、积分充值、地址管理、地图选店、个人中心与 Web 管理后台的完整业务闭环。

## 功能特性

### 鸿蒙客户端（awuyina/）
- **登录 / 注册**：手机号 + 密码，会话保持
- **首页与菜单**：商品分类浏览、关键词搜索、商品详情弹窗
- **购物与支付**：购物车结算、支付方式选择、余额 / 积分扣减
- **订单中心**：历史订单查询与状态展示
- **会员体系**：积分、余额充值、会员等级
- **地址管理**：收货地址增删改
- **地图选店**：定位权限 + 地图展示附近门店、门店编辑
- **个人中心**：头像设置（相册读取）、资料编辑、消息中心
- **UI**：ArkUI 声明式界面，深色模式颜色资源适配

### 服务端（idrink-server-sql/）
- Express REST API（`/api`，端口 3000）：用户、商品、订单、门店、地址、消息、充值等接口
- MySQL 连接池（mysql2/promise）+ 事务支持
- `database.sql` 完整建表脚本与测试种子数据
- 商品图片静态服务与上传
- Web 管理后台（`public/admin.html`）：商品 / 订单 / 用户管理

## 技术栈

HarmonyOS NEXT · ArkTS / ArkUI · @ohos.net.http · 地图与定位 Kit | Node.js · Express · mysql2 | MySQL 8

## 项目结构

```
├── awuyina/                     HarmonyOS 客户端（DevEco Studio 工程）
│   ├── AppScope/                应用级配置与图标资源
│   └── entry/src/main/
│       ├── ets/pages/           15 个页面（登录/首页/菜单/结算/支付/订单/地图/我的…）
│       ├── ets/model/           数据模型
│       ├── ets/utils/           HTTP 请求与图片工具
│       ├── ets/view/            商品详情弹窗组件
│       └── resources/           字符串、颜色、商品图片资源
├── idrink-server-sql/           Node.js 服务端
│   ├── server.js                Express API 主入口
│   ├── db.js                    MySQL 连接池封装（查询/事务）
│   ├── database.sql             建库建表 + 种子数据
│   ├── check-*.js / export-*.js 运维辅助脚本
│   └── public/                  管理后台页面与商品图片
└── README.md
```

## 快速开始

### 1. 服务端

```bash
# 导入数据库（含测试数据：张三/李四等均为虚构种子数据）
mysql -u root -p < idrink-server-sql/database.sql

cd idrink-server-sql
npm install

# MySQL 密码非默认时设置环境变量（默认为本地开发密码 111111）
# set DB_PASSWORD=你的密码

node server.js        # 或双击 start-server.bat
# 服务地址：http://<本机局域网IP>:3000
```

### 2. 鸿蒙客户端

1. 使用 **DevEco Studio**（HarmonyOS NEXT SDK）打开 `awuyina/` 目录
2. 修改 `entry/src/main/ets/utils/HttpUtil.ets` 中的 `SERVER_IP` 为运行服务端的电脑局域网 IP（手机 / 模拟器需与服务端同一网络）
3. 运行到模拟器或真机

## 说明

- 本项目为个人独立开发完成（客户端、服务端、数据库设计、UI 素材与联调测试）
- 数据库种子数据（张三、18888888888 等）均为虚构测试数据
- 课程报告与答辩材料不在本仓库内
