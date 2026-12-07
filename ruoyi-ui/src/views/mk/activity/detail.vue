<template>
  <div class="app-container">
    <!-- 页面级标题横幅 -->
    <div class="detail-page-header" v-loading="loading">
      <div class="detail-page-header-back">
        <el-button @click="goBack" icon="ArrowLeft" circle />
      </div>
      <div class="detail-page-header-main">
        <div class="detail-page-header-title">{{ activity.activityName || '活动详情' }}</div>
        <div class="detail-page-header-sub" v-if="activity.activityNo">
          <span class="detail-page-header-no">编号：{{ activity.activityNo }}</span>
          <dict-tag v-if="activity.activityStatus" :options="marketing_activity_status" :value="activity.activityStatus" />
        </div>
        <div class="detail-page-header-sub" v-else>
          <span class="detail-page-header-placeholder">查看活动详细信息</span>
        </div>
      </div>
      <div class="detail-page-header-actions">
        <el-button @click="goBack">返回列表</el-button>
      </div>
    </div>

    <el-tabs v-model="activeTab" v-loading="loading">
      <!-- 基本信息 -->
      <el-tab-pane label="基本信息" name="basic">
        <div class="rd-detail-page">
          <!-- 活动信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('info')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/></svg></span>活动信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.info }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.info">
              <div class="rd-grid">
                <div class="rd-item"><span class="rd-label">活动编号</span><div class="rd-value">{{ activity.activityNo || '—' }}</div></div>
                <div class="rd-item"><span class="rd-label">活动名称</span><div class="rd-value">{{ activity.activityName || '—' }}</div></div>
                <div class="rd-item"><span class="rd-label">活动类型</span><div class="rd-value"><dict-tag :options="marketing_activity_type" :value="activity.activityType" /></div></div>
                <div class="rd-item"><span class="rd-label">活动形式</span><div class="rd-value"><dict-tag :options="marketing_activity_form" :value="activity.activityForm" /></div></div>
                <div class="rd-item"><span class="rd-label">活动状态</span><div class="rd-value"><dict-tag :options="marketing_activity_status" :value="activity.activityStatus" /></div></div>
                <div class="rd-item"><span class="rd-label">活动地点</span><div class="rd-value" :class="{ 'rd-value--muted': !activity.location }">{{ activity.location || '暂无' }}</div></div>
              </div>
            </div>
          </section>

          <!-- 时间与预算 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('schedule')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="4" width="18" height="18" rx="2" ry="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/></svg></span>时间与预算</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.schedule }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.schedule">
              <div class="rd-grid">
                <div class="rd-item"><span class="rd-label">开始时间</span><div class="rd-value">{{ activity.startTime || '—' }}</div></div>
                <div class="rd-item"><span class="rd-label">结束时间</span><div class="rd-value">{{ activity.endTime || '—' }}</div></div>
                <div class="rd-item"><span class="rd-label">活动预算</span><div class="rd-value rd-amount">{{ formatAmount(activity.budget) }} 元</div></div>
                <div class="rd-item"><span class="rd-label">实际花费</span><div class="rd-value rd-amount">{{ formatAmount(activity.cost) }} 元</div></div>
                <div class="rd-item"><span class="rd-label">目标人数</span><div class="rd-value">{{ activity.targetCount || 0 }} 人</div></div>
                <div class="rd-item"><span class="rd-label">目标线索数</span><div class="rd-value">{{ activity.targetLeadCount || 0 }} 个</div></div>
              </div>
            </div>
          </section>

          <!-- 负责信息 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('owner')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/></svg></span>负责信息</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.owner }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.owner">
              <div class="rd-grid">
                <div class="rd-item"><span class="rd-label">负责人</span><div class="rd-value" :class="{ 'rd-value--muted': !activity.userName }">{{ activity.userName || '暂无' }}</div></div>
                <div class="rd-item"><span class="rd-label">联系方式</span><div class="rd-value" :class="{ 'rd-value--muted': !activity.ownerPhone }">{{ activity.ownerPhone || '暂无' }}</div></div>
                <div class="rd-item"><span class="rd-label">所属部门</span><div class="rd-value" :class="{ 'rd-value--muted': !activity.deptName }">{{ activity.deptName || '暂无' }}</div></div>
              </div>
            </div>
          </section>

          <!-- 活动描述 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('desc')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="4" y1="21" x2="4" y2="14"/><line x1="4" y1="10" x2="4" y2="3"/><line x1="12" y1="21" x2="12" y2="12"/><line x1="12" y1="8" x2="12" y2="3"/><line x1="20" y1="21" x2="20" y2="16"/><line x1="20" y1="12" x2="20" y2="3"/><line x1="1" y1="14" x2="7" y2="14"/><line x1="9" y1="8" x2="15" y2="8"/><line x1="17" y1="16" x2="23" y2="16"/></svg></span>活动描述</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.desc }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.desc">
              <div class="rd-grid">
                <div class="rd-item rd-item--full"><span class="rd-label">活动简介</span><div class="rd-value" :class="{ 'rd-value--muted': !activity.summary }">{{ activity.summary || '暂无' }}</div></div>
                <div class="rd-item rd-item--full"><span class="rd-label">活动详情</span><div class="rd-value" :class="{ 'rd-value--muted': !activity.content }">{{ activity.content || '暂无' }}</div></div>
                <div class="rd-item rd-item--full"><span class="rd-label">备注</span><div class="rd-value" :class="{ 'rd-value--muted': !activity.remark }">{{ activity.remark || '暂无' }}</div></div>
              </div>
            </div>
          </section>

          <!-- 附件资料 -->
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('attach')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.44 11.05l-9.19 9.19a6 6 0 0 1-8.49-8.49l9.19-9.19a4 4 0 0 1 5.66 5.66l-9.2 9.19a2 2 0 0 1-2.83-2.83l8.49-8.48"/></svg></span>附件资料</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.attach }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.attach">
              <div v-if="attachmentFileList.length > 0" class="rd-grid">
                <div class="rd-item rd-item--full" v-for="(file, index) in attachmentFileList" :key="index">
                  <span class="rd-label">附件{{ index + 1 }}</span>
                  <div class="rd-value">
                    <el-link :underline="false" @click="handleAttachmentPreview(file)" type="primary">
                      <el-icon style="margin-right: 4px"><Document /></el-icon>
                      <span>{{ file.name }}</span>
                    </el-link>
                  </div>
                </div>
              </div>
              <div v-else class="rd-empty">
                <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21.44 11.05l-9.19 9.19a6 6 0 0 1-8.49-8.49l9.19-9.19a4 4 0 0 1 5.66 5.66l-9.2 9.19a2 2 0 0 1-2.83-2.83l8.49-8.48"/></svg>
                <p class="rd-empty-text">暂无附件资料</p>
              </div>
            </div>
          </section>
        </div>
      </el-tab-pane>

      <!-- 参与人列表 -->
      <el-tab-pane name="participants">
        <template #label>参与人<el-badge :value="participants.length" :hidden="participants.length === 0" class="ml5" /></template>
        <el-row :gutter="10" class="mb8">
          <el-col :span="1.5"><el-button type="primary" plain icon="Plus" size="small" @click="handleAddParticipant" v-hasPermi="['marketing:participant:add']">新增参与人</el-button></el-col>
        </el-row>
        <el-table :data="participants" border size="small" ref="tableRef" @header-dragend="onHeaderDragEnd">
          <el-table-column label="企业名称" prop="companyName" show-overflow-tooltip />
          <el-table-column label="联系人" prop="contactName" :width="colWidth('contactName', 100)" align="center" resizable />
          <el-table-column label="手机号" prop="contactPhone" :min-width="colWidth('contactPhone', 130)" align="center" resizable />
          <el-table-column label="职位" prop="position" :width="colWidth('position', 100)" align="center" resizable />
          <el-table-column label="状态" prop="participateStatus" :width="colWidth('participateStatus', 90)" align="center" resizable>
            <template #default="scope"><dict-tag :options="marketing_participate_status" :value="scope.row.participateStatus" /></template>
          </el-table-column>
          <el-table-column label="操作" width="140" align="center" fixed="right" class-name="col-action">
            <template #default="scope">
              <div class="action-btn-row">
                <el-button link type="primary" size="small" @click="handleSignIn(scope.row)" v-if="scope.row.participateStatus !== '1'" v-hasPermi="['marketing:participant:edit']">签到</el-button>
                <el-button link type="primary" size="small" @click="handleConvertLead(scope.row)" v-if="!scope.row.leadId" v-hasPermi="['marketing:participant:convert']">转线索</el-button>
                <el-tag v-if="scope.row.leadId" type="success" size="small">已转线索</el-tag>
              </div>
            </template>
          </el-table-column>
        </el-table>
      </el-tab-pane>

      <!-- 活动效果 -->
      <el-tab-pane label="活动效果" name="result">
        <div class="rd-detail-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('result')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><line x1="18" y1="20" x2="18" y2="10"/><line x1="12" y1="20" x2="12" y2="4"/><line x1="6" y1="20" x2="6" y2="14"/></svg></span>活动效果数据</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.result }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.result">
              <div class="rd-grid">
                <div class="rd-item"><span class="rd-label">实际参与</span><div class="rd-value">{{ activity.actualCount || 0 }} 人</div></div>
                <div class="rd-item"><span class="rd-label">获取线索</span><div class="rd-value">{{ activity.leadCount || 0 }} 个</div></div>
                <div class="rd-item"><span class="rd-label">MQL数量</span><div class="rd-value">{{ activity.mqlCount || 0 }} 个</div></div>
                <div class="rd-item"><span class="rd-label">SQL数量</span><div class="rd-value">{{ activity.sqlCount || 0 }} 个</div></div>
                <div class="rd-item"><span class="rd-label">转化商机</span><div class="rd-value">{{ activity.opportunityCount || 0 }} 个</div></div>
                <div class="rd-item"><span class="rd-label">成交金额</span><div class="rd-value rd-amount">{{ formatAmount(activity.dealAmount) }} 元</div></div>
                <div class="rd-item"><span class="rd-label">实际ROI</span><div class="rd-value">{{ activity.actualRoi || 0 }}%</div></div>
              </div>
            </div>
          </section>
          <div style="padding: 8px 0;">
            <el-button type="warning" icon="DataAnalysis" @click="handleReview" v-hasPermi="['marketing:activity:review']" v-if="activity.activityStatus === '3'">一键复盘</el-button>
          </div>
        </div>
      </el-tab-pane>

      <!-- 报名推广 -->
      <el-tab-pane label="报名推广" name="promote" v-loading="promoteLoading">
        <div class="rd-detail-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('promote')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="2" y1="12" x2="22" y2="12"/><path d="M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10z"/></svg></span>报名推广</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.promote }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.promote">
              <el-row :gutter="20">
                <el-col :span="10">
                  <div style="text-align: center;">
                    <canvas ref="promoteQrRef" style="border-radius: 8px; border: 1px solid #ebeef5;"></canvas>
                    <div style="margin-top: 12px;">
                      <el-button type="primary" size="small" icon="Download" @click="downloadPromoteQr">下载二维码</el-button>
                      <el-button type="success" size="small" icon="Promotion" @click="openPromotePage">预览报名页</el-button>
                    </div>
                  </div>
                </el-col>
                <el-col :span="14">
                  <div class="rd-grid">
                    <div class="rd-item rd-item--full"><span class="rd-label">报名链接</span><div class="rd-value">
                      <el-input :model-value="promoteUrl" readonly>
                        <template #append><el-button @click="copyPromoteUrl">复制链接</el-button></template>
                      </el-input>
                    </div></div>
                    <div class="rd-item"><span class="rd-label">报名人数</span><div class="rd-value">{{ activity.signupCount || 0 }} 人</div></div>
                    <div class="rd-item"><span class="rd-label">签到人数</span><div class="rd-value">{{ activity.signedCount || 0 }} 人</div></div>
                    <div class="rd-item"><span class="rd-label">目标人数</span><div class="rd-value">{{ activity.targetCount || 0 }} 人</div></div>
                    <div class="rd-item"><span class="rd-label">转化线索</span><div class="rd-value">{{ activity.convertedLeadCount || 0 }} 个</div></div>
                  </div>
                  <el-divider content-position="left">使用说明</el-divider>
                  <div style="font-size: 13px; color: #6b7280; line-height: 2;">
                    <p><b>1. 线上推广</b>：复制链接通过微信/邮件/短信发给客户</p>
                    <p><b>2. 线下推广</b>：下载二维码印制在海报/易拉宝/桌牌上</p>
                    <p><b>3. 现场签到</b>：客户报名后获得签到码，活动当天扫码签到</p>
                    <p><b>4. 线索转化</b>：签到后在"参与人"Tab一键转线索</p>
                  </div>
                </el-col>
              </el-row>
            </div>
          </section>
        </div>
      </el-tab-pane>

      <!-- 操作日志 -->
      <el-tab-pane label="操作日志" name="logs">
        <div class="rd-detail-page">
          <section class="rd-card">
            <div class="rd-card-header" @click="toggleCard('logs')">
              <div class="rd-card-title"><span class="rd-card-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg></span>操作日志</div>
              <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.logs }" aria-label="折叠"><svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg></button>
            </div>
            <div class="rd-card-body" v-show="!collapsedCards.logs">
              <div v-if="statusLogs.length > 0" class="rd-timeline">
                <div v-for="log in statusLogs" :key="log.logId" class="rd-timeline-item">
                  <div class="rd-timeline-dot rd-timeline-dot--success"></div>
                  <div class="rd-timeline-content">
                    <div class="rd-timeline-header">
                      <span class="rd-timeline-title">
                        <el-tag size="small" :type="statusTagType(log.fromStatus)">{{ statusLabel(log.fromStatus) }}</el-tag>
                        →
                        <el-tag size="small" :type="statusTagType(log.toStatus)">{{ statusLabel(log.toStatus) }}</el-tag>
                      </span>
                      <span class="rd-timeline-time">{{ log.createTime }}</span>
                    </div>
                    <div class="rd-timeline-body">
                      <div class="rd-item"><span class="rd-label">操作人</span><div class="rd-value">{{ log.operatorName }}</div></div>
                    </div>
                    <div class="rd-timeline-comment" v-if="log.remark">{{ log.remark }}</div>
                  </div>
                </div>
              </div>
              <div v-else class="rd-empty">
                <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg>
                <p class="rd-empty-text">暂无操作日志</p>
              </div>
            </div>
          </section>
        </div>
      </el-tab-pane>
    </el-tabs>

    <!-- 文件在线预览 -->
    <file-preview ref="filePreviewRef" />

    <!-- 复盘弹窗 -->
    <el-dialog v-model="reviewOpen" width="600px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><polyline points="12 6 12 12 16 14"/></svg></div>
          <span class="rd-detail-header-title">活动复盘</span>
        </div>
      </template>
      <div class="rd-grid">
        <div class="rd-item"><span class="rd-label">实际参与（签到）</span><div class="rd-value">{{ reviewData.signedCount }}</div></div>
        <div class="rd-item"><span class="rd-label">获取线索</span><div class="rd-value">{{ reviewData.leadCount }}</div></div>
        <div class="rd-item"><span class="rd-label">MQL数量</span><div class="rd-value">{{ reviewData.mqlCount }}</div></div>
        <div class="rd-item"><span class="rd-label">SQL数量</span><div class="rd-value">{{ reviewData.sqlCount }}</div></div>
        <div class="rd-item"><span class="rd-label">转化商机</span><div class="rd-value">{{ reviewData.opportunityCount }}</div></div>
        <div class="rd-item"><span class="rd-label">成交金额</span><div class="rd-value rd-amount">{{ formatAmount(reviewData.dealAmount) }} 元</div></div>
        <div class="rd-item"><span class="rd-label">活动预算</span><div class="rd-value rd-amount">{{ formatAmount(reviewData.budget) }} 元</div></div>
        <div class="rd-item"><span class="rd-label">实际ROI</span><div class="rd-value">{{ reviewData.actualRoi }}%</div></div>
      </div>
      <div class="mt16">
        <el-alert title="系统已根据参与人签到和线索转化数据自动统计，您可修改后保存" type="info" :closable="false" />
      </div>
      <template #footer>
        <el-button type="primary" @click="saveReviewData">保存复盘</el-button>
        <el-button @click="reviewOpen = false">取 消</el-button>
      </template>
    </el-dialog>

    <!-- 新增参与人弹窗 -->
    <el-dialog v-model="participantOpen" width="600px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon"><svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M16 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="8.5" cy="7" r="4"/><line x1="20" y1="8" x2="20" y2="14"/><line x1="23" y1="11" x2="17" y2="11"/></svg></div>
          <span class="rd-detail-header-title">新增参与人</span>
        </div>
      </template>
      <el-form ref="participantRef" :model="participantForm" :rules="participantRules" label-width="100px">
        <el-form-item label="从联系人库选择">
          <el-select v-model="participantForm.contactId" filterable clearable placeholder="选择后自动带出信息" style="width: 100%" @change="onContactSelect">
            <el-option v-for="c in contactOptions" :key="c.contactId" :label="c.name + ' (' + (c.customerName||'') + ')'" :value="c.contactId" />
          </el-select>
        </el-form-item>
        <el-form-item label="企业名称" prop="companyName"><el-input v-model="participantForm.companyName" /></el-form-item>
        <el-form-item label="联系人" prop="contactName"><el-input v-model="participantForm.contactName" /></el-form-item>
        <el-form-item label="手机号" prop="contactPhone"><el-input v-model="participantForm.contactPhone" /></el-form-item>
        <el-form-item label="邮箱"><el-input v-model="participantForm.contactEmail" /></el-form-item>
        <el-form-item label="职位"><el-input v-model="participantForm.position" /></el-form-item>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitParticipant">确 定</el-button>
        <el-button @click="participantOpen = false">取 消</el-button>
      </template>
    </el-dialog>
  </div>
</template>

<script setup name="MkActivityDetail">
import { useRoute, useRouter } from 'vue-router'
import QRCode from 'qrcode'
import { getActivity, getActivityStatusLogs, reviewActivity, saveReview, getRegisterUrl } from '@/api/mk/activity'
import { getParticipantsByActivity, addParticipant, signInParticipant, convertToLead } from '@/api/mk/participant'
import { listContact } from '@/api/mk/contact'
import { useDetailCard, formatAmount } from '@/composables/useDetailCard'
import { useColumnResize } from '@/composables/useColumnResize'
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('mk_activity_detail_index')

const { collapsedCards, toggleCard } = useDetailCard(['info', 'schedule', 'owner', 'desc', 'attach', 'result', 'promote', 'logs'])

const filePreviewRef = ref(null)
const attachmentFileList = computed(() => {
  if (!activity.value.attachments) return []
  return activity.value.attachments.split(',').filter(url => url).map(url => ({
    name: url.substring(url.lastIndexOf('/') + 1),
    url: url
  }))
})
function handleAttachmentPreview(file) {
  filePreviewRef.value?.open(file.url, file.name)
}

const route = useRoute()
const router = useRouter()
const { proxy } = getCurrentInstance()
const { marketing_activity_type, marketing_activity_form, marketing_activity_status, marketing_participate_status } = proxy.useDict('marketing_activity_type', 'marketing_activity_form', 'marketing_activity_status', 'marketing_participate_status')

const activityId = route.params && route.params.activityId
const loading = ref(true)
const activeTab = ref('basic')
const activity = ref({})
const participants = ref([])
const statusLogs = ref([])
const reviewOpen = ref(false)
const reviewData = ref({})
const participantOpen = ref(false)
const contactOptions = ref([])

const participantForm = ref({})
const participantRules = {
  companyName: [{ required: true, message: '企业名称不能为空', trigger: 'blur' }],
  contactName: [{ required: true, message: '联系人不能为空', trigger: 'blur' }],
  contactPhone: [{ required: true, message: '手机号不能为空', trigger: 'blur' }]
}
// P3-15: 报名推广
const promoteUrl = ref('')
const promoteLoading = ref(false)
const promoteQrRef = ref(null)

function statusLabel(val) {
  const map = { '0': '草稿', '1': '已发布', '2': '进行中', '3': '已结束', '4': '已归档', '5': '已取消' }
  return map[val] || val || '-'
}
function statusTagType(val) {
  const map = { '0': 'info', '1': 'primary', '2': 'success', '3': 'warning', '4': 'info', '5': 'danger' }
  return map[val] || 'info'
}

function getActivityData() {
  loading.value = true
  getActivity(activityId).then(res => {
    activity.value = res.data
    loading.value = false
    applySavedWidths()
  })
}

function getParticipants() {
  getParticipantsByActivity(activityId).then(res => { participants.value = res.data || [] })
}

function getLogs() {
  getActivityStatusLogs(activityId).then(res => { statusLogs.value = res.data || [] })
}

function getContactOptions() {
  listContact({ pageNum: 1, pageSize: 9999 }).then(res => { contactOptions.value = res.rows })
}

function goBack() { router.push('/mk/activity/list') }

// 参与人操作
function handleAddParticipant() {
  participantForm.value = { activityId: activityId, source: '0' }
  if (contactOptions.value.length === 0) getContactOptions()
  participantOpen.value = true
}
function onContactSelect(contactId) {
  if (contactId) {
    const c = contactOptions.value.find(i => i.contactId === contactId)
    if (c) {
      participantForm.value.companyName = c.customerName
      participantForm.value.contactName = c.name
      participantForm.value.contactPhone = c.phone
      participantForm.value.contactEmail = c.email
      participantForm.value.position = c.position
    }
  }
}
function submitParticipant() {
  proxy.$refs['participantRef'].validate(valid => {
    if (valid) {
      addParticipant(participantForm.value).then(() => {
        proxy.$modal.msgSuccess('新增成功')
        participantOpen.value = false
        getParticipants()
      })
    }
  })
}
function handleSignIn(row) {
  proxy.$modal.confirm('确认签到？').then(() => signInParticipant(row.participantId)).then(() => {
    proxy.$modal.msgSuccess('签到成功')
    getParticipants()
  }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('签到失败：' + (e?.message || e)) })
}
function handleConvertLead(row) {
  proxy.$modal.confirm('确认将该参与人转化为线索？').then(() => convertToLead(row.participantId)).then(() => {
    proxy.$modal.msgSuccess('转线索成功')
    getParticipants()
  }).catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('转线索失败：' + (e?.message || e)) })
}

// 复盘
function handleReview() {
  reviewActivity(activityId).then(res => {
    reviewData.value = res.data
    reviewOpen.value = true
  })
}
function saveReviewData() {
  const data = {
    activityId: activityId,
    actualCount: reviewData.value.signedCount,
    leadCount: reviewData.value.leadCount,
    mqlCount: reviewData.value.mqlCount,
    sqlCount: reviewData.value.sqlCount,
    opportunityCount: reviewData.value.opportunityCount,
    dealAmount: reviewData.value.dealAmount,
    actualRoi: reviewData.value.actualRoi,
    cost: reviewData.value.budget
  }
  saveReview(data).then(() => {
    proxy.$modal.msgSuccess('复盘保存成功')
    reviewOpen.value = false
    getActivityData()
  })
}

getActivityData()
getParticipants()
getLogs()
loadPromoteUrl()

// P3-15: 加载报名推广链接
async function loadPromoteUrl() {
  promoteLoading.value = true
  try {
    const res = await getRegisterUrl(activityId)
    promoteUrl.value = window.location.origin + res.url
    await nextTick()
    if (promoteQrRef.value) {
      await QRCode.toCanvas(promoteQrRef.value, promoteUrl.value, {
        width: 200, margin: 2, color: { dark: '#1a1a2e', light: '#ffffff' }
      })
    }
  } finally {
    promoteLoading.value = false
  }
}
function copyPromoteUrl() {
  navigator.clipboard.writeText(promoteUrl.value).then(() => {
    proxy.$modal.msgSuccess('链接已复制到剪贴板')
  }).catch(() => {
    const input = document.createElement('input')
    input.value = promoteUrl.value
    document.body.appendChild(input)
    input.select()
    document.execCommand('copy')
    document.body.removeChild(input)
    proxy.$modal.msgSuccess('链接已复制到剪贴板')
  })
}
function downloadPromoteQr() {
  if (!promoteQrRef.value) return
  const link = document.createElement('a')
  link.download = '活动报名二维码_' + (activity.value.activityName || '') + '.png'
  link.href = promoteQrRef.value.toDataURL('image/png')
  link.click()
}
function openPromotePage() {
  window.open(promoteUrl.value, '_blank')
}
</script>

<style scoped>
.ml5 { margin-left: 5px; }
.mb8 { margin-bottom: 8px; }
.mt16 { margin-top: 16px; }

/* 独立详情页：rd-page 容器取消 max-width 限制 */
.rd-detail-page {
  max-width: none;
}

/* 页面级标题横幅 */
.detail-page-header {
  display: flex;
  align-items: center;
  gap: 12px;
  padding: 14px 20px;
  background: linear-gradient(135deg, #1e3a8a 0%, #2563eb 60%, #3b82f6 100%);
  border-radius: 12px;
  margin-bottom: 12px;
  position: relative;
  overflow: hidden;
}
.detail-page-header::before {
  content: '';
  position: absolute;
  top: -30px;
  right: -15px;
  width: 140px;
  height: 140px;
  border-radius: 50%;
  background: radial-gradient(circle, rgb(255 255 255 / 0.15) 0%, transparent 70%);
  pointer-events: none;
}
.detail-page-header-back {
  flex-shrink: 0;
}
.detail-page-header-main {
  flex: 1;
  min-width: 0;
}
.detail-page-header-title {
  font-size: 20px;
  font-weight: 700;
  color: #fff;
  letter-spacing: -0.02em;
  line-height: 1.3;
}
.detail-page-header-sub {
  display: flex;
  align-items: center;
  gap: 12px;
  margin-top: 4px;
  flex-wrap: wrap;
}
.detail-page-header-no {
  font-size: 13px;
  font-weight: 500;
  color: rgb(255 255 255 / 0.8);
  font-variant-numeric: tabular-nums;
}
.detail-page-header-placeholder {
  font-size: 13px;
  color: rgb(255 255 255 / 0.6);
}
.detail-page-header-actions {
  flex-shrink: 0;
  padding-right: 8px;
}

/* 操作列按钮对齐：每行2个按钮，flex-wrap 自动换行，按钮自适应内容宽度 */
:deep(.col-action) { padding: 6px 4px !important; }
:deep(.col-action .cell) { display: flex; justify-content: center; padding: 0; }
.action-btn-row { display: inline-flex; flex-wrap: wrap; justify-content: center; gap: 0; }
:deep(.col-action .el-button) { padding: 2px 4px; margin: 0 2px; white-space: nowrap; justify-content: center; }
:deep(.col-action .el-button + .el-button) { margin-left: 2px; }
</style>
