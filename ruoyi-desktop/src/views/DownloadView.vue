<template>
  <div :class="['download-page', { win: isElectron }]">
    <!-- 背景光晕 -->
    <div class="bg-blob blob-1"></div>
    <div class="bg-blob blob-2"></div>
    <div class="bg-blob blob-3"></div>

    <!-- 顶部导航 -->
    <nav class="navbar">
      <div class="nav-inner">
        <div class="logo">
          <div class="logo-icon">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M12 2L2 7l10 5 10-5-10-5z"/>
              <path d="M2 17l10 5 10-5"/>
            </svg>
          </div>
          <span class="logo-text">EDOP 工作台</span>
        </div>
        <div class="nav-links">
          <a class="nav-link" href="#features">功能特性</a>
          <a class="nav-link" href="#download">下载</a>
        </div>
      </div>
    </nav>

    <!-- Hero 主区 -->
    <section class="hero">
      <div class="hero-content">
        <div class="badge">
          <span class="dot"></span>
          {{ APP_VERSION }} · Windows 桌面客户端
        </div>

        <h1 class="hero-title">
          流程 · 聊天 · 提醒<br>
          <span class="gradient-text">一个桌面全搞定</span>
        </h1>

        <p class="hero-sub">
          待我处理的流程、同事消息、系统通知，全部收进一个桌面客户端。<br>
          关掉窗口收进托盘，新消息来了图标会闪，点开就能办。
        </p>

        <div class="cta-row" id="download">
          <a class="btn btn-primary" :href="installerUrl" :download="installerName">
            <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round">
              <path d="M21 15v4a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2v-4"/>
              <polyline points="7 10 12 15 17 10"/>
              <line x1="12" y1="15" x2="12" y2="3"/>
            </svg>
            <span>立即下载</span>
            <span class="btn-sub">80 MB · Windows 安装版</span>
          </a>
        </div>

        <div class="install-tip">
          <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg>
          双击安装包 → 下一步 → 桌面出现快捷方式
        </div>

        <div class="hero-meta">
          <div class="meta-item">
            <span class="meta-num">5 组</span>
            <span class="meta-label">流程统一收口</span>
          </div>
          <div class="meta-divider"></div>
          <div class="meta-item">
            <span class="meta-num">即时</span>
            <span class="meta-label">消息 / 待办推送</span>
          </div>
          <div class="meta-divider"></div>
          <div class="meta-item">
            <span class="meta-num">80 MB</span>
            <span class="meta-label">轻量安装包</span>
          </div>
        </div>
      </div>

      <!-- 右侧 Mock 窗口 -->
      <div class="hero-mock">
        <div class="mock-window">
          <div class="mock-header">
            <span class="mock-dot r"></span>
            <span class="mock-dot y"></span>
            <span class="mock-dot g"></span>
            <span class="mock-title">EDOP 工作台</span>
            <span class="mock-search">
              <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/></svg>
              搜索同事、会话、待办、模块
              <em>Ctrl K</em>
            </span>
          </div>

          <div class="mock-body">
            <div class="mock-sidebar">
              <div class="mock-brand">
                <span class="mock-brand-logo">E</span>
                <span>EDOP</span>
              </div>
              <div class="mock-side-item active">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 9h18"/><path d="M8 14h6"/></svg>
                <span>流程</span>
                <span class="mock-badge">5</span>
              </div>
              <div class="mock-side-item">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg>
                <span>聊天</span>
                <span class="mock-badge soft">2</span>
              </div>
              <div class="mock-side-item">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>
                <span>消息</span>
              </div>
              <div class="mock-side-item">
                <svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><rect x="3" y="3" width="7" height="7" rx="1.5"/><rect x="14" y="3" width="7" height="7" rx="1.5"/><rect x="3" y="14" width="7" height="7" rx="1.5"/><rect x="14" y="14" width="7" height="7" rx="1.5"/></svg>
                <span>应用</span>
              </div>
              <div class="mock-tray-tip">
                <svg width="11" height="11" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2"><path d="M12 3v12"/><path d="m7 10 5 5 5-5"/><path d="M5 21h14"/></svg>
                收进托盘
              </div>
            </div>

            <div class="mock-main">
              <div class="mock-head">
                <span class="mock-head-title">流程中心</span>
                <span class="mock-head-count">待我处理 5</span>
              </div>
              <div class="mock-tabs">
                <span class="mock-tab active">待我处理<i>5</i></span>
                <span class="mock-tab">我已处理</span>
                <span class="mock-tab">我创建的</span>
                <span class="mock-tab">抄送我的</span>
                <span class="mock-tab">草稿箱</span>
              </div>
              <div class="mock-card">
                <div class="mock-card-top">
                  <span class="mock-card-title">采购申请审批</span>
                  <span class="mock-urgent">紧急</span>
                </div>
                <div class="mock-card-sub">张三 · 2 分钟前</div>
              </div>
              <div class="mock-card">
                <div class="mock-card-top">
                  <span class="mock-card-title">合同续签流程</span>
                  <span class="mock-card-tag">审批中</span>
                </div>
                <div class="mock-card-sub">李四 · 15 分钟前</div>
              </div>
              <div class="mock-chat-bubble">
                <span class="mock-avatar">李</span>
                <div>
                  <div class="mock-chat-name">李晨</div>
                  <div class="mock-chat-text">图纸发你了，看下这版行不行</div>
                </div>
                <span class="mock-img-chip">图片</span>
              </div>
            </div>
          </div>

          <!-- 托盘提醒浮层 -->
          <div class="mock-notif">
            <div class="mock-notif-tray">
              <span class="mock-tray-icon">
                <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2L2 7l10 5 10-5-10-5z"/><path d="M2 17l10 5 10-5"/></svg>
                <i class="mock-tray-dot"></i>
              </span>
              <span class="mock-tray-badge">3</span>
            </div>
            <div class="mock-notif-body">
              <div class="mock-notif-title">托盘闪烁提醒 · 3 条未读</div>
              <div class="mock-notif-msg">新待办：采购申请待审批</div>
            </div>
          </div>
        </div>
      </div>
    </section>

    <!-- 特性区 -->
    <section class="features" id="features">
      <div class="features-inner">
        <h2 class="section-title">为什么要用桌面客户端</h2>
        <p class="section-sub">审批、沟通、提醒合到一处，不用再在浏览器标签里来回找</p>
        <div class="feature-grid">
          <div class="feature-card">
            <div class="feature-icon icon-1">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="16" rx="2"/><path d="M3 9h18"/><path d="M8 14h6"/></svg>
            </div>
            <h3>流程一屏处理</h3>
            <p>待我处理、我已处理、我创建的、抄送我的、草稿箱五个分组，与网页端同一套数据，点开即可办理、退回或续填。</p>
          </div>
          <div class="feature-card">
            <div class="feature-icon icon-2">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"/></svg>
            </div>
            <h3>同事即时沟通</h3>
            <p>一对一会话，文字、表情、图片、附件都能发，还支持粘贴截图和拖拽文件，历史消息随时可查。</p>
          </div>
          <div class="feature-card">
            <div class="feature-icon icon-3">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>
            </div>
            <h3>托盘常驻闪提醒</h3>
            <p>关闭窗口直接收进系统托盘。有未读消息时托盘图标红点闪烁，悬停显示未读条数，单击即可唤出窗口。</p>
          </div>
          <div class="feature-card">
            <div class="feature-icon icon-4">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"/><path d="m21 21-4.3-4.3"/></svg>
            </div>
            <h3>顶部全局搜索</h3>
            <p>按 Ctrl+K 随时聚焦搜索框，同事、会话、待办、业务模块一处搜全，方向键选择、回车直达。</p>
          </div>
          <div class="feature-card">
            <div class="feature-icon icon-5">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polygon points="13 2 3 14 12 14 11 22 21 10 12 10 13 2"/></svg>
            </div>
            <h3>实时推送 · 免登直达</h3>
            <p>WebSocket 长连接让待办与消息零延迟抵达；客户端内打开后台业务页面自动带上登录态，无需重复输入密码。</p>
          </div>
          <div class="feature-card">
            <div class="feature-icon icon-6">
              <svg width="22" height="22" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 8V5a2 2 0 0 0-2-2H5a2 2 0 0 0-2 2v3"/><path d="M3 12h18v7a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><path d="M7 16h4"/></svg>
            </div>
            <h3>轻量 · 开机常驻</h3>
            <p>约 80 MB 安装包，支持开机自动启动、单实例运行；隐藏到托盘后消息照常接收，升级覆盖安装即可。</p>
          </div>
        </div>
      </div>
    </section>

    <!-- 页脚 -->
    <footer class="footer">
      <div class="footer-inner">
        <div class="footer-info">
          <div class="logo-icon sm">
            <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M12 2L2 7l10 5 10-5-10-5z"/></svg>
          </div>
          <span>EDOP 工作台 · v{{ APP_VERSION }}</span>
        </div>
        <div class="footer-links">
          <a :href="installerUrl">下载客户端</a>
        </div>
      </div>
    </footer>
  </div>
</template>

<script setup>
import { computed, onMounted } from 'vue'
import { useRouter } from 'vue-router'

// 与服务端 classpath:static/download/ 下的实际文件名保持一致（1.0.1 起改用无空格命名，避免 URL 编码问题）
const installerName = 'EDOP工作台-Setup-1.0.8.exe'
const APP_VERSION = '1.0.8'
/** 客户端里没有系统标题栏 → 顶部导航条兼作窗口拖动把手 */
const isElectron = !!(window.electronAPI && window.electronAPI.setBadge)
const router = useRouter()
// 下载页是米色背景 → 右上角系统窗口按钮同步米色
onMounted(() => {
  window.electronAPI?.setTitleBar?.({ color: '#fdf6ef', symbolColor: '#4e5969' })
  // 客户端里下载页没有意义（只能下载、没有网页端入口）→ 未登录直接去登录页
  if (isElectron) router.replace('/login')
})
const installerUrl = computed(() => {
  // dev: vite 中间件直接从 release/ 目录返回安装包；生产: 后端静态目录 /download/
  return '/download/' + encodeURIComponent(installerName)
})

</script>

<style scoped>
/* ============ 页面背景:浅米色 + 橙红光晕 ============ */
.download-page {
  position: relative; min-height: 100vh; width: 100%;
  font-family: "PingFang SC", "Microsoft YaHei", system-ui, sans-serif;
  color: #2c1810; overflow-x: hidden;
  background: linear-gradient(160deg, #fdf6ef 0%, #f5ebe0 50%, #f0e2d0 100%);
}

.bg-blob {
  position: fixed; border-radius: 50%; filter: blur(90px);
  pointer-events: none; z-index: 0; opacity: 0.5;
  animation: float 18s ease-in-out infinite;
}
.blob-1 { width: 520px; height: 520px; background: radial-gradient(circle, #d4735a, transparent 70%); top: -180px; left: -120px; }
.blob-2 { width: 460px; height: 460px; background: radial-gradient(circle, #c8a882, transparent 70%); bottom: -140px; right: -120px; animation-delay: -6s; }
.blob-3 { width: 360px; height: 360px; background: radial-gradient(circle, #e8b4a0, transparent 70%); top: 35%; right: 25%; animation-delay: -12s; opacity: 0.35; }
@keyframes float { 0%,100%{transform:translate(0,0) scale(1)} 33%{transform:translate(40px,-30px) scale(1.06)} 66%{transform:translate(-30px,20px) scale(0.94)} }

/* ============ 导航 ============ */
.navbar { position: relative; z-index: 10; padding: 20px 0; }
/* 客户端里已去掉系统标题栏 → 顶部导航条兼作窗口拖动把手，并让出右上角原生窗口按钮 */
.download-page.win .navbar {
  position: sticky; top: 0;
  background: rgba(253, 246, 239, .9);
  backdrop-filter: blur(10px);
  border-bottom: 1px solid rgba(160, 120, 90, .10);
  -webkit-app-region: drag; app-region: drag;
}
.download-page.win .nav-inner { padding-right: 168px; }
.download-page.win .nav-links,
.download-page.win .logo { -webkit-app-region: no-drag; app-region: no-drag; }
.nav-inner { max-width: 1200px; margin: 0 auto; padding: 0 32px; display: flex; align-items: center; justify-content: space-between; }
.logo { display: flex; align-items: center; gap: 10px; font-weight: 700; font-size: 18px; color: #2c1810; }
.logo-icon {
  width: 36px; height: 36px; border-radius: 10px;
  background: linear-gradient(135deg, #8b2a2a 0%, #6b2020 100%);
  color: #fff; display: flex; align-items: center; justify-content: center;
  box-shadow: 0 4px 14px rgba(139,42,42,.3);
}
.logo-icon.sm { width: 26px; height: 26px; border-radius: 7px; }
.nav-links { display: flex; gap: 28px; align-items: center; }
.nav-link { color: #8a6f5a; text-decoration: none; font-size: 14px; cursor: pointer; transition: color .15s; font-weight: 500; }
.nav-link:hover { color: #8b2a2a; }

/* ============ Hero ============ */
.hero {
  position: relative; z-index: 1; max-width: 1200px; margin: 0 auto;
  padding: 44px 32px 72px;
  display: grid; grid-template-columns: 1.02fr 1fr; gap: 54px; align-items: center;
}

.badge {
  display: inline-flex; align-items: center; gap: 8px; padding: 6px 14px;
  background: rgba(139,42,42,0.06); border: 1px solid rgba(139,42,42,0.12);
  border-radius: 999px; font-size: 13px; color: #8b2a2a; font-weight: 500;
}
.badge .dot { width: 8px; height: 8px; border-radius: 50%; background: #8b2a2a; box-shadow: 0 0 8px rgba(139,42,42,.4); animation: pulse 2s infinite; }
@keyframes pulse { 0%,100%{opacity:1} 50%{opacity:0.4} }

.hero-title {
  font-size: 46px; line-height: 1.22; font-weight: 800;
  margin: 20px 0 16px; letter-spacing: -0.5px; color: #2c1810;
}
.gradient-text {
  background: linear-gradient(135deg, #8b2a2a 0%, #c86b4f 50%, #a33535 100%);
  -webkit-background-clip: text; background-clip: text; -webkit-text-fill-color: transparent;
}
.hero-sub { font-size: 15.5px; line-height: 1.75; color: #8a6f5a; margin-bottom: 26px; }

/* CTA 按钮 */
.cta-row { display: flex; gap: 12px; margin-bottom: 14px; flex-wrap: wrap; }
.btn {
  display: inline-flex; flex-direction: column; align-items: center; gap: 4px;
  padding: 16px 22px; border-radius: 14px; text-decoration: none; font-weight: 600; font-size: 15px;
  cursor: pointer; border: none; transition: transform .15s, box-shadow .15s; user-select: none;
}
.btn-primary {
  position: relative; padding-left: 54px; flex-direction: row; gap: 12px;
  background: linear-gradient(135deg, #8b2a2a 0%, #6b2020 100%); color: #fff;
  box-shadow: 0 8px 30px rgba(139,42,42,.35);
}
.btn-primary:hover { transform: translateY(-2px); box-shadow: 0 14px 40px rgba(139,42,42,.45); }
.btn-primary svg { position: absolute; left: 22px; top: 50%; transform: translateY(-50%); }
.btn-sub { font-size: 12px; font-weight: 400; opacity: 0.8; border-left: 1px solid rgba(255,255,255,0.3); padding-left: 10px; margin-left: 4px; }

.install-tip { display: flex; align-items: center; gap: 8px; font-size: 13px; color: #a8866a; margin-bottom: 24px; }

.hero-meta { display: flex; align-items: center; gap: 26px; }
.meta-item { display: flex; flex-direction: column; gap: 2px; }
.meta-num { font-size: 18px; font-weight: 700; color: #2c1810; }
.meta-label { font-size: 12px; color: #a8866a; }
.meta-divider { width: 1px; height: 32px; background: #e6d5c4; }

/* Mock 窗口 */
.hero-mock { position: relative; }
.mock-window {
  position: relative; width: 100%; max-width: 468px; margin-left: auto;
  background: #fff; border-radius: 16px; overflow: visible;
  box-shadow: 0 30px 80px rgba(107,44,44,0.2), 0 2px 10px rgba(0,0,0,.05);
  border: 1px solid #f0e2d0;
}
.mock-header {
  display: flex; align-items: center; gap: 6px; padding: 10px 14px;
  background: #faf5ef; border-bottom: 1px solid #f0e2d0;
  border-radius: 16px 16px 0 0;
}
.mock-dot { width: 10px; height: 10px; border-radius: 50%; flex-shrink: 0; }
.mock-dot.r { background: #e74c3c; } .mock-dot.y { background: #f39c12; } .mock-dot.g { background: #27ae60; }
.mock-title { margin-left: 6px; font-size: 11.5px; color: #a8866a; flex-shrink: 0; }
.mock-search {
  margin-left: auto; display: flex; align-items: center; gap: 5px;
  background: #fff; border: 1px solid #eadbc9; border-radius: 7px;
  padding: 4px 7px; font-size: 9.5px; color: #b09a86; white-space: nowrap;
}
.mock-search em {
  font-style: normal; font-size: 8.5px; color: #a8866a;
  background: #f3e9dc; border-radius: 4px; padding: 1px 4px; margin-left: 2px;
}
.mock-body {
  display: flex; height: 322px; border-radius: 0 0 16px 16px; overflow: hidden;
}
.mock-sidebar {
  width: 118px; flex-shrink: 0; padding: 12px 8px; background: linear-gradient(180deg, #34363b 0%, #2a2c30 100%);
  display: flex; flex-direction: column; gap: 4px;
}
.mock-brand {
  display: flex; align-items: center; gap: 6px; padding: 2px 6px 10px;
  font-size: 12px; font-weight: 700; color: #f3f4f6; letter-spacing: .3px;
}
.mock-brand-logo {
  width: 20px; height: 20px; border-radius: 6px; font-size: 11px; font-weight: 800;
  background: linear-gradient(135deg, #1677ff, #4096ff);
  display: inline-flex; align-items: center; justify-content: center; color: #fff;
}
.mock-side-item {
  padding: 7px 8px; border-radius: 7px; font-size: 11px; color: #a9abb1;
  display: flex; align-items: center; gap: 7px;
}
.mock-side-item.active { background: rgba(255,255,255,.1); color: #fff; font-weight: 500; }
.mock-side-item > span:first-of-type { flex: 1; }
.mock-badge {
  background: #d43f3f; color: #fff; font-size: 9px; padding: 1px 5px;
  border-radius: 999px; font-weight: 600; line-height: 1.4;
}
.mock-badge.soft { background: #e0a23c; }
.mock-tray-tip {
  margin-top: auto; display: flex; align-items: center; gap: 5px;
  padding: 7px 8px; font-size: 10px; color: #8d9096;
  border-top: 1px solid rgba(255,255,255,.08);
}
.mock-main { flex: 1; min-width: 0; padding: 12px 12px 10px; background: #fff; display: flex; flex-direction: column; gap: 8px; }
.mock-head { display: flex; align-items: center; justify-content: space-between; }
.mock-head-title { font-size: 12px; font-weight: 700; color: #2c1810; }
.mock-head-count { font-size: 9.5px; color: #8b2a2a; background: rgba(139,42,42,.08); padding: 2px 7px; border-radius: 999px; font-weight: 600; }
.mock-tabs { display: flex; align-items: center; gap: 5px; flex-wrap: nowrap; overflow: hidden; padding-bottom: 2px; }
.mock-tab {
  font-size: 9px; color: #9a846f; padding: 3px 6px; border-radius: 6px; white-space: nowrap;
  display: inline-flex; align-items: center; gap: 3px; background: #faf6f1;
}
.mock-tab.active { background: #8b2a2a; color: #fff; font-weight: 600; }
.mock-tab i {
  font-style: normal; font-size: 8px; background: rgba(255,255,255,.25);
  border-radius: 999px; padding: 0 4px; line-height: 1.5;
}
.mock-card {
  padding: 9px 10px; background: #faf7f2; border: 1px solid #f0e2d0; border-radius: 9px;
}
.mock-card-top { display: flex; justify-content: space-between; align-items: center; margin-bottom: 3px; }
.mock-card-title { font-size: 11.5px; font-weight: 600; color: #2c1810; }
.mock-urgent {
  font-size: 8.5px; padding: 1px 6px; border-radius: 8px;
  background: #fef2f2; color: #dc2626; font-weight: 600;
}
.mock-card-tag { font-size: 8.5px; padding: 1px 6px; border-radius: 8px; background: #fdf3e3; color: #b7791f; font-weight: 500; }
.mock-card-sub { font-size: 9.5px; color: #a8866a; }
.mock-chat-bubble {
  display: flex; align-items: center; gap: 7px; padding: 8px 9px;
  background: #f3f7ff; border: 1px solid #dfe9fb; border-radius: 9px;
}
.mock-avatar {
  width: 22px; height: 22px; border-radius: 50%; flex-shrink: 0;
  background: linear-gradient(135deg, #5b8def, #3f6fd8); color: #fff;
  font-size: 10px; font-weight: 600; display: inline-flex; align-items: center; justify-content: center;
}
.mock-chat-name { font-size: 10px; font-weight: 600; color: #2c1810; }
.mock-chat-text { font-size: 9.5px; color: #7b6a5a; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; max-width: 150px; }
.mock-img-chip {
  margin-left: auto; font-size: 8.5px; color: #3f6fd8; background: #fff;
  border: 1px solid #dfe9fb; border-radius: 5px; padding: 2px 5px; flex-shrink: 0;
}

.mock-notif {
  position: absolute; right: -18px; bottom: -22px;
  display: flex; align-items: center; gap: 10px; padding: 11px 14px;
  background: #fff; border: 1px solid #f0e2d0; border-radius: 12px;
  box-shadow: 0 20px 50px rgba(107,44,44,0.22);
  animation: slide-in 0.5s ease-out, float-notif 4s ease-in-out infinite 1s;
  z-index: 2;
}
@keyframes slide-in { from { opacity: 0; transform: translateX(30px); } to { opacity: 1; transform: translateX(0); } }
@keyframes float-notif { 0%,100%{transform:translateY(0)} 50%{transform:translateY(-6px)} }
.mock-notif-tray { position: relative; }
.mock-tray-icon {
  position: relative; width: 32px; height: 32px; border-radius: 9px;
  background: linear-gradient(135deg, #3a3d42, #25272b); color: #fff;
  display: inline-flex; align-items: center; justify-content: center;
}
.mock-tray-dot {
  position: absolute; right: -2px; top: -2px; width: 9px; height: 9px; border-radius: 50%;
  background: #e5484d; border: 2px solid #fff;
  animation: blink 1.2s steps(1) infinite;
}
@keyframes blink { 0%,100% { opacity: 1; } 50% { opacity: .25; } }
.mock-tray-badge {
  position: absolute; left: 50%; bottom: -5px; transform: translateX(-50%);
  background: #d92d20; color: #fff; font-size: 8px; font-weight: 700;
  padding: 0 4px; border-radius: 999px; line-height: 1.5;
}
.mock-notif-title { font-size: 11.5px; font-weight: 600; margin-bottom: 2px; color: #2c1810; }
.mock-notif-msg { font-size: 10.5px; color: #8a6f5a; }

/* ============ 特性区 ============ */
.features {
  position: relative; z-index: 1; padding: 76px 32px 80px;
  background: #fff; border-top: 1px solid #f0e2d0; border-bottom: 1px solid #f0e2d0;
}
.features-inner { max-width: 1200px; margin: 0 auto; text-align: center; }
.section-title { font-size: 32px; font-weight: 700; margin-bottom: 10px; color: #2c1810; }
.section-sub { font-size: 15px; color: #a8866a; margin-bottom: 46px; }
.feature-grid { display: grid; grid-template-columns: repeat(3, 1fr); gap: 22px; text-align: left; }
.feature-card {
  padding: 26px 24px; background: #faf7f2; border: 1px solid #f0e2d0; border-radius: 16px;
  transition: transform .2s, box-shadow .2s, background .2s, border-color .2s;
}
.feature-card:hover {
  transform: translateY(-6px);
  box-shadow: 0 14px 40px rgba(107,44,44,0.1);
  background: #fff; border-color: #e6d5c4;
}
.feature-icon {
  width: 46px; height: 46px; border-radius: 12px;
  display: flex; align-items: center; justify-content: center;
  margin-bottom: 16px; color: #fff;
}
.icon-1 { background: linear-gradient(135deg, #8b2a2a, #a33535); }
.icon-2 { background: linear-gradient(135deg, #3f6fd8, #6c93e8); }
.icon-3 { background: linear-gradient(135deg, #d4735a, #e8b4a0); }
.icon-4 { background: linear-gradient(135deg, #c8a882, #b08d5e); }
.icon-5 { background: linear-gradient(135deg, #e0a23c, #f0bf6e); }
.icon-6 { background: linear-gradient(135deg, #6b8e6b, #8faa8f); }
.feature-card h3 { font-size: 16px; font-weight: 700; margin-bottom: 8px; color: #2c1810; }
.feature-card p { font-size: 13px; line-height: 1.7; color: #8a6f5a; }

/* ============ 页脚 ============ */
.footer { position: relative; z-index: 1; padding: 30px 32px; text-align: center; }
.footer-inner { max-width: 1200px; margin: 0 auto; display: flex; justify-content: space-between; align-items: center; font-size: 13px; color: #a8866a; }
.footer-info { display: flex; align-items: center; gap: 10px; }
.footer-links { display: flex; gap: 24px; }
.footer-links a { color: #a8866a; cursor: pointer; text-decoration: none; transition: color .15s; }
.footer-links a:hover { color: #8b2a2a; }

/* 响应式 */
@media (max-width: 1020px) {
  .hero { grid-template-columns: 1fr; gap: 40px; padding-top: 28px; }
  .hero-title { font-size: 38px; }
  .hero-mock { max-width: 480px; margin: 0 auto; width: 100%; }
  .mock-window { margin: 0 auto; }
  .feature-grid { grid-template-columns: repeat(2, 1fr); }
}
@media (max-width: 680px) {
  .nav-inner { padding: 0 20px; }
  .download-page.win .nav-inner { padding-right: 148px; }
  .nav-links { display: none; }
  .hero { padding: 24px 20px 56px; }
  .features { padding: 56px 20px; }
  .feature-grid { grid-template-columns: 1fr; }
  .cta-row { flex-direction: column; }
  .btn-primary { width: 100%; justify-content: center; }
  .hero-meta { flex-wrap: wrap; gap: 16px; }
  .mock-notif { right: 8px; bottom: -18px; }
  .footer-inner { flex-direction: column; gap: 10px; }
}
</style>
