import useDictStore from '@/store/modules/dict'
import { getDicts } from '@/api/system/dict/data'

/**
 * 获取字典数据
 */
export function useDict(...args) {
  const res = ref({})
  return (() => {
    args.forEach((dictType, index) => {
      res.value[dictType] = []
      const dicts = useDictStore().getDict(dictType)
      if (dicts) {
        // 历史缓存可能存在 number 类型 value（MySQL VARCHAR 被 Jackson 序列化成 number），统一强制转 string
        res.value[dictType] = dicts.map(d => ({ ...d, value: String(d.value) }))
      } else {
        getDicts(dictType).then(resp => {
          // 无论后端返回 number 还是 string，都强制转 string，保证 el-select :value 类型一致
          res.value[dictType] = resp.data.map(p => ({ label: p.dictLabel, value: String(p.dictValue), elTagType: p.listClass, elTagClass: p.cssClass }))
          useDictStore().setDict(dictType, res.value[dictType])
        })
      }
    })
    return toRefs(res.value)
  })()
}

/**
 * 字典值转标签：支持编码/标签双向匹配，未命中时原样返回
 * 用于物料单位等字段兼容历史脏数据（库里存了中文标签或字典编码）
 * @param {Ref<Array>|Array} dictRef useDict 返回的字典 ref，或字典数组
 * @param {*} value 字典值
 */
export function dictLabel(dictRef, value) {
  if (value == null || value === '') return '-'
  const list = dictRef && dictRef.value ? dictRef.value : (Array.isArray(dictRef) ? dictRef : [])
  const item = list.find(d => d.value == value) || list.find(d => d.label == value)
  return item ? item.label : String(value)
}
/**
 * 从字典数组中按标签取键值（标签不存在时返回 null）
 * 用于成品/半成品等按语义判断的场景，避免硬编码数字（4 类口径成品=1，6 类口径成品=2）
 * @param {Ref<Array>|Array} dictRef useDict 返回的字典 ref，或字典数组
 * @param {string} label 字典标签，如 '成品'
 */
export function dictValueByLabel(dictRef, label) {
  const list = dictRef && dictRef.value ? dictRef.value : (Array.isArray(dictRef) ? dictRef : [])
  const item = list.find(d => String(d.label).trim() === label)
  return item ? String(item.value) : null
}

/** 批量：把一组标签转成键值数组（用于列表接口 materialTypes 参数） */
export function dictValuesByLabels(dictRef, labels) {
  return (labels || []).map(l => dictValueByLabel(dictRef, l)).filter(v => v !== null)
}
