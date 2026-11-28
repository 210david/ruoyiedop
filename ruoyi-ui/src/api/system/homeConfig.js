import request from '@/utils/request'

// 查询首页配置（按 configKey 取值，复用参数配置接口）
export function getHomeConfig() {
  return Promise.all([
    request({ url: '/system/config/configKey/sys.home.systemName', method: 'get' }),
    request({ url: '/system/config/configKey/sys.home.logo', method: 'get' })
  ]).then(([nameRes, logoRes]) => ({
    systemName: nameRes.msg || '',
    logo: logoRes.msg || ''
  }))
}

// 保存首页配置：先按 configKey 查出 configId，再按 id 更新（复用参数配置编辑接口）
export function saveHomeConfig(data) {
  const keys = { 'sys.home.systemName': data.systemName, 'sys.home.logo': data.logo }
  return request({ url: '/system/config/list', method: 'get', params: { pageNum: 1, pageSize: 100 } })
    .then(res => {
      const rows = res.rows || []
      const tasks = Object.keys(keys).map(key => {
        const row = rows.find(r => r.configKey === key)
        if (!row) return Promise.reject(new Error('参数不存在: ' + key))
        return request({
          url: '/system/config',
          method: 'put',
          data: { configId: row.configId, configName: row.configName, configKey: row.configKey, configValue: keys[key], configType: row.configType }
        })
      })
      return Promise.all(tasks)
    })
}
