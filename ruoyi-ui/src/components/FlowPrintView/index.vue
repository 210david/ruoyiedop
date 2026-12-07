<template>
  <!-- 打印专用视图：屏幕上不显示，仅 window.print() 时作为唯一内容输出（A4 纵向）
       必须 Teleport 到 body：#app 在打印时整体隐藏，留在里面会被一起隐藏 -->
  <Teleport to="body">
    <div id="flow-print-root" class="fp-root">
    <div class="fp-sheet">
      <div class="fp-body">
        <FormGridRender v-if="grid" :grid="grid" :fields="fields" :values="values" :editable="false" />
        <div class="fp-empty" v-else>该节点未配置表单内容</div>
      </div>

      <!-- 签字意见：与流程状态页签同一口径，待办环节也列出（方便手签） -->
      <div class="fp-opinions" v-if="opinions.length">
        <div class="fp-op-title">签字意见</div>
        <table class="fp-op-table">
          <thead>
            <tr>
              <th style="width:18%">审批环节</th>
              <th style="width:12%">审批人</th>
              <th style="width:10%">动作</th>
              <th style="width:18%">时间</th>
              <th>签字意见</th>
            </tr>
          </thead>
          <tbody>
            <tr v-for="(r, i) in opinions" :key="i">
              <td>{{ r.node }}</td>
              <td>{{ r.person }}</td>
              <td>{{ r.action }}</td>
              <td class="fp-time">{{ r.time }}</td>
              <td class="fp-pre">{{ r.note }}</td>
            </tr>
          </tbody>
        </table>
      </div>
    </div>
    </div>
  </Teleport>
</template>

<script setup name="FlowPrintView">
import FormGridRender from '@/components/FormGridRender.vue'
import { htmlToText } from '@/utils'

const props = defineProps({
  /** 打印抬头信息：{ processName, title, nodeName, instanceId, printUser }（抬头不再打印，保留入参兼容调用方） */
  meta: { type: Object, default: () => ({}) },
  /** 表单字段定义（打印模板快照，或当前节点显示模板） */
  fields: { type: Array, default: () => [] },
  /** 网格布局（同上，为空时回退字段列表） */
  grid: { type: Object, default: null },
  /** 表单数据 */
  values: { type: Object, default: () => ({}) },
  /** 打印模板名称；为空表示用的是「当前节点显示模板」 */
  templateName: { type: String, default: '' },
  /** 审批历史（与流程状态页签同一数据源），打印件尾部输出签字意见表 */
  tasks: { type: Array, default: () => [] }
})

/** 各办理动作 → 文案（与 FlowOpinion 组件同一口径） */
const ACTION_MAP = {
  start: '发起提交',
  approved: '同意',
  rejected: '驳回',
  delegate: '转办',
  canceled: '撤销',
  intervene: '管理员干预'
}

/** 富文本意见 → 纯文本（保留换行，去掉 \u0000 分隔符） */
function opinionOf(comment) {
  try {
    return htmlToText(comment || '')
      .replace(/\u0000/g, ' ')
      .split('\n')
      .map(s => s.trim())
      .filter(Boolean)
      .join('\n')
  } catch (e) {
    return ''
  }
}

/** 打印件签字意见行：剔除流程结束/抄送等技术行，未办环节保留（动作=待办理，意见留白） */
const opinions = computed(() => {
  return (props.tasks || [])
    .filter(t => t && t.taskId !== '__end__' && !['cc', 'ccSend', 'end'].includes(t.outcome))
    .map(t => {
      const pending = !t.endTime && t.outcome !== 'start'
      const time = String((pending ? t.createTime : t.endTime) || t.createTime || '')
      return {
        node: t.taskName || '—',
        person: t.assigneeName || (t.assigneeId ? String(t.assigneeId) : '—'),
        action: pending ? '待办理' : (t.skipped ? '未办理' : (ACTION_MAP[t.outcome] || '已办理')),
        time: time.slice(0, 16),
        note: opinionOf(t.comment) || '—'
      }
    })
})

/* 打印期间给 body 打标记：隐藏 #app，只输出本视图 */
onMounted(() => document.body.classList.add('fp-printing'))
onBeforeUnmount(() => document.body.classList.remove('fp-printing'))
</script>

<style lang="scss" scoped>
.fp-root {
  display: none;
  color: #1f2937;
  font-size: 13px;
  line-height: 1.6;
  background: #fff;

  .fp-sheet {
    width: 100%;
    margin: 0 auto;
  }

  .fp-body {
    padding-top: 4px;

    /* 打印件的表格：整宽铺开，保留显示模板的原始列宽（auto 布局按设定宽度+内容伸缩），
       填充列归零：fixed+列宽强制 auto 会把右侧填充列也均分出一块带边框的空白 */
    :deep(.fgr-wrap) {
      overflow: visible !important;
    }

    :deep(.fgr-table) {
      width: 100% !important;
      table-layout: auto;
      border-collapse: collapse;
    }

    :deep(.fgr-fill-col) {
      width: 0;
    }

    :deep(.fgr-cell) {
      word-break: break-word;
      white-space: normal !important;
    }

    :deep(.fgr-title) {
      font-size: 16px;
      font-weight: 700;
    }

    :deep(.fgr-dtable) {
      width: 100% !important;

      th,
      td {
        word-break: break-word;
        white-space: normal !important;
      }
    }
  }

  .fp-empty {
    padding: 24px 0;
    text-align: center;
    color: #9ca3af;
  }

  .fp-opinions {
    margin-top: 18px;

    .fp-op-title {
      margin-bottom: 8px;
      font-size: 15px;
      font-weight: 700;
    }

    .fp-op-table {
      width: 100%;
      border-collapse: collapse;

      th,
      td {
        border: 1px solid #d1d5db;
        padding: 6px 10px;
        text-align: left;
        vertical-align: top;
        word-break: break-word;
      }

      th {
        background: #f9fafb;
        color: #4b5563;
        white-space: nowrap;
      }

      .fp-time {
        white-space: nowrap;
      }

      .fp-pre {
        white-space: pre-wrap;
      }
    }
  }
}
</style>

<style lang="scss">
/* 打印输出：只保留打印视图，页面其余部分（导航、按钮、页签）全部不进纸面 */
@media print {
  @page {
    size: A4 portrait;
    margin: 14mm 12mm;
  }

  body.fp-printing #app,
  body.fp-printing .el-overlay {
    display: none !important;
  }

  body.fp-printing #flow-print-root {
    display: block !important;
    -webkit-print-color-adjust: exact;
    print-color-adjust: exact;
  }

  /* 附件字段只打印文件名，预览/下载等操作链接不进纸面 */
  body.fp-printing #flow-print-root .ele-upload-list__item-content-action {
    display: none !important;
  }
}
</style>
