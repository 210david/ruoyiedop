<template>
  <div class="wms-page edop-dark-page">
    <PageHeader title="扫码收货" subtitle="扫描或输入入库单号" fallback="/wms" />
    <div class="wms-content">
      <ScanPanel
        :loading="locating"
        placeholder="扫码枪扫描或手动输入入库单号"
        button-text="定位入库单"
        tip="扫描成功后自动进入该入库单的收货办理页"
        @locate="locate"
      />
    </div>
  </div>
</template>

<script setup lang="ts">
import { ref } from 'vue'
import { useRouter } from 'vue-router'
import { showToast } from 'vant'
import PageHeader from '@/components/base/PageHeader.vue'
import ScanPanel from '@/components/base/ScanPanel.vue'
import { listInbound } from '@/api/wms'

const router = useRouter()
const locating = ref(false)

async function locate(code: string) {
  locating.value = true
  try {
    const res = await listInbound({ pageNum: 1, pageSize: 5, orderNo: code })
    const rows = res.rows || []
    const matched = rows.find((item) => item.orderNo.toUpperCase() === code.toUpperCase())
    if (!matched) {
      showToast('未找到该入库单')
      return
    }
    router.push(`/wms/inbound/${matched.orderId}?receive=1`)
  } finally {
    locating.value = false
  }
}
</script>
