package com.ruoyi.mk.service;

import java.util.List;
import com.ruoyi.mk.domain.MkApprovalSwitch;

/**
 * 业务审批开关 Service接口
 *
 * @author ruoyi
 */
public interface IMkApprovalSwitchService
{
    /** 自动审批时的固定审批意见（审计日志与单据审批意见中标识） */
    String AUTO_AUDIT_OPINION = "系统自动审批（审批开关已关闭）";

    /**
     * 判断某业务当前是否需要人工审批
     *
     * @param switchKey 开关编码（如 mk_order_audit）
     * @return true=需要人工审批；false=提交后系统自动审批通过
     */
    boolean isEnabled(String switchKey);

    /** 查询全部开关（管理页面用，按 order_num 排序） */
    List<MkApprovalSwitch> selectSwitchList(MkApprovalSwitch sw);

    /** 切换开关状态（并清除缓存） */
    int updateSwitch(MkApprovalSwitch sw);
}
