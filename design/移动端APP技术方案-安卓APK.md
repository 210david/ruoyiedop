# EDOP 安卓 APP 调研与技术方案（APK 网页分发）

> 版本：v1.0　日期：2026-12-09　状态：待评审
> 范围：登录、首页、仓库管理（WMS）、设备管理（DMS）、流程管理（Flowable）
> 约束：不改动现有 PC 端代码；暂不做应用商店上架/备案；本轮不做鸿蒙，但需保留 HAP 出包路径

---

## 一、结论摘要

1. **推荐路线：Capacitor 壳 + 独立移动端 H5（Vue3 + Vant）**，首版采用「壳内远程加载 H5」模式，H5 与接口同源部署（`/m/` + `/prod-api/`）。
2. **后端零改动即可支撑**：现有 `/login`、`/getInfo`、`/getRouters`、各模块 REST 接口、JWT 鉴权、统一返回结构、CORS 全部可直接复用。
3. **本机当前不能直接出 APK**：Node / JDK17 / Maven / Git 齐备，但缺少 Android SDK、Gradle、adb，也没有 HBuilderX、DevEco Studio。需一次性安装 Android 命令行工具链（约 1.5–2GB，建议装 D 盘）。
4. **工作量集中在前端页面重写**，而不是后端或打包。最大技术难点是**流程表单（Excel 网格设计器）在移动端的渲染**，建议首版只做「只读 + 审批」，发起流程继续留在 PC。
5. 鸿蒙路径：首版 H5 不动，后续用 ArkTS `Web` 组件做 HAP 壳复用同一套页面；若后续愿意重构，可平滑迁到 uni-app x。当前选型不会把鸿蒙路堵死。

---

## 二、现状调研

### 2.1 PC 前端技术栈

| 项目 | 现状 |
|------|------|
| 框架 | Vue 3.5.26（`<script setup>`）+ Vite 6.4.1 |
| UI 库 | Element Plus 2.13.7（桌面端，**不适合直接用于手机**） |
| 状态管理 | Pinia 3.0.4 |
| 路由 | vue-router 4.6.4，`createWebHistory`（history 模式） |
| 请求 | axios 1.13.2，统一封装 |
| 样式 | SCSS（sass-embedded） |
| 其他 | echarts、bpmn-js、xlsx、docx-preview、vue-quill 等 |
| 开发端口 | 81，`/dev-api` 代理到 `http://127.0.0.1:8081` |
| 生产接口前缀 | `/prod-api`（nginx 反代到后端） |

关键文件：

- 请求封装：[request.js](../RuoYi-Vue3/ruoyi-ui/src/utils/request.js)
- Token 存储（Cookie `Admin-Token`）：[auth.js](../RuoYi-Vue3/ruoyi-ui/src/utils/auth.js)
- 登录接口：[login.js](../RuoYi-Vue3/ruoyi-ui/src/api/login.js)
- 路由表：[router/index.js](../RuoYi-Vue3/ruoyi-ui/src/router/index.js)
- 路由守卫（登录校验、动态路由、白名单）：[permission.js](../RuoYi-Vue3/ruoyi-ui/src/permission.js)
- 用户状态与登录动作：[store/modules/user.js](../RuoYi-Vue3/ruoyi-ui/src/store/modules/user.js)

鉴权与菜单链路：

1. `POST /login` 拿 `token`（放在返回体顶层，不在 `data` 里）→ 写入 Cookie `Admin-Token`；
2. 之后所有请求带 `Authorization: Bearer <token>`；
3. `GET /getInfo` 拿 `user / roles / permissions`；
4. `GET /getRouters` 拿菜单树，前端 `permission` store 动态 `addRoute`；
5. 401 统一弹「登录状态已过期」并跳登录页。

> 移动端不需要复刻「动态路由 + 菜单树」这套机制，只需按固定页面 + `permissions` 控制入口显隐即可。

### 2.2 后端接口组织方式

| 项目 | 现状 |
|------|------|
| 框架 | Spring Boot 4.0.6、JDK 17、RuoYi 3.9.2 多模块 |
| 端口/上下文 | `8081`，`context-path: /` |
| 鉴权 | Spring Security + JWT 过滤器，`Authorization: Bearer`，Token 有效期 120 分钟、活跃自动续期，会话存 Redis |
| 统一返回 | `AjaxResult`：`{ code, msg, data }`（code=200 成功，401/500/601 等异常），部分接口直接把业务字段平铺在顶层（如登录的 `token`） |
| 跨域 | 已放开全部来源（`addAllowedOriginPattern("*")`），移动端直连无需改配置 |
| 白名单 | `/login`、`/register`、`/captchaImage`、开放接口 `/openapi/**` 等 |
| 验证码 | 可配置开关（`/captchaImage` 返回 `captchaEnabled / img / uuid`） |
| 文件访问 | `/common/file/access?resource=/profile/xxx&token=xxx`（img 标签可带 token） |

关键文件：

- 登录/用户/菜单接口：[SysLoginController.java](../RuoYi-Vue3/ruoyi-admin/src/main/java/com/ruoyi/web/controller/system/SysLoginController.java)
- 安全配置（白名单、JWT 过滤器）：[SecurityConfig.java](../RuoYi-Vue3/ruoyi-framework/src/main/java/com/ruoyi/framework/config/SecurityConfig.java)
- JWT 过滤器：[JwtAuthenticationTokenFilter.java](../RuoYi-Vue3/ruoyi-framework/src/main/java/com/ruoyi/framework/security/filter/JwtAuthenticationTokenFilter.java)
- 跨域配置：[ResourcesConfig.java](../RuoYi-Vue3/ruoyi-framework/src/main/java/com/ruoyi/framework/config/ResourcesConfig.java)
- 统一返回体：[AjaxResult.java](../RuoYi-Vue3/ruoyi-common/src/main/java/com/ruoyi/common/core/domain/AjaxResult.java)

生产部署形态（现有）：

- nginx 监听 `8005`，静态站点根目录为 `D:/EDOP/frontend/dist`；
- `/prod-api/` 反代到后端（当前配置指向 `127.0.0.1:8004`，开发环境后端是 `8081`，上线前需核对）；
- 附件走 `/profile/` 反代到后端鉴权接口。

配置见：[nginx.conf](../RuoYi-Vue3/deploy/config/nginx.conf)、[DEPLOYMENT.md](../RuoYi-Vue3/deploy/DEPLOYMENT.md)

### 2.3 可直接复用的资产

| 资产 | 复用方式 |
|------|----------|
| `src/api/wms/**`（12 个）、`src/api/dms/**`（17 个）、`src/api/flowable/**`（16 个） | 接口地址与参数几乎可原样拷贝到移动端，只改组件内调用方式 |
| `utils/request.js` | 复制后把 Element Plus 的 Message/MessageBox 换成 Vant Toast/Dialog，保留 401、重复提交、下载逻辑 |
| `utils/auth.js`、`utils/errorCode.js`、`utils/validate.js` | 直接复制 |
| 字典、用户、权限 store 模式 | 直接复制思路 |
| 已有移动 H5 先例 | [h5/register/index.vue](../RuoYi-Vue3/ruoyi-ui/src/views/h5/register/index.vue) 与 [h5/signin/index.vue](../RuoYi-Vue3/ruoyi-ui/src/views/h5/signin/index.vue) 是纯手写移动样式页面，可作视觉/交互参考 |

### 2.4 流程模块的特殊性（重点）

- 流程表单由「Excel 网格设计器」产出，字段类型包含：`text / textarea / browse / select / radio / checkbox / switch / date / time / datetime / number / attach / check / rate`，并带合并单元格、行列表格（明细表）等布局信息。
- PC 端使用 Element Plus 渲染（[FormBrowse](../RuoYi-Vue3/ruoyi-ui/src/components/FormBrowse/index.vue)、[flowable/form/index.vue](../RuoYi-Vue3/ruoyi-ui/src/views/flowable/form/index.vue)）。
- **移动端无法直接复用网格布局**。建议：
  - 审批场景：按字段顺序渲染为「标签 + 值」的纵向只读列表，隐藏空字段；附件单独展示；底部固定「同意/驳回/转办/加签」。
  - 发起场景（首版不做）：如需做，需实现一套「竖排表单渲染器」，工作量明显大于审批页。

---

## 三、本机构建工具链检查

| 工具 | 检查结果 | 结论 |
|------|----------|------|
| Node | v24.18.0（`E:\DevTools\node`） | 可用 |
| npm | 11.16.0，registry 可访问（HTTP 200） | 可用 |
| pnpm | 未安装 | 不必要 |
| JDK | 17.0.4（`E:\Java\jdk-17.0.4`，`JAVA_HOME` 已配置） | 可用（Capacitor/Gradle 要求 JDK17） |
| Maven | 3.9.16 | 可用（后端打包） |
| Git | 2.56.1 | 可用 |
| Android SDK / adb | 未安装 | **缺失，无法出 APK** |
| Gradle | 未安装（无全局 gradle） | 可由 Capacitor 工程的 wrapper 自动下载，但需网络 |
| Android Studio | 未安装 | 可选，非必须 |
| HBuilderX | 未安装 | 走 uni-app 才需要 |
| DevEco Studio | 未安装 | 本轮不需要（鸿蒙后续） |
| 磁盘 | C 剩 19.6GB，D 剩 128GB，E 剩 120GB | 建议装 D 盘 |

**判断：当前不能直接打 APK，需一次性补齐 Android 命令行工具链。**

安装清单（约 1.5–2GB）：

```powershell
# 1) 下载 commandline-tools（Google 官方，解压到 D:\Android\cmdline-tools\latest）
#    https://developer.android.com/studio#command-tools

# 2) 设置环境变量
setx ANDROID_HOME "D:\Android"
setx PATH "$env:PATH;D:\Android\platform-tools;D:\Android\cmdline-tools\latest\bin"

# 3) 安装 SDK 组件（需接受许可）
sdkmanager --licenses
sdkmanager "platform-tools" "platforms;android-35" "build-tools;35.0.0"

# 4) 验证
adb version
```

> Gradle 不需要单独安装：Capacitor 生成的 Android 工程自带 `gradlew`，首次构建自动下载 Gradle 发行包（约 150MB）。

---

## 四、路线对比

### 4.1 候选方案

| 维度 | A. WebView 壳直连 PC 站 | B. Capacitor 壳 + 移动 H5（推荐） | C. uni-app（Vue3） |
|------|------------------------|-----------------------------------|---------------------|
| 做法 | 壳里直接加载 PC 站 URL | 新建 `ruoyi-mobile` H5（Vue3+Vant），Capacitor 打包 | 新建 uni-app 工程，重新实现页面 |
| PC 代码复用 | 100%（页面本身） | API 层/鉴权/工具函数约 70–80%，UI 不复用 | API 地址与业务逻辑可参考，请求层需改，UI 不复用 |
| 手机体验 | 差（Element Plus 表格/弹窗挤在手机屏） | 好（专为移动设计） | 好 |
| 额外工作量 | 几乎为零 | 中（页面重写） | 中（页面重写 + 框架学习） |
| APK 产出 | 需 Android SDK | 需 Android SDK + Gradle（全本地） | HBuilderX 云打包可免 SDK；离线打包仍需 SDK |
| 源码安全 | 本地 | 本地 | 云打包会把源码上传 DCloud |
| 后续鸿蒙 | 壳内 H5 可复用 | 壳内 H5 可复用（ArkTS Web 组件，改动小） | 官方支持较好（HBuilderX 4.x / uni-app x），但需评估版本 |
| 扫码/相机 | 需自行实现 | 插件成熟（`@capacitor-mlkit/barcode-scanning`、Camera） | `uni.scanCode` 最省事 |
| 主要风险 | UI 不可用，返工 | 需一次性搭 SDK 环境 | 技术栈分叉、云打包依赖、源码外传 |

### 4.2 推荐：方案 B

理由：

1. **与现有工程同技术栈**（Vue3 + Vite + Pinia + axios），团队无需切换框架，API 封装、错误码、Token 逻辑可平移。
2. **构建完全本地化**，不依赖 DCloud 云打包，企业代码不外传。
3. **分发方式最简**：APK 只是壳，业务页面走 nginx 远程加载，改页面不需要重新发版；后续要离线再切「内置资源包」即可。
4. **鸿蒙留口**：H5 是标准 Web 资源，后续 HAP 用 ArkTS `Web` 组件加载同一套页面（或同一套 nginx 目录），页面零改动；如果届时想走 uni-app x，业务接口与页面结构也已沉淀清楚。
5. 扫码、拍照、文件等原生能力通过 Capacitor 插件补齐，不阻塞首版。

不选 A：PC 页面在手机上不可用（表格横向溢出、弹窗过大），只能做演示，不能交付。
不选 C：会引入第二套前端框架与工具链，且云打包有源码外传与平台限制；鸿蒙优势在下一阶段才体现，当前收益低于成本。

> 如果希望「首版零前端开发」先验证安装链路，可先用方案 A 出一个临时壳（只做登录跳转），验证通过后再切 B。建议仅作为 1 天的探路，不作为交付版本。

### 4.3 首版运行模式（重要）

采用 **远程加载**：壳内 `server.url = https://<域名>/m/`（或 `http://<内网IP>:8005/m/`）。

- 页面与 `/prod-api` 同源，**无 CORS、无跨域 Cookie 问题**；
- 若改为「H5 打进 APK」（`https://localhost` 加载本地资源）再去请求 `http://服务器`，会触发 **混合内容拦截**（https 页面请求 http 接口被浏览器拒绝）和 CORS，首版不采用；
- 远程加载模式下 APK 体积小（约 3–5MB），更新只需更新服务器静态文件。

---

## 五、MVP 功能范围

> 范围已确认：登录、首页、仓库管理、设备管理、流程管理。以下为移动端建议拆解，**具体取舍待确认**。

| 模块 | 首版功能 | 不在首版 | 工作量 |
|------|----------|----------|--------|
| 登录 | 账号密码 + 图形验证码、记住账号、退出登录、Token 过期重登 | 注册、扫码登录、指纹/人脸 | S |
| 首页 | 用户信息、待办数量、快捷入口（WMS/DMS/流程）、消息红点 | 数据大屏、统计图表 | S |
| 仓库 WMS | 库存查询（物料/仓库/批次）、入库单/出库单列表 + 详情、扫码查物料、盘点单执行、库存预警 | 波次、移库完整流程、报表导出 | L |
| 设备 DMS | 设备台账列表 + 详情（二维码扫码定位）、点检/巡检任务执行与拍照上传、故障报修、维修工单处理 | 备件全流程、AI 诊断、大屏 | L |
| 流程 Flow | 待办/已办/我发起的列表、流程详情（只读表单 + 审批记录 + 附件）、同意/驳回/转办/加签、发起简单流程（可选） | 复杂网格表单发起、流程设计器、监控 | M–L |

页面复用关系：列表页 → 卡片流；详情页 → 纵向 key-value；PC 的筛选条件折叠进「筛选」抽屉。

---

## 六、落地步骤（到「能装上并跑通登录」）

### 阶段 0：环境（一次性）

1. 安装 Android commandline-tools + `platform-tools / platforms;android-35 / build-tools;35.0.0`（见第三节），配置 `ANDROID_HOME`。
2. 确认手机与服务器网络可达（同一内网 or 公网域名）。
3. 准备签名证书（后续所有版本必须复用，否则无法覆盖安装）：

```powershell
keytool -genkeypair -v -keystore edop-release.keystore -alias edop -keyalg RSA -keysize 2048 -validity 36500
```

证书文件与口令必须纳入公司资产保管，不能只放在某台电脑。

### 阶段 1：新建移动端 H5

目录：`RuoYi-Vue3/ruoyi-mobile`（与 `ruoyi-ui` 平级，**不改动 `ruoyi-ui` 任何文件**）

1. `npm create vite@latest ruoyi-mobile -- --template vue`
2. 依赖：`vue-router pinia axios vant @vant/touch-emulator`、`sass`
3. 请求层：复制 `utils/request.js`、`utils/auth.js`、`utils/errorCode.js`，把 Element Plus 提示替换为 Vant `showToast/showDialog`；Token 改存 `localStorage`（WebView 内 Cookie 偶发被清理）。
4. 环境变量：`.env.production` 中 `VITE_APP_BASE_API = '/prod-api'`；开发环境走 `/dev-api` 代理到 8081，端口 82。
5. 登录页：`GET /captchaImage` → `POST /login` → 存 token → `GET /getInfo` → 首页。
6. 首页 + 三个模块页面（先做「列表 + 详情 + 1 个操作」打通链路）。
7. 构建：`npm run build` 产出 `dist`。

注意：`vite.config.js` 的 `build.target` 需下调到 `chrome87`（或 `es2015`），兼容低版本 WebView 的老旧安卓设备。

### 阶段 2：Capacitor 壳

```powershell
cd RuoYi-Vue3/ruoyi-mobile
npm i @capacitor/core @capacitor/cli @capacitor/android
npx cap init "EDOP" "com.edop.mobile" --web-dir=dist
npx cap add android
```

`capacitor.config.json` 关键项：

```json
{
  "appId": "com.edop.mobile",
  "appName": "EDOP",
  "server": {
    "url": "https://<你的域名>/m/",
    "cleartext": true
  },
  "android": { "allowMixedContent": false }
}
```

- `cleartext: true` 仅在内网 HTTP 场景开启；有 HTTPS 时关闭。
- 如需离线兜底，去掉 `server.url`，改为 `npx cap copy android` 把 `dist` 打进包（注意混合内容问题，接口必须 HTTPS）。

配置图标/启动图（`resources/` + `@capacitor/assets`），包名、版本号在 `android/app/build.gradle`：

```
applicationId "com.edop.mobile"
versionCode 1
versionName "1.0.0"
```

签名（`android/app/build.gradle`）：

```gradle
signingConfigs {
    release {
        storeFile file("../edop-release.keystore")
        storePassword System.getenv("EDOP_STORE_PASS")
        keyAlias "edop"
        keyPassword System.getenv("EDOP_KEY_PASS")
    }
}
buildTypes { release { signingConfig signingConfigs.release; minifyEnabled false } }
```

打包：

```powershell
npx cap sync android
cd android
.\gradlew assembleRelease
# 产物：android\app\build\outputs\apk\release\app-release.apk
```

### 阶段 3：网页分发

1. 服务器 nginx 增加 `/m/` 与 `/download/` 两个静态目录（`/m/` 放移动 H5，`/download/` 放 APK）。
2. `mime.types` 确认包含 `application/vnd.android.package-archive apk;`，避免下载后被识别为未知文件。
3. 下载页（静态 HTML）：安卓/版本号/更新说明 + 下载按钮 + 「允许安装未知来源应用」提示。
4. 版本检查接口：`/download/version.json`（`{"versionName":"1.0.0","versionCode":1,"url":"/download/edop-1.0.0.apk","notes":"..."}`），为后续应用内更新预留。
5. 后端 `/prod-api/` 反代确认指向实际后端端口（当前 nginx 配置写的是 `8004`，与开发端口 `8081` 不一致，需核对生产值）。

### 阶段 4：验收清单

- [ ] 手机浏览器访问 `https://<域名>/m/` 能正常登录
- [ ] 安装 APK，首次启动进入登录页（不是白屏/证书错误）
- [ ] 账号 + 验证码登录成功，进入首页，待办角标有数据
- [ ] WMS/DMS/Flow 各打开一个列表与详情，数据与 PC 一致
- [ ] 杀掉进程重开仍保持登录（Token 未过期时）
- [ ] 审批一条流程（同意），PC 端状态同步变化
- [ ] 上传一张图片/附件成功，可在 PC 端预览
- [ ] 断网时有明确提示，不白屏

**「能装上并跑通登录」的分界点 = 阶段 0 + 阶段 1（登录+首页）+ 阶段 2 完成。**

---

## 七、需要你决策的点

1. **服务器访问方式**：APP 通过公网域名、公网 IP、还是仅内网/VPN？是否已有 HTTPS 证书？
   （决定：能否关掉明文传输、是否必须做域名备案、外网可用性）
2. **首版运行模式**：远程加载 H5（改页面免发版，但必须联网）还是内置离线包（离线可用，但每次改页面要重新发 APK）？
   建议首版远程加载，二期再补离线。
3. **流程模块首版边界**：只做「待办/已办 + 详情 + 审批」，还是必须支持手机发起流程？
   （网格表单的移动端发起是最大工作量项）
4. **WMS 具体功能取舍**：库存查询/扫码出入库/盘点，哪些必须先上？
5. **DMS 具体功能取舍**：点检巡检、报修、工单处理，哪些必须先上？是否需要拍照水印？
6. **扫码方式**：手机摄像头扫码，还是配 PDA / 蓝牙扫码枪？（影响原生插件与交互设计）
7. **应用标识**：应用名（EDOP / 企业数字化运营平台）、包名（建议 `com.edop.mobile`）、图标与启动页素材由谁提供。
8. **签名证书**：由谁生成与保管？是否已有公司统一签名证书？
9. **是否需要 iOS**：本轮不做，但页面若按 H5 写，后续 iOS 只是多一个壳，成本低。
10. **下载页位置**：放在现有 nginx（`/download/`）、官网，还是单独一个静态站点？
11. **权限申请策略**：相机、存储、定位（设备巡检可能用到）何时申请，是否需要隐私政策弹窗。

---

## 八、风险清单

| 风险 | 影响 | 应对 |
|------|------|------|
| 无 Android SDK，环境搭建受阻（网络/许可） | 无法出包 | 提前按第三节安装并验证 `adb`；必要时用 Android Studio 一键装 SDK |
| HTTP 明文传输被 Android 9+ 默认拦截 | 页面白屏、接口失败 | 优先上 HTTPS；内网过渡期开 `cleartext: true`，并在下载页说明 |
| 混合内容（https 页面请求 http 接口） | 请求被浏览器直接拒绝 | 首版用「远程加载同源」模式；离线包必须配 HTTPS |
| 低版本 WebView 不支持新语法 | 白屏 | `build.target` 降到 `chrome87`；真机抽测老设备 |
| 流程网格表单移动端渲染失真 | 审批看不到关键信息 | 首版只读键值渲染 + 附件区；发起流程留 PC |
| 签名证书丢失 | 老用户无法覆盖升级，只能卸载重装 | 证书入库、双人保管、口令入密码管理 |
| Token 120 分钟过期 | 操作中断 | 复用 PC 的续期机制；移动端做「登录已过期」友好重登 |
| 附件/Office 预览 | Android WebView 无法直接预览 doc/xlsx | PDF 用 pdf.js；Office 走「下载后用系统应用打开」或服务端转 PDF（二期） |
| 扫码性能/对焦 | 仓库弱光环境识别慢 | 选成熟插件，提供「手动输入编码」兜底 |
| 应用更新 | 用户长期不升级 | 启动时查 `version.json`，强更/弱更策略 |
| 分模块页面大量重写 | 交付周期拉长 | 按「列表+详情+单操作」切片交付，先跑通一条主线 |
| 后端 nginx 端口配置不一致（8004 vs 8081） | 移动端接口 502 | 上线前核对 `/prod-api` 反代目标与实际后端端口 |
| uni-app 云打包源码外传（若改路线 C） | 合规风险 | 坚持本地打包；确需云打包前做合规确认 |

---

## 九、附：目录与工程规划（建议）

```
RuoYi-Vue3/
├── ruoyi-ui/                 # PC 端（本轮不动）
├── ruoyi-mobile/             # 新增：移动端 H5 + Capacitor 壳
│   ├── src/
│   │   ├── api/              # 从 ruoyi-ui 拷贝所需模块
│   │   ├── utils/            # request/auth/errorCode（Vant 版）
│   │   ├── views/
│   │   │   ├── login/
│   │   │   ├── home/
│   │   │   ├── wms/
│   │   │   ├── dms/
│   │   │   └── flow/
│   │   └── router/
│   ├── android/              # Capacitor 生成的原生工程
│   ├── capacitor.config.json
│   └── package.json
└── deploy/
    └── config/nginx.conf     # 增加 /m/ 与 /download/
```

> 后续鸿蒙：新建 `harmony/` 工程（DevEco Studio），一个 `Web` 组件加载 `https://<域名>/m/`，复用全部 H5 页面；若要原生体验再评估 uni-app x 迁移。
