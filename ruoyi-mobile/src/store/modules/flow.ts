import { defineStore } from 'pinia'
import { ref } from 'vue'
import { countTodoStats } from '@/api/flow'

/** 流程中心全局状态：待办角标在 TabBar / 首页 / 流程页之间共享 */
const useFlowStore = defineStore('flow', () => {
  /** 待办数量（含被退回，与 PC 待办页签 todoCounts.all 同口径） */
  const todoCount = ref(0)

  async function refreshTodoCount() {
    try {
      const res = await countTodoStats()
      todoCount.value = Number(res.data?.all) || 0
    } catch {
      todoCount.value = 0
    }
  }

  return { todoCount, refreshTodoCount }
})

export default useFlowStore
