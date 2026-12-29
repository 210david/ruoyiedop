/**
 * 移动端运行时配置（config.js）
 *
 * 本文件随 dist 一起部署，是"每客户唯一需要修改的文件"：
 * 各客户部署时直接改这里的值，无须重新构建移动端包。
 * 字段留空时使用构建默认值（见 src/config/runtime.ts 的回退逻辑）。
 */
window.EDOP_MOBILE_CONFIG = {
  /** 默认后端 API 地址（origin + 可选子路径，末尾无斜杠）；留空 = 同站点反代（/prod-api） */
  apiBase: '',
  /** 品牌标题（浏览器标题/首页展示）；留空 = 构建时 VITE_APP_TITLE */
  title: ''
}
