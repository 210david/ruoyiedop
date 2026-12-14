import { get } from '@/utils/request'

export interface DictItem {
  dictCode: number
  dictLabel: string
  dictValue: string
  dictType: string
  cssClass?: string
  listClass?: string
  isDefault?: string
  status?: string
}

/** 复用 PC 字典接口，移动端不落库 */
export function getDicts(dictType: string) {
  return get<DictItem[]>(`/system/dict/data/type/${dictType}`)
}

/** 取字典 label；未命中回退原值 */
export function dictLabel(list: DictItem[], value?: string | null, fallback = '-') {
  if (value === null || value === undefined || value === '') return fallback
  const item = list.find((d) => d.dictValue === value)
  return item ? item.dictLabel : value
}
