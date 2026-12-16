/**
 * WebSocket 管理器（单例）
 * - 自动重连（指数退避）
 * - 心跳保活（PING/PONG）
 * - 事件订阅（onMessage(type, handler)）
 */
let _ws = null
let _url = ''
let _retry = 0
let _maxRetry = 10
let _reconnectTimer = null
let _pingTimer = null
const _handlers = new Map()   // type → Set<fn>

export function useWs(url) {
  if (url) _url = url
  return { connect, disconnect, send, on, off, get readyState() { return _ws?.readyState ?? 0 } }
}

function connect() {
  if (_ws && (_ws.readyState === 0 || _ws.readyState === 1)) return
  _retry = 0
  _doConnect()
}

function _doConnect() {
  try {
    _ws = new WebSocket(_url)
  } catch (e) {
    _scheduleReconnect()
    return
  }

  _ws.onopen = () => {
    _retry = 0
    // 立刻发一次 PING
    _schedulePing()
    _emit('OPEN')
  }

  _ws.onmessage = (e) => {
    try {
      const frame = JSON.parse(e.data)
      if (frame.type === 'PING') { send({ type: 'PONG' }); return }
      if (frame.type === 'PONG') { _emit('PONG'); return }
      _emit(frame.type, frame.data)
    } catch {
      // 不是 JSON 就当原始消息
      _emit('RAW', e.data)
    }
  }

  _ws.onclose = (e) => {
    _emit('CLOSE', { code: e.code, reason: e.reason })
    _clearPing()
    _scheduleReconnect()
  }

  _ws.onerror = (e) => {
    _emit('ERROR', e)
  }
}

function _schedulePing() {
  _clearPing()
  _pingTimer = setInterval(() => {
    if (_ws?.readyState === 1) send({ type: 'PING' })
  }, 30000)
}
function _clearPing() { if (_pingTimer) { clearInterval(_pingTimer); _pingTimer = null } }

function _scheduleReconnect() {
  if (_reconnectTimer) return
  _retry++
  if (_retry > _maxRetry) {
    _emit('MAX_RETRY')
    return
  }
  const delay = Math.min(5000, 500 * Math.pow(2, _retry - 1))
  _reconnectTimer = setTimeout(() => {
    _reconnectTimer = null
    _doConnect()
  }, delay)
}

function disconnect() {
  _maxRetry = 0  // 主动断开不再重连
  if (_ws) { _ws.close(); _ws = null }
  _clearPing()
}

function send(obj) {
  if (_ws?.readyState === 1) {
    _ws.send(JSON.stringify(obj))
    return true
  }
  return false
}

function on(type, fn) {
  if (!_handlers.has(type)) _handlers.set(type, new Set())
  _handlers.get(type).add(fn)
}
function off(type, fn) {
  _handlers.get(type)?.delete(fn)
}
function _emit(type, data) {
  _handlers.get(type)?.forEach(fn => { try { fn(data) } catch (e) { console.error('[WS handler]', e) } })
}
