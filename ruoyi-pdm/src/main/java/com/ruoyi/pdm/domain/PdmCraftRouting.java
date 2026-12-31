package com.ruoyi.pdm.domain;

import java.math.BigDecimal;
import java.util.List;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 工艺路线对象 pdm_craft_routing
 *
 * 按产品维护工序序列（如 小黄姜清洗→切分→烘干→萃取→包装），定义工序顺序与标准工时。
 * 方案依据：《研发管理（工艺设计）模块开发功能方案》3.1 工艺路线。
 *
 * @author ruoyi
 */
public class PdmCraftRouting extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 工艺路线ID */
    private Long routingId;

    /** 路线编号 */
    @Excel(name = "路线编号")
    private String routingNo;

    /** 路线名称 */
    @Excel(name = "路线名称")
    private String routingName;

    /** 产品档案ID */
    private Long productId;

    /** 产品编码 */
    @Excel(name = "产品编码")
    private String productCode;

    /** 产品名称 */
    @Excel(name = "产品名称")
    private String productName;

    /** 版本号 */
    @Excel(name = "版本号")
    private String versionNo;

    /** 状态（字典 pdm_routing_status：0=编制中,1=已发布,2=已停用） */
    @Excel(name = "状态", dictType = "pdm_routing_status")
    private String routingStatus;

    /** 部门ID（数据权限） */
    private Long deptId;

    /** 删除标志（0存在 2删除） */
    private String delFlag;

    /** 同步到生产管控的路线ID（mms_route.route_id，未同步=NULL） */
    private Long syncRouteId;

    /** 工序明细（每行一道工序） */
    private List<PdmCraftRoutingLine> lineList;

    public Long getRoutingId() { return routingId; }
    public void setRoutingId(Long routingId) { this.routingId = routingId; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public Long getSyncRouteId() { return syncRouteId; }
    public void setSyncRouteId(Long syncRouteId) { this.syncRouteId = syncRouteId; }
    public String getRoutingNo() { return routingNo; }
    public void setRoutingNo(String routingNo) { this.routingNo = routingNo; }
    public String getRoutingName() { return routingName; }
    public void setRoutingName(String routingName) { this.routingName = routingName; }
    public Long getProductId() { return productId; }
    public void setProductId(Long productId) { this.productId = productId; }
    public String getProductCode() { return productCode; }
    public void setProductCode(String productCode) { this.productCode = productCode; }
    public String getProductName() { return productName; }
    public void setProductName(String productName) { this.productName = productName; }
    public String getVersionNo() { return versionNo; }
    public void setVersionNo(String versionNo) { this.versionNo = versionNo; }
    public String getRoutingStatus() { return routingStatus; }
    public void setRoutingStatus(String routingStatus) { this.routingStatus = routingStatus; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
    public List<PdmCraftRoutingLine> getLineList() { return lineList; }
    public void setLineList(List<PdmCraftRoutingLine> lineList) { this.lineList = lineList; }
}
