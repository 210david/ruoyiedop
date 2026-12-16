/**
 * EDOP 桌面客户端 - Electron 主进程
 *
 * 架构:
 *   - 后端 Spring Boot 同时 serve 静态资源 (/desktop/ SPA + /api/** API)
 *   - Electron 壳只负责: 开窗口 + 托盘 + 系统通知 + 消息闪烁
 *   - 所有业务代码(Vue)由后端下发,跟浏览器 Web 版完全共用一套
 */
const { app, BrowserWindow, Tray, Menu, shell, ipcMain, Notification, nativeImage, net, session } = require('electron')
const path = require('path')
const { pathToFileURL } = require('url')

const fs = require('fs')

/**
 * 服务器地址解析(换服务器时不用重新打包), 优先级从高到低:
 *   1. 环境变量 EDOP_SERVER_URL（运维强制，客户端内不可切）
 *   2. 安装目录 / resources 下带 {"locked":true} 的预置文件（企业锁定，客户端内不可切）
 *   3. 用户在客户端内选择的地址  userData/edop-server.json（带 configuredAt）
 *   4. 安装目录 / resources 下未锁定的预置文件（仅作默认值，用户可在客户端内改）
 *   5. 内置默认值(生产环境)
 * 配置文件格式:
 *   - json: {"serverUrl":"http://1.2.3.4:8082","locked":false}
 *   - txt : 直接写 http://1.2.3.4:8082
 * 所有业务请求走 nginx 8082 的同源代理, 不直连后端 82。
 */
const DEFAULT_SERVER = 'http://36.138.249.220:8082'
/** 服务器地址是否来自"明确配置"。false = 首次启动/切换中，需要显示服务器地址填写页 */
let _serverConfigured = false
/** 地址来源: env | install | user | default */
let _serverSource = 'default'
/** 是否被管理员固定（env / locked 预置），固定后客户端内不可切换 */
let _serverLocked = false
/** userData/edop-server.json 的原始内容（用于回填上次地址 / 最近使用列表） */
let _userConfig = null
const SOURCE_LABEL = {
  env: '环境变量 EDOP_SERVER_URL',
  install: '安装目录预置配置',
  user: '客户端内设置',
  default: '内置默认'
}

function normalizeBase(v) {
  if (!v) return ''
  let s = String(v).trim()
  if (!s) return ''
  if (!/^https?:\/\//i.test(s)) s = 'http://' + s
  return s.replace(/\/+$/, '')
}

/** 读取某个目录下的预置配置文件（json/txt 二选一） */
function readPresetIn(dir) {
  for (const name of ['edop-server.json', 'edop-server.txt']) {
    try {
      const p = path.join(dir, name)
      if (!fs.existsSync(p)) continue
      const txt = fs.readFileSync(p, 'utf8').trim()
      if (!txt) continue
      if (txt.startsWith('{')) {
        const obj = JSON.parse(txt)
        if (!obj) continue
        const u = normalizeBase(obj.serverUrl || obj.url || obj.baseUrl || '')
        return { url: u, locked: obj.locked === true }
      }
      return { url: normalizeBase(txt), locked: false }
    } catch (e) { /* 读取失败就试下一个 */ }
  }
  return null
}

/** 读取用户自己的配置文件（不校验可用性，供展示回填用） */
function readUserConfig() {
  try {
    const p = path.join(app.getPath('userData'), 'edop-server.json')
    if (!fs.existsSync(p)) return null
    const obj = JSON.parse(fs.readFileSync(p, 'utf8'))
    return obj && typeof obj === 'object' ? obj : null
  } catch (e) { return null }
}

/** 用户配置是否可作为"当前生效服务器"：必须带 configuredAt/appVersion(排除旧版遗留) 且不是切换中状态 */
function userConfigUsable(obj) {
  return !!(obj && (obj.configuredAt || obj.appVersion) && !obj.needsSetup && normalizeBase(obj.serverUrl))
}

function loadServerBase() {
  // 先读用户配置备用（后面 UI 展示"上次地址/最近使用"要用）
  _userConfig = readUserConfig()

  // 1) 环境变量（强制）
  const fromEnv = normalizeBase(process.env.EDOP_SERVER_URL)
  if (fromEnv) { _serverSource = 'env'; _serverLocked = true; _serverConfigured = true; return fromEnv }

  // 2) 安装目录 / resources 预置
  let preset = null
  const presetDirs = []
  try { presetDirs.push(path.dirname(app.getPath('exe'))) } catch (e) { /* ignore */ }
  try { if (process.resourcesPath) presetDirs.push(process.resourcesPath) } catch (e) { /* ignore */ }
  for (const dir of presetDirs) {
    const c = readPresetIn(dir)
    if (c && c.url) { preset = c; break }
  }
  if (preset && preset.locked) { _serverSource = 'install'; _serverLocked = true; _serverConfigured = true; return preset.url }

  // 3) 用户在客户端内选择的地址（优先于未锁定的预置文件）
  if (userConfigUsable(_userConfig)) {
    _serverSource = 'user'; _serverLocked = false; _serverConfigured = true
    return normalizeBase(_userConfig.serverUrl)
  }

  // 4) 未锁定的预置地址（作为默认值）
  if (preset) { _serverSource = 'install'; _serverLocked = false; _serverConfigured = true; return preset.url }

  // 5) 内置默认（首次启动/切换中 → 需要用户填写）
  _serverSource = 'default'
  return normalizeBase(DEFAULT_SERVER)
}

const SERVER_BASE = loadServerBase()
const ENDPOINT = {
  base: SERVER_BASE,
  webUrl: SERVER_BASE + '/desktop/',
  wsHost: SERVER_BASE.replace(/^http/i, 'ws')
}

/** 切换当前服务器（用户在首次启动配置页确认后） */
function setEndpointBase(base) {
  ENDPOINT.base = base
  ENDPOINT.webUrl = base + '/desktop/'
  ENDPOINT.wsHost = base.replace(/^http/i, 'ws')
}

/** 把用户输入的地址规范成站点根地址（去掉结尾 /、/prod-api；页面入口固定在 /desktop/） */
function serverBaseFromInput(raw) {
  let s = normalizeBase(raw)
  if (!s) return ''
  s = s.replace(/\/prod-api\/?$/i, '')
  return normalizeBase(s)
}

/** 本机打包后的 dist 配置页（首次启动不走远程 /desktop/，直接显示服务器地址填写页） */
function getLocalSetupUrl() {
  const file = path.join(__dirname, '..', 'dist', 'index.html')
  return pathToFileURL(file).href + '#/setup'
}

/**
 * 加载页面（带重试）：http ↔ file 来回切时偶发 ERR_FAILED(-2)（上一跳未收尾被打断），
 * 稍等重试即可，避免"点了切服务器却没反应"。
 */
async function loadWithRetry(win, url, retries = 4) {
  if (!win || win.isDestroyed()) return false
  for (let i = 0; i < retries; i++) {
    try {
      await win.loadURL(url)
      return true
    } catch (e) {
      console.log('[srv] loadURL failed', i, url, e && e.message)
      if (i === retries - 1) return false
      await new Promise(r => setTimeout(r, 350))
    }
  }
  return false
}

/** 等窗口页面加载完成（成功 true / 失败或超时 false） */
function waitWindowLoaded(win, url, timeoutMs = 12000) {
  return new Promise(resolve => {
    if (!win || win.isDestroyed()) return resolve(false)
    const want = String(url || '').split('#')[0]
    let done = false
    const finish = (v) => { if (done) return; done = true; clearTimeout(timer); resolve(v) }
    const timer = setTimeout(() => {
      let ok = false
      try {
        const cur = win.webContents.getURL()
        ok = !!cur && cur.split('#')[0] === want
      } catch (e) { ok = false }
      finish(ok)
    }, timeoutMs)
    win.webContents.once('did-finish-load', () => finish(true))
    // 注意：新建窗口首次导航失败时 isMainFrame 可能为 false，不能靠它过滤
    win.webContents.once('did-fail-load', (e, code, desc, failedUrl) => {
      if (code === -3) return
      finish(false)
    })
  })
}

/**
 * 在新窗口里加载 url（同一窗口里 http ↔ file 直接切换会被 Chromium 取消 → ERR_FAILED）：
 * 窗口隐藏创建 → 等加载完 → 显示新窗口 → 销毁旧窗口，用户看到的是"原地换页"。
 */
async function loadInNewWindow(url, opts = {}) {
  if (!app.isPackaged) {
    // 开发期直接在当前窗口导航（本地 vite 页面，无 file:// 限制）
    if (!mainWindow || mainWindow.isDestroyed()) createWindow()
    return loadWithRetry(mainWindow, url)
  }
  const old = mainWindow
  let bounds = null
  try { if (old && !old.isDestroyed()) bounds = old.getBounds() } catch (e) { /* ignore */ }
  const win = createWindow({ url, bounds, hidden: true })
  const ok = await waitWindowLoaded(win, url, opts.timeout || 12000)
  if (!ok) {
    // 新窗口没加载出来：保留旧窗口，把新窗口销毁，避免"点了没反应还白屏"
    try { if (win && !win.isDestroyed()) { win.removeAllListeners('close'); win.destroy() } } catch (e) { /* ignore */ }
    if (old && !old.isDestroyed()) { mainWindow = old; try { old.show() } catch (e) { /* ignore */ } }
    return false
  }
  try { if (!win.isDestroyed() && !win.isVisible()) win.show() } catch (e) { /* ignore */ }
  if (old && !old.isDestroyed()) {
    try { old.removeAllListeners('close'); old.destroy() } catch (e) { /* ignore */ }
  }
  return true
}

let mainWindow = null
let tray = null
let isQuitting = false          // 真退出（点"退出"或系统关机），close 时不再拦
let trayHintShown = false       // "已最小化到托盘" 只提示一次

// ========== 托盘 / 闪烁状态 ==========
let _unread = 0                 // 未读总数（待办 + 消息 + 聊天），由渲染层 badge 推送
let _blinkTimer = null          // 闪烁定时器
let _blinkOn = false            // 当前这拍是否显示"带红点"的图标
const _iconCache = new Map()    // kind -> nativeImage

const ASSET_DIR = path.join(__dirname, 'assets')
const BLINK_INTERVAL = 600      // 600ms 一次，柔和不刺眼

/** 取托盘图标：tray-normal / tray-badge-1..9 / tray-badge-9plus（由 scripts/gen-tray-icons.py 生成） */
function getTrayIcon(kind) {
  if (_iconCache.has(kind)) return _iconCache.get(kind)
  let img = null
  for (const sz of [32, 24, 20, 16]) {
    try {
      const file = path.join(ASSET_DIR, `tray-${kind}-${sz}.png`)
      const one = nativeImage.createFromPath(file)
      if (!one.isEmpty()) {
        img = one
        if (process.env.EDOP_DEBUG_TRAY) console.log('[tray] load %s %s', path.basename(file), JSON.stringify(one.getSize()))
        break
      }
    } catch (e) { /* 缺这个尺寸就换下一个 */ }
  }
  if (!img) {
    if (process.env.EDOP_DEBUG_TRAY) console.warn('[tray] 缺少图标 tray-%s-*.png', kind)
    img = nativeImage.createEmpty()
  }
  _iconCache.set(kind, img)
  return img
}

function badgeKind() {
  if (_unread <= 0) return 'normal'
  return _unread > 9 ? 'badge-9plus' : 'badge-' + _unread
}

/** 把当前该显示的图标刷到托盘：闪烁时在"原图标"和"红点图标"之间切 */
function applyTrayIcon() {
  if (!tray) return
  const kind = (_unread > 0 && _blinkTimer && !_blinkOn) ? 'normal' : badgeKind()
  try { tray.setImage(getTrayIcon(kind)) } catch (e) { /* ignore */ }
  if (process.env.EDOP_DEBUG_TRAY) console.log('[tray] icon=%s', kind)
}

function startBlink() {
  if (_unread <= 0) { stopBlink(); return }
  if (_blinkTimer) return           // 已经在闪
  _blinkOn = true
  applyTrayIcon()
  _blinkTimer = setInterval(() => {
    if (_unread <= 0) { stopBlink(); return }
    _blinkOn = !_blinkOn
    applyTrayIcon()
  }, BLINK_INTERVAL)
}

function stopBlink() {
  if (_blinkTimer) { clearInterval(_blinkTimer); _blinkTimer = null }
  _blinkOn = false
  applyTrayIcon()                   // 有未读就停在"红点图标"上，不闪
}

// ========== 托盘菜单 / 窗口显隐 ==========
function isWindowFocused() {
  return !!(mainWindow && !mainWindow.isDestroyed() && mainWindow.isVisible() && mainWindow.isFocused())
}

/** 统一刷新：tooltip + 菜单 + 是否闪烁（窗口在前台就不闪，只留红点） */
function syncTray() {
  if (!tray) return
  try {
    tray.setToolTip(_unread > 0 ? `EDOP 工作台 · ${_unread} 条未读` : 'EDOP 工作台')
    buildTrayMenu()
  } catch (e) { /* ignore */ }

  if (isWindowFocused()) stopBlink()
  else if (_unread > 0) startBlink()
  else stopBlink()

  if (process.env.EDOP_DEBUG_TRAY) {
    console.log('[tray] unread=%d focused=%s blinking=%s', _unread, isWindowFocused(), !!_blinkTimer)
  }
}

function buildTrayMenu() {
  if (!tray) return
  const items = [
    {
      label: _unread > 0 ? `打开 EDOP 工作台（${_unread} 条未读）` : '打开 EDOP 工作台',
      click: () => showMainWindow()
    },
    { label: '隐藏到托盘', click: () => hideToTray(false) }
  ]
  // 只有安装版才提供开机自启（开发态是 electron.exe，注册进去会指向错的可执行文件）
  if (app.isPackaged) {
    items.push({ type: 'separator' })
    items.push({
      label: '开机自动启动（最小化到托盘）',
      type: 'checkbox',
      checked: isAutoLaunchEnabled(),
      click: (item) => setAutoLaunch(item.checked)
    })
  }
  items.push({ type: 'separator' })
  items.push({ label: '退出 EDOP 工作台', click: () => { isQuitting = true; app.quit() } })

  const menu = Menu.buildFromTemplate(items)
  // macOS 用系统菜单，Windows 走右键弹出（左键留给"打开窗口"）
  if (process.platform === 'darwin') tray.setContextMenu(menu)
  tray._menu = menu
}

/** 开机自启：写 HKCU\...\Run，带 --hidden 参数，启动后直接待在托盘里 */
function isAutoLaunchEnabled() {
  try { return !!app.getLoginItemSettings({ args: ['--hidden'] }).openAtLogin } catch (e) { return false }
}

function setAutoLaunch(on) {
  try {
    app.setLoginItemSettings({
      openAtLogin: !!on,
      args: on ? ['--hidden'] : [],
      path: process.execPath
    })
  } catch (e) { /* 某些策略下会失败，忽略 */ }
}

function showMainWindow() {
  if (!mainWindow || mainWindow.isDestroyed()) { createWindow(); return }
  try { mainWindow.setSkipTaskbar(false) } catch (e) { /* ignore */ }
  if (mainWindow.isMinimized()) mainWindow.restore()
  mainWindow.show()
  mainWindow.focus()
  try { mainWindow.flashFrame(false) } catch (e) { /* ignore */ }
  stopBlink()
}

function hideToTray(withHint = true) {
  if (!mainWindow || mainWindow.isDestroyed()) return
  mainWindow.hide()
  if (process.platform === 'win32') {
    try { mainWindow.setSkipTaskbar(true) } catch (e) { /* ignore */ }
  }
  if (withHint && !trayHintShown) {
    trayHintShown = true
    const title = 'EDOP 工作台已最小化到托盘'
    const body = '程序仍在后台运行，收到新消息时托盘图标会闪烁；单击托盘图标可恢复窗口。'
    try {
      if (tray && process.platform === 'win32') tray.displayBalloon({ title, content: body, iconType: 'info' })
      else if (Notification.isSupported()) new Notification({ title, body }).show()
    } catch (e) { /* 提示失败不影响功能 */ }
  }
}

// ========== 主窗口 ==========
/** 服务器不可达时的兜底页面(避免白屏, 提示地址并允许重试) */
function showOfflinePage(code, desc) {
  if (!mainWindow) return
  const target = ENDPOINT.webUrl || ''
  const html = [
    '<!DOCTYPE html><html lang="zh-CN"><head><meta charset="utf-8">',
    '<title>EDOP 工作台 - 无法连接服务器</title>',
    '<style>',
    'html,body{height:100%;margin:0}',
    'body{display:flex;align-items:center;justify-content:center;background:#f5f6f8;',
    'font-family:"Microsoft YaHei","PingFang SC",system-ui,sans-serif;color:#374151}',
    '.card{width:520px;background:#fff;border-radius:14px;padding:40px 44px;',
    'box-shadow:0 12px 40px rgba(0,0,0,.10);text-align:center}',
    '.icon{font-size:40px;margin-bottom:12px}',
    'h1{font-size:18px;margin:0 0 10px;font-weight:600}',
    'p{font-size:13px;color:#6b7280;line-height:1.8;margin:0 0 6px}',
    'code{background:#f3f4f6;padding:2px 8px;border-radius:4px;',
    'font-family:Consolas,monospace;font-size:12px;color:#111827}',
    '.btn{margin-top:22px;padding:10px 28px;border:0;border-radius:8px;',
    'background:linear-gradient(135deg,#10b981,#059669);color:#fff;font-size:14px;',
    'cursor:pointer;box-shadow:0 4px 12px rgba(16,185,129,.25)}',
    '.btn:hover{filter:brightness(1.06)}',
    '.foot{margin-top:18px;font-size:12px;color:#b8bcc3;line-height:1.7}',
    '</style></head><body><div class="card">',
    '<div class="icon">&#128268;</div>',
    '<h1>无法连接服务器</h1>',
    '<p>请确认服务端已启动，且本机网络可以访问：</p>',
    '<p style="margin-top:8px"><code>' + target + '</code></p>',
    '<p style="margin-top:10px;color:#9ca3af">错误码 ' + code + ' · ' + String(desc || '') + '</p>',
    '<button class="btn" onclick="location.href=\'' + target + '\'">重新连接</button>',
    '<div class="foot">服务器地址如需变更：在客户端登录页点击「切换服务器」即可重新填写；',
    '也可在客户端安装目录新建 <code>edop-server.txt</code>，内容写 <code>http://服务器IP:8082</code>，保存后重启客户端。</div>',
    '</div></body></html>'
  ].join('')
  try {
    mainWindow.loadURL('data:text/html;charset=utf-8,' + encodeURIComponent(html))
  } catch (e) { /* ignore */ }
}

/** 文件下载: Electron 原生下载, 让系统弹出保存对话框（默认 session 只注册一次，避免每开一个窗口叠加一个监听） */
let _downloadHooked = false
function installDownloadHandler() {
  if (_downloadHooked) return
  _downloadHooked = true
  try {
    session.defaultSession.on('will-download', (_e, item) => {
      // 不要 preventDefault, 让下载继续；不设 savePath，让用户自己选保存位置
      try {
        item.on('done', (_, state) => {
          if (state === 'completed') {
            try { shell.showItemInFolder(item.getSavePath()) } catch {}
          }
        })
      } catch (e) { /* ignore */ }
    })
  } catch (e) { /* ignore */ }
}

function createWindow(startOpts = {}) {
  // 开机自启带 --hidden：窗口建好但不显示，直接待在托盘里
  const startHidden = process.argv.includes('--hidden')
  const wantHidden = startHidden || startOpts.hidden === true

  const win = new BrowserWindow({
    width: 1080, height: 720,
    minWidth: 880, minHeight: 560,
    title: 'EDOP 工作台',
    backgroundColor: '#ffffff',
    show: !wantHidden,
    autoHideMenuBar: true,
    // ── 钉钉式顶部：不要系统那层标题栏（否则「EDOP 工作台」会重复出现两遍、最上面多一条死板的白条），
    //    改用 overlay 保留原生的 最小化/最大化/关闭 按钮，页面自己画满 52px 的通栏作标题区。
    titleBarStyle: 'hidden',
    titleBarOverlay: { color: '#ffffff', symbolColor: '#4e5969', height: 52 },
    webPreferences: {
      preload: path.join(__dirname, 'preload.cjs'),
      contextIsolation: true,
      nodeIntegration: false,
      sandbox: false,
      // 隐藏到托盘后不要节流：WS 推送 / 未读轮询要照常跑，否则收不到"消息来了"
      backgroundThrottling: false
    }
  })
  mainWindow = win
  if (startOpts.bounds) {
    try { win.setBounds(startOpts.bounds) } catch (e) { /* ignore */ }
  }

  if (!app.isPackaged) {
    if (process.env.EDOP_LOCAL_SETUP === '1') {
      // 调试本机配置页（等价于打包后的首次启动界面）
      win.loadURL(getLocalSetupUrl())
    } else {
      win.loadURL('http://localhost:5173')
      win.webContents.openDevTools({ mode: 'detach' })
    }
  } else {
    if (startOpts.url) {
      // 由调用方指定起始页（切换服务器/重建窗口场景）
      loadWithRetry(win, startOpts.url)
    } else if (!_serverConfigured) {
      // 首次启动：直接显示本机的「服务器地址」配置页，不再加载远程下载页
      win.loadURL(getLocalSetupUrl())
    } else {
      win.loadURL(ENDPOINT.webUrl)
    }
    // 服务器不可达/证书错误时不要白屏, 给一个可读的错误页 + 重试
    win.webContents.on('did-fail-load', (e, code, desc, url, isMainFrame) => {
      if (!isMainFrame) return
      if (code === -3) return // ABORTED(比如主动跳转),忽略
      if (String(url || '').startsWith('file:')) return // 本机配置页加载失败不套远程离线页
      showOfflinePage(code, desc)
    })
  }

  win.on('closed', () => { if (mainWindow === win) mainWindow = null })

  // ── 关闭窗口 = 收进托盘（钉钉/微信 习惯），不真退出 ──
  mainWindow.on('close', (e) => {
    if (isQuitting) return          // 真退出时才放行
    e.preventDefault()
    hideToTray(true)
  })

  // 前后台切换 / 显隐 → 同步托盘（前台不闪，后台才闪）
  mainWindow.on('focus', () => syncTray())
  mainWindow.on('blur', () => syncTray())
  mainWindow.on('show', () => {
    try { mainWindow.setSkipTaskbar(false) } catch (e) { /* ignore */ }
    syncTray()
  })
  mainWindow.on('hide', () => syncTray())

  // 页面加载完也同步一次（首次进入时把未读角标刷到托盘）
  mainWindow.webContents.on('did-finish-load', () => syncTray())

  // 新窗口: 非下载类的 openExternal 保持原样
  mainWindow.webContents.setWindowOpenHandler(({ url }) => {
    // 文件下载 URL 放行给 will-download 处理
    if (url.includes('/common/file/access') || url.includes('/download')) {
      return { action: 'allow' } // Electron 会走 will-download
    }
    shell.openExternal(url); return { action: 'deny' }
  })

  return win
}

// ========== 系统托盘 (常驻隐藏栏) ==========
function createTray() {
  tray = new Tray(getTrayIcon('normal'))
  tray.setToolTip('EDOP 工作台')
  buildTrayMenu()

  // 左键单击 → 显示/聚焦主窗口（最符合国内办公软件习惯）
  tray.on('click', () => showMainWindow())
  tray.on('double-click', () => showMainWindow())
  // 右键 → 弹出菜单（Windows 上不挂 setContextMenu，避免左键也弹菜单）
  tray.on('right-click', () => {
    if (!tray) return
    buildTrayMenu()
    if (tray._menu) tray.popUpContextMenu(tray._menu)
  })
}

// ========== IPC ==========
// 当前服务器信息（登录页/配置页/侧边栏展示用）
ipcMain.handle('get-server-info', () => {
  const uc = _userConfig || {}
  const validUser = !!(uc && (uc.configuredAt || uc.appVersion))
  const recent = Array.isArray(uc.recent)
    ? uc.recent.filter(r => r && r.url).slice(0, 6)
    : []
  return {
    base: ENDPOINT.base,
    source: _serverSource,
    sourceLabel: SOURCE_LABEL[_serverSource] || '',
    locked: _serverLocked,
    configured: _serverConfigured,
    appVersion: app.getVersion(),
    // 上次使用过的地址（切换页回填用）
    lastUrl: validUser ? normalizeBase(uc.serverUrl) : '',
    recent
  }
})

// 切换到配置页：清掉旧服务器登录态 → 写 needsSetup（重启也停在配置页，保留上次地址/最近列表）→ 加载本机配置页
ipcMain.handle('switch-server', async () => {
  if (_serverLocked) {
    return { ok: false, error: '服务器地址已由管理员固定（' + (SOURCE_LABEL[_serverSource] || '') + '），无法在客户端内切换' }
  }
  // 1) 记录切换中 + 保留最近使用
  try {
    const uc = readUserConfig() || {}
    const current = normalizeBase(uc.serverUrl) || ENDPOINT.base
    const oldRecent = Array.isArray(uc.recent) ? uc.recent.filter(r => r && r.url && r.url !== current) : []
    const payload = {
      serverUrl: current,
      configuredAt: uc.configuredAt || new Date().toISOString(),
      appVersion: app.getVersion(),
      needsSetup: true,
      recent: [{ url: current, at: new Date().toISOString() }, ...oldRecent].slice(0, 6)
    }
    const dir = app.getPath('userData')
    fs.mkdirSync(dir, { recursive: true })
    fs.writeFileSync(path.join(dir, 'edop-server.json'), JSON.stringify(payload, null, 2), 'utf8')
    _userConfig = payload
  } catch (e) { /* 写失败也继续跳配置页，至少本次能切 */ }
  _serverConfigured = false

  // 2) 回到本机配置页（用新窗口加载：同一窗口 http→file 会被 Chromium 取消 → ERR_FAILED）
  const navOk = await loadInNewWindow(getLocalSetupUrl())

  // 3) 清掉旧服务器 origin 的登录态（token 不能跨服务器复用；按 origin 清，不影响 file 页）
  try {
    const origin = new URL(ENDPOINT.base).origin
    if (mainWindow && !mainWindow.isDestroyed()) {
      await mainWindow.webContents.session.clearStorageData({ origin, storages: ['localstorage', 'cookies'] })
    }
  } catch (e) { /* ignore */ }

  return navOk ? { ok: true } : { ok: false, error: '无法打开服务器地址配置页，请重启客户端后重试' }
})

// 首次启动/切换后配置服务器地址：探测可达 → 存到 userData/edop-server.json → 打开远程工作台
ipcMain.handle('connect-server', async (_, rawUrl) => {
  if (_serverLocked) {
    return { ok: false, error: '服务器地址已由管理员固定（' + (SOURCE_LABEL[_serverSource] || '') + '），无法修改' }
  }
  const base = serverBaseFromInput(rawUrl)
  if (!base) return { ok: false, error: '请输入服务器地址' }
  const webUrl = base + '/desktop/'
  let probe
  try {
    probe = await net.fetch(webUrl, {
      method: 'GET',
      cache: 'no-store',
      signal: AbortSignal.timeout(8000)
    })
  } catch (e) {
    return { ok: false, error: '无法连接服务器，请检查地址和网络' }
  }
  if (!probe.ok) {
    return { ok: false, error: '服务器有响应，但未找到工作台页面（HTTP ' + probe.status + '）' }
  }
  try { await probe.body?.cancel?.() } catch (e) { /* ignore */ }

  try {
    const dir = app.getPath('userData')
    fs.mkdirSync(dir, { recursive: true })
    const prev = readUserConfig() || {}
    const oldRecent = Array.isArray(prev.recent) ? prev.recent.filter(r => r && r.url && r.url !== base) : []
    const payload = {
      serverUrl: base,
      configuredAt: new Date().toISOString(),
      appVersion: app.getVersion(),
      needsSetup: false,
      recent: [{ url: base, at: new Date().toISOString() }, ...oldRecent].slice(0, 6)
    }
    fs.writeFileSync(path.join(dir, 'edop-server.json'), JSON.stringify(payload, null, 2), 'utf8')
    _userConfig = payload
  } catch (e) {
    return { ok: false, error: '保存服务器地址失败：' + (e?.message || e) }
  }

  _serverConfigured = true
  _serverSource = 'user'
  _serverLocked = false
  setEndpointBase(base)
  const navOk = await loadInNewWindow(ENDPOINT.webUrl)
  if (!navOk) return { ok: false, error: '服务器已连通，但工作台页面加载失败，请再点一次确定重试' }
  return { ok: true, base, webUrl: ENDPOINT.webUrl }
})

ipcMain.handle('open-external', (_, url) => {
  try { new URL(url); return shell.openExternal(url) } catch { return false }
})

// 触发 Electron 原生下载 (renderer 调用)
// mainWindow.webContents.downloadURL 会触发 will-download 事件
ipcMain.handle('download-url', (_, url) => {
  try {
    if (mainWindow && url) {
      mainWindow.webContents.downloadURL(url)
      return true
    }
    return false
  } catch (e) {
    console.error('download-url failed:', e)
    return false
  }
})

ipcMain.on('notify', (_, { title, body }) => {
  if (Notification.isSupported()) new Notification({ title: title || 'EDOP', body: body || '' }).show()
})

// 未读数 → 托盘角标 + 闪烁 + 任务栏提醒
ipcMain.on('badge', (_, payload) => {
  const n = (payload && typeof payload === 'object')
    ? Number(payload.total || payload.count || 0)
    : Number(payload || 0)
  _unread = Math.max(0, Math.floor(n) || 0)

  syncTray()

  // 任务栏：未读时闪烁按钮（窗口在前台就不闪，避免打扰）
  if (mainWindow && !mainWindow.isDestroyed()) {
    try {
      if (_unread > 0 && !isWindowFocused()) mainWindow.flashFrame(true)
      else mainWindow.flashFrame(false)
    } catch (e) { /* ignore */ }
  }
  // 说明：消息具体的"谁发的、说了什么"由渲染层 Home.vue 的 notify() 弹系统通知，
  // 这里只负责托盘红点 + 闪烁，避免同一条消息弹两次。
})

// 顶部通栏右侧的系统窗口按钮底色跟随当前页面（首页白色 / 下载页米色 / 配置页浅灰）
ipcMain.on('titlebar-overlay', (e, opt) => {
  if (!mainWindow || mainWindow.isDestroyed()) return
  try {
    mainWindow.setTitleBarOverlay({
      color: opt?.color || '#ffffff',
      symbolColor: opt?.symbolColor || '#4e5969',
      height: 52
    })
  } catch (err) { /* 老系统不支持就维持默认 */ }
})

// 渲染层主动要求"最小化到托盘"（例如侧边栏按钮）
ipcMain.on('tray-hide', () => hideToTray(true))
ipcMain.on('tray-show', () => showMainWindow())
// 渲染层查询当前是否在托盘模式（可选）
ipcMain.handle('tray-state', () => ({
  hidden: !!(mainWindow && !mainWindow.isDestroyed() && !mainWindow.isVisible()),
  unread: _unread
}))

// ========== 应用生命周期 ==========
// 单实例：再次双击图标 → 把已有窗口叫出来，而不是多开一个托盘图标
const gotSingleLock = process.env.EDOP_MULTI_INSTANCE === '1'
  ? true
  : app.requestSingleInstanceLock()

if (!gotSingleLock) {
  app.quit()
} else {
  app.on('second-instance', () => showMainWindow())

  app.whenReady().then(() => {
    try { if (process.platform === 'win32') app.setAppUserModelId('com.ruoyi.desktop') } catch {}
    installDownloadHandler()
    createWindow()
    try { createTray() } catch (e) { console.error('tray init failed:', e) }

    app.on('activate', () => {
      if (BrowserWindow.getAllWindows().length === 0) createWindow()
      else showMainWindow()
    })
  })

  // ⚠️ 窗口关闭不退出应用：close 已被拦截成"隐藏到托盘"，这里只兜底
  app.on('window-all-closed', () => {
    if (isQuitting) app.quit()
    else mainWindow = null
  })
}

app.on('before-quit', () => {
  isQuitting = true
  if (tray) { try { tray.destroy() } catch (e) { /* ignore */ } tray = null }
})

// 渲染进程崩了 → 恢复窗口
app.on('web-contents-created', (_, contents) => {
  contents.on('render-process-gone', (e, details) => {
    if (details.reason === 'crashed' || details.reason === 'killed') {
      if (!mainWindow) createWindow()
    }
  })
})

// 渲染进程崩了 → 恢复窗口
app.on('web-contents-created', (_, contents) => {
  contents.on('render-process-gone', (e, details) => {
    if (details.reason === 'crashed' || details.reason === 'killed') {
      if (!mainWindow) createWindow()
    }
  })
})
