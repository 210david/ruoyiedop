/**
 * 预加载脚本：通过 contextBridge 向渲染层暴露受限 API
 *
 * 渲染层调用方式：
 *   window.electronAPI.openExternal('https://...')
 *   window.electronAPI.notify({ title: '标题', body: '内容' })
 *   window.electronAPI.setBadge(5)          // 未读数 → 托盘红点 + 闪烁提醒
 *   window.electronAPI.download('https://.../common/file/access?...')
 *   window.electronAPI.hideToTray()         // 收进托盘隐藏栏
 *   window.electronAPI.showMainWindow()     // 从托盘恢复
 */
const { contextBridge, ipcRenderer } = require('electron')

contextBridge.exposeInMainWorld('electronAPI', {
  openExternal: (url) => ipcRenderer.invoke('open-external', url),
  notify: (payload) => ipcRenderer.send('notify', payload || {}),
  setBadge: (count) => ipcRenderer.send('badge', count || 0),
  // 触发 Electron 原生下载 (走 will-download, 弹系统保存对话框)
  download: (url) => ipcRenderer.invoke('download-url', url),
  // 收进 / 唤出托盘
  hideToTray: () => ipcRenderer.send('tray-hide'),
  showMainWindow: () => ipcRenderer.send('tray-show'),
  trayState: () => ipcRenderer.invoke('tray-state'),
  // 顶部右上角系统窗口按钮的底色，跟随当前页面背景（避免白色方块压在米色/灰色页面上）
  setTitleBar: (opt) => ipcRenderer.send('titlebar-overlay', opt || {}),
  // 首次启动/切换后配置服务器地址：主进程校验/保存并加载远程工作台
  connectServer: (url) => ipcRenderer.invoke('connect-server', url),
  // 当前服务器信息（地址/来源/是否被管理员锁定/最近使用列表）
  getServerInfo: () => ipcRenderer.invoke('get-server-info'),
  // 切换服务器：清登录态 → 回本机配置页
  switchServer: () => ipcRenderer.invoke('switch-server'),
  // 平台标记：渲染层据此决定是否给顶部通栏右侧留出系统窗口按钮的位置
  platform: process.platform
})
