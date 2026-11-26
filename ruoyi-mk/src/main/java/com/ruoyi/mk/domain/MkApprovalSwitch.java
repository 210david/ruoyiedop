package com.ruoyi.mk.domain;

import java.util.Date;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 业务审批开关 sys_approval_switch
 *
 * 开关启用(1) = 提交后进入待审批，需人工审批（默认）
 * 开关闭(0)   = 提交后系统自动审批通过（审批日志仍记录"系统自动审批"）
 * 开关只影响新提交的单据，存量待审批单据仍走人工审批
 *
 * @author ruoyi
 */
public class MkApprovalSwitch extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 开关ID */
    private Long switchId;

    /** 开关编码（业务代码引用，不可变更） */
    private String switchKey;

    /** 开关名称 */
    private String switchName;

    /** 业务分组 */
    private String switchGroup;

    /** 审批开关（1启用审批 0关闭审批自动通过） */
    private String auditEnabled;

    /** 关闭审批后的效果说明 */
    private String effectDesc;

    /** 显示顺序 */
    private Integer orderNum;

    public Long getSwitchId() { return switchId; }
    public void setSwitchId(Long switchId) { this.switchId = switchId; }
    public String getSwitchKey() { return switchKey; }
    public void setSwitchKey(String switchKey) { this.switchKey = switchKey; }
    public String getSwitchName() { return switchName; }
    public void setSwitchName(String switchName) { this.switchName = switchName; }
    public String getSwitchGroup() { return switchGroup; }
    public void setSwitchGroup(String switchGroup) { this.switchGroup = switchGroup; }
    public String getAuditEnabled() { return auditEnabled; }
    public void setAuditEnabled(String auditEnabled) { this.auditEnabled = auditEnabled; }
    public String getEffectDesc() { return effectDesc; }
    public void setEffectDesc(String effectDesc) { this.effectDesc = effectDesc; }
    public Integer getOrderNum() { return orderNum; }
    public void setOrderNum(Integer orderNum) { this.orderNum = orderNum; }
}
