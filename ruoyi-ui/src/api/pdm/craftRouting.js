import request from '@/utils/request'

// ============ 工艺路线 ============

// 查询工艺路线列表
export function listRouting(query) {
  return request({ url: '/pdm/craftRouting/list', method: 'get', params: query })
}

// 查询工艺路线详情（含工序明细）
export function getRouting(routingId) {
  return request({ url: '/pdm/craftRouting/' + routingId, method: 'get' })
}

// 新增工艺路线
export function addRouting(data) {
  return request({ url: '/pdm/craftRouting', method: 'post', data: data })
}

// 修改工艺路线
export function updateRouting(data) {
  return request({ url: '/pdm/craftRouting', method: 'put', data: data })
}

// 删除工艺路线
export function delRouting(routingIds) {
  return request({ url: '/pdm/craftRouting/' + routingIds, method: 'delete' })
}

// 发布工艺路线
export function publishRouting(routingId) {
  return request({ url: '/pdm/craftRouting/publish/' + routingId, method: 'put' })
}

// ============ 工艺参数模板 ============

// 查询参数模板列表
export function listParamTemplate(query) {
  return request({ url: '/pdm/craftRouting/template/list', method: 'get', params: query })
}

// 查询参数模板
export function getParamTemplate(templateId) {
  return request({ url: '/pdm/craftRouting/template/' + templateId, method: 'get' })
}

// 新增参数模板
export function addParamTemplate(data) {
  return request({ url: '/pdm/craftRouting/template', method: 'post', data: data })
}

// 修改参数模板
export function updateParamTemplate(data) {
  return request({ url: '/pdm/craftRouting/template', method: 'put', data: data })
}

// 删除参数模板
export function delParamTemplate(templateIds) {
  return request({ url: '/pdm/craftRouting/template/' + templateIds, method: 'delete' })
}

// ============ 工艺知识库 ============

// 复制历史工艺为新草稿
export function copyCraftAsDraft(sourceCraftId, newCraftName) {
  return request({ url: '/pdm/craftRouting/copyCraft/' + sourceCraftId, method: 'post', data: { newCraftName } })
}

// 工艺方案对比
export function compareCraft(craftIdA, craftIdB) {
  return request({ url: '/pdm/craftRouting/compare', method: 'get', params: { craftIdA, craftIdB } })
}

// 历史工艺文档批量导入
export function importCrafts(data) {
  return request({ url: '/pdm/craft/importData', method: 'post', data: data })
}
