import type { CapacitorConfig } from '@capacitor/cli';

/**
 * EDOP 移动端 Android 壳配置
 *
 * 运行模式：远程加载（壳只负责提供全屏 WebView 与应用图标，
 * 页面由 dev 服务/服务器远程提供，改页面无需重新打 APK）。
 * - server.url 指向电脑发布服务（同一 Wi-Fi 下手机可访问）
 * - 本机/模拟器开发：模拟器内访问宿主机回环用 10.0.2.2，加载宿主 8099 的 H5 dev 服务
 * - cleartext: true 允许内网 HTTP（Android 9+ 默认拦截明文）
 * - 正式上线时把 server.url 换成 https://<域名>/m/ 并关闭 cleartext
 */
const config: CapacitorConfig = {
  appId: 'com.edop.mobile',
  appName: 'EDOP',
  webDir: 'dist',
  server: {
    url: 'http://10.0.2.2:8099/',
    cleartext: true
  },
  android: {
    allowMixedContent: false
  },
  plugins: {
    SystemBars: {
      // 应用为深色界面：状态栏/导航栏使用深色底 + 浅色图标
      style: 'DARK',
      // 内容延伸到状态栏/导航栏下方，由页面 CSS env(safe-area-inset-*) 统一留白，避免原生和 CSS 双重留白
      insetsHandling: 'css'
    }
  }
};

export default config;
