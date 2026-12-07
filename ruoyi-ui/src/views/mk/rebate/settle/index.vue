<template>
  <div class="app-container wms-list-page">
    <!-- ===== Filter Card ===== -->
    <div class="surface filter-card" v-show="settleShowSearch">
      <div class="filter-head">
        <div class="filter-title"><span class="glyph"></span> 筛选条件</div>
        <a class="adv-link" :class="{ 'is-open': showSettleAdvanced }" @click.prevent="showSettleAdvanced = !showSettleAdvanced">
          <span>{{ showSettleAdvanced ? '收起' : '高级筛选' }}</span>
          <el-icon class="chev"><ArrowDown /></el-icon>
        </a>
      </div>
      <div class="filter-bar">
        <div class="field">
          <div class="control">
            <el-input v-model="settleQuery.settleNo" placeholder="结算单号" clearable @keyup.enter="handleSettleQuery">
              <template #prefix><el-icon><Search /></el-icon></template>
            </el-input>
          </div>
        </div>
        <div class="field">
          <div class="control">
            <el-input v-model="settleQuery.customerName" placeholder="客户名称" clearable @keyup.enter="handleSettleQuery" />
          </div>
        </div>
        <div class="field">
          <div class="control is-date">
            <el-date-picker v-model="settleQuery.period" type="month" value-format="YYYYMM" placeholder="期间" style="width: 100%" clearable @change="handleSettleQuery" />
          </div>
        </div>
        <div class="field">
          <div class="control is-select">
            <el-select v-model="settleQuery.status" placeholder="状态" clearable @change="handleSettleQuery">
              <el-option v-for="d in mk_rebate_settle_status" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </div>
        </div>
        <div class="field" v-show="showSettleAdvanced">
          <div class="control">
            <el-input v-model="settleQuery.policyNo" placeholder="政策编号" clearable @keyup.enter="handleSettleQuery" />
          </div>
        </div>
      </div>
      <div class="filter-actions">
        <div class="filter-info">
          <el-icon><Filter /></el-icon> 已选 {{ settleFilterCount }} 个条件
        </div>
        <div class="filter-buttons">
          <el-button icon="RefreshLeft" @click="resetSettleQuery">重置</el-button>
          <el-button type="primary" icon="Search" @click="handleSettleQuery">搜索</el-button>
        </div>
      </div>
    </div>

    <!-- ===== Table Section ===== -->
    <div class="surface">
      <!-- Status Tabs -->
      <div class="status-tabs">
        <div class="tabs-track">
          <button class="status-tab" :class="{ 'is-active': activeSettleStatusTab === 'all' }" @click="handleSettleStatusTabClick('all')">
            <span class="dot"></span><span>全部</span><span class="count">{{ settleStatusCounts.all || 0 }}</span>
          </button>
          <button v-for="d in mk_rebate_settle_status" :key="d.value" class="status-tab" :class="[settleTabClass(d.value), { 'is-active': activeSettleStatusTab === d.value }]" @click="handleSettleStatusTabClick(d.value)">
            <span class="dot"></span><span>{{ d.label }}</span><span class="count">{{ settleStatusCounts[d.value] || 0 }}</span>
          </button>
        </div>
        <button class="tip-pill" @click="showSettleHelp = true">
          <el-icon><WarningFilled /></el-icon><span>业务操作说明</span>
        </button>
      </div>

      <div class="toolbar">
        <div class="left">
          <el-button type="primary" plain icon="Money" @click="handleSettle" v-hasPermi="['marketing:rebate:settle']">核算返利</el-button>
        </div>
        <div class="right">
          <right-toolbar v-model:showSearch="settleShowSearch" @queryTable="getSettleList" :columns="settleColumns" storageKey="rebate_settle_visible" />
        </div>
      </div>

      <div class="table-wrap">
        <el-table v-loading="settleLoading" :data="settleList" border class="app-table" @header-dragend="onHeaderDragEnd" ref="tableRef">
          <el-table-column type="index" label="序号" key="序号" :width="colWidth('序号', 60)" resizable align="center" />
          <el-table-column label="结算单号" prop="settleNo" key="settleNo" :width="colWidth('settleNo', 160)" resizable v-if="settleColumns.settleNo.visible">
            <template #default="scope"><span class="mono">{{ scope.row.settleNo }}</span></template>
          </el-table-column>
          <el-table-column label="客户名称" prop="customerName" key="customerName" :min-width="colWidth('customerName', 150)" resizable show-overflow-tooltip v-if="settleColumns.customerName.visible" />
          <el-table-column label="期间" prop="period" key="period" :width="colWidth('period', 90)" resizable align="center" v-if="settleColumns.period.visible">
            <template #default="scope"><span class="mono">{{ scope.row.period }}</span></template>
          </el-table-column>
          <el-table-column label="政策编号" prop="policyNo" key="policyNo" :width="colWidth('policyNo', 140)" resizable v-if="settleColumns.policyNo.visible">
            <template #default="scope"><span class="mono">{{ scope.row.policyNo }}</span></template>
          </el-table-column>
          <el-table-column label="政策名称" prop="policyName" key="policyName" :min-width="colWidth('policyName', 140)" resizable show-overflow-tooltip v-if="settleColumns.policyName.visible" />
          <el-table-column label="达成额" prop="achieveAmount" key="achieveAmount" :width="colWidth('achieveAmount', 120)" resizable align="right" v-if="settleColumns.achieveAmount.visible">
            <template #default="scope"><span class="mono">{{ scope.row.achieveAmount }}</span></template>
          </el-table-column>
          <el-table-column label="比例" prop="rebateRate" key="rebateRate" :width="colWidth('rebateRate', 80)" resizable align="center" v-if="settleColumns.rebateRate.visible">
            <template #default="scope"><span class="mono">{{ scope.row.rebateRate }}%</span></template>
          </el-table-column>
          <el-table-column label="返利额" prop="rebateAmount" key="rebateAmount" :width="colWidth('rebateAmount', 110)" resizable align="right" v-if="settleColumns.rebateAmount.visible">
            <template #default="scope"><span class="mono">{{ scope.row.rebateAmount }}</span></template>
          </el-table-column>
          <el-table-column label="冲抵状态" prop="offsetStatus" key="offsetStatus" :width="colWidth('offsetStatus', 100)" resizable align="center" v-if="settleColumns.offsetStatus.visible">
            <template #default="scope">
              <el-tag v-if="scope.row.offsetStatus && scope.row.offsetStatus !== '0'" :type="scope.row.offsetStatus === '2' ? 'success' : 'warning'" effect="light">{{ dictLabel(mk_offset_status, scope.row.offsetStatus) }}</el-tag>
              <span v-else class="text-muted">未冲抵</span>
            </template>
          </el-table-column>
          <el-table-column label="状态" prop="status" key="status" :width="colWidth('status', 90)" resizable align="center" v-if="settleColumns.status.visible">
            <template #default="scope">
              <span class="badge" :class="scope.row.status === '1' ? 'green' : 'amber'"><span class="dot"></span>{{ dictLabel(mk_rebate_settle_status, scope.row.status) }}</span>
            </template>
          </el-table-column>
          <el-table-column label="兑现方式" prop="redeemType" key="redeemType" :width="colWidth('redeemType', 100)" resizable align="center" v-if="settleColumns.redeemType.visible">
            <template #default="scope">
              <span v-if="scope.row.redeemType">{{ scope.row.redeemType }}</span>
              <span v-else class="text-muted">—</span>
            </template>
          </el-table-column>
          <el-table-column label="兑现时间" prop="redeemDate" key="redeemDate" :width="colWidth('redeemDate', 150)" resizable align="center" v-if="settleColumns.redeemDate.visible">
            <template #default="scope">{{ parseTime(scope.row.redeemDate) || '—' }}</template>
          </el-table-column>
          <el-table-column label="操作" :width="colWidth('操作', 200)" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" icon="View" @click="handleSettleView(scope.row)">详情</el-button>
                <el-button v-if="scope.row.status === '0'" link type="primary" icon="Money" @click="handleOffset(scope.row)" v-hasPermi="['marketing:rebate:offset:add']">冲抵登记</el-button>
                <el-button link type="primary" icon="List" @click="viewOffsets(scope.row)">冲抵记录</el-button>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </div>
      <div class="table-pager">
        <pagination v-show="settleTotal > 0" :total="settleTotal" v-model:page="settleQuery.pageNum" v-model:limit="settleQuery.pageSize" @pagination="getSettleList" />
      </div>
    </div>

    <!-- ===== 核算返利弹框 ===== -->
    <el-dialog v-model="settleOpen" width="560px" append-to-body draggable class="rd-dialog" @closed="cancelSettle">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><path d="M12 6v12"/><path d="M15 9.5c0-.83-1.34-1.5-3-1.5s-3 .67-3 1.5 1.34 1.5 3 1.5 3 .67 3 1.5-1.34 1.5-3 1.5-3-.67-3-1.5"/></svg></div>
          <span class="rd-detail-header-title">核算返利</span>
        </div>
      </template>
      <el-form ref="settleRef" :model="settleForm" :rules="settleRules" label-width="100px">
        <el-form-item label="客户" prop="customerId">
          <el-input :model-value="settleForm.customerName" readonly placeholder="点击选择客户" @click="openSettleCustomerPicker">
            <template v-if="settleForm.customerId" #append><el-button icon="CircleClose" @click.stop="clearSettleCustomer" /></template>
            <template v-else #append><el-button icon="Search" @click="openSettleCustomerPicker" /></template>
          </el-input>
        </el-form-item>
        <el-form-item label="核算期间" prop="period">
          <el-date-picker v-model="settleForm.period" type="month" value-format="YYYYMM" placeholder="选择核算期间" style="width: 100%" />
        </el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button type="primary" @click="submitSettle">开始核算</el-button>
          <el-button @click="cancelSettle">取 消</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- ===== 核算结果弹框 ===== -->
    <el-dialog v-model="resultOpen" width="720px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><polyline points="9 15 11 17 15 13"/></svg></div>
          <span class="rd-detail-header-title">核算结果</span>
        </div>
      </template>
      <div class="form-tip" style="margin-bottom: 10px">本次核算生成结算单 <b>{{ settleResultList.length }}</b> 张</div>
      <el-table :data="settleResultList" border size="small" max-height="380">
        <el-table-column type="index" label="序号" width="55" align="center" />
        <el-table-column label="结算单号" prop="settleNo" width="160">
          <template #default="scope"><span class="mono">{{ scope.row.settleNo }}</span></template>
        </el-table-column>
        <el-table-column label="政策名称" prop="policyName" min-width="140" show-overflow-tooltip />
        <el-table-column label="达成额" prop="achieveAmount" width="120" align="right">
          <template #default="scope"><span class="mono">{{ scope.row.achieveAmount }}</span></template>
        </el-table-column>
        <el-table-column label="比例" prop="rebateRate" width="80" align="center">
          <template #default="scope"><span class="mono">{{ scope.row.rebateRate }}%</span></template>
        </el-table-column>
        <el-table-column label="返利额" prop="rebateAmount" width="110" align="right">
          <template #default="scope"><span class="mono">{{ scope.row.rebateAmount }}</span></template>
        </el-table-column>
      </el-table>
      <template #footer>
        <div class="dialog-footer">
          <el-button @click="resultOpen = false">关 闭</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- ===== 结算详情弹窗 ===== -->
    <el-dialog v-model="settleViewOpen" width="760px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M1 12s4-8 11-8 11 8 11 8-4 8-11 8-11-8-11-8z"/><circle cx="12" cy="12" r="3"/></svg></div>
          <span class="rd-detail-header-title">返利结算详情</span>
        </div>
      </template>
      <div class="rd-page">
        <section class="rd-card">
          <div class="rd-card-title" style="padding: 12px 16px 0">结算信息</div>
          <el-descriptions :column="2" border class="rd-desc" style="margin: 10px 16px 16px">
            <el-descriptions-item label="结算单号"><span class="mono">{{ settleView.settleNo }}</span></el-descriptions-item>
            <el-descriptions-item label="核算期间"><span class="mono">{{ settleView.period }}</span></el-descriptions-item>
            <el-descriptions-item label="状态">
              <span class="badge" :class="settleView.status === '1' ? 'green' : 'amber'"><span class="dot"></span>{{ dictLabel(mk_rebate_settle_status, settleView.status) }}</span>
            </el-descriptions-item>
            <el-descriptions-item label="创建时间">{{ parseTime(settleView.createTime) || '—' }}</el-descriptions-item>
          </el-descriptions>
        </section>
        <section class="rd-card">
          <div class="rd-card-title" style="padding: 12px 16px 0">客户与政策</div>
          <el-descriptions :column="2" border class="rd-desc" style="margin: 10px 16px 16px">
            <el-descriptions-item label="客户名称">{{ settleView.customerName || '—' }}</el-descriptions-item>
            <el-descriptions-item label="政策编号"><span class="mono">{{ settleView.policyNo || '—' }}</span></el-descriptions-item>
            <el-descriptions-item label="政策名称" :span="2">{{ settleView.policyName || '—' }}</el-descriptions-item>
          </el-descriptions>
        </section>
        <section class="rd-card">
          <div class="rd-card-title" style="padding: 12px 16px 0">返利计算</div>
          <el-descriptions :column="3" border class="rd-desc" style="margin: 10px 16px 16px">
            <el-descriptions-item label="达成额"><span class="mono">{{ settleView.achieveAmount }}</span></el-descriptions-item>
            <el-descriptions-item label="返利比例"><span class="mono">{{ settleView.rebateRate }}%</span></el-descriptions-item>
            <el-descriptions-item label="返利额"><span class="mono">{{ settleView.rebateAmount }}</span></el-descriptions-item>
          </el-descriptions>
        </section>
        <section class="rd-card">
          <div class="rd-card-title" style="padding: 12px 16px 0">冲抵与兑现信息</div>
          <el-descriptions :column="2" border class="rd-desc" style="margin: 10px 16px 16px">
            <el-descriptions-item label="冲抵状态">
              <el-tag v-if="settleView.offsetStatus && settleView.offsetStatus !== '0'" :type="settleView.offsetStatus === '2' ? 'success' : 'warning'" effect="light">{{ dictLabel(mk_offset_status, settleView.offsetStatus) }}</el-tag>
              <span v-else>未冲抵</span>
            </el-descriptions-item>
            <el-descriptions-item label="已冲抵金额"><span class="mono">{{ settleView.offsetAmount || 0 }}</span></el-descriptions-item>
            <el-descriptions-item label="兑现方式">{{ settleView.redeemType || '未兑现' }}</el-descriptions-item>
            <el-descriptions-item label="兑现时间">{{ parseTime(settleView.redeemDate) || '—' }}</el-descriptions-item>
            <el-descriptions-item label="兑现操作人">{{ settleView.redeemBy || '—' }}</el-descriptions-item>
            <el-descriptions-item label="备注">{{ settleView.remark || '—' }}</el-descriptions-item>
          </el-descriptions>
        </section>
      </div>
      <template #footer>
        <div class="dialog-footer"><el-button @click="settleViewOpen = false">关 闭</el-button></div>
      </template>
    </el-dialog>

    <!-- ===== 结算业务操作说明 ===== -->
    <el-dialog v-model="showSettleHelp" title="返利结算 - 业务操作说明" width="760px" append-to-body class="rd-dialog">
      <div class="help-body">
        <h4>功能定位</h4>
        <p>按"客户 + 核算期间"自动计算返利：系统统计该客户期间内已完成订单的金额/数量，匹配启用的返利政策阶梯，生成返利结算单。</p>
        <h4>状态流转</h4>
        <ul>
          <li><b>待兑现</b>：核算生成，返利额已确认，尚未冲抵给客户</li>
          <li><b>已兑现</b>：冲抵金额经财务审核后达到返利总额，终态留痕</li>
        </ul>
        <h4>重点业务规则</h4>
        <ul>
          <li>达成额统计口径：已完成/已发货/已回款状态订单之和（与政策考核口径对应金额或数量）</li>
          <li>同一客户+同一期间+同一政策只生成一张结算单，重复核算自动跳过</li>
          <li>冲抵登记支持拆分多次，累计冲抵不可超过返利总额</li>
          <li>冲抵单经财务一级审核通过后生效，同时推送财务待办（按销售折扣处理，红票由财务开具）</li>
          <li>全部冲抵完成后结算单自动置为"已兑现"</li>
        </ul>
        <h4>操作流程</h4>
        <p>核算返利（选客户 → 选期间 → 开始核算）→ 查看核算结果 → 确认结算单 → 冲抵登记（填冲抵金额/日期）→ 财务审核通过 → 全部冲抵后自动完成</p>
      </div>
      <template #footer>
        <div class="dialog-footer"><el-button @click="showSettleHelp = false">关 闭</el-button></div>
      </template>
    </el-dialog>

    <!-- ===== 冲抵登记弹框 ===== -->
    <el-dialog v-model="offsetOpen" title="返利冲抵登记" width="560px" append-to-body draggable class="rd-dialog">
      <el-descriptions :column="2" border class="rd-desc" style="margin-bottom: 16px">
        <el-descriptions-item label="结算单号"><span class="mono">{{ offsetSettle.settleNo }}</span></el-descriptions-item>
        <el-descriptions-item label="客户名称">{{ offsetSettle.customerName }}</el-descriptions-item>
        <el-descriptions-item label="返利总额"><span class="mono">{{ offsetSettle.rebateAmount }}</span></el-descriptions-item>
        <el-descriptions-item label="可冲抵余额"><span class="mono">{{ offsetBalance }}</span></el-descriptions-item>
      </el-descriptions>
      <el-form ref="offsetRef" :model="offsetForm" :rules="offsetRules" label-width="100px">
        <el-form-item label="冲抵金额" prop="offsetAmount">
          <el-input-number v-model="offsetForm.offsetAmount" :min="0.01" :max="Number(offsetBalance)" :precision="2" :controls="false" style="width: 100%" />
        </el-form-item>
        <el-form-item label="冲抵日期" prop="offsetDate">
          <el-date-picker v-model="offsetForm.offsetDate" type="date" value-format="YYYY-MM-DD" style="width: 100%" />
        </el-form-item>
        <el-form-item label="备注" prop="remark">
          <el-input v-model="offsetForm.remark" type="textarea" :rows="2" placeholder="可填写冲抵对应货款/订单信息" />
        </el-form-item>
      </el-form>
      <div class="form-tip">提交后推送财务待办，财务审核通过后计入冲抵台账（按销售折扣处理）；支持拆分多次冲抵。</div>
      <template #footer>
        <div class="dialog-footer">
          <el-button @click="offsetOpen = false">取 消</el-button>
          <el-button type="primary" @click="submitOffset">提交并推送财务</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- ===== 冲抵台账弹框 ===== -->
    <el-dialog v-model="offsetListOpen" title="冲抵台账" width="960px" append-to-body draggable class="rd-dialog">
      <div class="rd-detail-header-sub" v-if="offsetListSettleNo" style="margin-bottom: 10px">结算单：<span class="mono">{{ offsetListSettleNo }}</span></div>
      <el-table v-loading="offsetListLoading" :data="offsetList" border size="small">
        <el-table-column label="冲抵单号" width="100" align="center">
          <template #default="scope"><span class="mono">#{{ scope.row.offsetId }}</span></template>
        </el-table-column>
        <el-table-column label="冲抵金额" prop="offsetAmount" width="110" align="right">
          <template #default="scope"><span class="mono">{{ scope.row.offsetAmount }}</span></template>
        </el-table-column>
        <el-table-column label="冲抵日期" width="110" align="center">
          <template #default="scope">{{ (scope.row.offsetDate || '').substring(0, 10) }}</template>
        </el-table-column>
        <el-table-column label="审核状态" width="100" align="center">
          <template #default="scope">
            <el-tag :type="auditTagType(scope.row.auditStatus)" effect="light">{{ dictLabel(mk_offset_audit_status, scope.row.auditStatus) }}</el-tag>
          </template>
        </el-table-column>
        <el-table-column label="审核人" prop="auditBy" width="100" align="center">
          <template #default="scope">{{ scope.row.auditBy || '—' }}</template>
        </el-table-column>
        <el-table-column label="审核时间" width="150" align="center">
          <template #default="scope">{{ parseTime(scope.row.auditTime) || '—' }}</template>
        </el-table-column>
        <el-table-column label="审核意见" prop="auditOpinion" min-width="140" show-overflow-tooltip>
          <template #default="scope">{{ scope.row.auditOpinion || '—' }}</template>
        </el-table-column>
        <el-table-column label="操作" width="90" align="center" fixed="right">
          <template #default="scope">
            <el-button v-if="scope.row.auditStatus === '0'" link type="primary" @click="handleOffsetAudit(scope.row)" v-hasPermi="['marketing:rebate:offset:audit']">审核</el-button>
          </template>
        </el-table-column>
      </el-table>
      <template #footer>
        <div class="dialog-footer"><el-button @click="offsetListOpen = false">关 闭</el-button></div>
      </template>
    </el-dialog>

    <!-- ===== 冲抵审核弹框 ===== -->
    <el-dialog v-model="auditOpen" title="冲抵审核" width="480px" append-to-body draggable class="rd-dialog">
      <el-form ref="auditRef" :model="auditForm" label-width="100px">
        <el-form-item label="冲抵金额"><span class="mono">{{ auditForm.offsetAmount }}</span></el-form-item>
        <el-form-item label="审核结论" required>
          <el-radio-group v-model="auditForm.auditStatus">
            <el-radio value="1">通过</el-radio>
            <el-radio value="2">驳回</el-radio>
          </el-radio-group>
        </el-form-item>
        <el-form-item label="审核意见" required>
          <el-input v-model="auditForm.auditOpinion" type="textarea" :rows="3" placeholder="请输入审核意见" maxlength="200" show-word-limit />
        </el-form-item>
      </el-form>
      <template #footer>
        <div class="dialog-footer">
          <el-button @click="auditOpen = false">取 消</el-button>
          <el-button type="primary" @click="submitOffsetAudit">确 定</el-button>
        </div>
      </template>
    </el-dialog>

    <!-- 客户选择器 -->
    <customer-picker ref="customerPickerRef" title="选择客户" @confirm="onCustomerPickerConfirm" />
  </div>
</template>

<script setup>
import { listSettles, settleRebate, listOffsetBySettle, addOffset, auditOffset } from "@/api/mk/rebate"
import CustomerPicker from '@/components/CustomerPicker/index.vue'
import { useColumnResize } from '@/composables/useColumnResize'

defineOptions({ name: 'RebateSettle' })

const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, applySavedWidths } = useColumnResize('rebate_settle_columns')
const { mk_rebate_settle_status, mk_offset_status, mk_offset_audit_status } = proxy.useDict("mk_rebate_settle_status", "mk_offset_status", "mk_offset_audit_status")

const customerPickerRef = ref(null)

// ===== 返利结算 =====
const settleList = ref([])
const settleLoading = ref(true)
const settleShowSearch = ref(true)
const settleTotal = ref(0)
const settleOpen = ref(false)
const resultOpen = ref(false)
const settleResultList = ref([])
const settleColumns = ref({
  settleNo: { label: '结算单号', visible: true },
  customerName: { label: '客户名称', visible: true },
  period: { label: '期间', visible: true },
  policyNo: { label: '政策编号', visible: true },
  policyName: { label: '政策名称', visible: true },
  achieveAmount: { label: '达成额', visible: true },
  rebateRate: { label: '比例', visible: true },
  rebateAmount: { label: '返利额', visible: true },
  offsetStatus: { label: '冲抵状态', visible: true },
  status: { label: '状态', visible: true },
  redeemType: { label: '兑现方式', visible: true },
  redeemDate: { label: '兑现时间', visible: true }
})

// ===== 高级筛选 / 状态卡片 / 业务说明 / 详情弹窗 =====
const showSettleAdvanced = ref(false)
const activeSettleStatusTab = ref('all')
const settleStatusCounts = ref({ all: 0 })
const showSettleHelp = ref(false)
const settleViewOpen = ref(false)
const settleView = ref({})

const data = reactive({
  settleQuery: { pageNum: 1, pageSize: 10, settleNo: undefined, customerName: undefined, period: undefined, policyNo: undefined, status: undefined },
  settleForm: {}
})
const { settleQuery, settleForm } = toRefs(data)

const settleRules = {
  customerId: [{ required: true, message: "请选择客户", trigger: "change" }],
  period: [{ required: true, message: "核算期间不能为空", trigger: "change" }]
}

const settleFilterCount = computed(() => [settleQuery.value.settleNo, settleQuery.value.customerName, settleQuery.value.period, settleQuery.value.policyNo, settleQuery.value.status].filter(v => v != null && v !== '').length)

// ==================== 状态卡片 / 说明 / 详情 ====================
function handleSettleStatusTabClick(status) {
  activeSettleStatusTab.value = status
  settleQuery.value.status = status === 'all' ? undefined : status
  handleSettleQuery()
}
function settleTabClass(v) { return v === '1' ? 'tab-green' : 'tab-draft' }

function loadSettleStatusCounts() {
  listSettles({ pageNum: 1, pageSize: 999 }).then(res => {
    const counts = { all: res.total }
    ;(res.rows || []).forEach(r => { counts[r.status] = (counts[r.status] || 0) + 1 })
    settleStatusCounts.value = counts
  }).catch(() => { settleStatusCounts.value = { all: 0 } })
}

/** 结算详情 */
function handleSettleView(row) {
  settleView.value = { ...row }
  settleViewOpen.value = true
}

// ==================== 返利结算 ====================
function getSettleList() {
  settleLoading.value = true
  listSettles(settleQuery.value).then(response => {
    settleList.value = response.rows
    settleTotal.value = response.total
    settleLoading.value = false
    applySavedWidths()
    loadSettleStatusCounts()
  })
}

function handleSettleQuery() {
  settleQuery.value.pageNum = 1
  getSettleList()
}

function resetSettleQuery() {
  settleQuery.value.settleNo = undefined
  settleQuery.value.customerName = undefined
  settleQuery.value.period = undefined
  settleQuery.value.policyNo = undefined
  settleQuery.value.status = undefined
  handleSettleQuery()
}

/** 核算返利 */
function handleSettle() {
  data.settleForm = { customerId: null, customerName: undefined, period: undefined }
  proxy.resetForm("settleRef")
  settleOpen.value = true
}

function cancelSettle() {
  settleOpen.value = false
  data.settleForm = { customerId: null, customerName: undefined, period: undefined }
  proxy.resetForm("settleRef")
}

function submitSettle() {
  proxy.$refs["settleRef"].validate(valid => {
    if (!valid) return
    settleRebate({ customerId: settleForm.value.customerId, period: settleForm.value.period }).then(res => {
      settleOpen.value = false
      proxy.$modal.msgSuccess(res.msg || "核算完成")
      settleResultList.value = res.data || []
      resultOpen.value = true
      getSettleList()
    })
  })
}

// ==================== 返利冲抵台账 ====================
/** 冲抵登记弹框 */
const offsetOpen = ref(false)
const offsetSettle = ref({})
const offsetForm = ref({ offsetAmount: undefined, offsetDate: undefined, remark: undefined })
const offsetRules = {
  offsetAmount: [{ required: true, message: '请填写冲抵金额', trigger: 'blur' }],
  offsetDate: [{ required: true, message: '请选择冲抵日期', trigger: 'change' }]
}
/** 可冲抵余额 = 返利总额 - 已冲抵 */
const offsetBalance = computed(() => {
  const total = Number(offsetSettle.value.rebateAmount || 0)
  const used = Number(offsetSettle.value.offsetAmount || 0)
  return Math.max(total - used, 0).toFixed(2)
})

/** 冲抵台账弹框 */
const offsetListOpen = ref(false)
const offsetList = ref([])
const offsetListLoading = ref(false)
const offsetListSettleId = ref(null)
const offsetListSettleNo = ref('')

/** 审核弹框 */
const auditOpen = ref(false)
const auditForm = ref({ offsetId: undefined, offsetAmount: undefined, auditStatus: '1', auditOpinion: undefined })

/** 打开冲抵登记 */
function handleOffset(row) {
  offsetSettle.value = row
  offsetForm.value = { offsetAmount: undefined, offsetDate: proxy.parseTime(new Date(), '{y}-{m}-{d}'), remark: undefined }
  offsetOpen.value = true
}
/** 提交冲抵登记（推送财务待办） */
function submitOffset() {
  const balance = Number(offsetBalance.value)
  if (!offsetForm.value.offsetAmount || offsetForm.value.offsetAmount <= 0) { proxy.$modal.msgError('冲抵金额必须大于0'); return }
  if (offsetForm.value.offsetAmount > balance) { proxy.$modal.msgError('冲抵金额超出可冲抵余额 ' + balance + ' 元'); return }
  addOffset({ settleId: offsetSettle.value.settleId, offsetAmount: offsetForm.value.offsetAmount, offsetDate: offsetForm.value.offsetDate, remark: offsetForm.value.remark }).then(() => {
    proxy.$modal.msgSuccess('冲抵登记成功，已推送财务待办')
    offsetOpen.value = false
    getSettleList()
  })
}
/** 查看冲抵台账 */
function viewOffsets(row) {
  offsetListSettleId.value = row.settleId
  offsetListSettleNo.value = row.settleNo
  offsetListOpen.value = true
  loadOffsetList()
}
function loadOffsetList() {
  offsetListLoading.value = true
  listOffsetBySettle(offsetListSettleId.value).then(res => {
    offsetList.value = res.data || []
  }).finally(() => { offsetListLoading.value = false })
}
/** 审核状态标签 */
function auditTagType(val) { return { '0': 'warning', '1': 'success', '2': 'danger' }[val] || 'info' }
/** 打开审核 */
function handleOffsetAudit(row) {
  auditForm.value = { offsetId: row.offsetId, offsetAmount: row.offsetAmount, auditStatus: '1', auditOpinion: undefined }
  auditOpen.value = true
}
/** 提交审核 */
function submitOffsetAudit() {
  if (!auditForm.value.auditOpinion || !auditForm.value.auditOpinion.trim()) { proxy.$modal.msgError('请填写审核意见'); return }
  auditOffset(auditForm.value.offsetId, { auditStatus: auditForm.value.auditStatus, auditOpinion: auditForm.value.auditOpinion.trim() }).then(() => {
    proxy.$modal.msgSuccess(auditForm.value.auditStatus === '1' ? '审核通过，冲抵已生效' : '已驳回')
    auditOpen.value = false
    loadOffsetList()
    getSettleList()
  })
}

// ==================== 客户选择器 ====================
function openSettleCustomerPicker() {
  customerPickerRef.value.open(settleForm.value.customerId || undefined)
}
function clearSettleCustomer() {
  settleForm.value.customerId = null
  settleForm.value.customerName = undefined
}
function onCustomerPickerConfirm(customer) {
  settleForm.value.customerId = customer.customerId
  settleForm.value.customerName = customer.customerName
}

/** 工具函数 */
function dictLabel(options, v) {
  if (v == null || v === "") return "-"
  const item = (options || []).find(d => d.value == v)
  return item ? item.label : v
}

onMounted(() => {
  getSettleList()
})
</script>

<style scoped>
.tier-bar { display: flex; justify-content: space-between; align-items: center; margin-bottom: 8px; }
.form-tip { font-size: 12px; color: #909399; line-height: 1.6; }
.mono { font-family: "JetBrains Mono", Consolas, monospace; font-size: 12px; }

/* 状态卡片颜色 */
.wms-list-page .status-tab.tab-green .dot { background: var(--green-500); }
.wms-list-page .status-tab.tab-green .count { background: var(--green-50); color: var(--green-700); }
.wms-list-page .status-tab.is-active.tab-green .count { background: var(--green-500); color: #fff; }
.wms-list-page .status-tab.tab-draft .dot { background: var(--amber-500); }
.wms-list-page .status-tab.tab-draft .count { background: var(--amber-50); color: var(--amber-700); }
.wms-list-page .status-tab.tab-gray .dot { background: var(--ink-400); }
.wms-list-page .status-tab.tab-gray .count { background: var(--ink-100); color: var(--ink-500); }
.wms-list-page .status-tab.is-active.tab-gray .count { background: var(--ink-400); color: #fff; }

/* 业务操作说明 */
.help-body h4 { margin: 14px 0 6px; color: #303133; font-size: 14px; }
.help-body h4:first-child { margin-top: 0; }
.help-body p, .help-body li { font-size: 13px; color: #606266; line-height: 1.8; }
.help-body ul { margin: 0; padding-left: 20px; }
</style>
