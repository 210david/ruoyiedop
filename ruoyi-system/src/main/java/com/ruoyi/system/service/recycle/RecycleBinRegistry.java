package com.ruoyi.system.service.recycle;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/**
 * 数据回收站 - 软删除业务表白名单注册表
 *
 * 集中登记所有支持 del_flag 软删除的业务表（表名 / 主键 / 展示列 / 所属模块），
 * 回收站查询、恢复、彻底删除接口仅允许操作本清单内的表，防止动态表名注入。
 *
 * 展示列为该表在回收站列表中展示的关键业务列（自动提取自表结构，人工校对）。
 *
 * @author ruoyi
 */
public class RecycleBinRegistry
{
    /** 模块标识 -> 模块中文名 */
    public static final Map<String, String> MODULE_LABELS = new LinkedHashMap<>();
    static
    {
        MODULE_LABELS.put("pms", "采购");
        MODULE_LABELS.put("mms", "生产制造");
        MODULE_LABELS.put("qms", "质量");
        MODULE_LABELS.put("wms", "仓储");
        MODULE_LABELS.put("hr", "人力资源");
        MODULE_LABELS.put("fin", "财务");
        MODULE_LABELS.put("oa", "协同办公");
    }

    /** 单张业务表的注册信息 */
    public static class TableEntry
    {
        private final String table;
        private final String module;
        private final String label;
        private final String pk;
        private final List<String> display;

        public TableEntry(String table, String module, String label, String pk, String[] display)
        {
            this.table = table;
            this.module = module;
            this.label = label;
            this.pk = pk;
            this.display = Collections.unmodifiableList(Arrays.asList(display));
        }

        public String getTable() { return table; }
        public String getModule() { return module; }
        public String getLabel() { return label; }
        public String getPk() { return pk; }
        public List<String> getDisplay() { return display; }
    }

    private static final List<TableEntry> ENTRIES = new ArrayList<>();
    private static final Map<String, TableEntry> BY_TABLE = new LinkedHashMap<>();
    static
    {

        register(new TableEntry("biz_hr_attendance_monthly", "hr", "考勤月度汇总", "monthly_id", new String[] { "employee_no", "employee_name", "dept_name" }));
        register(new TableEntry("biz_hr_attendance_record", "hr", "考勤记录", "record_id", new String[] { "employee_no", "employee_name", "shift_name" }));
        register(new TableEntry("biz_hr_business_trip", "hr", "出差申请", "trip_id", new String[] { "trip_no", "employee_no", "employee_name" }));
        register(new TableEntry("biz_hr_certificate", "hr", "证书台账", "cert_id", new String[] { "employee_no", "cert_no", "employee_name" }));
        register(new TableEntry("biz_hr_clock_repair", "hr", "补卡申请", "clock_repair_id", new String[] { "clock_repair_no", "employee_no", "employee_name" }));
        register(new TableEntry("biz_hr_contract", "hr", "劳动合同", "contract_id", new String[] { "contract_no", "employee_no", "employee_name" }));
        register(new TableEntry("biz_hr_employee", "hr", "员工档案", "employee_id", new String[] { "employee_no", "social_security_no", "house_fund_no" }));
        register(new TableEntry("biz_hr_employee_education", "hr", "员工教育背景", "education_id", new String[] { "school_name", "major", "edu_level" }));
        register(new TableEntry("biz_hr_employee_family", "hr", "员工家庭成员", "family_id", new String[] { "member_name", "relationship", "gender" }));
        register(new TableEntry("biz_hr_employee_qualification", "hr", "员工培训/职称/资格认证", "qualification_id", new String[] { "qual_no", "qual_name" }));
        register(new TableEntry("biz_hr_employee_work_exp", "hr", "员工工作经历", "work_exp_id", new String[] { "company_name", "position", "work_content" }));
        register(new TableEntry("biz_hr_entry", "hr", "入职管理", "entry_id", new String[] { "entry_no", "employee_name", "org_name" }));
        register(new TableEntry("biz_hr_health_check", "hr", "职业健康体检", "health_id", new String[] { "employee_no", "employee_name", "dept_name" }));
        register(new TableEntry("biz_hr_leave", "hr", "离职管理", "leave_id", new String[] { "leave_no", "employee_no", "certificate_no" }));
        register(new TableEntry("biz_hr_leave_balance", "hr", "假期余额", "balance_id", new String[] { "employee_no", "employee_name", "dept_name" }));
        register(new TableEntry("biz_hr_leave_request", "hr", "请假管理", "leave_req_id", new String[] { "leave_req_no", "employee_no", "employee_name" }));
        register(new TableEntry("biz_hr_outing", "hr", "外出申请", "outing_id", new String[] { "outing_no", "employee_no", "employee_name" }));
        register(new TableEntry("biz_hr_overtime", "hr", "加班管理", "overtime_id", new String[] { "overtime_no", "employee_no", "employee_name" }));
        register(new TableEntry("biz_hr_payroll_batch", "hr", "工资发放批次", "batch_id", new String[] { "batch_no", "bank_receipt_no", "batch_name" }));
        register(new TableEntry("biz_hr_payslip", "hr", "工资条", "payslip_id", new String[] { "employee_no", "bank_receipt_no", "employee_name" }));
        register(new TableEntry("biz_hr_piecework_plan", "hr", "计件方案", "pw_plan_id", new String[] { "pw_name", "pw_code" }));
        register(new TableEntry("biz_hr_piecework_record", "hr", "计件报工", "pw_record_id", new String[] { "pw_record_no", "employee_name", "pw_name" }));
        register(new TableEntry("biz_hr_regular", "hr", "转正管理", "regular_id", new String[] { "regular_no", "employee_no", "employee_name" }));
        register(new TableEntry("biz_hr_salary_item", "hr", "薪资项字典", "item_id", new String[] { "item_name", "item_code" }));
        register(new TableEntry("biz_hr_salary_plan", "hr", "薪酬方案", "plan_id", new String[] { "plan_no", "employee_no", "employee_name" }));
        register(new TableEntry("biz_hr_schedule", "hr", "排班管理", "schedule_id", new String[] { "employee_no", "employee_name", "shift_name" }));
        register(new TableEntry("biz_hr_schedule_template", "hr", "排班模板", "template_id", new String[] { "template_name", "template_code" }));
        register(new TableEntry("biz_hr_shift", "hr", "班次库", "shift_id", new String[] { "shift_name", "shift_code" }));
        register(new TableEntry("biz_hr_social_security", "hr", "社保公积金", "ss_id", new String[] { "employee_no", "employee_name" }));
        register(new TableEntry("biz_hr_special_deduction", "hr", "专项附加扣除", "sd_id", new String[] { "employee_no", "employee_name", "dept_name" }));
        register(new TableEntry("biz_hr_ss_plan", "hr", "社保方案", "plan_id", new String[] { "plan_name", "year", "is_default" }));
        register(new TableEntry("biz_hr_tax_rate", "hr", "个税税率", "tax_rate_id", new String[] { "level", "rate", "effective_date" }));
        register(new TableEntry("biz_hr_transfer", "hr", "调动管理", "transfer_id", new String[] { "transfer_no", "employee_no", "employee_name" }));
        register(new TableEntry("biz_hr_workday_calendar", "hr", "工作日期维护", "calendar_id", new String[] { "shift_name", "holiday_name" }));
        register(new TableEntry("biz_oa_book", "oa", "图书台账", "book_id", new String[] { "book_name", "keeper_name", "book_code" }));
        register(new TableEntry("biz_oa_document", "oa", "文档管理", "doc_id", new String[] { "doc_name", "dept_name", "doc_code" }));
        register(new TableEntry("biz_oa_driver", "oa", "司机台账", "driver_id", new String[] { "license_no", "driver_name" }));
        register(new TableEntry("biz_oa_meeting", "oa", "会议管理", "meeting_id", new String[] { "title", "host_name" }));
        register(new TableEntry("biz_oa_notice", "oa", "通知公告", "notice_id", new String[] { "title", "notice_type", "priority" }));
        register(new TableEntry("biz_oa_schedule", "oa", "日程安排", "schedule_id", new String[] { "title", "schedule_type", "all_day" }));
        register(new TableEntry("biz_oa_seal", "oa", "印章台账", "seal_id", new String[] { "seal_name", "keeper_name", "seal_code" }));
        register(new TableEntry("biz_oa_supply", "oa", "办公用品台账", "supply_id", new String[] { "supply_name", "keeper_name", "supply_code" }));
        register(new TableEntry("biz_oa_vehicle", "oa", "车辆台账", "vehicle_id", new String[] { "plate_no", "license_no", "driver_name" }));
        register(new TableEntry("biz_oa_vehicle_insurance", "oa", "车辆保险台账", "insurance_id", new String[] { "policy_no", "plate_no", "contact_name" }));
        register(new TableEntry("fin_ap_order", "fin", "应付单", "ap_id", new String[] { "ap_no", "invoice_no", "partner_name" }));
        register(new TableEntry("fin_ar_order", "fin", "应收单", "ar_id", new String[] { "ar_no", "invoice_no", "partner_name" }));
        register(new TableEntry("fin_bank_account", "fin", "资金账户", "account_id", new String[] { "account_name", "bank_name", "account_code" }));
        register(new TableEntry("fin_bank_statement", "fin", "银行对账单", "statement_id", new String[] { "account_name", "file_name" }));
        register(new TableEntry("fin_closing", "fin", "期末结账检查", "closing_id", new String[] { "check_name", "check_code" }));
        register(new TableEntry("fin_cost_method_config", "fin", "计价方法配置", "config_id", new String[] { "cost_method", "tax_included" }));
        register(new TableEntry("fin_fiscal_config", "fin", "财务全局配置", "config_id", new String[] { "config_name", "config_key", "config_value" }));
        register(new TableEntry("fin_inventory_valuation", "fin", "期末存货计价", "val_id", new String[] { "material_code", "period" }));
        register(new TableEntry("fin_ledger", "fin", "账簿汇总", "ledger_id", new String[] { "account_code", "period", "aux_type" }));
        register(new TableEntry("fin_material_tax", "fin", "物料税率档案", "material_tax_id", new String[] { "material_code", "tax_included" }));
        register(new TableEntry("fin_partner", "fin", "财务往来单位", "partner_id", new String[] { "invoice_title", "partner_name", "partner_code" }));
        register(new TableEntry("fin_voucher", "fin", "记账凭证主", "voucher_id", new String[] { "voucher_no", "period", "voucher_type" }));
        register(new TableEntry("fin_voucher_entry", "fin", "记账凭证分录", "entry_id", new String[] { "line_no", "account_name", "account_code" }));
        register(new TableEntry("hr_recruit_candidate", "hr", "招聘候选人", "candidate_id", new String[] { "candidate_name", "post_name", "candidate_code" }));
        register(new TableEntry("hr_recruit_demand", "hr", "招聘需求", "demand_id", new String[] { "post_name", "dept_name", "demand_code" }));
        register(new TableEntry("hr_training_attendee", "hr", "培训参训签到", "attendee_id", new String[] { "user_name", "dept_name" }));
        register(new TableEntry("hr_training_cert", "hr", "培训证书", "cert_id", new String[] { "cert_no", "cert_name", "user_name" }));
        register(new TableEntry("hr_training_course", "hr", "培训课程库", "course_id", new String[] { "course_name", "course_code" }));
        register(new TableEntry("hr_training_plan", "hr", "培训计划", "plan_id", new String[] { "plan_name", "plan_code" }));
        register(new TableEntry("hr_training_record", "hr", "培训记录", "record_id", new String[] { "course_name", "course_type", "training_location" }));
        register(new TableEntry("mms_abnormal", "mms", "生产异常记录", "abnormal_id", new String[] { "abnormal_no", "work_order_no", "resource_name" }));
        register(new TableEntry("mms_bom", "mms", "物料清单(BOM)", "bom_id", new String[] { "bom_no", "bom_name", "product_name" }));
        register(new TableEntry("mms_bom_detail", "mms", "BOM明细", "detail_id", new String[] { "material_name", "material_code" }));
        register(new TableEntry("mms_demand", "mms", "生产需求", "demand_id", new String[] { "demand_no", "source_order_no", "customer_no" }));
        register(new TableEntry("mms_dispatch", "mms", "生产派工单", "dispatch_id", new String[] { "dispatch_no", "work_order_no", "product_name" }));
        register(new TableEntry("mms_downtime", "mms", "设备停机记录", "downtime_id", new String[] { "downtime_no", "abnormal_no", "resource_name" }));
        register(new TableEntry("mms_factory_calendar", "mms", "工厂日历", "calendar_id", new String[] { "day_type", "shift_json" }));
        register(new TableEntry("mms_finish_receipt", "mms", "完工入库单", "finish_id", new String[] { "finish_no", "work_order_no", "batch_no" }));
        register(new TableEntry("mms_issue", "mms", "生产领料发料", "issue_id", new String[] { "issue_no", "work_order_no", "batch_no" }));
        register(new TableEntry("mms_issue_detail", "mms", "生产领料明细", "detail_id", new String[] { "batch_no", "material_name", "material_code" }));
        register(new TableEntry("mms_kit_check", "mms", "齐套性检查", "kit_id", new String[] { "kit_no", "work_order_no", "mps_no" }));
        register(new TableEntry("mms_kit_check_detail", "mms", "齐套检查明细", "detail_id", new String[] { "material_name", "material_code" }));
        register(new TableEntry("mms_mps", "mms", "主生产计划(MPS)", "mps_id", new String[] { "mps_no", "demand_no", "product_name" }));
        register(new TableEntry("mms_outsource", "mms", "委外加工单", "outsource_id", new String[] { "outsource_no", "work_order_no", "process_name" }));
        register(new TableEntry("mms_process", "mms", "工序管理", "process_id", new String[] { "process_name", "workshop_name", "line_name" }));
        register(new TableEntry("mms_qc", "mms", "生产过程质检", "qc_id", new String[] { "qc_no", "work_order_no", "product_name" }));
        register(new TableEntry("mms_resource", "mms", "生产资源(设备/工作中心)", "resource_id", new String[] { "resource_name", "workshop_name", "line_name" }));
        register(new TableEntry("mms_return_detail", "mms", "生产退料明细", "detail_id", new String[] { "batch_no", "material_name", "material_code" }));
        register(new TableEntry("mms_return_material", "mms", "生产退料", "return_id", new String[] { "return_no", "work_order_no", "material_name" }));
        register(new TableEntry("mms_route", "mms", "工艺路线", "route_id", new String[] { "route_no", "route_name", "product_name" }));
        register(new TableEntry("mms_schedule_task", "mms", "排产任务", "task_id", new String[] { "schedule_no", "work_order_no", "product_name" }));
        register(new TableEntry("mms_shift", "mms", "班次管理", "shift_id", new String[] { "shift_name", "shift_code" }));
        register(new TableEntry("mms_team", "mms", "班组管理", "team_id", new String[] { "team_name", "team_code" }));
        register(new TableEntry("mms_work_order", "mms", "生产工单", "work_order_id", new String[] { "work_order_no", "source_order_no", "mps_no" }));
        register(new TableEntry("mms_work_report", "mms", "生产报工", "report_id", new String[] { "report_no", "work_order_no", "process_name" }));
        register(new TableEntry("pms_contract", "pms", "采购合同", "contract_id", new String[] { "contract_no", "order_no", "source_project_no" }));
        register(new TableEntry("pms_contract_change", "pms", "采购合同变更记录", "change_id", new String[] { "change_no", "field_name" }));
        register(new TableEntry("pms_invoice", "pms", "发票结算", "invoice_id", new String[] { "invoice_no", "contract_no", "order_no" }));
        register(new TableEntry("pms_invoice_detail", "pms", "发票明细", "detail_id", new String[] { "material_name", "material_code" }));
        register(new TableEntry("pms_purchase_order", "pms", "采购订单", "order_id", new String[] { "order_no", "request_no", "contract_no" }));
        register(new TableEntry("pms_purchase_order_detail", "pms", "采购订单明细", "detail_id", new String[] { "material_name", "material_code" }));
        register(new TableEntry("pms_purchase_request", "pms", "采购申请", "request_id", new String[] { "request_no", "plan_no", "source_project_no" }));
        register(new TableEntry("pms_purchase_request_detail", "pms", "采购申请明细", "detail_id", new String[] { "material_name", "material_code" }));
        register(new TableEntry("pms_receive", "pms", "收货验收", "receive_id", new String[] { "receive_no", "order_no", "supplier_name" }));
        register(new TableEntry("pms_receive_detail", "pms", "收货验收明细", "detail_id", new String[] { "batch_no", "material_name", "material_code" }));
        register(new TableEntry("pms_return", "pms", "退货", "return_id", new String[] { "return_no", "order_no", "receive_no" }));
        register(new TableEntry("pms_return_detail", "pms", "退货明细", "detail_id", new String[] { "material_name", "material_code" }));
        register(new TableEntry("pms_supplier_catalog", "pms", "供应商供货清单", "catalog_id", new String[] { "supplier_name", "material_name", "material_code" }));
        register(new TableEntry("pms_supplier_eval", "pms", "供应商评估", "eval_id", new String[] { "supplier_name", "evaluator_name" }));
        register(new TableEntry("pms_supplier_qualification", "pms", "供应商资质", "qual_id", new String[] { "supplier_name", "qual_name", "file_name" }));
        register(new TableEntry("qms_audit_plan", "qms", "内审计划", "audit_plan_id", new String[] { "audit_plan_no", "audit_title" }));
        register(new TableEntry("qms_capa", "qms", "CAPA纠正预防措施", "capa_id", new String[] { "capa_no", "source_no", "title" }));
        register(new TableEntry("qms_complaint", "qms", "客诉", "complaint_id", new String[] { "complaint_no", "batch_no", "customer_name" }));
        register(new TableEntry("qms_defect_code", "qms", "缺陷代码", "defect_id", new String[] { "defect_name", "defect_code" }));
        register(new TableEntry("qms_doc", "qms", "质量文档", "doc_id", new String[] { "doc_no", "version_no", "doc_title" }));
        register(new TableEntry("qms_gauge", "qms", "量检具台账", "gauge_id", new String[] { "gauge_no", "gauge_name" }));
        register(new TableEntry("qms_insp_task", "qms", "检验任务", "task_id", new String[] { "task_no", "source_no", "batch_no" }));
        register(new TableEntry("qms_inspect_std", "qms", "检验标准库", "std_id", new String[] { "std_name", "std_code" }));
        register(new TableEntry("qms_lot_genealogy", "qms", "批次谱系", "id", new String[] { "parent_batch_no", "child_batch_no", "work_order_no" }));
        register(new TableEntry("qms_material_attr", "qms", "物料质量属性", "attr_id", new String[] { "material_name", "material_code" }));
        register(new TableEntry("qms_mr", "qms", "管理评审", "mr_id", new String[] { "mr_no", "mr_title" }));
        register(new TableEntry("qms_ncr", "qms", "不合格品报告", "ncr_id", new String[] { "ncr_no", "source_no", "batch_no" }));
        register(new TableEntry("qms_quality_target", "qms", "质量目标", "target_id", new String[] { "dimension", "dimension_val", "achievement" }));
        register(new TableEntry("qms_sqm_push_log", "qms", "SQM质量评分推送日志", "log_id", new String[] { "supplier_name", "eval_period", "grade" }));
        register(new TableEntry("qms_supplier_eval", "qms", "供应商质量评价", "eval_id", new String[] { "supplier_name", "eval_period", "eval_type" }));
        register(new TableEntry("qms_workshop", "qms", "车间/产线/工位", "workshop_id", new String[] { "workshop_name", "workshop_code" }));
        register(new TableEntry("wms_inbound_order", "wms", "入库单", "order_id", new String[] { "order_no", "order_type" }));
        register(new TableEntry("wms_inbound_order_detail", "wms", "入库单明细", "detail_id", new String[] { "batch_no", "ext_batch_no" }));
        register(new TableEntry("wms_inventory", "wms", "库存", "inventory_id", new String[] { "batch_no", "qty", "expiry_date" }));
        register(new TableEntry("wms_material", "wms", "物料主数据", "material_id", new String[] { "material_name", "material_code" }));
        register(new TableEntry("wms_move_order", "wms", "移库单", "move_id", new String[] { "move_no", "batch_no" }));
        register(new TableEntry("wms_outbound_order", "wms", "出库单", "order_id", new String[] { "order_no", "source_project_no" }));
        register(new TableEntry("wms_outbound_order_detail", "wms", "出库单明细", "detail_id", new String[] { "batch_no", "fefo_batch_no" }));
        register(new TableEntry("wms_stock_take", "wms", "盘点单", "take_id", new String[] { "take_no", "cycle_no" }));
        register(new TableEntry("wms_supplier", "wms", "供应商", "supplier_id", new String[] { "invoice_title", "supplier_name", "supplier_short_name" }));
    }

    private static void register(TableEntry entry)
    {
        ENTRIES.add(entry);
        BY_TABLE.put(entry.getTable(), entry);
    }

    /** 全部注册表 */
    public static List<TableEntry> all()
    {
        return Collections.unmodifiableList(ENTRIES);
    }

    /** 按表名取注册信息（白名单校验），不存在返回 null */
    public static TableEntry get(String table)
    {
        return table == null ? null : BY_TABLE.get(table);
    }
}
