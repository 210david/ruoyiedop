-- 修复：生产环境「加班申请」流程图保存失败 / 部署提示错误（2026-11-26）
--
-- 现象（sys-error.log 15:36~15:38）：
--   1) 流程设计器点「保存」→ POST /flowable/model → NullPointerException:
--      Cannot invoke "ByteArrayEntity.setBytes(byte[])" because "this.entity" is null
--      （FlowModelServiceImpl.updateModel → addModelEditorSource → ByteArrayRef.setBytes）
--   2) 点「部署」→ ServiceException: 模型尚未设计流程图，请先保存BPMN XML
--
-- 根因：
--   Flowable ByteArrayRef.setBytes 在模型已持有 EDITOR_SOURCE_VALUE_ID_ 时会先按该 id
--   加载 act_ge_bytearray 记录；记录不存在时 entity 为 null，写入 BPMN 即抛 NPE。
--   即：act_re_model 中加班等模型的 EDITOR_SOURCE_VALUE_ID_ 指向的字节流记录在生产库中缺失
--   （多为导入/迁移数据时模型行与编辑源行不一致导致）。
--   保存一直失败 → 模型始终没有编辑源 → 部署报「尚未设计流程图」。
--
-- 修复方式：将指向不存在记录的 EDITOR_SOURCE_*_ID_ 置 NULL，
--   Flowable 会当作"从未保存过流程图"处理，再次保存即可正常写入新记录。
--   注意：原流程图数据已丢失（引用的记录本就不存在），保存前需在设计器里重新绘制。
--
-- 附带问题（同日志）：
--   生产库缺少 biz_hr_overtime / biz_hr_leave_request 表，导致加班/请假流程归档失败
--   （bad SQL grammar）。需另外执行 sql/hr_tables.sql 建表，本脚本不处理。

-- ========== 第 1 步：诊断（执行前先看有哪些模型受影响） ==========
SELECT m.ID_, m.KEY_, m.NAME_, m.EDITOR_SOURCE_VALUE_ID_, m.EDITOR_SOURCE_EXTRA_VALUE_ID_,
       CASE WHEN m.EDITOR_SOURCE_VALUE_ID_ IS NOT NULL
                 AND NOT EXISTS (SELECT 1 FROM act_ge_bytearray b WHERE b.ID_ = m.EDITOR_SOURCE_VALUE_ID_)
            THEN 'BROKEN' ELSE 'OK' END AS source_state
FROM act_re_model m
ORDER BY m.KEY_;

-- ========== 第 2 步：修复（仅置空指向不存在记录的引用，不动完好的模型） ==========
UPDATE act_re_model m
SET m.EDITOR_SOURCE_VALUE_ID_ = NULL
WHERE m.EDITOR_SOURCE_VALUE_ID_ IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM act_ge_bytearray b WHERE b.ID_ = m.EDITOR_SOURCE_VALUE_ID_);

UPDATE act_re_model m
SET m.EDITOR_SOURCE_EXTRA_VALUE_ID_ = NULL
WHERE m.EDITOR_SOURCE_EXTRA_VALUE_ID_ IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM act_ge_bytearray b WHERE b.ID_ = m.EDITOR_SOURCE_EXTRA_VALUE_ID_);

-- ========== 第 3 步：校验 ==========
-- 应返回 0 行
SELECT m.ID_, m.KEY_
FROM act_re_model m
WHERE m.EDITOR_SOURCE_VALUE_ID_ IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM act_ge_bytearray b WHERE b.ID_ = m.EDITOR_SOURCE_VALUE_ID_);

-- ========== 第 4 步：修复后操作 ==========
-- 1) 重新打开「加班申请」流程图编辑器（画布为空属正常，原图数据已丢失）；
-- 2) 重新绘制/导入流程图后点「保存」→ 应成功；
-- 3) 点「部署」→ 应成功；
-- 4) 若部署时报 bpmn 校验错误，检查节点参与者/表单绑定配置后重新保存再部署。

-- ========== 第 5 步：归档失败修复（单独执行） ==========
-- 检查缺失的 HR 业务表：
-- SELECT table_name FROM information_schema.tables
-- WHERE table_schema = DATABASE() AND table_name IN ('biz_hr_overtime','biz_hr_leave_request');
-- 缺失则执行仓库中的 sql/hr_tables.sql（含两张表及关联表结构）。
