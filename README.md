# 校园二手交易平台（Spring Boot + Vue3）

一个前后端分离的校园二手交易平台示例项目，包含用户注册登录、商品发布与浏览、购物车、下单、订单管理、评价、个人中心等核心流程。

## 项目结构

```text
.
├─ server_code/         # 后端（Spring Boot + MyBatis-Plus）
├─ web_client/          # 前端（Vue3 + Vite + Element Plus）
├─ file/                # 运行时图片目录（商品图、轮播图等）
└─ README.md            # 当前文档
```

## 技术栈

- 后端：Spring Boot 2.2.x、MyBatis-Plus、MySQL
- 前端：Vue 3、Vue Router、Vuex、Element Plus、Axios、Vite

## 环境要求

- JDK 8
- Maven 3.6+
- Node.js 18+（建议）与 npm
- MySQL 5.7/8.0

## 首次部署流程（从 0 到可访问）

1. **准备数据库**
   - 新建数据库（如 `cl27359140`）
   - 导入：`server_code/sql/cl27359140.sql`
   - 可选执行：`server_code/sql/schema_hardening.sql`（数据加固、索引/约束、图片字段兜底）

2. **启动后端**
   - 进入目录：`server_code`
   - 执行：
     ```bash
     mvn spring-boot:run
     ```
   - 默认地址：`http://127.0.0.1:8080/cl27359140`

3. **启动前端**
   - 进入目录：`web_client`
   - 执行：
     ```bash
     npm install
     npm run dev
     ```
   - 默认地址：`http://127.0.0.1:3000`

4. **访问系统**
   - 打开浏览器访问：`http://127.0.0.1:3000`
   - 完成登录后即可测试商品、购物车、订单、评价等流程

## 关键配置说明

- 前端代理（已内置）：`web_client/vite.config.js`
  - `/api/*` -> `http://127.0.0.1:8080/cl27359140/*`
- 首页轮播图读取 `config` 表中的 `swiper1/swiper2/swiper3`
- 图片下载接口：`/api/file/download?fileName=...`
  - 后端已做多目录兜底查找（含项目根 `file/`）

## 常见问题

### 1) `npm run dev` 报 `package.json` 不存在

请确认在 `web_client` 目录执行，而不是 `server_code` 或 `src` 子目录。

### 2) `mvn spring-boot:run` 报插件/`pom.xml` 相关错误

请确认在 `server_code` 根目录执行。

### 3) 图片 404 或不显示

- 检查数据库图片字段是否为 `file/xxx.jpg` 形式
- 检查文件是否存在于 `file/` 目录
- 重启后端后再刷新页面

### 4) 下单或购物车异常

- 先确认已登录（存在有效 token/session）
- 检查数据库中商品库存、用户地址是否存在

## 快速验收建议

1. 登录/注册
2. 首页轮播图与分类跳转
3. 商品列表与详情
4. 加购物车 -> 下单 -> 模拟支付
5. 订单状态筛选、确认收货、评价
6. 商品详情页查看评价同步
7. 个人中心：商品/地址/收藏/订单

## 构建命令

前端构建：

```bash
cd web_client
npm run build
```

后端打包：

```bash
cd server_code
mvn clean package -DskipTests
```

---

如果你只想最快跑通，按“首次部署流程”4 步即可。
