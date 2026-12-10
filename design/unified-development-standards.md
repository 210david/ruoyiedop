# EDOP 统一开发规范

> 本规范基于设备管理（DMS）、仓库管理（WMS）、营销管理（MK）三大已开发模块提炼而成，适用于后续所有业务模块（采购管理 PMS 等）的新建与迭代开发。所有新模块须严格遵循本规范，确保全站架构一致性。

---

## 目录

- [一、模块化架构规范](#一模块化架构规范)
- [二、后端代码规范](#二后端代码规范)
- [三、数据库规范](#三数据库规范)
- [四、前端代码规范](#四前端代码规范)
- [五、UI/UX 设计规范](#五uiux-设计规范)
- [六、跨模块协作规范](#六跨模块协作规范)
- [七、SQL 脚本管理规范](#七sql-脚本管理规范)
- [八、开发清单](#八开发清单)
- [附录：已有模块清单](#附录已有模块清单)

---

## 一、模块化架构规范

### 1.1 Maven 模块划分

每个业务域独立为一个 Maven 子模块，命名规则为 `ruoyi-{缩写}`。

| 模块 | 缩写 | 包路径 | 状态 |
|------|------|--------|------|
| 设备管理 | `dms` | `com.ruoyi.dms` | ✅ 已开发 |
| 仓库管理 | `wms` | `com.ruoyi.wms` | ✅ 已开发 |
| 营销管理 | `mk` | `com.ruoyi.mk` | ✅ 已开发 |
| 采购管理 | `pms` | `com.ruoyi.pms` | 🚧 待开发 |
| AI公共模块 | `ai` | `com.ruoyi.ai` | ✅ 已开发（2026-09-15） |

### 1.1.1 AI 配置归属边界（强制）

- 平台级 AI 配置唯一入口为【AI中心 → AI配置】，业务模块不得重复新增模型地址、API Key、模型名称、Embedding 或月度限额配置页。
- `ai.*` 配置由 `ruoyi-ai` 统一维护；`{module}.ai.*` 仅允许保存模块功能级开关或业务策略，不得复制保存全局模型凭据。
- 历史模块配置页应先隐藏菜单并保留兼容接口，待功能级开关迁移后再删除，禁止直接删除导致存量业务中断。
- 所有业务模块中的配置引导文案统一指向【AI中心 → AI配置】；密钥继续遵循“不回显、留空沿用、数据库密文存储”原则。
- 业务知识库、规则库等属于业务资产的功能，应作为对应业务模块直属菜单，不得仅因使用AI能力而统一挂入“AI助手”目录；例如设备维修知识库应位于设备管理下并靠近维修、采集等业务菜单。
- 明细行编辑类页面（工艺路线、BOM 等）提交前必须做行级业务校验：同一主数据（如工序）在同一单据内不允许重复出现，串行或并行均不允许；前端提交前阻断提示，后端保存前兜底校验，提示需指明重复项名称并给出操作建议。
- “产品/加工对象”类选择器必须按物料类型过滤：工艺路线、BOM、生产工单等加工类单据只能选择半成品和成品，原材料不得作为加工对象；前端选择器传 `material-types` 过滤，后端保存前校验物料类型兜底。
- 单据确认/审核类弹框（确认领料、审核等）除必填操作字段外，应提供选填的「备注」输入（textarea，限长并带字数提示），随确认提交持久化；后端未传备注时保留原值，不得置空。
- 数量类字段必须做逻辑关系校验：总量大于0、分项非负、分项及分项之和不得超过总量；分项大于0时关联的分类/原因字段（如缺陷类型）必填。前端提交前阻断提示，后端保存前兜底校验，两侧口径一致。
- 日期类字段必须做先后关系校验：结果日期（计划回厂、实际回厂、完工日期等）必须晚于起始日期（外协日期、开工日期等），严格大于、等于不允许；前端提交前阻断提示，后端保存前兜底校验。
- 关联工单的业务单据（领料、外协等生产执行类）选择工单时必须使用状态白名单过滤，只允许已下达、执行中的工单；草稿、暂停、完工、关闭、作废工单不得新建立据。列表页涉及关联工单的应提供工单状态筛选。
- 单据处理/审核弹框中的金额数量字段若与处理方式（类型字典）存在业务关联，必须按所选方式做动态必填与显隐联动：与该方式无关的字段分组隐藏，条件必填字段随方式切换同步规则并清除校验残留；前端提交前阻断，后端保存前按同一口径兜底校验。
- 自动判定的达成/通过类状态必须设置有效性门槛：仅当至少存在一组有效的"目标-实际"对比时才判定，无有效数据时为待定而非默认通过；多指标判定默认一票否决（任一未达标即未达成），阈值比较需注意指标方向（越高越好 vs 越低越好）。
- 详细规范见 `RuoYi-Vue3/doc/开发规范-AI配置统一入口规范.md`。

### 1.2 新模块接入步骤

以采购管理 `ruoyi-pms` 为例：

**步骤 1：创建模块目录**

```
RuoYi-Vue3/ruoyi-pms/
  pom.xml
  src/main/java/com/ruoyi/pms/
  src/main/resources/mapper/pms/
```

**步骤 2：模块 `pom.xml`**

```xml
<?xml version="1.0" encoding="UTF-8"?>
<project xmlns="http://maven.apache.org/POM/4.0.0"
         xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
         xsi:schemaLocation="http://maven.apache.org/POM/4.0.0 http://maven.apache.org/xsd/maven-4.0.0.xsd">
    <parent>
        <artifactId>ruoyi</artifactId>
        <groupId>com.ruoyi</groupId>
        <version>3.9.2</version>
    </parent>
    <modelVersion>4.0.0</modelVersion>

    <artifactId>ruoyi-pms</artifactId>

    <description>
        pms采购管理模块
    </description>

    <dependencies>
        <!-- 通用工具 -->
        <dependency>
            <groupId>com.ruoyi</groupId>
            <artifactId>ruoyi-common</artifactId>
        </dependency>

        <!-- 系统模块 -->
        <dependency>
            <groupId>com.ruoyi</groupId>
            <artifactId>ruoyi-system</artifactId>
        </dependency>

        <!-- 营销模块（编号规则服务） -->
        <dependency>
            <groupId>com.ruoyi</groupId>
            <artifactId>ruoyi-mk</artifactId>
        </dependency>

        <!-- 仓库管理模块（供应商/物料/入库联动） -->
        <dependency>
            <groupId>com.ruoyi</groupId>
            <artifactId>ruoyi-wms</artifactId>
        </dependency>
    </dependencies>
</project>
```

**步骤 3：根 `pom.xml` 注册**

在 `<dependencyManagement>` 的 `<dependencies>` 中添加：

```xml
<!-- PMS采购管理模块-->
<dependency>
    <groupId>com.ruoyi</groupId>
    <artifactId>ruoyi-pms</artifactId>
    <version>${ruoyi.version}</version>
</dependency>
```

在 `<modules>` 中添加：

```xml
<module>ruoyi-pms</module>
```

**步骤 4：`ruoyi-admin/pom.xml` 引入依赖**

```xml
<!-- PMS采购管理 -->
<dependency>
    <groupId>com.ruoyi</groupId>
    <artifactId>ruoyi-pms</artifactId>
</dependency>
```

**步骤 5：MyBatis 自动扫描**

`application.yml` 已配置全局扫描，无需额外修改：

```yaml
mybatis:
  typeAliasesPackage: com.ruoyi.**.domain
  mapperLocations: classpath*:mapper/**/*Mapper.xml
```

**步骤 6：模块开关登记（强制，2026-11-07 补充）**

新模块上线必须同时提交 `sql/module_switch_add_<key>.sql`（`<key>` 为模块标识，如 `pdm`、`bi`、`integration`），脚本必须包含以下两部分，缺一不可：

1）在 `sys_module` 登记模块，作为【系统管理 → 模块开关】的启停依据：

```sql
INSERT INTO sys_module (module_key, module_name, root_menu_id, order_num, is_core, status, create_by, create_time, remark)
VALUES ('<key>', '<模块名称>', <根菜单ID>, <排序号>, '0', '0', 'admin', NOW(), '<模块说明>')
ON DUPLICATE KEY UPDATE module_name = VALUES(module_name), root_menu_id = VALUES(root_menu_id);
```

2）回填该模块全部定时任务的归属，**禁止留空**：

```sql
UPDATE sys_job SET module_key = '<key>'
 WHERE invoke_target LIKE '<beanName>.%'
   AND (module_key IS NULL OR module_key = '');
```

> **为什么强制**：`SysModuleServiceImpl.disableModuleJobs()` 的过滤条件是 `where module_key = #{moduleKey}`，`module_key` 为空的任务**不会随模块停用而停止**，会形成“模块已停、任务照跑”的幽灵任务；`enableModuleJobs()` 同理也无法恢复。多条件 UPDATE 必须用括号包裹 OR 分支，否则会误伤 `module_key` 为空的全部任务（历史事故：初版漏写括号，一次改动误中全部 NULL 任务）。

3）验收（两条都必须通过，结果为 0 才能提测）：

```sql
-- 不应存在归属不明的定时任务
SELECT job_id, job_name, invoke_target FROM sys_job WHERE module_key IS NULL OR module_key = '';
-- 模块与任务数应能对应，便于发现漏回填
SELECT m.module_key, m.module_name, COUNT(j.job_id) AS job_count
  FROM sys_module m LEFT JOIN sys_job j ON j.module_key = m.module_key
 GROUP BY m.module_key, m.module_name ORDER BY m.order_num;
```

> **归属判定口径**：以 Task 类所在 Maven 模块为准（`com.ruoyi.<module>.task`）；代码落在公共模块但服务特定业务的（如 `com.ruoyi.food.task.FoodBatchAlertTask` 服务于仓储批次管理），按功能菜单挂载的一级模块归属，不按代码所在模块归属。
>
> **历史欠账自查**：`pdm`、`bi`、`integration` 三个模块上线时均漏过本步骤；各分支仓还存在 `foodBatchAlertTask`、`hrCertAlertTask`、`safetyExamTask`、`supplierRectifyOverdueTask`、`safetyRuleOverdueTask`、`hrPerfAggTask` 六类任务 `module_key` 为空。新模块上线前须先跑上面第一条验收 SQL，确认存量也已清零。

### 1.3 模块内部目录结构

```
ruoyi-pms/
  src/main/java/com/ruoyi/pms/
    ├── controller/          # REST 控制器
    ├── domain/              # 实体类（继承 BaseEntity）
    │   ├── dto/             # 数据传输对象（跨模块/特殊入参）
    │   └── vo/              # 视图对象（统计/报表/聚合）
    ├── mapper/              # MyBatis Mapper 接口
    ├── service/             # Service 接口（前缀 I）
    │   └── impl/            # Service 实现（后缀 Impl）
    └── task/                # 定时任务（Quartz 调用）
  src/main/resources/
    └── mapper/pms/          # MyBatis XML 映射文件
```

---

## 二、后端代码规范

### 2.1 命名规范

| 类型 | 规则 | 示例 |
|------|------|------|
| 数据库表 | `pms_` 前缀 + 下划线 | `pms_purchase_order` |
| 数据库字段 | 下划线 | `order_no`、`supplier_id` |
| 实体类 | `Pms` 前缀 + 大驼峰 | `PmsPurchaseOrder` |
| Controller | `Pms` 前缀 + 大驼峰 + `Controller` | `PmsPurchaseOrderController` |
| Service 接口 | `I` 前缀 + `Pms` + 大驼峰 + `Service` | `IPmsPurchaseOrderService` |
| Service 实现 | `Pms` + 大驼峰 + `ServiceImpl` | `PmsPurchaseOrderServiceImpl` |
| Mapper 接口 | `Pms` + 大驼峰 + `Mapper` | `PmsPurchaseOrderMapper` |
| Mapper XML | 同 Mapper 接口名 + `.xml` | `PmsPurchaseOrderMapper.xml` |
| 定时任务 | `Pms` + 大驼峰 + `Task` | `PmsPurchaseTask` |
| 开放接口 | `OpenPms` + 大驼峰 + `Controller` | `OpenPmsController` |
| 统计看板 | `Pms` + 大驼峰 + `Controller` | `PmsDashboardController` |
| DTO | `Pms` + 大驼峰 + `DTO` | `PmsPurchaseApproveDTO` |
| VO | `Pms` + 大驼峰 + `VO` | `PmsDashboardVO` |

### 2.2 Controller 规范

所有 Controller 继承 `BaseController`，遵循统一 CRUD + 业务操作模式。

**标准模板：**

```java
package com.ruoyi.pms.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.poi.ExcelUtil;
import com.ruoyi.pms.domain.PmsPurchaseOrder;
import com.ruoyi.pms.service.IPmsPurchaseOrderService;
import jakarta.servlet.http.HttpServletResponse;

/**
 * 采购订单 Controller
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/pms/purchase")
public class PmsPurchaseOrderController extends BaseController
{
    @Autowired
    private IPmsPurchaseOrderService pmsPurchaseOrderService;

    // ========== 标准 CRUD ==========

    /**
     * 查询列表（分页）
     */
    @PreAuthorize("@ss.hasPermi('pms:purchase:list')")
    @GetMapping("/list")
    public TableDataInfo list(PmsPurchaseOrder order)
    {
        startPage();
        List<PmsPurchaseOrder> list = pmsPurchaseOrderService.selectPurchaseOrderList(order);
        return getDataTable(list);
    }

    /**
     * 导出 Excel
     */
    @Log(title = "采购订单", businessType = BusinessType.EXPORT)
    @PreAuthorize("@ss.hasPermi('pms:purchase:export')")
    @PostMapping("/export")
    public void export(HttpServletResponse response, PmsPurchaseOrder order)
    {
        List<PmsPurchaseOrder> list = pmsPurchaseOrderService.selectPurchaseOrderList(order);
        ExcelUtil<PmsPurchaseOrder> util = new ExcelUtil<>(PmsPurchaseOrder.class);
        util.exportExcel(response, list, "采购订单数据");
    }

    /**
     * 根据ID获取详情
     */
    @PreAuthorize("@ss.hasPermi('pms:purchase:query')")
    @GetMapping(value = "/{orderId}")
    public AjaxResult getInfo(@PathVariable("orderId") Long orderId)
    {
        return AjaxResult.success(pmsPurchaseOrderService.selectPurchaseOrderById(orderId));
    }

    /**
     * 新增
     */
    @Log(title = "采购订单", businessType = BusinessType.INSERT)
    @PreAuthorize("@ss.hasPermi('pms:purchase:add')")
    @PostMapping
    public AjaxResult add(@Validated @RequestBody PmsPurchaseOrder order)
    {
        return toAjax(pmsPurchaseOrderService.insertPurchaseOrder(order));
    }

    /**
     * 修改
     */
    @Log(title = "采购订单", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pms:purchase:edit')")
    @PutMapping
    public AjaxResult edit(@Validated @RequestBody PmsPurchaseOrder order)
    {
        return toAjax(pmsPurchaseOrderService.updatePurchaseOrder(order));
    }

    /**
     * 删除（软删除）
     */
    @Log(title = "采购订单", businessType = BusinessType.DELETE)
    @PreAuthorize("@ss.hasPermi('pms:purchase:remove')")
    @DeleteMapping("/{orderIds}")
    public AjaxResult remove(@PathVariable Long[] orderIds)
    {
        return toAjax(pmsPurchaseOrderService.deletePurchaseOrderByIds(orderIds));
    }

    // ========== 业务流程操作 ==========

    /**
     * 提交审批
     */
    @Log(title = "采购订单", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pms:purchase:edit')")
    @PutMapping("/submit/{orderId}")
    public AjaxResult submit(@PathVariable("orderId") Long orderId)
    {
        return toAjax(pmsPurchaseOrderService.submitPurchaseOrder(orderId));
    }

    /**
     * 审批
     */
    @Log(title = "采购订单", businessType = BusinessType.UPDATE)
    @PreAuthorize("@ss.hasPermi('pms:purchase:approve')")
    @PutMapping("/approve/{orderId}")
    public AjaxResult approve(@PathVariable("orderId") Long orderId, @RequestParam String opinion)
    {
        return toAjax(pmsPurchaseOrderService.approvePurchaseOrder(orderId, opinion));
    }
}
```

**Controller 关键约定：**

| 约定 | 说明 |
|------|------|
| 继承 `BaseController` | 获取分页 `startPage()`、`getDataTable()`、`toAjax()` 等方法 |
| 权限标识格式 | `模块:子模块:操作`，如 `pms:purchase:list` |
| `@Log` 注解 | 记录操作日志，`title` 统一中文模块名 |
| `@Validated @RequestBody` | 校验请求体 |
| 分页查询 | `startPage()` + `getDataTable(list)` |
| 路径变量 | `@PathVariable` |
| 查询参数 | `@RequestParam` |
| HTTP 方法映射 | `GET` 查询 / `POST` 新增 / `PUT` 修改 / `DELETE` 删除 |

### 2.3 Domain 实体规范

```java
package com.ruoyi.pms.domain;

import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import com.fasterxml.jackson.annotation.JsonFormat;
import com.ruoyi.common.annotation.Excel;
import com.ruoyi.common.core.domain.BaseEntity;

/**
 * 采购订单 pms_purchase_order
 *
 * @author ruoyi
 */
public class PmsPurchaseOrder extends BaseEntity
{
    private static final long serialVersionUID = 1L;

    /** 主键ID */
    private Long orderId;

    /** 采购单号（自动生成） */
    @Excel(name = "采购单号")
    private String orderNo;

    /** 供应商ID */
    private Long supplierId;

    /** 供应商名称（冗余存储） */
    @Excel(name = "供应商")
    private String supplierName;

    /** 状态 */
    @Excel(name = "状态", readConverterExp = "0=草稿,1=待审批,2=已审批,3=已下单,4=已到货,5=已入库,6=已作废")
    private String status;

    /** 采购日期 */
    @JsonFormat(pattern = "yyyy-MM-dd")
    @Excel(name = "采购日期", width = 20, dateFormat = "yyyy-MM-dd")
    private Date purchaseDate;

    /** 实际完成日期 */
    @JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
    private Date completeDate;

    /** 总金额 */
    private BigDecimal totalAmount;

    /** 采购员ID */
    private Long userId;

    /** 采购员姓名（冗余） */
    @Excel(name = "采购员")
    private String userName;

    /** 部门ID */
    private Long deptId;

    /** 软删除标志 */
    private String delFlag;

    /** 明细列表（主子表） */
    private List<PmsPurchaseOrderDetail> detailList;

    // ===== getter / setter =====

    public Long getOrderId() { return orderId; }
    public void setOrderId(Long orderId) { this.orderId = orderId; }
    public String getOrderNo() { return orderNo; }
    public void setOrderNo(String orderNo) { this.orderNo = orderNo; }
    public Long getSupplierId() { return supplierId; }
    public void setSupplierId(Long supplierId) { this.supplierId = supplierId; }
    public String getSupplierName() { return supplierName; }
    public void setSupplierName(String supplierName) { this.supplierName = supplierName; }
    public String getStatus() { return status; }
    public void setStatus(String status) { this.status = status; }
    public Date getPurchaseDate() { return purchaseDate; }
    public void setPurchaseDate(Date purchaseDate) { this.purchaseDate = purchaseDate; }
    public Date getCompleteDate() { return completeDate; }
    public void setCompleteDate(Date completeDate) { this.completeDate = completeDate; }
    public BigDecimal getTotalAmount() { return totalAmount; }
    public void setTotalAmount(BigDecimal totalAmount) { this.totalAmount = totalAmount; }
    public Long getUserId() { return userId; }
    public void setUserId(Long userId) { this.userId = userId; }
    public String getUserName() { return userName; }
    public void setUserName(String userName) { this.userName = userName; }
    public Long getDeptId() { return deptId; }
    public void setDeptId(Long deptId) { this.deptId = deptId; }
    public String getDelFlag() { return delFlag; }
    public void setDelFlag(String delFlag) { this.delFlag = delFlag; }
    public List<PmsPurchaseOrderDetail> getDetailList() { return detailList; }
    public void setDetailList(List<PmsPurchaseOrderDetail> detailList) { this.detailList = detailList; }
}
```

**实体关键约定：**

| 约定 | 说明 |
|------|------|
| 继承 `BaseEntity` | 自带 `createBy`、`createTime`、`updateBy`、`updateTime`、`remark`、`params`、`searchValue` |
| `serialVersionUID` | 每个实体类必须声明 |
| `@Excel` 注解 | 用于导出，`readConverterExp` 映射状态值，`dictType` 关联字典。**导出规范详见 §X 导出功能规范** |
| `@JsonFormat` | 日期格式化，日期 `yyyy-MM-dd`，时间 `yyyy-MM-dd HH:mm:ss` |
| `BigDecimal` | 金额/数量一律用 `BigDecimal`，禁止 `double`/`float`。**物料单价和数量统一保留 2 位小数**（`setScale(2, RoundingMode.HALF_UP)`） |
| `delFlag` | 软删除字段（`'0'`=存在，`'2'`=删除） |
| 冗余名称 | 关联实体的名称字段冗余存储（如 `supplierName`），避免频繁 JOIN |
| 主子表 | 主表持有 `List<明细>` 字段，明细类同样继承 `BaseEntity` |

### 2.4 Service 规范

**接口模板：**

```java
package com.ruoyi.pms.service;

import java.util.List;
import com.ruoyi.pms.domain.PmsPurchaseOrder;

/**
 * 采购订单 Service 接口
 *
 * @author ruoyi
 */
public interface IPmsPurchaseOrderService
{
    /** 查询列表 */
    public List<PmsPurchaseOrder> selectPurchaseOrderList(PmsPurchaseOrder order);

    /** 根据ID查询（含明细） */
    public PmsPurchaseOrder selectPurchaseOrderById(Long orderId);

    /** 新增 */
    public int insertPurchaseOrder(PmsPurchaseOrder order);

    /** 修改 */
    public int updatePurchaseOrder(PmsPurchaseOrder order);

    /** 批量删除（软删除） */
    public int deletePurchaseOrderByIds(Long[] orderIds);

    /** 提交审批 */
    public int submitPurchaseOrder(Long orderId);

    /** 审批 */
    public int approvePurchaseOrder(Long orderId, String opinion);
}
```

**实现模板：**

```java
package com.ruoyi.pms.service.impl;

import java.math.BigDecimal;
import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.pms.domain.PmsPurchaseOrder;
import com.ruoyi.pms.domain.PmsPurchaseOrderDetail;
import com.ruoyi.pms.mapper.PmsPurchaseOrderMapper;
import com.ruoyi.pms.service.IPmsPurchaseOrderService;

/**
 * 采购订单 Service 实现
 *
 * @author ruoyi
 */
@Service
public class PmsPurchaseOrderServiceImpl implements IPmsPurchaseOrderService
{
    @Autowired
    private PmsPurchaseOrderMapper pmsPurchaseOrderMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public List<PmsPurchaseOrder> selectPurchaseOrderList(PmsPurchaseOrder order)
    {
        return pmsPurchaseOrderMapper.selectPurchaseOrderList(order);
    }

    @Override
    public PmsPurchaseOrder selectPurchaseOrderById(Long orderId)
    {
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
        if (order != null)
        {
            order.setDetailList(pmsPurchaseOrderMapper.selectDetailByOrderId(orderId));
        }
        return order;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertPurchaseOrder(PmsPurchaseOrder order)
    {
        // 1. 自动生成单号
        if (StringUtils.isEmpty(order.getOrderNo()))
        {
            order.setOrderNo(mkNumberRuleService.generateNumber("pms_purchase"));
        }
        // 2. 初始化默认值
        order.setDelFlag("0");
        if (order.getStatus() == null)
        {
            order.setStatus("0");
        }
        // 3. 计算汇总金额
        order.setTotalAmount(calculateTotal(order.getDetailList()));
        // 4. 插入主表
        int rows = pmsPurchaseOrderMapper.insertPurchaseOrder(order);
        // 5. 插入明细
        if (order.getDetailList() != null)
        {
            for (PmsPurchaseOrderDetail d : order.getDetailList())
            {
                d.setOrderId(order.getOrderId());
                d.setDelFlag("0");
                pmsPurchaseOrderMapper.insertPurchaseDetail(d);
            }
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updatePurchaseOrder(PmsPurchaseOrder order)
    {
        // 先删旧明细，再插新明细
        pmsPurchaseOrderMapper.deleteDetailByOrderId(order.getOrderId());
        if (order.getDetailList() != null)
        {
            for (PmsPurchaseOrderDetail d : order.getDetailList())
            {
                d.setOrderId(order.getOrderId());
                d.setDelFlag("0");
                pmsPurchaseOrderMapper.insertPurchaseDetail(d);
            }
        }
        order.setTotalAmount(calculateTotal(order.getDetailList()));
        return pmsPurchaseOrderMapper.updatePurchaseOrder(order);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deletePurchaseOrderByIds(Long[] orderIds)
    {
        return pmsPurchaseOrderMapper.deletePurchaseOrderByIds(orderIds);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int submitPurchaseOrder(Long orderId)
    {
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("采购订单不存在");
        }
        if (!"0".equals(order.getStatus()))
        {
            throw new ServiceException("只有草稿状态的订单才能提交");
        }
        List<PmsPurchaseOrderDetail> details = pmsPurchaseOrderMapper.selectDetailByOrderId(orderId);
        if (details == null || details.isEmpty())
        {
            throw new ServiceException("采购明细不能为空，无法提交");
        }
        order.setStatus("1");
        return pmsPurchaseOrderMapper.updatePurchaseOrder(order);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int approvePurchaseOrder(Long orderId, String opinion)
    {
        PmsPurchaseOrder order = pmsPurchaseOrderMapper.selectPurchaseOrderById(orderId);
        if (order == null)
        {
            throw new ServiceException("采购订单不存在");
        }
        if (!"1".equals(order.getStatus()))
        {
            throw new ServiceException("只有待审批状态的订单才能审批");
        }
        order.setStatus("2");
        return pmsPurchaseOrderMapper.updatePurchaseOrder(order);
    }

    /** 计算明细总金额 */
    private BigDecimal calculateTotal(List<PmsPurchaseOrderDetail> details)
    {
        BigDecimal total = BigDecimal.ZERO;
        if (details != null)
        {
            for (PmsPurchaseOrderDetail d : details)
            {
                if (d.getUnitPrice() != null && d.getQty() != null)
                {
                    total = total.add(d.getUnitPrice().multiply(d.getQty()));
                }
            }
        }
        return total;
    }
}
```

**Service 关键约定：**

| 约定 | 说明 |
|------|------|
| 所有写操作 | 加 `@Transactional(rollbackFor = Exception.class)` |
| 业务校验 | 抛 `ServiceException`（框架统一异常处理） |
| 主子表更新 | 先删旧明细再插新明细（事务内） |
| 状态流转 | 每步操作前校验当前状态是否允许流转 |
| 单号生成 | 调用 `IMkNumberRuleService.generateNumber("ruleCode")` |
| 汇总计算 | 在 Service 层计算总数量/总金额，写入主表 |

### 2.5 Mapper XML 规范

```xml
<?xml version="1.0" encoding="UTF-8" ?>
<!DOCTYPE mapper PUBLIC "-//mybatis.org//DTD Mapper 3.0//EN" "http://mybatis.org/dtd/mybatis-3-mapper.dtd">
<mapper namespace="com.ruoyi.pms.mapper.PmsPurchaseOrderMapper">

    <!-- ========== resultMap ========== -->
    <resultMap type="PmsPurchaseOrder" id="PmsPurchaseOrderResult">
        <result property="orderId"        column="order_id"/>
        <result property="orderNo"        column="order_no"/>
        <result property="supplierId"     column="supplier_id"/>
        <result property="supplierName"   column="supplier_name"/>
        <result property="status"         column="status"/>
        <result property="purchaseDate"   column="purchase_date"/>
        <result property="completeDate"   column="complete_date"/>
        <result property="totalAmount"    column="total_amount"/>
        <result property="userId"         column="user_id"/>
        <result property="userName"       column="user_name"/>
        <result property="deptId"         column="dept_id"/>
        <result property="delFlag"        column="del_flag"/>
        <result property="createBy"       column="create_by"/>
        <result property="createTime"     column="create_time"/>
        <result property="updateBy"       column="update_by"/>
        <result property="updateTime"     column="update_time"/>
        <result property="remark"         column="remark"/>
    </resultMap>

    <!-- ========== 可复用 SQL 片段 ========== -->
    <sql id="selectPurchaseOrderVo">
        SELECT o.order_id, o.order_no, o.supplier_id, s.supplier_name,
               o.status, o.purchase_date, o.complete_date, o.total_amount,
               o.user_id, o.dept_id, o.del_flag,
               o.create_by, o.create_time, o.update_by, o.update_time, o.remark
        FROM pms_purchase_order o
        LEFT JOIN wms_supplier s ON o.supplier_id = s.supplier_id
    </sql>

    <!-- ========== 列表查询 ========== -->
    <select id="selectPurchaseOrderList" parameterType="PmsPurchaseOrder" resultMap="PmsPurchaseOrderResult">
        <include refid="selectPurchaseOrderVo"/>
        <where>
            o.del_flag = '0'
            <if test="orderNo != null and orderNo != ''"> AND o.order_no LIKE CONCAT('%', #{orderNo}, '%')</if>
            <if test="supplierId != null"> AND o.supplier_id = #{supplierId}</if>
            <if test="status != null and status != ''"> AND o.status = #{status}</if>
            <if test="userId != null"> AND o.user_id = #{userId}</if>
        </where>
        ORDER BY o.order_id DESC
    </select>

    <!-- ========== 根据ID查询 ========== -->
    <select id="selectPurchaseOrderById" parameterType="Long" resultMap="PmsPurchaseOrderResult">
        <include refid="selectPurchaseOrderVo"/>
        WHERE o.order_id = #{orderId}
    </select>

    <!-- ========== 新增 ========== -->
    <insert id="insertPurchaseOrder" parameterType="PmsPurchaseOrder" useGeneratedKeys="true" keyProperty="orderId">
        INSERT INTO pms_purchase_order (order_no, supplier_id, supplier_name, status,
            purchase_date, total_amount, user_id, dept_id, del_flag,
            create_by, create_time, remark)
        VALUES (#{orderNo}, #{supplierId}, #{supplierName}, #{status},
            #{purchaseDate}, #{totalAmount}, #{userId}, #{deptId}, '0',
            #{createBy}, sysdate(), #{remark})
    </insert>

    <!-- ========== 动态更新 ========== -->
    <update id="updatePurchaseOrder" parameterType="PmsPurchaseOrder">
        UPDATE pms_purchase_order
        <set>
            <if test="supplierId != null">supplier_id = #{supplierId},</if>
            <if test="supplierName != null">supplier_name = #{supplierName},</if>
            <if test="status != null and status != ''">status = #{status},</if>
            <if test="purchaseDate != null">purchase_date = #{purchaseDate},</if>
            <if test="completeDate != null">complete_date = #{completeDate},</if>
            <if test="totalAmount != null">total_amount = #{totalAmount},</if>
            <if test="userId != null">user_id = #{userId},</if>
            <if test="deptId != null">dept_id = #{deptId},</if>
            <if test="updateBy != null and updateBy != ''">update_by = #{updateBy},</if>
            <if test="remark != null">remark = #{remark},</if>
            update_time = sysdate()
        </set>
        WHERE order_id = #{orderId}
    </update>

    <!-- ========== 软删除 ========== -->
    <delete id="deletePurchaseOrderByIds" parameterType="Long">
        UPDATE pms_purchase_order SET del_flag = '2' WHERE order_id IN
        <foreach item="orderId" collection="array" open="(" separator="," close=")">#{orderId}</foreach>
    </delete>

    <!-- ========== 明细查询 ========== -->
    <select id="selectDetailByOrderId" parameterType="Long" resultMap="PmsPurchaseOrderDetailResult">
        SELECT d.detail_id, d.order_id, d.material_id, m.material_code, m.material_name,
               m.spec_model, m.unit, d.qty, d.unit_price, d.amount, d.del_flag,
               d.create_by, d.create_time, d.update_by, d.update_time, d.remark
        FROM pms_purchase_order_detail d
        LEFT JOIN wms_material m ON d.material_id = m.material_id
        WHERE d.order_id = #{orderId} AND d.del_flag = '0'
    </select>

    <!-- ========== 明细新增 ========== -->
    <insert id="insertPurchaseDetail" parameterType="PmsPurchaseOrderDetail">
        INSERT INTO pms_purchase_order_detail (order_id, material_id, qty, unit_price, amount,
            create_by, create_time, remark)
        VALUES (#{orderId}, #{materialId}, #{qty}, #{unitPrice}, #{amount},
            #{createBy}, sysdate(), #{remark})
    </insert>

    <!-- ========== 明细软删除 ========== -->
    <delete id="deleteDetailByOrderId" parameterType="Long">
        UPDATE pms_purchase_order_detail SET del_flag = '2' WHERE order_id = #{orderId}
    </delete>

</mapper>
```

**Mapper XML 关键约定：**

| 约定 | 说明 |
|------|------|
| `resultMap` | 完整映射所有字段（含 `BaseEntity` 字段） |
| `sql` 片段 | 提取公共查询列，用 `<include refid>` 引用 |
| 列表查询 | 固定 `del_flag = '0'` 过滤 + 动态 `<if>` 条件 |
| 列表排序 | 统一 `ORDER BY 主键 DESC` |
| 删除 | 统一软删除 `UPDATE SET del_flag = '2'` |
| 时间 | 新增/更新使用 `sysdate()` |
| 动态更新 | 使用 `<set>` + `<if>` |
| 批量删除 | 使用 `<foreach>` |
| 主子表 | 明细查询用 LEFT JOIN 关联物料/供应商等 |

### 2.6 编号规则（跨模块共享）

所有模块的编号生成统一使用 `ruoyi-mk` 模块的 `IMkNumberRuleService`。

**使用方式：**

```java
@Autowired
private IMkNumberRuleService mkNumberRuleService;

// 生成编号
String orderNo = mkNumberRuleService.generateNumber("pms_purchase");

// 带动态参数（如按物料类型生成不同前缀）
Map<String, String> params = new HashMap<>();
params.put("materialType", "0");
String materialCode = mkNumberRuleService.generateNumber("wms_material", params);
```

**`mk_number_rule` 表初始化：**

```sql
-- module 字段标记所属模块
INSERT INTO mk_number_rule (rule_code, module, rule_name, prefix, date_format,
    reset_type, seq_length, seq_start, step, current_seq, current_date_str,
    connector, status, create_by, create_time, remark)
SELECT 'pms_purchase', 'pms', '采购单号', 'CG', 'yyyyMMdd', '1', 5, 1, 1, 0, '', '',
       '0', 'admin', sysdate(), '采购单号，每日重置'
WHERE NOT EXISTS (SELECT 1 FROM mk_number_rule WHERE rule_code='pms_purchase');
```

**字段说明：**

| 字段 | 说明 | 示例 |
|------|------|------|
| `rule_code` | 规则编码（唯一） | `pms_purchase` |
| `module` | 所属模块 | `mk`/`dms`/`wms`/`pms` |
| `prefix` | 编号前缀 | `CG` |
| `date_format` | 日期格式 | `yyyyMMdd`（空则不含日期） |
| `reset_type` | 序号重置类型 | `0`不重置 / `1`按天 / `2`按月 / `3`按年 |
| `seq_length` | 序列号长度 | `5` |
| `connector` | 连接符 | 空 / `-` / `_` |

### 2.7 开放接口规范

对外接口统一放在 `Open{模块}Controller` 中，使用 `@Anonymous` 注解免登录，通过 `X-API-Key` 鉴权。

```java
package com.ruoyi.pms.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.*;
import com.ruoyi.common.annotation.Anonymous;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.pms.domain.PmsPurchaseOrder;
import com.ruoyi.pms.service.IPmsPurchaseOrderService;

/**
 * 采购管理(PMS) 开放接口
 * 路径前缀：/openapi/v1/pms
 * 鉴权方式：请求头 X-API-Key（由OpenApiInterceptor统一校验）
 *
 * @author ruoyi
 */
@Anonymous
@RestController
@RequestMapping("/openapi/v1/pms")
public class OpenPmsController extends BaseController
{
    @Autowired
    private IPmsPurchaseOrderService pmsPurchaseOrderService;

    /** 采购订单列表 */
    @GetMapping("/purchase/list")
    public TableDataInfo purchaseList(PmsPurchaseOrder query)
    {
        startPage();
        return getDataTable(pmsPurchaseOrderService.selectPurchaseOrderList(query));
    }

    /** 采购订单详情 */
    @GetMapping("/purchase/{orderId}")
    public AjaxResult purchaseById(@PathVariable Long orderId)
    {
        return AjaxResult.success(pmsPurchaseOrderService.selectPurchaseOrderById(orderId));
    }
}
```

### 2.8 Dashboard 统计规范

统计看板 Controller 独立，返回 VO 对象。

```java
@RestController
@RequestMapping("/pms/dashboard")
public class PmsDashboardController extends BaseController
{
    @Autowired
    private IPmsDashboardService pmsDashboardService;

    /** 概览统计 */
    @PreAuthorize("@ss.hasPermi('pms:report:view')")
    @GetMapping("/overview")
    public AjaxResult overview()
    {
        return AjaxResult.success(pmsDashboardService.selectOverview());
    }

    /** 采购月度趋势 */
    @PreAuthorize("@ss.hasPermi('pms:report:view')")
    @GetMapping("/trend")
    public AjaxResult trend()
    {
        return AjaxResult.success(pmsDashboardService.selectTrend());
    }

    /** 供应商采购排行 */
    @PreAuthorize("@ss.hasPermi('pms:report:view')")
    @GetMapping("/supplierRanking")
    public AjaxResult supplierRanking()
    {
        return AjaxResult.success(pmsDashboardService.selectSupplierRanking());
    }
}
```

统计 VO 放在 `domain/vo/` 目录，继承 `BaseEntity`：

```java
public class PmsDashboardVO extends BaseEntity
{
    private String name;          // 分类名称
    private String code;          // 分类编码
    private Integer count;        // 数量
    private BigDecimal amount;    // 金额
    private String date;          // 日期（趋势统计用）
    // ...
}
```

### 2.9 定时任务规范

定时任务类放在 `task/` 目录，使用 Quartz 调度。

```java
package com.ruoyi.pms.task;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.pms.service.IPmsPurchaseOrderService;

/**
 * 采购定时任务
 *
 * 调用方式：在Quartz定时任务中配置
 * - Bean名称: pmsPurchaseTask
 * - 方法: checkOverdueOrders
 * - cron表达式建议: 0 0 8 * * ? （每天早上8点执行）
 *
 * @author ruoyi
 */
@Component("pmsPurchaseTask")
public class PmsPurchaseTask
{
    private static final Logger log = LoggerFactory.getLogger(PmsPurchaseTask.class);

    @Autowired
    private IPmsPurchaseOrderService pmsPurchaseOrderService;

    /**
     * 检查并标记逾期采购订单
     */
    public void checkOverdueOrders()
    {
        int count = pmsPurchaseOrderService.checkOverdueOrders();
        if (count > 0)
        {
            log.warn("采购逾期检查完成，共发现{}条逾期订单", count);
        }
        else
        {
            log.info("采购逾期检查完成，无逾期订单");
        }
    }
}
```

**定时任务约定：**

| 约定 | 说明 |
|------|------|
| `@Component("xxxTask")` | Bean 名称须与 Quartz 配置一致 |
| 日志 | 使用 SLF4J `Logger`，有数据用 `warn`，无数据用 `info` |
| 方法名 | 在 Quartz 定时任务管理中配置对应方法名 |

---

## 三、数据库规范

### 3.1 建表规范

```sql
CREATE TABLE pms_purchase_order (
    order_id        BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '采购订单ID',
    order_no        VARCHAR(32)   NOT NULL                 COMMENT '采购单号',
    supplier_id     BIGINT                                 COMMENT '供应商ID',
    supplier_name   VARCHAR(200)                           COMMENT '供应商名称（冗余）',
    warehouse_id    BIGINT                                 COMMENT '目标仓库ID',
    status          VARCHAR(10)   DEFAULT '0'              COMMENT '状态（0草稿 1待审批 2已审批 3已下单 4已到货 5已入库 6已作废）',
    purchase_date   DATE                                   COMMENT '采购日期',
    complete_date   DATETIME                               COMMENT '实际完成日期',
    total_amount    DECIMAL(14,2) DEFAULT 0                COMMENT '总金额',
    user_id         BIGINT                                 COMMENT '采购员ID',
    dept_id         BIGINT                                 COMMENT '部门ID',
    del_flag        CHAR(1)       DEFAULT '0'              COMMENT '删除标志（0存在 2删除）',
    create_by       VARCHAR(64)   DEFAULT ''               COMMENT '创建者',
    create_time     DATETIME                               COMMENT '创建时间',
    update_by       VARCHAR(64)   DEFAULT ''               COMMENT '更新者',
    update_time     DATETIME                               COMMENT '更新时间',
    remark          VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (order_id),
    UNIQUE KEY uk_order_no (order_no),
    KEY idx_supplier (supplier_id),
    KEY idx_status (status),
    KEY idx_user (user_id),
    KEY idx_purchase_date (purchase_date)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='采购订单表';
```

**建表关键约定：**

| 约定 | 说明 |
|------|------|
| 表前缀 | `pms_`（采购）/ `dms_`（设备）/ `wms_`（仓库）/ `mk_`（营销） |
| 命名 | 下划线命名法 |
| 主键 | `BIGINT AUTO_INCREMENT`，命名 `xxx_id` |
| 引擎 | `InnoDB` |
| 字符集 | `utf8mb4` + **显式声明排序规则 `COLLATE=utf8mb4_general_ci`（强制）** |
| 金额 | `DECIMAL(14,2)` |
| 物料单价/数量 | `DECIMAL(14,2)`，统一保留 2 位小数 |
| 税率 | `DECIMAL(5,2)` |
| 状态字段 | `VARCHAR(10)` 或 `CHAR(1)`，存储字典值 |
| 软删除 | `del_flag CHAR(1) DEFAULT '0'`（`'0'`=存在，`'2'`=删除） |
| 固定尾部字段 | `del_flag`、`create_by`、`create_time`、`update_by`、`update_time`、`remark` |
| 唯一索引 | `uk_` 前缀 |
| 普通索引 | `idx_` 前缀 |
| 冗余字段 | 关联名称冗余存储（如 `supplier_name`），避免频繁 JOIN |
| 注释 | 每个字段加 `COMMENT`，枚举值在注释中列出 |

### 3.2 明细子表规范

```sql
CREATE TABLE pms_purchase_order_detail (
    detail_id       BIGINT        NOT NULL AUTO_INCREMENT  COMMENT '明细ID',
    order_id        BIGINT        NOT NULL                 COMMENT '采购订单ID',
    material_id     BIGINT                                 COMMENT '物料ID',
    qty             DECIMAL(14,2)                          COMMENT '采购数量',
    unit_price      DECIMAL(14,2)                          COMMENT '单价',
    amount          DECIMAL(14,2)                          COMMENT '金额',
    del_flag        CHAR(1)       DEFAULT '0'              COMMENT '删除标志',
    create_by       VARCHAR(64)   DEFAULT ''               COMMENT '创建者',
    create_time     DATETIME                               COMMENT '创建时间',
    update_by       VARCHAR(64)   DEFAULT ''               COMMENT '更新者',
    update_time     DATETIME                               COMMENT '更新时间',
    remark          VARCHAR(500)                           COMMENT '备注',
    PRIMARY KEY (detail_id),
    KEY idx_order (order_id),
    KEY idx_material (material_id)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COMMENT='采购订单明细表';
```

### 3.3 字典数据规范

状态/类型字段用字典管理，字典类型前缀与模块一致：

```sql
-- 字典类型
INSERT INTO sys_dict_type (dict_name, dict_type, status, create_by, create_time, remark)
VALUES ('采购订单状态', 'pms_purchase_status', '0', 'admin', sysdate(), '采购订单状态列表');

-- 字典数据
INSERT INTO sys_dict_data (dict_sort, dict_label, dict_value, dict_type, css_class, list_class, is_default, status, create_by, create_time, remark) VALUES
(1, '草稿',   '0', 'pms_purchase_status', '', 'info',    'Y', '0', 'admin', sysdate(), ''),
(2, '待审批', '1', 'pms_purchase_status', '', 'warning', 'N', '0', 'admin', sysdate(), ''),
(3, '已审批', '2', 'pms_purchase_status', '', 'primary', 'N', '0', 'admin', sysdate(), ''),
(4, '已下单', '3', 'pms_purchase_status', '', 'success', 'N', '0', 'admin', sysdate(), ''),
(5, '已到货', '4', 'pms_purchase_status', '', 'success', 'N', '0', 'admin', sysdate(), ''),
(6, '已入库', '5', 'pms_purchase_status', '', 'success', 'N', '0', 'admin', sysdate(), ''),
(7, '已作废', '6', 'pms_purchase_status', '', 'danger',  'N', '0', 'admin', sysdate(), '');
```

**字典 `list_class` 色彩约定：**

| 语义 | `list_class` | 色值 | 适用场景 |
|------|-------------|------|----------|
| 草稿/初始 | `info` | 灰色 | 未提交状态 |
| 待处理 | `warning` | 橙色 | 待审批、待收货 |
| 进行中 | `primary` | 蓝色 | 已审批、已下单 |
| 完成 | `success` | 绿色 | 已到货、已入库、已完成 |
| 作废/驳回 | `danger` | 红色 | 已作废、已驳回 |

### 3.3.1 字段注释字典标注规范（强制，2026-09-18 新增）

### 适用范围
所有业务表的状态/类型/级别/优先级等代码值字段（使用 `sys_dict_data` 字典管理的列），以及建表 SQL 脚本与后续表结构变更。

### 强制规则
1. **注释必须显式声明字典类型**，格式统一为：`中文名（字典 dict_type）`。这是 AI 智能查询（NL2Query）自动识别并翻译结果代码值的依据，也便于 AI 生成正确的 WHERE 条件。
2. **标准示例**（与既有 65+ 列保持一致）：

```sql
COMMENT '工单状态（字典 dms_order_status）'
COMMENT '工单类型（字典 dms_order_type）'
COMMENT '优先级（字典 dms_priority）'
```

3. **建表时的完整写法**：

```sql
CREATE TABLE xxx (
    status      VARCHAR(10)  DEFAULT '0'  COMMENT '状态（字典 pms_purchase_status）',
    order_type  VARCHAR(10)  DEFAULT '0'  COMMENT '订单类型（字典 pms_order_type）'
)
```

4. **禁止只写裸注释**：`COMMENT '状态'`、`COMMENT '类型'` 属于漏标（存量已清理回填 67 列），新增表一律不允许。
5. **内联枚举注释仅作兜底**：`COMMENT 'SLA超时状态(0正常 1响应超时 2处理超时)'` 这类写法可被智能查询解析，但要求至少 2 组「代码+名称」且代码唯一；能用字典时必须用字典标注，内联枚举仅限无字典的简单布尔语义字段。
6. **漏标兜底机制**（智能查询内置，不作为漏标理由）：注释漏标时，按 `表名_列名`、`前缀_去下划线中段_列名`、`前缀_列名` 顺序推导字典类型，且仅当字典 100% 覆盖结果取值时才翻译。依赖兜底存在误判风险，显式标注优先级最高、最可靠。
7. **字典翻译行为约定**：智能查询结果返回后自动把命中的代码值替换为字典 `dict_label`；AI 已翻译的值不会被二次改动；数值/金额/名称类列不会被误译。

### 参考实现
- 翻译引擎：`ruoyi-ai/src/main/java/com/ruoyi/ai/service/impl/AiNlQueryServiceImpl.java`（getColDictCache / translateDictValues）
- 标准标注样例：`dms_work_order.order_status`（工单状态）、`pms_purchase_order.status`（采购状态）

### 3.4 菜单权限规范

```sql
-- 一级菜单（M=目录）
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, route_name,
    is_frame, is_cache, menu_type, visible, status, icon, create_by, create_time)
VALUES ('采购管理', 0, 50, '/pms', NULL, '', 1, 0, 'M', '0', '0', 'shopping', 'admin', sysdate());

-- 假设获取到一级菜单ID
SET @parentId = LAST_INSERT_ID();

-- 二级菜单（C=菜单）
INSERT INTO sys_menu (menu_name, parent_id, order_num, path, component, route_name,
    is_frame, is_cache, menu_type, visible, status, perms, icon, create_by, create_time)
VALUES ('采购订单', @parentId, 1, 'purchase', 'pms/purchase/index', 'PmsPurchase',
    1, 0, 'C', '0', '0', 'pms:purchase:list', 'list', 'admin', sysdate());

-- 三级按钮权限（F=按钮）
SET @menuId = LAST_INSERT_ID();

INSERT INTO sys_menu (menu_name, parent_id, order_num, path, menu_type, visible, status, perms, create_by, create_time) VALUES
('采购查询', @menuId, 1, '', 'F', '0', '0', 'pms:purchase:query',  'admin', sysdate()),
('采购新增', @menuId, 2, '', 'F', '0', '0', 'pms:purchase:add',    'admin', sysdate()),
('采购修改', @menuId, 3, '', 'F', '0', '0', 'pms:purchase:edit',   'admin', sysdate()),
('采购删除', @menuId, 4, '', 'F', '0', '0', 'pms:purchase:remove', 'admin', sysdate()),
('采购导出', @menuId, 5, '', 'F', '0', '0', 'pms:purchase:export', 'admin', sysdate()),
('采购审批', @menuId, 6, '', 'F', '0', '0', 'pms:purchase:approve','admin', sysdate());

-- 给admin角色分配权限
INSERT INTO sys_role_menu (role_id, menu_id)
SELECT 1, menu_id FROM sys_menu WHERE perms LIKE 'pms:%'
AND menu_id NOT IN (SELECT menu_id FROM sys_role_menu WHERE role_id=1);
```

**菜单权限命名约定：**

| 约定 | 格式 | 示例 |
|------|------|------|
| 菜单路径 | `/模块/子模块` | `/pms/purchase` |
| 组件路径 | `模块/子模块/index` | `pms/purchase/index` |
| 路由名称 | `Pms` + 大驼峰 | `PmsPurchase` |
| 权限标识 | `模块:子模块:操作` | `pms:purchase:list` |
| 标准按钮 | `query`/`add`/`edit`/`remove`/`export` | — |
| 业务按钮 | 按业务命名 | `pms:purchase:approve` |

---

### 3.5 数据权限规范（**强制**）

> 数据权限决定「同一个功能能看到哪些范围的数据」，与菜单权限（能不能用）互补。已全平台接入：框架自动填充归属 + 列表查询 `@DataScope`。本节要求对**所有新表/新查询强制生效**。

#### 3.5.1 数据分类声明（新表设计必填）

每张新业务表必须在设计时声明数据权限类别：

| 类别 | 含义 | 要求 |
|------|------|------|
| 事务单据/记录 | 工单、订单、审批、请假等 | **必须**带 `dept_id`；业务上有负责人的再加 `owner_user_id` |
| 人员归属型 | 客户、线索、隐患等 | **必须**带 `dept_id` + `user_id`（负责人） |
| 主数据/共享资源 | 物料、BOM、仓库、工艺、字典 | 豁免，不加归属字段，设计文档注明「共享」 |
| 统计/追溯/日志 | 快照、批次追溯、审计日志 | 豁免，随主表权限 |

已确认的业务豁免：**薪酬数据**（菜单权限+功能授权控制，员工仅看本人）、**安全一企一档企业档案**（单一企业，全公司共享）。

#### 3.5.2 归属字段与自动填充

- `dept_id bigint`：归属部门，取当前登录人 `SecurityUtils.getDeptId()`。
- **禁止在 Controller/Service 手写填充**：框架切面 `BizDeptFillAspect` 对 `*ServiceImpl.insert*(...)` 自动填充（仅 deptId 为空时；分配/转移等显式赋值不受影响）。
- 归属 ≠ 创建人部门的业务（如工单按设备所属车间），在 Service 中显式 `setDeptId(业务部门)` 覆盖默认值；用户不参与选择部门。
- 表单交互口径：默认不选不显示；需展示时用 `disabled` 只读框；「替别人建/指定负责人」用 UserPicker（选人联动带出部门）。

#### 3.5.3 查询接入（列表强制）

1. Service 列表方法加注解，别名 = 该表在 SQL 中的引用名：
```java
@DataScope(deptAlias = "t")                    // 表有别名
@DataScope(deptAlias = "pms_purchase_order")   // 无别名时用表名
@DataScope(userAlias = "c")                    // 仅本人过滤（表必须有 user_id 列）
public List<Xxx> selectXxxList(Xxx query) { ... }
```
2. Mapper 列表 `<select>` 的 `</where>` 前追加一行：
```xml
<if test="params.dataScope != null and params.dataScope != ''"> AND ${params.dataScope}</if>
```
3. **前置校验**：别名引用的列必须真实存在（`dept_id`/`user_id`），否则运行时 SQL 报错；字段名不符（如 `owner_user_id`）禁止硬套 `userAlias`，走业务参数过滤。
4. **越权防护**：修改/删除/详情/审批接口必须校验归属（非全量权限角色只能操作本范围数据），不能只靠列表隐藏。
5. 内部调用（定时任务、跨 Service 统计）直连 Mapper 不经过注解的，行为不受影响；经 Service 列表方法的统计会随权限过滤，属预期。

#### 3.5.4 已接入清单与豁免清单（维护要求）

> **实施状态（2026-09-13）**：P0（22 处已有字段查询）与 P1（47 张表加列+触发器自动归属+回填+查询接入）均已上线并 API 实测通过（P0：线索 3/45、采购订单 3/14、请假 1/4；P1：mms 工单 dstest 1/admin 52，47 接口冒烟全 200）。

- 已接入：mk 客户/线索/商机/订单/合同/活动/跟进、pms 采购四单/合同/报价/收货/发票/退货、qms NCR/MR/客诉/检验任务/审核计划/CAPA/文档/量具/审核项、hr 考勤假勤/员工档案/转正/调动/入职/合同/证照/体检/计件/社保、wms 出入库/移库/盘点/波次、mms 工单/异常/停机/质检/领退料/委外/完工入库/报工/派工/排产/MPS/需求/齐套、safety 隐患/巡检任务/员工档案/风险点/事故/演练/应急预案/应急物资/培训记录/培训计划/整改。
- 豁免（已确认）：薪酬数据（菜单权限+本人数据）、安全一企一档企业档案、主数据/统计/追溯类。
- 遗留专项：MkContact 公海（owner_user_id 字段名不匹配，需单独方案）、P2 仓库按 warehouseId / 设备工单按设备所属车间过滤设计。
- 方案/进度文档一律放 `doc/plans/`，本目录只保留规范。

---

## 四、前端代码规范

### 4.1 API 层规范

文件路径：`src/api/{模块}/{子模块}.js`

```js
import request from '@/utils/request'

// 查询列表
export function listPurchase(query) {
  return request({
    url: '/pms/purchase/list',
    method: 'get',
    params: query
  })
}

// 查询详情
export function getPurchase(orderId) {
  return request({
    url: '/pms/purchase/' + orderId,
    method: 'get'
  })
}

// 新增
export function addPurchase(data) {
  return request({
    url: '/pms/purchase',
    method: 'post',
    data: data
  })
}

// 修改
export function updatePurchase(data) {
  return request({
    url: '/pms/purchase',
    method: 'put',
    data: data
  })
}

// 删除
export function delPurchase(orderId) {
  return request({
    url: '/pms/purchase/' + orderId,
    method: 'delete'
  })
}

// 提交审批
export function submitPurchase(orderId) {
  return request({
    url: '/pms/purchase/submit/' + orderId,
    method: 'put'
  })
}

// 审批
export function approvePurchase(orderId, opinion) {
  return request({
    url: '/pms/purchase/approve/' + orderId,
    method: 'put',
    params: { opinion }
  })
}
```

**API 命名约定：**

| 函数 | 命名 | HTTP |
|------|------|------|
| 列表 | `list{Entity}` | GET |
| 详情 | `get{Entity}` | GET |
| 新增 | `add{Entity}` | POST |
| 修改 | `update{Entity}` | PUT |
| 删除 | `del{Entity}` | DELETE |
| 业务操作 | `{动词}{Entity}` | PUT/POST |

### 4.2 页面结构规范

文件路径：`src/views/{模块}/{子模块}/index.vue`

**标准页面骨架：**

```vue
<template>
  <div class="app-container">
    <!-- ===== 1. 搜索表单 ===== -->
    <el-form :model="queryParams" ref="queryRef" :inline="true" v-show="showSearch">
      <el-form-item label="单号" prop="orderNo">
        <el-input v-model="queryParams.orderNo" placeholder="请输入" clearable
          style="width: 200px" @keyup.enter="handleQuery" />
      </el-form-item>
      <el-form-item label="状态" prop="status">
        <el-select v-model="queryParams.status" placeholder="请选择" clearable style="width: 200px">
          <el-option v-for="d in pms_purchase_status" :key="d.value" :label="d.label" :value="d.value" />
        </el-select>
      </el-form-item>
      <el-form-item>
        <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
        <el-button icon="Refresh" @click="resetQuery">重置</el-button>
      </el-form-item>
    </el-form>

    <!-- ===== 2. 工具栏 ===== -->
    <el-row :gutter="10" class="mb8">
      <el-col :span="1.5">
        <el-button type="primary" plain icon="Plus" @click="handleAdd" v-hasPermi="['pms:purchase:add']">新增</el-button>
      </el-col>
      <el-col :span="1.5">
        <el-button type="success" plain icon="Edit" :disabled="single" @click="handleUpdate" v-hasPermi="['pms:purchase:edit']">修改</el-button>
      </el-col>
      <el-col :span="1.5">
        <el-button type="danger" plain icon="Delete" :disabled="multiple" @click="handleDelete" v-hasPermi="['pms:purchase:remove']">删除</el-button>
      </el-col>
      <el-col :span="1.5">
        <el-button type="warning" plain icon="Download" @click="handleExport" v-hasPermi="['pms:purchase:export']">导出</el-button>
      </el-col>
      <right-toolbar v-model:showSearch="showSearch" @queryTable="getList"></right-toolbar>
    </el-row>

    <!-- ===== 3. 表格（列宽拖拽持久化） ===== -->
    <el-table ref="tableRef" border v-loading="loading" :data="list"
      @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd" @sort-change="handleSortChange">
      <el-table-column type="selection" width="55" align="center" />
      <el-table-column label="采购单号" prop="orderNo" :width="colWidth('orderNo', 160)" resizable />
      <el-table-column label="供应商" prop="supplierName" show-overflow-tooltip />
      <el-table-column label="状态" prop="status" :width="colWidth('status', 100)" resizable align="center">
        <template #default="scope">
          <dict-tag :options="pms_purchase_status" :value="scope.row.status" />
        </template>
      </el-table-column>
      <el-table-column label="总金额" prop="totalAmount" :width="colWidth('totalAmount', 120)" resizable align="right">
        <template #default="scope">￥{{ formatAmount(scope.row.totalAmount) }}</template>
      </el-table-column>
      <el-table-column label="操作" width="200" align="center" fixed="right">
        <template #default="scope">
          <el-button link type="primary" icon="View" @click="handleDetail(scope.row)">详情</el-button>
          <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)"
            v-hasPermi="['pms:purchase:edit']" v-if="scope.row.status === '0'">修改</el-button>
          <el-button link type="primary" icon="Promotion" @click="handleSubmit(scope.row)"
            v-hasPermi="['pms:purchase:edit']" v-if="scope.row.status === '0'">提交</el-button>
          <el-button link type="danger" icon="Delete" @click="handleDelete(scope.row)"
            v-hasPermi="['pms:purchase:remove']">删除</el-button>
        </template>
      </el-table-column>
    </el-table>

    <!-- ===== 4. 分页 ===== -->
    <pagination v-show="total > 0" :total="total"
      v-model:page="queryParams.pageNum" v-model:limit="queryParams.pageSize"
      @pagination="getList" />

    <!-- ===== 5. 新增/修改对话框（卡片式表单） ===== -->
    <el-dialog v-model="open" width="1080px" append-to-body draggable class="rd-dialog">
      <template #header>
        <div class="rd-detail-header">
          <div class="rd-detail-header-icon">
            <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor"
              stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
              <!-- 业务图标 SVG -->
            </svg>
          </div>
          <span class="rd-detail-header-title">{{ title }}</span>
          <div class="rd-detail-header-sub" v-if="form.orderNo">
            <span class="rd-detail-header-divider"></span>
            <span class="rd-detail-header-no">编号：{{ form.orderNo }}</span>
          </div>
        </div>
      </template>
      <el-form ref="purchaseRef" :model="form" :rules="rules" label-width="100px">
        <section class="rd-card">
          <div class="rd-card-header" @click="toggleCard('basic')">
            <div class="rd-card-title">
              <span class="rd-card-icon"><!-- SVG 18x18 --></span>
              基本信息
            </div>
            <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.basic }">
              <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor"
                stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
                <polyline points="18 15 12 9 6 15"/>
              </svg>
            </button>
          </div>
          <div class="rd-card-body" v-show="!collapsedCards.basic">
            <el-row :gutter="16">
              <el-col :span="8">
                <el-form-item label="采购单号" prop="orderNo">
                  <el-input v-model="form.orderNo" placeholder="自动生成" disabled />
                </el-form-item>
              </el-col>
              <!-- 其他字段... -->
            </el-row>
          </div>
        </section>
      </el-form>
      <template #footer>
        <el-button type="primary" @click="submitForm">确 定</el-button>
        <el-button @click="cancel">取 消</el-button>
      </template>
    </el-dialog>

    <!-- ===== 6. 详情对话框 ===== -->
    <el-dialog v-model="detailOpen" width="1080px" append-to-body draggable class="rd-dialog">
      <!-- 详情卡片式展示，使用 rd-card / rd-grid / rd-item -->
    </el-dialog>

    <!-- ===== 7. 人员/部门选择弹框 ===== -->
    <user-picker ref="userPickerRef" title="选择采购员" @confirm="onUserPickerConfirm" />
  </div>
</template>

<script setup name="PmsPurchase">
import { listPurchase, getPurchase, addPurchase, updatePurchase, delPurchase, submitPurchase } from '@/api/pms/purchase'
import { useColumnResize } from '@/composables/useColumnResize'
import { useDetailCard, formatAmount } from '@/composables/useDetailCard'

// 卡片折叠
const { collapsedCards, toggleCard } = useDetailCard(['basic', 'detail', 'dBasic', 'dDetail'])
// 表格列宽持久化
const { proxy } = getCurrentInstance()
const { colWidth, onHeaderDragEnd, tableRef, applySavedWidths } = useColumnResize('pms_purchase_index')
// 字典
const { pms_purchase_status } = proxy.useDict('pms_purchase_status')

// 响应式状态
const list = ref([])
const open = ref(false)
const loading = ref(true)
const showSearch = ref(true)
const ids = ref([])
const single = ref(true)
const multiple = ref(true)
const total = ref(0)
const title = ref('')
const detailOpen = ref(false)
const detailData = ref({})

// 表单与查询
const data = reactive({
  form: {},
  queryParams: { pageNum: 1, pageSize: 10, orderNo: undefined, status: undefined, params: {} },
  rules: {
    supplierId: [{ required: true, message: '供应商不能为空', trigger: 'change' }],
    purchaseDate: [{ required: true, message: '采购日期不能为空', trigger: 'change' }]
  }
})
const { queryParams, form, rules } = toRefs(data)

// ===== 方法 =====
function getList() {
  loading.value = true
  listPurchase(queryParams.value).then(res => {
    list.value = res.rows
    total.value = res.total
    loading.value = false
  })
}

function handleQuery() { queryParams.value.pageNum = 1; getList() }
function resetQuery() { proxy.resetForm('queryRef'); queryParams.value.params = {}; handleQuery() }
function handleSortChange(column) { if (column.prop && column.order) { queryParams.value.params.orderByColumn = column.prop; queryParams.value.params.isAsc = column.order === 'ascending' ? 'asc' : 'desc' } else { queryParams.value.params.orderByColumn = undefined; queryParams.value.params.isAsc = undefined }; getList() }
function handleSelectionChange(sel) { ids.value = sel.map(i => i.orderId); single.value = sel.length !== 1; multiple.value = !sel.length }

function reset() {
  form.value = { orderNo: undefined, supplierId: undefined, status: '0', remark: undefined, detailList: [] }
  proxy.resetForm('purchaseRef')
}
function handleAdd() { reset(); open.value = true; title.value = '添加采购订单' }
function handleUpdate(row) { reset(); getPurchase(row.orderId).then(res => { form.value = res.data; open.value = true; title.value = '修改采购订单' }) }
function handleDetail(row) { getPurchase(row.orderId).then(res => { detailData.value = res.data; detailOpen.value = true }) }

function submitForm() {
  proxy.$refs['purchaseRef'].validate(v => {
    if (v) {
      if (form.value.orderId != null) {
        updatePurchase(form.value).then(() => { proxy.$modal.msgSuccess('修改成功'); open.value = false; getList() })
      } else {
        addPurchase(form.value).then(() => { proxy.$modal.msgSuccess('新增成功'); open.value = false; getList() })
      }
    }
  })
}

function handleDelete(row) {
  const orderIds = row.orderId || ids.value
  proxy.$modal.confirm('确认删除？').then(() => delPurchase(orderIds)).then(() => {
    getList(); proxy.$modal.msgSuccess('删除成功')
  }).catch(() => {})
}

function handleSubmit(row) {
  proxy.$modal.confirm('确认提交采购单「' + row.orderNo + '」？').then(() => submitPurchase(row.orderId)).then(() => {
    getList(); proxy.$modal.msgSuccess('提交成功')
  }).catch(() => {})
}

function handleExport() {
  // 导出时必须同步携带所有筛选条件，包括 dateRange 日期范围
  // 使用 proxy.addDateRange 将日期范围合并到 queryParams.params 中，与 getList 保持一致
  proxy.download('pms/purchase/export', { ...proxy.addDateRange(queryParams.value, dateRange.value, 'CreateTime') }, `purchase_${new Date().getTime()}.xlsx`)
}
function cancel() { open.value = false; reset() }

// ===== 初始化 =====
getList()

// keep-alive 缓存页面刷新
onActivated(() => { getList() })
</script>
```

### 4.3 前端关键约定

| 约定 | 说明 | 示例 |
|------|------|------|
| `<script setup name="PmsXxx">` | 组件名须与路由 `route_name` 一致 | `name="PmsPurchase"` |
| `proxy.useDict(...)` | 字典数据加载 | `const { pms_purchase_status } = proxy.useDict('pms_purchase_status')` |
| `proxy.$modal.msgSuccess/msgError/confirm` | 统一消息提示 | — |
| `proxy.download(url, params, filename)` | 统一导出，**必须同步携带所有筛选条件**（含 `dateRange`），Chrome 兼容（详见 4.3.7） | `proxy.download(url, { ...proxy.addDateRange(queryParams.value, dateRange.value) }, ...)` |
| `v-hasPermi="['pms:xxx:add']"` | 权限指令 | — |
| `useColumnResize('pms_xxx_index')` | 表格列宽拖拽持久化 | `storageKey` 按页面隔离 |
| `useDetailCard(['basic', 'detail'])` | 卡片折叠状态管理 | — |
| `formatAmount(val)` | 金额千分位格式化（展示时需加 `￥` 前缀） | `￥{{ formatAmount(form.amount) }}` |
| `dict-tag` | 状态/类型字典标签展示 | `<dict-tag :options="dict" :value="row.status" />` |
| `onActivated(() => { getList() })` | keep-alive 缓存页面刷新 | — |
| 列宽绑定 | `:width="colWidth('prop', 120)"` + `resizable` | — |
| 操作按钮 | `link type="primary"` + 图标 | — |
| 按钮条件显示 | `v-if="scope.row.status === '0'"` | 按状态控制 |
| 金额列 | `align="right"` + `￥` + `formatAmount` | 列表、详情、弹窗统一带 `￥` 前缀 |
| 数量/单价输入 | `el-input-number` 统一 `:precision="2"` | 物料相关单价和数量一律保留两位小数 |
| 数量列展示 | `align="right"` + `formatAmount` | 详情页数量也用 `formatAmount` 格式化 |
| 高级查询按钮 | `el-button type="info" plain :icon="showAdvanced ? 'ArrowUp' : 'ArrowDown'" @click="toggleAdvanced"` | 默认3~5个字段 + 展开式高级查询（详见 4.3.2） |
| 列排序 | `sortable="custom" :sort-orders="['descending', 'ascending']"` + `@sort-change` | 重要字段可排序（详见 4.3.3） |

### 4.3.1 列表页列宽规范

列表页表格**每列字段必须有足够宽度，确保内容完整显示**，特别是前几列通常是编号、名称等重要信息，严禁内容被截断或省略。

**核心原则：**

1. **重要字段优先展示**：前几列通常是单号、编号、名称等核心字段，必须给足宽度
2. **内容不被截断**：文字内容较长的列（如名称、地址）使用 `show-overflow-tooltip` 或 `min-width` 自适应
3. **固定宽度列**：状态、日期、数量、金额等短内容列设固定 `width`，搭配 `colWidth` 持久化
4. **选择列固定**：`type="selection"` 列 `width="55"`
5. **序号列必填**：所有查询列表页面**必须**在 `type="selection"` 之后、业务字段之前添加序号列 `type="index" label="序号" width="85" align="center"`，宽度 85px 确保文字完整展开，用于展示行号，方便用户定位和引用数据

**列宽设置策略：**

| 列类型 | 设置方式 | 示例 |
|--------|----------|------|
| 选择列 | `type="selection"` + `width="55"` | — |
| 序号列 | `type="index" label="序号" width="85" align="center"` | 行号，**所有列表页必须** |
| 编号/单号（前几列重要字段） | `:width="colWidth('orderNo', 160)"` + `resizable` | 采购单号、设备编号 |
| 名称类（内容长度不定） | `show-overflow-tooltip` 不设 `width`，或 `min-width="200"` | 供应商名称、客户名称、设备名称 |
| 状态/类型 | `:width="colWidth('status', 100)"` + `resizable` + `align="center"` | 订单状态、设备等级 |
| 日期 | `:width="colWidth('date', 120)"` + `resizable` + `align="center"` | 创建时间、采购日期 |
| 数量/金额 | `:width="colWidth('amount', 120)"` + `resizable` + `align="right"` | 总金额、总数量 |
| 短文本 | `:width="colWidth('xxx', 80~100)"` + `resizable` | 负责人、单位 |
| 选择列 | `type="selection"` + `width="55"` | — |

**标准列宽参考值：**

| 内容类型 | 建议最小宽度 | 说明 |
|----------|-------------|------|
| 编号/单号 | 150~160px | 如 `CG2026072600001` 需完整显示 |
| 名称类 | 200px+ 或自适应 | 供应商名称、客户名称可能很长 |
| 日期时间 | 160px | `yyyy-MM-dd HH:mm:ss` 完整显示 |
| 纯日期 | 120px | `yyyy-MM-dd` 完整显示 |
| 状态标签 | 100px | 含 dict-tag 标签 |
| 金额 | 120px | 千分位金额 `￥1,234,567.89` |
| 数量 | 100px | 小数位数量 |
| 短文本 | 80~100px | 人名、单位 |

**正确示例：**

```html
<el-table ref="tableRef" border v-loading="loading" :data="list"
  @selection-change="handleSelectionChange" @header-dragend="onHeaderDragEnd">
<!-- 选择列 -->
   <el-table-column type="selection" width="55" align="center" />
<!-- 序号列（所有列表页必须，宽度85px确保文字完整展开） -->
<el-table-column type="index" label="序号" width="85" align="center" />
   <!-- 前几列：重要编号字段，给足宽度 -->
   <el-table-column label="采购单号" prop="orderNo"
  <!-- 名称类：内容可能较长，不设 width，自适应展开 + hover 显示完整内容 -->
  <el-table-column label="供应商" prop="supplierName" show-overflow-tooltip />
  <!-- 状态：固定宽度，居中 -->
  <el-table-column label="状态" prop="status" :width="colWidth('status', 100)" resizable align="center">
    <template #default="scope"><dict-tag :options="pms_purchase_status" :value="scope.row.status" /></template>
  </el-table-column>
  <!-- 金额：固定宽度，右对齐，带￥前缀 -->
  <el-table-column label="总金额" prop="totalAmount" :width="colWidth('totalAmount', 120)" resizable align="right">
    <template #default="scope">￥{{ formatAmount(scope.row.totalAmount) }}</template>
  </el-table-column>
  <!-- 日期：固定宽度，居中 -->
  <el-table-column label="采购日期" prop="purchaseDate" :width="colWidth('purchaseDate', 120)" resizable align="center" />
  <el-table-column label="操作" align="center">
    <template #default="scope">
      <el-button link type="primary" icon="View" @click="handleDetail(scope.row)">详情</el-button>
      <el-button link type="primary" icon="Edit" @click="handleUpdate(scope.row)"
        v-hasPermi="['pms:purchase:edit']" v-if="scope.row.status === '0'">修改</el-button>
    </template>
  </el-table-column>
</el-table>
```

**常见问题与禁止项：**

| 问题 | 禁止 | 正确 |
|------|------|------|
| 编号被截断 | `width="80"` 导致 `CG2026072600001` 显示不全 | `width="160"` 或更宽 |
| 名称被截断 | 设固定窄宽度且无 `show-overflow-tooltip` | 用 `show-overflow-tooltip` 或 `min-width` |
| 所有列都设固定宽度 | 表格内容挤压，横向滚动过多 | 至少留一列自适应（名称类） |

### 4.3.2 高级查询规范

所有查询列表页面**必须**实现「高级查询」功能。默认搜索区域只展示 3~5 个最常用关键字段，点击「更多」按钮后在**原位展开**高级查询条件（非弹窗、非抽屉），列出列表中所有可查询字段。

**核心原则：**

1. **默认简洁**：顶部搜索区域只放 3~5 个高频查询字段（如单号、状态、日期范围），保持页面整洁
2. **展开/折叠**：点击「更多」按钮后，高级条件以 `v-show="showAdvanced"` 方式在搜索表单内联展开，**不弹窗、不遮挡列表**，用户可边看列表边筛选
3. **字段类型匹配**：高级查询中的字段控件类型须与列表列数据类型匹配（日期列用日期选择器、状态列用字典下拉、金额列用数值范围等）
4. **统一 queryParams**：所有查询条件（常用 + 高级）统一放在 `queryParams` 中，不再需要单独的 `advancedQuery` 对象，简化数据流
5. **搜索后自动收起**：点击搜索后 `showAdvanced = false` 自动折叠高级条件，保持界面简洁

**完整模板示例（默认搜索 + 展开式高级条件）：**

```html
<!-- ===== 搜索表单（inline 模式，常用 + 高级条件统一管理） ===== -->
<el-form :model="queryParams" ref="queryRef" :inline="true" v-show="showSearch">
  <!-- ===== 常用条件（始终显示） ===== -->
  <el-form-item label="单号" prop="orderNo">
    <el-input v-model="queryParams.orderNo" placeholder="请输入" clearable
      style="width: 200px" @keyup.enter="handleQuery" />
  </el-form-item>
  <el-form-item label="状态" prop="status">
    <el-select v-model="queryParams.status" placeholder="全部" clearable style="width: 160px">
      <el-option v-for="d in pms_purchase_status" :key="d.value" :label="d.label" :value="d.value" />
    </el-select>
  </el-form-item>

  <!-- ===== 高级条件（点击「更多」展开，v-show 控制） ===== -->
  <el-form-item label="供应商" prop="supplierName" v-show="showAdvanced">
    <el-input v-model="queryParams.supplierName" placeholder="请输入" clearable
      style="width: 200px" @keyup.enter="handleQuery" />
  </el-form-item>
  <el-form-item label="采购员" prop="buyerName" v-show="showAdvanced">
    <el-input v-model="queryParams.buyerName" placeholder="请输入" clearable
      style="width: 200px" @keyup.enter="handleQuery" />
  </el-form-item>
  <el-form-item label="优先级" prop="priority" v-show="showAdvanced">
    <el-select v-model="queryParams.priority" placeholder="全部" clearable style="width: 160px">
      <el-option v-for="d in pms_priority" :key="d.value" :label="d.label" :value="d.value" />
    </el-select>
  </el-form-item>
  <el-form-item label="总金额≥" prop="minAmount" v-show="showAdvanced">
    <el-input-number v-model="queryParams.minAmount" :precision="2" :min="0"
      placeholder="最小金额" style="width: 200px" />
  </el-form-item>
  <el-form-item label="总金额≤" prop="maxAmount" v-show="showAdvanced">
    <el-input-number v-model="queryParams.maxAmount" :precision="2" :min="0"
      placeholder="最大金额" style="width: 200px" />
  </el-form-item>
  <el-form-item label="创建时间" v-show="showAdvanced">
    <el-date-picker v-model="dateRange" type="daterange" range-separator="-"
      start-placeholder="开始日期" end-placeholder="结束日期"
      value-format="YYYY-MM-DD" style="width: 240px" />
  </el-form-item>

  <!-- ===== 按钮区 ===== -->
  <el-form-item>
    <el-button type="primary" icon="Search" @click="handleQuery">搜索</el-button>
    <el-button icon="Refresh" @click="resetQuery">重置</el-button>
    <el-button type="info" plain :icon="showAdvanced ? 'ArrowUp' : 'ArrowDown'"
      @click="toggleAdvanced">{{ showAdvanced ? '收起' : '更多' }}</el-button>
  </el-form-item>
</el-form>
```

**脚本实现：**

```js
// ===== 展开/折叠状态 =====
const showAdvanced = ref(false)
const dateRange = ref([])

// queryParams 中直接包含所有字段（常用 + 高级），无需单独的 advancedQuery
const data = reactive({
  form: {},
  queryParams: {
    pageNum: 1,
    pageSize: 10,
    orderNo: undefined,
    status: undefined,
    supplierName: undefined,   // 高级字段
    buyerName: undefined,      // 高级字段
    priority: undefined,       // 高级字段
    minAmount: undefined,      // 高级字段
    maxAmount: undefined,      // 高级字段
    params: {}
  },
  rules: { /* ... */ }
})

// 切换展开/收起
function toggleAdvanced() {
  showAdvanced.value = !showAdvanced.value
}

// 搜索：处理日期范围 + 自动收起高级条件
function handleQuery() {
  queryParams.value.pageNum = 1
  proxy.addDateRange(queryParams.value, dateRange.value, 'CreateTime')
  showAdvanced.value = false   // 搜索后自动收起
  getList()
}

// 重置：清空所有条件 + 日期范围
function resetQuery() {
  proxy.resetForm('queryRef')
  queryParams.value.params = {}
  dateRange.value = []
  handleQuery()
}
```

**展开/折叠式高级查询布局规范：**

| 规范项 | 要求 | 说明 |
|--------|------|------|
| 展开方式 | `v-show="showAdvanced"` 控制 inline form-item 显示 | 不弹窗、不遮挡列表，条件内联在搜索栏 |
| 按钮文案 | `更多 ▼` / `收起 ▲` | 图标随状态切换：`ArrowDown` / `ArrowUp` |
| 按钮样式 | `el-button type="info" plain` | 与搜索/重置按钮同行 |
| 字段宽度 | 统一 `style="width: 200px"`（输入/数值）或 `160px`（下拉） | 与常用条件保持一致 |
| 控件类型 | 日期→`el-date-picker`、状态→`el-select`（字典）、数值→`el-input-number`、文本→`el-input` | 与列数据类型匹配 |
| 数值范围 | 拆分为「≥」和「≤」两个字段 | 支持区间查询 |
| 日期范围 | 使用 `type="daterange"` 配合 `proxy.addDateRange` | 支持区间查询，参数名通过第三参数指定（如 `'CreateTime'`） |
| 搜索行为 | 点击搜索后 `showAdvanced = false` 自动收起 | 保持界面简洁 |
| 重置行为 | 清空 `queryParams` 所有字段 + `dateRange = []` | 通过 `proxy.resetForm('queryRef')` 统一重置 |
| 数据流 | 所有条件统一在 `queryParams` 中 | **禁止**使用单独的 `advancedQuery` 对象，避免双数据源同步问题 |

**字段类型与控件映射表：**

| 列数据类型 | 高级查询控件 | 示例字段 |
|-----------|-------------|---------|
| 文本（编号/名称） | `el-input` + `clearable` | 采购单号、供应商名称 |
| 字典状态/类型 | `el-select` + 字典 `options` | 订单状态、优先级 |
| 日期 | `el-date-picker type="daterange"` | 采购日期、交货日期 |
| 日期时间 | `el-date-picker type="datetimerange"` | 创建时间、更新时间 |
| 数值/金额 | `el-input-number` × 2（最小/最大） | 总金额、数量 |
| 人员 | `el-input`（按姓名模糊查询） | 采购员、审批人 |
| 部门 | `el-input`（按名称模糊查询） | 申请部门 |

**禁止项：**

| 问题 | 禁止 | 正确 |
|------|------|------|
| 默认查询字段过多 | 顶部放 8~10 个查询字段挤压页面 | 默认只放 3~5 个关键字段，其余收入高级查询 |
| 高级查询用弹窗/抽屉遮挡列表 | 用 `el-dialog` 或 `el-drawer` 遮挡列表 | 用 `v-show="showAdvanced"` 展开/折叠，列表保持可见 |
| 使用单独的 advancedQuery 对象 | 高级条件放在独立的 `advancedQuery` ref 中，需手动同步 | 统一放在 `queryParams` 中，避免双数据源同步问题 |
| 搜索后不收起高级条件 | 搜索后面板保持展开 | 搜索后 `showAdvanced = false` 自动收起 |
| 控件类型不匹配 | 日期字段用 `el-input` 手动输入 | 用 `el-date-picker` 日期选择器 |
| 无重置功能 | 高级查询只有查询按钮 | 统一的「重置」按钮清空所有字段 + `dateRange` |
| 导出未携带筛选条件 | `handleExport` 中直接 `{ ...queryParams.value }`，遗漏 `dateRange` | `handleExport` 中使用 `{ ...proxy.addDateRange(queryParams.value, dateRange.value) }`，与 `getList` 保持一致 |

### 4.3.3 列表排序规范

所有查询列表的**重要关键字段必须支持排序**，特别是日期格式字段和前几列重要字段。排序使用 Element Plus 的 `sortable="custom"` 模式，排序逻辑由后端处理。

**核心原则：**

1. **哪些列必须可排序**：日期列、数值/金额列、状态列、编号列——这些都是用户高频排序需求
2. **使用 `sortable="custom"`**：不使用前端排序（`sortable` / `sortable="true"`），因为分页数据下前端排序无意义
3. **统一排序处理**：所有列表页面通过 `@sort-change` 事件统一处理，将排序参数传给后端
4. **默认排序**：无排序时后端默认按主键 `DESC`（最新数据在前）
5. **视觉提示**：可排序列的表头显示排序箭头图标，点击切换升降序

**哪些列应该支持排序：**

| 列类型 | 是否排序 | 原因 |
|--------|---------|------|
| 编号/单号 | ✅ 必须排序 | 用户常按单号查找 |
| 日期/时间 | ✅ 必须排序 | 用户常按时间排序查看最新/最旧 |
| 数量/金额 | ✅ 必须排序 | 用户常按金额从大到小查看 |
| 状态/优先级 | ✅ 建议排序 | 用户常按状态筛选分组 |
| 名称类 | ❌ 不排序 | 文本排序意义不大，且影响性能 |
| 操作列 | ❌ 不排序 | 非数据列 |
| 选择列 | ❌ 不排序 | 非数据列 |

**模板实现：**

```html
<!-- 表格添加 @sort-change 事件 -->
<el-table ref="tableRef" border v-loading="loading" :data="list"
  @selection-change="handleSelectionChange"
  @header-dragend="onHeaderDragEnd"
  @sort-change="handleSortChange">

  <el-table-column type="selection" width="55" align="center" />
  <!-- 编号列：可排序 -->
  <el-table-column label="采购单号" prop="orderNo"
    :width="colWidth('orderNo', 160)" resizable
    sortable="custom" :sort-orders="['descending', 'ascending']" />
  <!-- 名称列：不可排序 -->
  <el-table-column label="供应商" prop="supplierName" show-overflow-tooltip />
  <!-- 状态列：可排序 -->
  <el-table-column label="状态" prop="status"
    :width="colWidth('status', 100)" resizable align="center"
    sortable="custom" :sort-orders="['descending', 'ascending']">
    <template #default="scope">
      <dict-tag :options="pms_purchase_status" :value="scope.row.status" />
    </template>
  </el-table-column>
  <!-- 金额列：可排序 -->
  <el-table-column label="总金额" prop="totalAmount"
    :width="colWidth('totalAmount', 120)" resizable align="right"
    sortable="custom" :sort-orders="['descending', 'ascending']">
    <template #default="scope">￥{{ formatAmount(scope.row.totalAmount) }}</template>
  </el-table-column>
  <!-- 日期列：可排序 -->
  <el-table-column label="采购日期" prop="purchaseDate"
    :width="colWidth('purchaseDate', 120)" resizable align="center"
    sortable="custom" :sort-orders="['descending', 'ascending']" />
  <!-- 创建时间：可排序 -->
  <el-table-column label="创建时间" prop="createTime"
    :width="colWidth('createTime', 160)" resizable align="center"
    sortable="custom" :sort-orders="['descending', 'ascending']" />
</el-table>
```

**脚本实现：**

```js
// ===== 排序处理 =====
function handleSortChange(column) {
  if (column.prop && column.order) {
    // 有排序：将排序列和方向存入 params
    queryParams.value.params = queryParams.value.params || {}
    queryParams.value.params.orderByColumn = column.prop
    queryParams.value.params.isAsc = column.order === 'ascending' ? 'asc' : 'desc'
  } else {
    // 无排序：清除排序参数，恢复默认
    queryParams.value.params = queryParams.value.params || {}
    queryParams.value.params.orderByColumn = undefined
    queryParams.value.params.isAsc = undefined
  }
  getList()
}

// 重置查询时同时清除排序状态
function resetQuery() {
  proxy.resetForm('queryRef')
  // 清除排序参数
  if (queryParams.value.params) {
    queryParams.value.params.orderByColumn = undefined
    queryParams.value.params.isAsc = undefined
  }
  // 清除表格排序视觉状态
  tableRef.value?.clearSort()
  handleQuery()
}
```

**后端适配：**

RuoYi 框架已内置排序支持，无需额外开发：

1. **`BaseEntity`** 的 `params` Map 中包含 `orderByColumn` 和 `isAsc` 字段
2. **`BaseController.startPage()`** 自动读取这两个参数并通过 PageHelper 设置排序
3. **`SqlUtil.escapeOrderBySql()`** 防止 SQL 注入，只允许合法的排序字段
4. 前端传参时 `prop` 值须为**数据库字段名（驼峰转下划线由 MyBatis 处理）**，如 `orderNo` → 后端 SQL `ORDER BY order_no`

**注意事项：**

| 注意项 | 说明 |
|--------|------|
| 排序字段须为数据库真实列 | `prop` 对应的必须是 SQL 查询中存在的字段，虚拟列不可排序 |
| `:sort-orders` | 统一设为 `['descending', 'ascending']`，首次点击默认降序（最新/最大在前） |
| 跨表字段排序 | 若列数据来自 JOIN 表（如 `supplierName`），排序可能导致性能问题，此类列不建议排序 |
| 重置时清除排序 | `resetQuery` 中必须清除 `orderByColumn` 和 `isAsc`，并调用 `tableRef.value.clearSort()` 清除表头视觉状态 |
| 日期时间列 | 优先使用 `createTime` / `updateTime` 等 BaseEntity 字段排序，框架已支持 |

**标准排序列配置速查：**

| 列场景 | 配置写法 |
|--------|---------|
| 日期列（必须排序） | `sortable="custom" :sort-orders="['descending', 'ascending']"` |
| 金额/数量列（必须排序） | `sortable="custom" :sort-orders="['descending', 'ascending']"` + `align="right"` |
| 编号列（必须排序） | `sortable="custom" :sort-orders="['descending', 'ascending']"` |
| 状态/优先级（建议排序） | `sortable="custom" :sort-orders="['descending', 'ascending']"` + `align="center"` |
| 名称列（不排序） | 无 `sortable` 属性 + `show-overflow-tooltip` |
| 操作列（不排序） | 无 `sortable` 属性 |

### 4.3.4 弹窗（el-dialog）规范

所有页面中的 `el-dialog` **必须**统一使用 `class="rd-dialog"` 并搭配 `rd-detail-header` 标题横幅，禁止使用默认纯文字标题。此规范适用于**所有类型弹窗**，包括新增/修改表单弹窗、查看详情弹窗、审核/审批等操作弹窗。

**核心原则：**

1. **统一 class**：所有 el-dialog 添加 `class="rd-dialog"`，共享全局 `detail-page.scss` 样式
2. **统一 header**：使用 `#header` 插槽 + `rd-detail-header` 结构，禁止使用 `title` 属性
3. **统一 draggable**：所有弹窗添加 `draggable` 属性，支持拖拽移动
4. **统一 append-to-body**：所有弹窗添加 `append-to-body`，避免层级问题

**弹窗宽度标准：**

| 弹窗类型 | 标准宽度 | 适用场景 | 示例 |
|----------|---------|----------|------|
| 简单表单弹窗 | `860px` | 字段 ≤10 个，无明细子表 | 供应商、资质、联系人 |
| 复杂表单弹窗 | `1080px` | 字段 >10 个，含明细子表/多卡片 | 采购订单、退货单 |
| 查看详情弹窗 | 与对应表单弹窗同宽 | 展示详情信息 | 同上 |
| 操作弹窗（审核/审批） | `860px` | 含信息展示+审批意见 | 供应商评估审批、采购计划审核 |
| 确认弹窗 | 使用 `$modal.confirm` | 简单确认操作 | 删除确认 |

**标题横幅结构（所有弹窗统一）：**

```html
<el-dialog v-model="open" width="860px" append-to-body draggable class="rd-dialog">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor"
          stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
          <!-- 业务图标 SVG -->
        </svg>
      </div>
      <span class="rd-detail-header-title">{{ title }}</span>
      <!-- 查看/编辑弹窗：有编号时显示编号子标题 -->
      <div class="rd-detail-header-sub" v-if="form.orderNo">
        <div class="rd-detail-header-divider"></div>
        <span class="rd-detail-header-no">编号：{{ form.orderNo }}</span>
      </div>
    </div>
  </template>
  <!-- 弹窗内容 -->
</el-dialog>
```

**标题横幅规范：**

| 规范项 | 要求 | 说明 |
|--------|------|------|
| `rd-detail-header-icon` | 必须有 | 36×36 图标块，内嵌 18×18 SVG |
| `rd-detail-header-title` | 必须有 | 标题文字，如"添加XX"、"修改XX"、"XX详情" |
| `rd-detail-header-sub` | 查看/编辑弹窗必须有 | 显示编号 + 状态徽章 |
| `rd-detail-header-divider` | 子标题中必须有 | 分隔线，区分标题和编号 |
| `rd-detail-header-no` | 有编号时必须有 | 显示"编号：XXX" |
| SVG 图标 | 必须有 | 与业务相关的图标，`stroke-width="2"` |

**查看详情弹窗 header 示例：**

```html
<el-dialog v-model="viewOpen" width="860px" append-to-body draggable class="rd-dialog">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor"
          stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
          <!-- 业务图标 -->
        </svg>
      </div>
      <span class="rd-detail-header-title">供应商详情</span>
      <div class="rd-detail-header-sub" v-if="viewData.supplierCode">
        <div class="rd-detail-header-divider"></div>
        <span class="rd-detail-header-no">编码：{{ viewData.supplierCode }}</span>
      </div>
    </div>
  </template>
  <div class="rd-page">
    <section class="rd-card">
      <div class="rd-card-body" style="display:block">
        <div class="rd-grid">
          <!-- rd-item / rd-label / rd-value 信息网格 -->
        </div>
      </div>
    </section>
  </div>
</el-dialog>
```

**审核/审批弹窗标准示例：**

审批弹窗**禁止**在表单内使用单选按钮选择「通过/驳回」，通过/驳回操作统一放在 footer 按钮区。弹窗内容由「信息摘要卡片」+「审批意见卡片」组成，审批人可以在充分查看信息后做决策。

```html
<el-dialog v-model="auditOpen" width="860px" append-to-body draggable class="rd-dialog">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon">
        <svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor"
          stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
          <!-- 审核图标 -->
        </svg>
      </div>
      <span class="rd-detail-header-title">XX审批</span>
      <div class="rd-detail-header-sub" v-if="auditData.orderNo">
        <div class="rd-detail-header-divider"></div>
        <span class="rd-detail-header-no">{{ auditData.orderNo }}</span>
      </div>
    </div>
  </template>
  <div class="rd-page" v-loading="auditLoading">
    <!-- 信息摘要卡片：展示被审批对象的关键信息 -->
    <section class="rd-card">
      <div class="rd-card-header"><div class="rd-card-title"><span class="rd-card-icon"><svg><!-- 图标 --></svg></span>基本信息</div></div>
      <div class="rd-card-body" style="display:block"><div class="rd-grid">
        <!-- rd-item / rd-label / rd-value -->
      </div></div>
    </section>
    <!-- 审批意见卡片 -->
    <section class="rd-card">
      <div class="rd-card-header" @click="toggleCard('audit')"><div class="rd-card-title"><span class="rd-card-icon"><svg><!-- 审批图标 --></svg></span>审批意见</div><button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.audit }" type="button"><svg><!-- 折叠图标 --></svg></button></div>
      <div class="rd-card-body" v-show="!collapsedCards.audit">
        <el-form ref="auditRef" :model="auditForm" :rules="auditRules" label-width="100px">
          <el-form-item label="审批意见" prop="auditRemark">
            <el-input v-model="auditForm.auditRemark" type="textarea" :rows="4" placeholder="请输入审批意见" show-word-limit maxlength="500" />
          </el-form-item>
        </el-form>
      </div>
    </section>
  </div>
  <template #footer>
    <el-button type="success" @click="submitAudit(true)">通 过</el-button>
    <el-button type="danger" @click="submitAudit(false)">驳 回</el-button>
    <el-button @click="auditOpen = false">取 消</el-button>
  </template>
</el-dialog>
```

**审批弹窗核心规则：**

1. **禁止表单内放审批结果单选**：通过/驳回不使用 `el-radio-group`，统一用 footer 按钮区分
2. **footer 三按钮**：`通过`(`type="success"`) + `驳回`(`type="danger"`) + `取 消`
3. **submitAudit 接收布尔参数**：`submitAudit(true)` 表示通过，`submitAudit(false)` 表示驳回
4. **审批意见必填**：无论通过还是驳回，审批意见均为必填项
5. **信息摘要在上**：弹窗上方展示被审批对象的关键信息（使用 `rd-card` + `rd-grid`）
6. **审批意见在下**：底部为可折叠的审批意见输入卡片
7. **打开时加载数据**：`handleAudit` 中调用 `getDetail` 获取完整数据，带 `v-loading`

```js
function handleAudit(row) {
  auditForm.id = row.id
  auditForm.auditRemark = undefined
  auditData.value = {}
  auditOpen.value = true
  auditLoading.value = true
  getDetail(row.id).then(res => {
    auditData.value = res.data
  }).finally(() => {
    auditLoading.value = false
  })
}
function submitAudit(passed) {
  proxy.$refs['auditRef'].validate(valid => {
    if (valid) {
      const status = passed ? '1' : '2'
      const actionText = passed ? '通过' : '驳回'
      proxy.$modal.confirm(`确认${actionText}该记录？`).then(() => {
        return auditApi(auditForm.id, status, auditForm.auditRemark)
      }).then(() => {
        proxy.$modal.msgSuccess('审批成功')
        auditOpen.value = false
        getList()
      }).catch(() => {})
    }
  })
}
```

**驳回后的状态处理：**

- 驳回后状态为 `'2'`（已驳回），列表中「修改」「删除」按钮应同时匹配 `'0'`（待审核）和 `'2'`（已驳回）两种状态
- 「审批」按钮仅匹配 `'0'`（待审核）状态
- **驳回后重新提交**：修改弹窗中提交修改时，后端自动将状态从 `'2'`（已驳回）重置为 `'0'`（待审核），并清空主表审核字段（`auditBy`/`auditTime`/`auditRemark`），审核日志保留不动（详见 4.3.8）

```html
<!-- 修改按钮：待审核 + 已驳回 可见 -->
<el-button v-if="scope.row.status === '0' || scope.row.status === '2'">修改</el-button>
<!-- 审批按钮：仅待审核可见 -->
<el-button v-if="scope.row.status === '0'">审批</el-button>
<!-- 删除按钮：待审核 + 已驳回 可见 -->
<el-button v-if="scope.row.status === '0' || scope.row.status === '2'">删除</el-button>
```

**禁止项：**

| 问题 | 禁止 | 正确 |
|------|------|------|
| 弹窗无 rd-dialog 类 | `<el-dialog v-model="open">` | `<el-dialog v-model="open" class="rd-dialog">` |
| 使用默认标题 | `<el-dialog title="XX详情">` | 使用 `#header` 插槽 + `rd-detail-header` |
| 宽度不统一 | 表单弹窗用 680px | 按类型使用 860px/1080px/560px |
| 审核弹窗无样式 | `<el-dialog><template #header><span>审核</span></template>` | 使用 `rd-dialog` + `rd-detail-header` |
| 审批弹窗用单选选结果 | 表单内 `el-radio-group` 选通过/驳回 | footer 用 `通过`/`驳回` 按钮区分 |
| 查看 header 无编号 | 只有标题没有子标题 | 有编号时必须显示 `rd-detail-header-sub` |

**文件预览类弹窗最大化/还原规范（2026-09-20 新增）：**

内容型弹窗（文档在线预览、图片预览、大文本查看等预览/阅读类弹窗）**必须**在标题栏提供最大化/还原按钮，支持全屏查看；表单、审批类弹窗不强制。

**标题栏可拖拽移动（2026-09-21 补充，强制）：** 预览类弹窗**必须**支持鼠标按住标题栏拖拽移动窗口——el-dialog 设置 `draggable` 属性即可实现；全屏状态下拖拽自动失效（el-dialog 内建行为，无需额外处理）。全局 `FilePreview` 组件（`components/FilePreview/index.vue`）已内置「最大化/还原 + 标题栏拖拽」完整能力，新开发在线预览**直接复用该组件**，不要重复实现。

| 规范项 | 要求 | 说明 |
|--------|------|------|
| 最大化按钮位置 | 自定义 `#header` 插槽内，标题右侧、关闭按钮左侧 | 用 `el-tooltip` 提示“最大化/还原” |
| 图标 | 最大化用 `FullScreen`，还原用 `ScaleToOriginal` | 均来自 `@element-plus/icons-vue`，`link` 按钮 |
| 全屏实现 | `:fullscreen="previewMaximized"` + `:class="{ 'is-max': previewMaximized }"` | 禁用浏览器原生 Fullscreen API（弹窗层级难控制） |
| 状态重置 | 每次打开弹窗时 `previewMaximized.value = false` | 避免上次全屏状态残留 |
| 标题栏拖拽 | `draggable` 属性 | 鼠标按住标题栏即可移动窗口；全屏时自动失效 |
| 全屏内容区高度 | **全屏时预览区内所有层级（容器/iframe/图片/视频）必须随 flex 链路 `height:100%` 撑满**，禁止保留固定高度（如 `70vh`）或 `max-height` 限制，否则预览区下方出现大片空白 | 弹窗根 `is-max` 用 flex 列布局，`el-dialog__body`→预览容器→iframe 逐级 `flex:1; min-height:0; height:100%`；参考 `FilePreview` 组件 `.is-max` 样式块 |
| append-to-body 样式 | 弹窗根节点挂在 body 下，全屏态样式放**非 scoped** style 块，选择器 `.doc-preview-dialog.is-max` | scoped 样式作用不到 teleport 节点 |

```html
<el-dialog v-model="previewOpen" :fullscreen="previewMaximized" width="780px" append-to-body
  class="doc-preview-dialog" :class="{ 'is-max': previewMaximized }" destroy-on-close @closed="cleanupPreview">
  <template #header>
    <div class="doc-dialog-header">
      <span class="doc-dialog-title">{{ previewDoc.docName || '文档预览' }}</span>
      <el-tooltip :content="previewMaximized ? '还原' : '最大化'" placement="bottom">
        <el-button class="doc-max-btn" link @click="previewMaximized = !previewMaximized">
          <el-icon v-if="!previewMaximized"><FullScreen /></el-icon>
          <el-icon v-else><ScaleToOriginal /></el-icon>
        </el-button>
      </el-tooltip>
    </div>
  </template>
  <!-- 弹窗内容 -->
</el-dialog>
```

```html
<!-- 非 scoped 样式块（弹窗根节点 append-to-body 挂 body 下） -->
<style lang="scss">
.doc-preview-dialog.is-max {
  .doc-preview-area { max-height: calc(100vh - 260px); }
  .doc-frame { height: calc(100vh - 260px); }
  .docx-preview-wrap { max-height: calc(100vh - 260px); }
}
</style>
```

参考实现：`ruoyi-ui/src/layout/components/AiAssistant/index.vue`（AI 助手来源文档预览弹窗）、`ruoyi-ui/src/views/ai/knowledge/qa.vue`（知识库问答页预览弹窗）。

**文件预览类弹窗内容自适应与顶部信息收起规范（2026-09-20 新增，同日修订）：**

内容型预览弹窗**禁止**出现大面积空白：预览区高度必须按「全屏 × 信息区收起」四种状态**精确计算**（内联样式），不依赖 flex 撑满；顶部元信息区（所属模块/文件类型/上传人等 + 工具栏）必须提供**带文字的收起/展开按钮**，只给一个小图标用户找不到。

| 规范项 | 要求 | 说明 |
|--------|------|------|
| 预览区高度 | 普通弹窗 `:style="previewAreaStyle"` 内联估算：展开 `55vh`、收起 `70vh`，带 `minHeight:320px`；**全屏态返回 `height:'100%'`**，由 flex 精确撑满 | **禁止**用固定 `min-height:360px / max-height:480px` 或全屏下用 `calc(100vh - Npx)` 估算（预留量偏差会产生底部白色空隙） |
| 全屏 flex 撑满 | `.is-max .el-dialog { display:flex; flex-direction:column }`，`.el-dialog__body { flex:1; min-height:0; display:flex; flex-direction:column; padding-bottom:12px }`，`.doc-preview-area { flex:1; min-height:0 }` | 全屏弹窗高度即 100vh，flex 链路保证预览区贴合弹窗底边、零残留 |
| iframe/docx 容器 | `.doc-frame`、`.docx-preview-wrap` 设 `height:100%`，**禁止**固定像素高度 | 跟随预览区内联高度，不残留空白 |
| 收起按钮 | 自定义 `#header` 插槽内、标题右侧、最大化按钮左侧；`link type="primary"` 文字按钮，文案「收起信息 / 展开信息」 | 图标用 `ArrowUp` 收起时旋转 180°；**必须有文字**，仅图标的收起入口用户难以发现 |
| 收起范围 | 元信息区（`.doc-meta`）+ 工具栏（`.doc-toolbar`）整体包在 `div.doc-top-block`，用 `v-show="!metaCollapsed"` 切换 | `v-show` 保留 DOM，展开/收起不重复请求 |
| 状态重置 | 每次打开弹窗时 `metaCollapsed.value = false` | 避免上次收起状态残留 |
| 样式位置 | `height:100%`、overflow 等配合样式放**非 scoped** style 块，选择器 `.doc-preview-dialog` | scoped 样式作用不到 teleport 节点 |

```js
// 预览区高度：普通弹窗估算，全屏交由 flex 撑满
const previewAreaStyle = computed(() => {
  if (previewMaximized.value) return { height: '100%' }
  return { height: metaCollapsed.value ? '70vh' : '55vh', minHeight: '320px' }
})
```

```html
<!-- 预览区应用内联高度 -->
<div class="doc-preview-area" :style="previewAreaStyle" v-loading="previewLoading">…</div>

<!-- header 插槽：带文字的收起按钮，位于最大化按钮左侧 -->
<el-button class="doc-collapse-btn" link type="primary" @click="metaCollapsed = !metaCollapsed">
  <el-icon :class="{ 'is-collapsed': metaCollapsed }"><ArrowUp /></el-icon>
  <span class="doc-collapse-text">{{ metaCollapsed ? '展开信息' : '收起信息' }}</span>
</el-button>

<!-- 元信息 + 工具栏整体可收起 -->
<div v-show="!metaCollapsed" class="doc-top-block">
  <div class="doc-meta">…</div>
  <div class="doc-toolbar">…</div>
</div>
```

```scss
/* 非 scoped 样式块：普通弹窗容器配合；全屏用 flex 让预览区精确撑满 */
.doc-preview-dialog {
  .el-dialog__body { overflow: hidden; }
  .doc-frame { height: 100%; }
  .docx-preview-wrap { height: 100%; }
}
.doc-preview-dialog.is-max {
  /* doc-preview-dialog 类挂在 .el-dialog 根元素上，flex 必须设在根节点本身，
     不能写成 .doc-preview-dialog.is-max .el-dialog（选择器永远匹配不到） */
  display: flex;
  flex-direction: column;
  .el-dialog__body { flex: 1; min-height: 0; overflow: hidden; display: flex; flex-direction: column; padding-bottom: 12px; }
  .doc-preview-area { flex: 1; min-height: 0; }
}
```


**Office 文档预览规范：必须走服务端转 PDF（2026-09-20 新增）：**

Office 类文档（doc/docx/xls/xlsx/ppt/pptx/rtf/odt/ods/odp）**禁止**仅依赖前端 `docx-preview` 渲染——该库对复杂表格、分栏、合并单元格保真度差，会出现**列宽错乱、文字竖排、版式与 Word 不一致**。**必须**优先使用服务端转 PDF 预览。

| 规范项 | 要求 | 说明 |
|--------|------|------|
| 转换位置 | **服务端**（LibreOffice 无头模式） | 客户端**无需安装任何控件/插件**，用户看到的仍是普通 PDF 预览 |
| 转换工具 | `soffice --headless --norestore --convert-to pdf` | 路径由 `SOFFICE_PATH` 环境变量指定，未配置时按常见安装路径探测 |
| 结果缓存 | `uploadPath/convert/{docId}.pdf` | 首次预览转换（秒级），之后命中缓存（毫秒级）；源文件 mtime 变化自动失效重转 |
| 预转换 | 上传解析成功后**异步**预转换 | 不阻塞上传响应，用户首次预览即命中缓存 |
| 降级策略 | 转换失败/工具缺失 → 回退前端渲染 | docx 回退 `docx-preview`；其他格式提示下载原文件，**不得报错阻塞** |
| 后端接口 | `GET /ai/knowledge/preview/{docId}` | 返回 `application/pdf` + `inline`；失败返回 500 + JSON 错误体 |
| 前端识别 | 校验 `Content-Type` 非 `application/json` 且 `size > 1000` | 命中 JSON 错误体即回退，避免把错误 JSON 当 PDF 渲染 |

```java
// 后端：转换 + 缓存（OfficeConvertUtils）
File pdf = OfficeConvertUtils.getOrCreatePdf(docId, srcFile);
if (pdf == null) { /* 返回 500，前端回退 */ }
response.setContentType("application/pdf");
response.setHeader("Content-Disposition", "inline; filename*=UTF-8''" + encodedName);
```

```js
// 前端：优先服务端 PDF，失败回退
async function tryServerPdfPreview() {
  try {
    const data = await getDocPreviewUrl(previewDoc.value.docId)
    if (!data || data.type === 'application/json' || data.size < 1000) return false
    previewUrl.value = URL.createObjectURL(new Blob([data], { type: 'application/pdf' }))
    previewType.value = 'pdf'
    return true
  } catch (e) { return false }
}
```

参考实现：`ruoyi-ai/src/main/java/com/ruoyi/ai/core/OfficeConvertUtils.java`（转换工具）、`AiKnowledgeController#previewDoc`（预览接口）、`AiKnowledgeServiceImpl#preConvertAsync`（上传预转换）。

### 4.3.5 表单字段规范

新增/修改弹窗中的表单字段须遵循统一布局和控件选择标准，确保全站表单视觉和交互一致性。

**核心原则：**

1. **统一 label-width**：表单 `label-width` 统一使用 `110px`
2. **双列布局**：表单字段使用 `el-row :gutter="20"` + `el-col :span="12"` 双列排列
3. **长文本全宽**：地址、备注等长文本字段使用 `el-col :span="24"` 全宽
4. **外键用选择器**：关联实体字段（如供应商、客户）使用 `el-select filterable` 或弹框选择器，禁止使用 `el-input-number` 输入 ID
5. **状态用单选组**：状态/类型字段 ≤4 个选项时使用 `el-radio-group`，>4 个选项使用 `el-select`
6. **字段分组展示**：表单字段**必须**按业务模块分组，每组用 `rd-card` 卡片包裹，带 `rd-card-header`（图标 + 标题 + 折叠按钮）和 `rd-card-body`，禁止所有字段平铺不加分组

**表单布局标准（卡片式分组）：**

表单字段**必须**按业务模块分组，每组用 `rd-card` 卡片包裹。禁止所有字段平铺在一个 `el-form` 中不加分组。

```html
<el-form ref="formRef" :model="form" :rules="rules" label-width="110px">
  <!-- 卡片一：基本信息 -->
  <section class="rd-card">
    <div class="rd-card-header" @click="toggleCard('basic')">
      <div class="rd-card-title">
        <span class="rd-card-icon"><svg width="18" height="18"><!-- 业务图标 --></svg></span>
        基本信息
      </div>
      <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.basic }">
        <svg width="16" height="16"><polyline points="18 15 12 9 6 15"/></svg>
      </button>
    </div>
    <div class="rd-card-body" v-show="!collapsedCards.basic">
      <el-row :gutter="20">
        <el-col :span="12">
          <el-form-item label="字段A" prop="fieldA">
            <el-input v-model="form.fieldA" placeholder="请输入" />
          </el-form-item>
        </el-col>
        <el-col :span="12">
          <el-form-item label="字段B" prop="fieldB">
            <el-select v-model="form.fieldB" placeholder="请选择" style="width: 100%">
              <el-option v-for="d in dict" :key="d.value" :label="d.label" :value="d.value" />
            </el-select>
          </el-form-item>
        </el-col>
      </el-row>
    </div>
  </section>
  <!-- 卡片二：其他信息 -->
  <section class="rd-card">
    <div class="rd-card-header" @click="toggleCard('other')">
      <div class="rd-card-title">
        <span class="rd-card-icon"><svg width="18" height="18"><!-- 业务图标 --></svg></span>
        其他信息
      </div>
      <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.other }">
        <svg width="16" height="16"><polyline points="18 15 12 9 6 15"/></svg>
      </button>
    </div>
    <div class="rd-card-body" v-show="!collapsedCards.other">
      <!-- 全宽字段（地址/备注等长文本） -->
      <el-form-item label="备注" prop="remark">
        <el-input v-model="form.remark" type="textarea" placeholder="请输入" />
      </el-form-item>
    </div>
  </section>
</el-form>
```

**字段分组规则：**

| 分组名 | 包含字段 | 说明 |
|--------|----------|------|
| 基本信息 | 编号、名称、类型、关联实体 | 核心标识字段，必填项为主 |
| 联系信息 | 联系人、电话、地址、邮箱 | 联络相关字段 |
| 日期与状态 | 各类日期、状态、有效期 | 时间和状态字段 |
| 附件与备注 | 文件上传、备注 | 辅助性字段 |
| 审核信息 | 审核人、审核时间、审核意见 | 仅查看弹窗显示主表最新审核字段；审核记录时间线在查看、修改、审批弹窗均展示（见 4.3.8） |

**分组原则：**

1. **按业务逻辑分组**：关联性强的字段放同一卡片，如"基本信息"放名称/类型/编号
2. **字段数 ≤3 个时可单卡片**：字段很少的简单表单可以只用一个卡片
3. **字段数 >6 个时必须多卡片**：字段较多时按业务模块拆分为多个卡片
4. **查看弹窗也分组**：详情弹窗中的 `rd-grid` 信息网格同样按业务模块拆分为多个 `rd-card`
5. **空数据卡片隐藏**：查看弹窗中，如果某卡片所有字段都为空，用 `v-if` 隐藏该卡片
6. **脚本配合**：使用 `useDetailCard` 组合式函数管理卡片折叠状态

**脚本配置：**

```js
import { useDetailCard } from '@/composables/useDetailCard'
// 传入卡片 key 数组，对应模板中的 collapsedCards.xxx
const { collapsedCards, toggleCard } = useDetailCard(['basic', 'other', 'attach'])
```

**控件类型选择标准：**

| 字段类型 | 控件 | 说明 | 示例 |
|----------|------|------|------|
| 文本 | `el-input` | 普通文本输入 | 名称、编号 |
| 长文本 | `el-input type="textarea"` | 多行文本 | 地址、备注、意见 |
| 状态/类型（≤4选项） | `el-radio-group` + `el-radio` | 单选组，直观展示选项 | 正常/停用、是/否 |
| 状态/类型（>4选项） | `el-select` | 下拉选择 | 供应商类型、企业性质 |
| 日期 | `el-date-picker type="date"` | 日期选择 | 颁发日期、有效期 |
| 日期时间 | `el-date-picker type="datetime"` | 日期时间选择 | 审核时间 |
| 数值 | `el-input-number` | 数值输入 | 数量、金额 |
| **外键关联** | `el-select filterable` 或弹框选择器 | **禁止用 el-input-number 输入 ID** | 供应商、客户、物料 |
| 文件上传 | `file-upload` / `image-upload` | 文件/图片上传 | 资质文件、合同附件 |
| 人员选择 | `UserPicker` 弹框 | 见 4.4 节 | 负责人、采购员 |
| 部门选择 | `DeptPicker` 弹框 | 见 4.4 节 | 申请部门 |

**外键关联字段标准写法：**

```html
<!-- 方式一：el-select filterable（选项较少时，如供应商列表） -->
<el-form-item label="供应商" prop="supplierId">
  <el-select v-model="form.supplierId" filterable placeholder="请选择供应商" style="width: 100%" @change="onSupplierChange">
    <el-option v-for="s in supplierOptions" :key="s.supplierId" :label="s.supplierName" :value="s.supplierId" />
  </el-select>
</el-form-item>

<!-- 方式二：弹框选择器（人员/部门，见 4.4 节） -->
<el-form-item label="采购员" prop="userId">
  <el-input v-model="form.userName" readonly placeholder="请选择采购员" style="width: 100%" @click="openUserPicker">
    <template #append><el-button icon="Search" @click="openUserPicker" /></template>
  </el-input>
</el-form-item>
```

**状态字段标准写法（≤4 选项）：**

```html
<el-form-item label="状态" prop="status">
  <el-radio-group v-model="form.status">
    <el-radio v-for="d in sys_normal_disable" :key="d.value" :value="d.value">{{ d.label }}</el-radio>
  </el-radio-group>
</el-form-item>
```

**脚本配合（外键选择器）：**

```js
// 页面初始化时加载外键选项列表
const supplierOptions = ref([])
function loadSupplierOptions() {
  listSupplier({ pageNum: 1, pageSize: 999 }).then(res => {
    supplierOptions.value = res.rows || []
  })
}

// 选择外键时同步名称
function onSupplierChange(val) {
  const matched = supplierOptions.value.find(s => s.supplierId === val)
  form.value.supplierName = matched ? matched.supplierName : undefined
}

// 初始化调用
loadSupplierOptions()
getList()
```

**禁止项：**

| 问题 | 禁止 | 正确 |
|------|------|------|
| 字段不分组 | 所有表单字段平铺在 el-form 中 | 用 rd-card 卡片按业务模块分组 |
| 外键用 ID 输入 | `el-input-number v-model="form.supplierId"` | `el-select filterable` 或弹框选择器 |
| label-width 不统一 | `label-width="100px"` / `label-width="90px"` | 统一 `label-width="110px"` |
| 状态用下拉（≤4选项） | `el-select` 做正常/停用选择 | `el-radio-group` 直观展示 |
| 表单字段堆叠 | 所有字段单独一行 | `el-row :gutter="20"` + `el-col :span="12"` 双列 |
| 外键无名称同步 | 只存 ID 不存 Name | `@change` 回调同步 `xxxName` |
| 选项列表不预加载 | 打开弹窗时才加载 | 页面初始化时 `loadXxxOptions()` |
| 查看弹窗单卡片 | 所有详情字段放一个 rd-card | 按业务模块拆分为多个 rd-card |

### 4.3.6 文件附件展示规范

查看详情弹窗中的文件附件字段**必须**支持下载和在线预览，禁止只显示一个简单链接或文件名文本。

**核心原则：**

1. **下载 + 预览双重操作**：每个附件同时提供「下载链接」和「预览按钮」
2. **使用 FilePreview 组件**：在线预览使用全局注册的 `<file-preview>` 组件，支持图片/PDF/Word/Excel/视频
3. **文件名从 URL 提取**：用 `getFileName(url)` 从路径中提取文件名展示
4. **拼接 baseUrl**：下载链接用 `baseUrl + file` 拼接完整路径
5. **多文件循环展示**：文件 URL 逗号分隔时用 `v-for` 循环展示每个文件
6. **空附件用空状态组件**：无附件时用 `rd-empty` 展示"暂无附件"

**标准模板：**

```html
<!-- 查看弹窗中的附件卡片 -->
<section class="rd-card">
  <div class="rd-card-header">
    <div class="rd-card-title">
      <span class="rd-card-icon"><svg width="18" height="18"><!-- 附件图标 --></svg></span>
      附件信息
    </div>
  </div>
  <div class="rd-card-body" style="display:block">
    <template v-if="viewData.fileUrl">
      <div class="rd-grid">
        <div class="rd-item rd-item--full" v-for="(file, idx) in viewData.fileUrl.split(',')" :key="idx">
          <span class="rd-label">附件{{ viewData.fileUrl.split(',').length > 1 ? idx + 1 : '' }}</span>
          <div class="rd-value">
            <!-- 下载链接 -->
            <el-link :href="baseUrl + file" :underline="false" target="_blank" type="primary">
              <el-icon><Download /></el-icon> {{ getFileName(file) }}
            </el-link>
            <!-- 预览按钮 -->
            <el-button link type="success" icon="View" size="small" style="margin-left: 12px" @click="handlePreview(file)">预览</el-button>
          </div>
        </div>
      </div>
    </template>
    <!-- 空附件 -->
    <div class="rd-empty" v-else>
      <svg class="rd-empty-icon" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round"><path d="M21.44 11.05l-9.19 9.19a6 6 0 0 1-8.49-8.49l9.19-9.19a4 4 0 0 1 5.66 5.66l-9.2 9.19a2 2 0 0 1-2.83-2.83l8.49-8.48"/></svg>
      <p class="rd-empty-text">暂无附件</p>
    </div>
  </div>
</section>
```

**脚本配置：**

```js
// FilePreview 组件已全局注册（main.js），无需 import
// 模板中放置：<file-preview ref="filePreviewRef" />

const baseUrl = import.meta.env.VITE_APP_BASE_API

// 从 URL 提取文件名
function getFileName(url) {
  if (url.lastIndexOf('/') > -1) {
    return url.slice(url.lastIndexOf('/') + 1)
  }
  return url
}

// 打开文件预览
function handlePreview(fileUrl) {
  proxy.$refs.filePreviewRef.open(fileUrl, getFileName(fileUrl))
}
```

**文件上传格式配置（表单弹窗）：**

`file-upload` 组件默认 `fileType` 只支持文档格式 `["doc","docx","xls","xlsx","ppt","pptx","txt","pdf"]`，**不包含图片**。当业务场景可能上传图片（如扫描件、拍照件、证件照片）时，**必须**通过 `:fileType` 显式配置支持的格式。

**配置规则：**

| 场景 | fileType 配置 | fileSize |
|------|-------------|----------|
| 纯文档（合同/协议） | 默认即可，或 `['pdf','doc','docx']` | `5`~`50`（MB） |
| 含图片（资质/证件扫描件） | `['png','jpg','jpeg','gif','bmp','webp','pdf','doc','docx']` | `10`（MB） |
| 纯图片（照片/截图） | 用 `image-upload` 组件替代 | `5`（MB） |

**标准写法：**

```html
<!-- 含图片的文件上传（如资质文件） -->
<file-upload v-model="form.fileUrl" :limit="1" :fileSize="10"
  :fileType="['png','jpg','jpeg','gif','bmp','webp','pdf','doc','docx']" />

<!-- 纯文档的文件上传（如合同附件） -->
<file-upload v-model="form.attachment" :fileSize="50" />

<!-- 纯图片上传（如产品图片/头像） -->
<image-upload v-model="form.imageUrl" :fileSize="5" />
```

**FilePreview 组件支持的格式：**

| 文件类型 | 扩展名 | 预览方式 |
|----------|--------|----------|
| 图片 | jpg/jpeg/png/gif/bmp/svg/webp | 直接显示 |
| PDF | pdf | iframe 内嵌 |
| Word | docx/doc | docx-preview 渲染 |
| Excel | xlsx/xls | xlsx 渲染为 HTML 表格 |
| 视频 | mp4/avi/rmvb/webm | video 播放器 |
| 其他 | — | 显示"暂不支持预览" + 下载按钮 |

**禁止项：**

| 问题 | 禁止 | 正确 |
|------|------|------|
| 只显示文件名文本 | `{{ viewData.fileName }}` | `el-link` 下载 + `el-button` 预览 |
| 只显示"下载"链接 | `<a :href="url">下载</a>` | `el-link` 带图标 + 文件名 |
| 无预览功能 | 只有下载没有预览 | 添加 `el-button` 预览 + `FilePreview` 组件 |
| 不拼接 baseUrl | `:href="file"` | `:href="baseUrl + file"` |
| 无空状态 | 无附件时显示 `-` | 用 `rd-empty` 显示"暂无附件" |
| 不支持多文件 | 只展示第一个 | `v-for` 循环 `split(',')` |
| 上传不配置图片格式 | 业务含图片但 `fileType` 用默认值 | 显式配置 `:fileType="['png','jpg','jpeg',...]"` |
| 图片用 file-upload | 纯图片场景用 `file-upload` | 改用 `image-upload` 组件 |
| 弹窗内上传区未铺满 | 给 `el-upload` 根元素挂 class 后写成 `:deep(.el-upload)` 后代选择器 | class 挂在根元素上时直接写 `.class名 { width:100% }`（见下方"弹窗上传组件铺满规范"） |

#### 4.3.6.1 弹窗上传组件铺满规范（el-upload 拖拽框）

> 基于 AI 知识中心上传弹框实际修复经验提炼。`el-upload` 组件（含 `drag` 拖拽模式）的根元素**默认不是块级自适应**，在 `el-form-item` 内不会自动铺满整行，必须显式设置宽度。

**核心规则：**

1. **自定义 class 挂在 `el-upload` 组件上时，渲染后该 class 就在 `.el-upload` 根元素上**，不是其后代。scoped 样式必须直接命中该 class，**禁止**写成 `.class名 :deep(.el-upload)`（后代选择器永远匹配不到自身，导致规则失效、上传框只有约 370px 不铺满）。
2. 内部拖拽区 `.el-upload-dragger` 用 `:deep()` 正常设置（它确实是后代元素）。

**标准写法：**

```html
<el-upload drag :auto-upload="false" class="upload-dragger" ...>
  <!-- 拖拽区内容 -->
</el-upload>
```

```css
/* ✅ 正确：class 在 el-upload 根元素上，直接命中 */
.upload-dragger { width: 100%; }
.upload-dragger :deep(.el-upload-dragger) { width: 100%; /* 拖拽区样式 */ }

/* ❌ 错误：后代选择器匹配不到根元素自身，规则永不生效
   .upload-dragger :deep(.el-upload) { width: 100%; } */
```

**验证方法：** 打开弹窗后在浏览器控制台执行
`document.querySelector('.el-upload').getBoundingClientRect().width`，应等于 `.el-dialog__body` 内容宽度。

### 4.3.7 文件下载/导出浏览器兼容规范

> 基于 Chrome 浏览器下载兼容性问题修复实践提炼。Chrome 对 `Blob` 下载、`Content-Disposition` 头、`<a download>` 属性的处理与 Firefox/Edge 存在差异，必须遵循以下规范确保跨浏览器兼容。

**核心原则：**

1. **统一使用 `proxy.download(url, params, filename)` 进行数据导出**：该方法已内置 Chrome 兼容处理，禁止直接使用 `window.open` 或 `location.href` 下载需要鉴权的文件
2. **统一使用 `downloadFile(resource, filename)` 下载资源文件**：通过 `/common/download/resource` 接口下载，自动携带 Token
3. **禁止硬编码 MIME 类型**：根据文件扩展名动态判断 MIME 类型，避免 Chrome 因类型不匹配阻止下载
4. **优先使用原生 `<a download>` + Blob URL**：Chrome 对 `blob:` 同源 URL 的 `download` 属性支持最好，失败时回退 `file-saver`
5. **大文件导出超时设为 5 分钟**：`proxy.download` 内部已设置 `timeout: 300000`，避免大数据量导出超时
6. **响应拦截器 JSON 错误检测**：当 `responseType: 'blob'` 但后端返回 `Content-Type: application/json` 时，说明是错误响应（如 401/500），需解析 JSON 错误信息而非当作文件下载

**两种下载方式对比：**

| 方式 | 用途 | API | 示例 |
|------|------|-----|------|
| `proxy.download(url, params, filename)` | POST 方式导出数据（Excel/CSV 等） | `request.js` 中的 `download` 函数 | `proxy.download('pms/order/export', { ...queryParams }, 'order.xlsx')` |
| `downloadFile(resource, filename)` | GET 方式下载已上传的资源文件 | `utils/downloadFile.js` | `downloadFile('/profile/upload/2024/01/01/xxx.pdf', '合同.pdf')` |

**Chrome 兼容性关键点：**

| 问题 | Chrome 行为 | 解决方案 |
|------|------------|----------|
| 跨域 URL 的 `<a download>` | Chrome 会忽略 `download` 属性，直接导航打开文件 | 使用 `Blob URL`（`blob:` 协议为同源），Chrome 不会忽略 |
| `Blob.type` 为空 | Chrome 某些场景下 `Blob.type` 为空字符串 | `blobValidate` 增加 `size === 0` 检查，空 Blob 视为无效 |
| JSON 错误响应被当作文件 | `responseType: 'blob'` 时，Chrome 不会自动检测 JSON 错误 | 响应拦截器检查 `Content-Type: application/json`，解析错误信息 |
| MIME 类型不匹配 | Chrome 会根据 Blob 的 `type` 做安全检查 | `getMimeType(filename)` 根据扩展名动态设置正确的 MIME 类型 |
| 大文件导出超时 | Chrome 对超时请求的处理较严格 | 下载请求单独设置 `timeout: 300000`（5 分钟） |
| `URL.createObjectURL` 泄漏 | 未释放会导致内存泄漏 | `setTimeout(() => URL.revokeObjectURL(blobUrl), 200)` 延迟释放 |

**标准导出写法：**

```js
// 标准导出（所有列表页统一写法）
function handleExport() {
  proxy.download('module/entity/export', { ...proxy.addDateRange(queryParams.value, dateRange.value) }, `entity_${new Date().getTime()}.xlsx`)
}
```

**标准资源下载写法：**

```js
import { downloadFile } from '@/utils/downloadFile'

// 下载已上传的资源文件
function handleDownload(fileUrl) {
  downloadFile(fileUrl)
}
```

**后端 Content-Disposition 头设置规范：**

后端 `FileUtils.setAttachmentResponseHeader` 已正确设置 `Content-Disposition` 头，同时支持 `filename` 和 `filename*` 两种格式，Chrome 优先使用 `filename*`（RFC 5987 标准）：

```
Content-disposition: attachment; filename=%E9%87%87%E8%B4%AD.xlsx;filename*=utf-8''%E9%87%87%E8%B4%AD.xlsx
Access-Control-Expose-Headers: Content-Disposition,download-filename
download-filename: %E9%87%87%E8%B4%AD.xlsx
```

**禁止项：**

| 问题 | 禁止 | 正确 |
|------|------|------|
| 直接 window.open 下载 | `window.open(downloadUrl)` | `proxy.download()` 或 `downloadFile()` |
| 硬编码 MIME 类型 | `new Blob([data], { type: 'application/vnd...sheet' })` | `getMimeType(filename)` 动态推断 |
| 不检查 Blob 有效性 | 直接 `saveAs(data, filename)` | `blobValidate(data)` 先验证再下载 |
| 不释放 Blob URL | 创建后不调用 `revokeObjectURL` | `setTimeout(() => URL.revokeObjectURL(blobUrl), 200)` |
| 下载超时用默认值 | 10 秒超时 | `timeout: 300000`（5 分钟） |
| 导出不携带筛选条件 | `{ ...queryParams.value }` | `{ ...proxy.addDateRange(queryParams.value, dateRange.value) }` |

### 4.3.8 审核闭环规范

> 基于供应商评估模块的审核闭环实践提炼，适用于所有带审批流程的业务模块（采购申请、采购订单、供应商评估等）。核心目标：**审核意见永久留存、驳回后可修改重提交、审核历程完整可追溯**。

**核心设计思路：**

1. **审核日志表**：独立从表记录每次审批动作（通过/驳回），主表只保留最新审核状态
2. **驳回可重提交**：驳回后用户仍可修改并重新提交，状态自动重置为待审核
3. **审核历程展示**：查看、修改、审批三个弹窗均展示完整审核记录时间线
4. **驳回引导提示**：修改弹窗中驳回状态时显示醒目提示，引导用户参照审核意见修改

---

#### 4.3.8.1 审核日志表设计

每张需要审核的主表应配套一张审核日志从表，命名规则为 `主表名_audit_log`。

**表结构标准：**

| 字段 | 类型 | 说明 |
|------|------|------|
| `log_id` | `bigint` | 主键自增 |
| `主表_id` | `bigint` | 外键关联主表（如 `eval_id`） |
| `audit_action` | `char(1)` | 审核动作：`1`=通过，`2`=驳回 |
| `audit_by` | `varchar(64)` | 审核人用户名 |
| `audit_time` | `datetime` | 审核时间 |
| `audit_remark` | `varchar(500)` | 审核意见 |

**SQL 建表示例：**

```sql
CREATE TABLE pms_supplier_eval_audit_log (
  log_id        BIGINT       NOT NULL AUTO_INCREMENT COMMENT '日志ID',
  eval_id       BIGINT       NOT NULL                COMMENT '评估ID',
  audit_action  CHAR(1)      NOT NULL                COMMENT '审核动作（1通过 2驳回）',
  audit_by      VARCHAR(64)  DEFAULT ''              COMMENT '审核人',
  audit_time    DATETIME                             COMMENT '审核时间',
  audit_remark  VARCHAR(500) DEFAULT ''              COMMENT '审核意见',
  PRIMARY KEY (log_id),
  KEY idx_eval_id (eval_id)
) ENGINE=InnoDB COMMENT='供应商评估审核日志';
```

**Domain 实体：**

主表实体中持有一个 `auditLogList` 字段，用于关联加载审核日志列表：

```java
// 主表实体（如 PmsSupplierEval）
private List<PmsSupplierEvalAuditLog> auditLogList;
// getter / setter
```

日志实体继承 `BaseEntity`，字段与表结构一一对应。

#### 4.3.8.2 后端审核闭环逻辑

**审批方法（auditXxx）：**

审批时同时更新主表状态和写入审核日志：

```java
@Override
@Transactional(rollbackFor = Exception.class)
public int auditEval(Long evalId, String status, String auditRemark)
{
    // 1. 状态校验：只有待审核状态才能审批
    PmsSupplierEval existing = pmsSupplierEvalMapper.selectEvalById(evalId);
    if (existing == null)
    {
        throw new ServiceException("记录不存在");
    }
    if (!"0".equals(existing.getStatus()))
    {
        throw new ServiceException("只有待审核状态的记录才能审批");
    }
    // 2. 更新主表审核字段
    existing.setStatus(status);
    existing.setAuditBy(SecurityUtils.getUsername());
    existing.setAuditTime(new Date());
    existing.setAuditRemark(auditRemark);
    int rows = pmsSupplierEvalMapper.updateEval(existing);
    // 3. 写入审核日志（永久留存）
    PmsSupplierEvalAuditLog auditLog = new PmsSupplierEvalAuditLog();
    auditLog.setEvalId(evalId);
    auditLog.setAuditAction(status);
    auditLog.setAuditBy(SecurityUtils.getUsername());
    auditLog.setAuditRemark(auditRemark);
    pmsSupplierEvalAuditLogMapper.insertAuditLog(auditLog);
    return rows;
}
```

**详情查询方法（selectXxxById）：**

查询详情时同步加载审核日志列表：

```java
@Override
public PmsSupplierEval selectEvalById(Long evalId)
{
    PmsSupplierEval eval = pmsSupplierEvalMapper.selectEvalById(evalId);
    if (eval != null)
    {
        // 加载审核日志列表（按时间正序）
        List<PmsSupplierEvalAuditLog> auditLogList =
            pmsSupplierEvalAuditLogMapper.selectAuditLogByEvalId(evalId);
        eval.setAuditLogList(auditLogList);
    }
    return eval;
}
```

**驳回后重新提交（updateXxx 状态机）：**

修改记录时，若原状态为「已驳回」，自动重置为「待审核」并清空主表审核字段，审核日志保留不动：

```java
@Override
@Transactional(rollbackFor = Exception.class)
public int updateEval(PmsSupplierEval eval)
{
    PmsSupplierEval existing = pmsSupplierEvalMapper.selectEvalById(eval.getEvalId());
    if (existing == null)
    {
        throw new ServiceException("记录不存在");
    }
    // 已审核状态不允许修改
    if ("1".equals(existing.getStatus()))
    {
        throw new ServiceException("已审核状态的记录不允许修改");
    }
    // 驳回状态修改后重置为待审核，清空主表审批信息（审核日志保留）
    if ("2".equals(existing.getStatus()))
    {
        eval.setStatus("0");
        eval.setAuditBy(null);
        eval.setAuditTime(null);
        eval.setAuditRemark(null);
    }
    return pmsSupplierEvalMapper.updateEval(eval);
}
```

**状态机说明：**

```
新增 → 待审核(0) ──审批通过──→ 已审核(1)
              │                  │
              └──审批驳回──→ 已驳回(2)
                               │
                          修改并提交
                               │
                               ▼
                          待审核(0) ← 重新进入审核流程
```

| 原状态 | 操作 | 新状态 | 说明 |
|--------|------|--------|------|
| 待审核(0) | 审批通过 | 已审核(1) | 正常通过流程 |
| 待审核(0) | 审批驳回 | 已驳回(2) | 正常驳回流程 |
| 已驳回(2) | 修改并提交 | 待审核(0) | 重置状态，清空主表审核字段，审核日志保留 |
| 已审核(1) | 修改 | — | 禁止修改（抛异常） |
| 已审核(1) | 删除 | — | 禁止删除（抛异常） |

#### 4.3.8.3 前端审核记录展示规范

**三弹窗统一展示：**

审核记录卡片须在**查看弹窗、修改弹窗、审批弹窗**三个弹窗中统一展示。展示条件为 `auditLogList` 非空（`v-if="xxx.auditLogList && xxx.auditLogList.length"`）。

**卡片位置：**

审核记录卡片统一放在所有业务卡片的最末尾（即「备注」卡片之后）：

```
查看弹窗：基本信息 → 评分信息 → 备注 → 审核记录
修改弹窗：基本信息 → 评分信息 → 备注 → 审核记录（仅驳回后有数据时显示）
审批弹窗：信息摘要 → 评分明细 → 审核记录 → 审批意见（输入区）
```

**审核记录卡片模板：**

```html
<section class="rd-card" v-if="form.auditLogList && form.auditLogList.length">
  <div class="rd-card-header">
    <div class="rd-card-title">
      <span class="rd-card-icon"><svg width="18" height="18"><!-- 审核图标 --></svg></span>
      审核记录
    </div>
  </div>
  <div class="rd-card-body" style="display:block">
    <!-- 驳回提示（仅修改弹窗中、状态为已驳回时显示） -->
    <el-alert v-if="form.status === '2'" type="warning" :closable="false" show-icon class="reject-alert">
      <template #title>该记录已被驳回，请根据审核意见修改后重新提交</template>
    </el-alert>
    <!-- 审核时间线 -->
    <div class="rd-timeline">
      <div class="rd-timeline-item" v-for="log in form.auditLogList" :key="log.logId">
        <div class="rd-timeline-dot"
          :class="{ 'rd-timeline-dot--success': log.auditAction === '1', 'rd-timeline-dot--error': log.auditAction === '2' }">
        </div>
        <div class="rd-timeline-content">
          <div class="rd-timeline-header">
            <span class="rd-timeline-title">
              <el-tag v-if="log.auditAction === '1'" type="success" size="small" effect="light" round>审核通过</el-tag>
              <el-tag v-else-if="log.auditAction === '2'" type="danger" size="small" effect="light" round>审核驳回</el-tag>
            </span>
            <span class="rd-timeline-time">{{ log.auditTime }}</span>
          </div>
          <div class="rd-timeline-body">
            <div class="rd-item"><span class="rd-label">审核人</span><div class="rd-value">{{ log.auditBy || '-' }}</div></div>
          </div>
          <div class="rd-timeline-comment" v-if="log.auditRemark">
            <strong>审核意见：</strong>{{ log.auditRemark }}
          </div>
        </div>
      </div>
    </div>
    <!-- 空状态（查看弹窗中无审核记录时显示） -->
    <div class="rd-empty" v-if="!form.auditLogList || form.auditLogList.length === 0">
      <svg class="rd-empty-icon" width="40" height="40"><!-- 空状态图标 --></svg>
      <p class="rd-empty-text">暂无审核记录</p>
    </div>
  </div>
</section>
```

**关键规则：**

| 规则 | 说明 |
|------|------|
| 审核记录卡片位置 | 所有业务卡片的最末尾（备注之后），不穿插在中间 |
| 展示条件 | `v-if="xxx.auditLogList && xxx.auditLogList.length"`，无记录时不显示卡片（查看弹窗除外，可显示空状态） |
| 驳回提示 Alert | 仅修改弹窗中、`status === '2'` 时显示，引导用户参照审核意见修改 |
| 时间线方向 | 按时间正序排列（最早的在最上方），展示完整审核历程 |
| 审核动作标签 | 通过用 `el-tag type="success"`，驳回用 `el-tag type="danger"`，均用 `effect="light" round` |
| 圆点样式 | 通过用 `rd-timeline-dot--success`，驳回用 `rd-timeline-dot--error` |
| 审批弹窗中的位置 | 审核记录卡片放在信息摘要和审批意见输入区之间 |

**审批弹窗中的审核记录：**

审批弹窗除了展示信息摘要和审批意见输入区，还应在中间展示历史审核记录，让审批人参考之前的审核历程：

```
审批弹窗结构：
├── 信息摘要卡片（基本信息 + 评分明细）
├── 历史审核记录卡片（v-if 有记录时显示）
│   └── rd-timeline 时间线
└── 审批意见卡片（可折叠，含 el-form textarea）
```

#### 4.3.8.4 驳回提示 Alert 样式

修改弹窗中，当记录状态为「已驳回」时，在审核记录卡片顶部显示醒目的警告提示：

```html
<el-alert v-if="form.status === '2'" type="warning" :closable="false" show-icon class="reject-alert">
  <template #title>该记录已被驳回，请根据审核意见修改后重新提交</template>
</el-alert>
```

```css
.reject-alert {
  margin-bottom: 16px;
}
```

**规则：**
- 仅在**修改弹窗**中显示，查看弹窗和审批弹窗不显示
- `type="warning"`，`closable="false"`，`show-icon`
- 提示文案须包含「请根据审核意见修改后重新提交」的引导语

#### 4.3.8.5 禁止项

| 问题 | 禁止 | 正确 |
|------|------|------|
| 审核意见只存主表 | 主表 audit_remark 被覆盖，历史意见丢失 | 独立审核日志表永久留存 |
| 驳回后不能修改 | 已驳回状态禁止修改 | 驳回后允许修改，提交后重置为待审核 |
| 修改弹窗不显示审核记录 | 用户看不到驳回原因 | 修改弹窗展示审核时间线 + 驳回提示 |
| 审核记录穿插在中间 | 审核记录卡片放在基本信息后面 | 统一放在最末尾（备注之后） |
| 审批弹窗无历史记录 | 审批人看不到之前被驳回的历程 | 审批弹窗展示历史审核时间线 |
| 审核记录卡片不可折叠 | 审核记录卡片头部无折叠按钮 | 查看弹窗中审核记录不可折叠（固定展开） |
| 驳回提示用普通文字 | `el-text` 或 `<p>` 显示驳回提示 | 用 `el-alert type="warning"` 醒目提示 |

### 4.3.9 业务操作说明弹窗规范

> 参考实现：`RuoYi-Vue3/ruoyi-ui/src/views/qms/task/index.vue`（检验任务）

查询列表页面**必须**配备"业务操作说明"弹窗，帮助用户理解业务概念、状态流转、表单填写要求和操作流程。弹窗通过状态标签栏右侧的 **tip-pill 按钮** 触发。

#### 4.3.9.1 触发按钮（tip-pill）

按钮固定在状态标签栏（`.status-tabs`）右侧，与状态标签同一行。

```vue
<div class="status-tabs">
  <div class="tabs-track">
    <!-- 状态标签... -->
  </div>
  <button class="tip-pill" @click="showStatusHelp = true">
    <el-icon><QuestionFilled /></el-icon>
    <span>业务操作说明</span>
  </button>
</div>
```

**按钮样式规范：**
- 圆角胶囊样式（`border-radius: 999px`），高度 30px
- 背景色 `#fffaf0`，边框 `1px solid #fde68a`，文字色 `#92400e`
- hover：背景变 `#fffbeb`，边框变 `#f59e0b`
- 图标使用 `QuestionFilled`（Element Plus 内置图标），14px
- 禁止使用 `WarningFilled`（仅安全生产等警示类模块可用）

```css
.tip-pill {
  display: inline-flex; align-items: center; gap: 6px;
  height: 30px; padding: 0 12px;
  background: #fffaf0; border: 1px solid #fde68a; color: #92400e;
  border-radius: 999px; font-size: 13px; font-weight: 500;
  cursor: pointer; white-space: nowrap; flex-shrink: 0;
  transition: all 0.15s ease;
}
.tip-pill:hover { background: #fffbeb; border-color: #f59e0b; color: #78350f; }
.tip-pill .el-icon { font-size: 14px; }
```

#### 4.3.9.2 弹窗容器

```vue
<el-dialog v-model="showStatusHelp" title="{模块名称}业务操作说明" width="820px" append-to-body>
  <div class="status-help-content">
    <!-- 内容章节 -->
  </div>
  <template #footer>
    <el-button type="primary" @click="showStatusHelp = false">我知道了</el-button>
  </template>
</el-dialog>
```

**容器规范：**
- 宽度 `820px`（固定，不可自适应缩小）
- `append-to-body` 必须设置，避免被父容器 `overflow` 裁剪
- 标题格式：`{模块名称}业务操作说明`，如"检验任务业务操作说明"
- 内容区 `.status-help-content` 设 `max-height: 520px; overflow-y: auto`
- 底部固定一个"我知道了"按钮，`type="primary"`

#### 4.3.9.3 内容章节结构（七段式）

弹窗内容**必须**按以下七个章节组织，每段以 `<h4>` 标题开头（左侧蓝色竖线样式），各章节使用不同的高亮卡片颜色区分内容类型：

| 章节 | 标题 | 内容说明 | 推荐卡片颜色 |
|------|------|----------|-------------|
| 一 | **业务释义** | 解释本业务单据是什么、核心概念、行业标准/法规依据 | `highlight-primary`（蓝） |
| 二 | **状态流转图** | 用 `el-tag` + `ArrowRight` 图标展示状态流转路径，含操作按钮提示 | 无（`.status-flow` 灰底） |
| 三 | **各状态说明** | 用 `el-descriptions :column="1" border` 逐条说明每个状态的含义和可执行操作 | 无（`el-descriptions`） |
| 四 | **新增/修改表单填写指南** | 按表单分区说明每个字段的含义、填写要求和必填标记 | `highlight-warning`（黄） |
| 五 | **核心业务规则/填写指南** | 说明执行/录入操作的步骤、关键参数含义、判定规则等 | `highlight-primary`（蓝）/`highlight-danger`（红） |
| 六 | **行业标准/管控说明** | 解释行业标准（如AQL、LEC等）、分级管控、闭环流程等 | `highlight-success`（绿）/`highlight-warning`（黄） |
| 七 | **业务操作流程** | 用 `el-timeline` 组件展示从创建到完成的完整操作步骤 | 无（`el-timeline`） |

> **注意：** 并非所有章节都必须有内容，可根据业务模块复杂度调整。但**一（释义）、二（流转图）、三（状态说明）、四（表单指南）、七（操作流程）** 这五段为**必须项**。

#### 4.3.9.4 内容组件规范

**标题（h4）样式：**

```css
.status-help-content h4 {
  margin: 20px 0 12px 0; color: #303133; font-weight: 600;
  border-left: 4px solid #409eff; padding-left: 10px;
}
.status-help-content h4:first-child { margin-top: 0; }
```

**状态流转图（status-flow）：**

用 `el-tag` 表示状态节点，`ArrowRight` 图标表示流向，小号 `el-tag` 表示操作动作。

```vue
<h4>二、状态流转图</h4>
<div class="status-flow">
  <div class="flow-item">
    <el-tag type="info">待检验</el-tag>
    <el-icon class="flow-arrow"><ArrowRight /></el-icon>
    <el-tag size="small" type="primary">点击「录入」</el-tag>
    <el-icon class="flow-arrow"><ArrowRight /></el-icon>
  </div>
  <div class="flow-item">
    <el-tag type="warning">检验中</el-tag>
    <el-icon class="flow-arrow"><ArrowRight /></el-icon>
    <el-tag size="small" type="primary">提交结果</el-tag>
    <el-icon class="flow-arrow"><ArrowRight /></el-icon>
  </div>
  <div class="flow-item">
    <el-tag type="success">已判定</el-tag>
  </div>
</div>
```

```css
.status-help-content .status-flow {
  display: flex; align-items: center; flex-wrap: wrap; gap: 8px;
  padding: 16px; background-color: #f5f7fa; border-radius: 8px; margin-bottom: 8px;
}
.status-help-content .flow-item { display: flex; align-items: center; gap: 8px; }
.status-help-content .flow-arrow { color: #909399; font-size: 16px; }
```

**高亮卡片（highlight-card）：**

四种颜色语义化使用，**禁止**在同一信息类型上混用颜色：

| 颜色类 | 语义 | 适用场景 |
|--------|------|----------|
| `highlight-primary`（蓝） | 信息/释义 | 业务概念解释、操作指南、核心参数说明 |
| `highlight-success`（绿） | 正面/合格 | 概念解释、合格判定规则、成功流程 |
| `highlight-warning`（黄） | 注意/填写 | 表单填写指南、注意事项、参数选择规则 |
| `highlight-danger`（红） | 警告/重点 | 隐患登记、不合格处理、重要风险提醒 |

```vue
<div class="highlight-card highlight-primary">
  <div class="highlight-card-title">什么是检验任务？</div>
  <div class="highlight-card-body">
    <strong>检验任务（Inspection Task）</strong>是质量管理中用于对物料、半成品或成品进行抽样检验的核心单据。
    <br/><br/>
    检验任务基于<strong>AQL抽样标准</strong>，通过统计抽样方法判定检验批是否合格。
  </div>
</div>
```

```css
.status-help-content .highlight-card { border-radius: 8px; padding: 16px; border: 1px solid; }
.status-help-content .highlight-card-title { font-size: 14px; font-weight: 600; margin-bottom: 8px; display: flex; align-items: center; }
.status-help-content .highlight-card-body { font-size: 13px; color: #606266; line-height: 1.6; }
.status-help-content .highlight-card-body p { margin: 4px 0; }

.status-help-content .highlight-primary { background-color: #ecf5ff; border-color: #a0cfff; }
.status-help-content .highlight-primary .highlight-card-title { color: #409eff; }
.status-help-content .highlight-success { background-color: #f0f9eb; border-color: #b3e19d; }
.status-help-content .highlight-success .highlight-card-title { color: #67c23a; }
.status-help-content .highlight-warning { background-color: #fdf6ec; border-color: #f5dab1; }
.status-help-content .highlight-warning .highlight-card-title { color: #e6a23c; }
.status-help-content .highlight-danger { background-color: #fef0f0; border-color: #fbc4c4; }
.status-help-content .highlight-danger .highlight-card-title { color: #f56c6c; }
```

**状态说明列表（el-descriptions）：**

```vue
<h4>三、各状态说明</h4>
<el-descriptions :column="1" border>
  <el-descriptions-item label="待检验">检验任务创建后的初始状态。可修改任务信息、录入检验结果</el-descriptions-item>
  <el-descriptions-item label="检验中">检验员已开始检验，正在录入检验数据</el-descriptions-item>
  <el-descriptions-item label="已判定">检验结果已提交并自动判定，检验报告已生成</el-descriptions-item>
</el-descriptions>
```

**操作流程时间线（el-timeline）：**

```vue
<h4>七、业务操作流程</h4>
<el-timeline>
  <el-timeline-item type="primary" :hollow="true">
    <strong>创建任务：</strong>点击「新增」创建任务，填写基本信息，保存后编号自动生成
  </el-timeline-item>
  <el-timeline-item type="warning" :hollow="true">
    <strong>录入结果：</strong>在待检验状态下点击「录入」开始检验
  </el-timeline-item>
  <el-timeline-item type="success" :hollow="true">
    <strong>提交结果：</strong>填写完成后点击「提交」，系统自动判定
  </el-timeline-item>
</el-timeline>
```

#### 4.3.9.5 内容编写规范

| 规范项 | 要求 |
|--------|------|
| **释义深度** | 释义须解释业务概念 + 核心方法论 + 行业标准/法规依据（如AQL→GB/T 2828、LEC→安全生产法） |
| **状态流转图** | 必须包含**正常流转**和**异常终止**（作废）两条路径，流转节点之间用 `ArrowRight` 图标连接，操作动作用小号 `el-tag` 标注 |
| **表单指南** | 每个字段说明须包含：字段含义 + 填写方式（手动输入/自动带出/选择器选择）+ 必填标记（`*必填` 红色标记）。按表单分区组织，每个分区一个卡片 |
| **必填标记** | 必填字段后须追加 `<span style="color: #f56c6c;">*必填</span>` |
| **操作流程** | 使用 `el-timeline` + `el-timeline-item`，每个步骤用 `type` 颜色区分阶段（primary→warning→success→info→danger） |
| **排版间距** | 多个高亮卡片之间用 `style="margin-top: 12px"` 间隔；高亮卡片内部段落用 `<p>` 标签，`margin: 4px 0` |
| **文字格式** | 关键术语用 `<strong>` 加粗；提示性文字用 `<p style="color: #e6a23c;">` 黄色标注 |

#### 4.3.9.6 完整 CSS 清单

以下 CSS 必须在页面 `<style scoped>` 中定义（**禁止省略**）：

```css
/* ===== 业务操作说明对话框 ===== */
.status-help-content { max-height: 520px; overflow-y: auto; padding-right: 10px; }
.status-help-content h4 { margin: 20px 0 12px 0; color: #303133; font-weight: 600; border-left: 4px solid #409eff; padding-left: 10px; }
.status-help-content h4:first-child { margin-top: 0; }
.status-help-content .status-flow { display: flex; align-items: center; flex-wrap: wrap; gap: 8px; padding: 16px; background-color: #f5f7fa; border-radius: 8px; margin-bottom: 8px; }
.status-help-content .flow-item { display: flex; align-items: center; gap: 8px; }
.status-help-content .flow-arrow { color: #909399; font-size: 16px; }
.status-help-content .highlight-card { border-radius: 8px; padding: 16px; border: 1px solid; }
.status-help-content .highlight-card-title { font-size: 14px; font-weight: 600; margin-bottom: 8px; display: flex; align-items: center; }
.status-help-content .highlight-card-body { font-size: 13px; color: #606266; line-height: 1.6; }
.status-help-content .highlight-card-body p { margin: 4px 0; }
.status-help-content .highlight-primary { background-color: #ecf5ff; border-color: #a0cfff; }
.status-help-content .highlight-primary .highlight-card-title { color: #409eff; }
.status-help-content .highlight-success { background-color: #f0f9eb; border-color: #b3e19d; }
.status-help-content .highlight-success .highlight-card-title { color: #67c23a; }
.status-help-content .highlight-warning { background-color: #fdf6ec; border-color: #f5dab1; }
.status-help-content .highlight-warning .highlight-card-title { color: #e6a23c; }
.status-help-content .highlight-danger { background-color: #fef0f0; border-color: #fbc4c4; }
.status-help-content .highlight-danger .highlight-card-title { color: #f56c6c; }
```

#### 4.3.9.7 禁止项

| 问题 | 禁止 | 正确 |
|------|------|------|
| 无业务操作说明弹窗 | 查询列表页面缺少"业务操作说明"按钮和弹窗 | 必须配备 tip-pill 按钮 + el-dialog 弹窗 |
| 弹窗内容过于简单 | 只有状态说明和几条业务规则文字 | 必须包含释义、流转图、表单指南、操作流程等七段式内容 |
| 高亮卡片颜色混用 | 同一信息类型使用不同颜色 | 按语义使用：蓝=信息、绿=正面、黄=注意、红=警告 |
| 状态流转图无操作标注 | 只画状态节点，不标注触发操作 | 每个状态转换须用小号 `el-tag` 标注操作动作（如"点击录入"） |
| 表单指南无必填标记 | 必填字段未标注 `*必填` | 必填字段后追加 `<span style="color: #f56c6c;">*必填</span>` |
| 释义缺少行业标准 | 只说业务概念，不提标准依据 | 释义须关联国标/法规（如 GB/T 2828、安全生产法、双重预防机制） |
| 缺少 el-timeline | 操作流程用纯文字段落描述 | 使用 `el-timeline` 组件展示操作步骤 |
| CSS 未完整定义 | 只定义 `.highlight-card` 基础样式，缺少四种颜色变体 | 必须完整定义所有 CSS 类（见 4.3.9.6 节） |

### 4.3.10 Excel 数据导入弹窗规范

> 参考实现：`@/components/ExcelImportDialog/index.vue`
> 适用范围：所有需要 Excel 批量导入的页面（考勤记录、设备台账、员工档案、供应商、物料等）

所有业务模块的 Excel 批量导入**必须**使用统一的 `ExcelImportDialog` 组件，禁止自行编写导入弹窗。该组件采用**顶层页签布局**（文件上传 / 导入结果），导入完成后自动切换到结果页签。

#### 4.3.10.1 组件引用与调用

```vue
<template>
  <!-- 1. 引入组件 -->
  <ExcelImportDialog
    ref="importRef"
    title="考勤机数据导入"
    action="/hr/attendance/importData"
    :template-action="'/hr/attendance/importTemplate'"
    template-file-name="考勤机导入模板"
    update-support-label="是否更新已存在的考勤记录"
    :tips="importTips"
    @success="getList"
  />
</template>

<script setup>
import ExcelImportDialog from '@/components/ExcelImportDialog'

const importRef = ref(null)
const importTips = [
  '文件格式：工号、姓名、打卡时间（yyyy-MM-dd HH:mm:ss）、考勤机号',
  '系统自动按工号+日期分组，取最早打卡为上班、最晚打卡为下班',
  '工号必须与员工档案中的工号一致，否则该行导入失败',
  '导入结果将显示每条数据的处理情况，失败数据可修正后重新导入'
]

function handleImport() {
  importRef.value.open()
}
</script>
```

#### 4.3.10.2 组件 Props 规范

| Prop | 类型 | 必填 | 默认值 | 说明 |
|------|------|------|--------|------|
| `title` | String | 否 | `'数据导入'` | 弹窗标题 |
| `action` | String | **是** | — | 后端导入接口 URL（不含 baseURL） |
| `templateAction` | String | 否 | `''` | 模板下载接口 URL，为空则不显示下载链接 |
| `templateFileName` | String | 否 | `'template'` | 下载模板的文件名前缀 |
| `updateSupportLabel` | String | 否 | `'是否更新已经存在的数据'` | 更新复选框标签文案 |
| `tips` | Array | 否 | `[]` | 导入说明列表，每项为一行提示文字 |
| `updateKeyOptions` | Array | 否 | `[]` | 更新匹配字段选项 `[{label, value}]`，为空则不显示匹配字段选择 |
| `defaultUpdateKey` | String | 否 | `''` | 默认选中的匹配字段值 |

#### 4.3.10.3 布局结构（必须遵循）

弹窗采用**顶层页签**布局，禁止将上传区域和结果区域上下堆叠在同一视图中。

```
┌─────────────────────────────────────────────────┐
│  [文件上传] [导入结果(N)]          ← 顶层页签    │
├─────────────────────────────────────────────────┤
│  页签1：文件上传                                 │
│  ┌───────────────────────────────────────────┐  │
│  │ 导入说明卡片（蓝色背景 + 编号列表）         │  │
│  ├───────────────────────────────────────────┤  │
│  │ 上传区域（虚线边框拖拽 + 操作栏 + 模板下载）│  │
│  └───────────────────────────────────────────┘  │
│                                                  │
│  页签2：导入结果（仅导入后显示）                  │
│  ┌───────────────────────────────────────────┐  │
│  │ 结果概要卡片（渐变背景 + 图标 + 统计数字）   │  │
│  ├───────────────────────────────────────────┤  │
│  │ 子页签：[成功数据(M)] [失败数据(N)]         │  │
│  │ ┌─────────────────────────────────────┐    │  │
│  │ │ 数据表格（border + stripe + 分页）    │    │  │
│  │ │ ← el-pagination                     │    │  │
│  │ └─────────────────────────────────────┘    │  │
│  └───────────────────────────────────────────┘  │
├─────────────────────────────────────────────────┤
│  [重新导入] [返回上传] [确 定] [取 消]  ← 底部按钮 │
└─────────────────────────────────────────────────┘
```

#### 4.3.10.4 核心交互规则

**文件上传页签：**

1. **导入说明卡片**：使用浅蓝背景（`#f0f7ff`），每条提示以蓝色圆形序号开头，文字 13px
2. **拖拽上传区域**：`2px dashed` 虚线边框，hover 时变蓝色边框 + 淡蓝背景
3. **操作栏**：使用 flex 两端对齐——左侧放"更新选项"复选框和匹配字段，右侧放"下载导入模板"链接
4. **更新匹配字段**：勾选"更新已存在数据"后展开匹配字段选择器，使用 `el-radio-group`
5. **弹窗宽度**：统一 `720px`

**导入结果页签（导入完成后自动切换）：**

1. **自动切换**：导入成功/失败后，`topTab` 自动切换到 `'result'`
2. **结果概要卡片**：三种状态渐变背景——成功（绿）、部分成功（黄）、失败（红）
   - 左侧：状态图标（40×40 圆角方块）+ 标题 + 副标题
   - 右侧：成功/失败统计数字（24px 加粗）+ 标签
3. **子页签**：成功数据（绿色标签）和失败数据（红色标签），有失败时默认选中失败页签
4. **失败页签工具栏**：红色左边框背景 + "导出失败数据"按钮 + 提示文字
5. **表格分页**：成功和失败数据表格**必须**配置 `el-pagination`，支持前端分页
   - 默认每页 10 条，可选 `[10, 20, 50, 100]`
   - 布局：`total, sizes, prev, pager, next, jumper`
   - 使用 `background` + `small` 模式
6. **失败原因列**：使用红色文字（`#dc2626`）突出显示

**底部按钮（根据页签动态变化）：**

| 当前页签 | 按钮 |
|----------|------|
| 文件上传（未导入） | `[确 定] [取 消]` |
| 导入结果 | `[重新导入] [返回上传] [取 消]` |

#### 4.3.10.5 后端接口返回格式

后端导入接口**必须**返回以下结构化 JSON：

```json
{
  "code": 200,
  "msg": "共处理40条数据，其中25条成功，15条失败",
  "successNum": 25,
  "failureNum": 15,
  "successList": [
    { "employeeNo": "EMP0001", "employeeName": "张三", "recordDate": "2026-09-01", "result": "导入成功" }
  ],
  "failureList": [
    { "employeeNo": "EMP9999", "employeeName": "未知", "errorReason": "工号不存在于员工档案中" }
  ]
}
```

| 字段 | 类型 | 说明 |
|------|------|------|
| `successNum` | int | 成功条数 |
| `failureNum` | int | 失败条数 |
| `successList` | Array | 成功数据明细，可为 `null` |
| `failureList` | Array | 失败数据明细，可为 `null` |
| `msg` | String | 汇总消息，显示在概要卡片副标题 |

> **注意**：`successList` 和 `failureList` 的字段名由后端返回决定，前端组件通过 `Object.keys()` 动态生成表格列。建议后端在失败明细中包含 `errorReason` 字段（组件会以红色突出显示该列）。

#### 4.3.10.6 样式规范

弹窗使用 `scoped` 样式，CSS 变量引用 Element Plus 主题色（`var(--el-color-primary)`）。关键样式规则：

| 区域 | 类名 | 关键样式 |
|------|------|----------|
| 弹窗 body | `.excel-import-dialog :deep(.el-dialog__body)` | `padding: 0 24px 8px` |
| 顶层页签头 | `.import-tabs :deep(.el-tabs__item)` | `height: 44px; font-size: 14px` |
| 导入提示卡片 | `.tips-card` | `background: #f0f7ff; border: 1px solid #d0e3fb; border-radius: 8px` |
| 上传区域容器 | `.upload-section` | `border: 1px solid #e2e8f0; border-radius: 10px; background: #fafbfc` |
| 结果概要卡片 | `.result-card.is-success` | `background: linear-gradient(135deg, #f0fdf4, #ecfdf5)` |
| 结果概要卡片 | `.result-card.is-warning` | `background: linear-gradient(135deg, #fffbeb, #fef3c7)` |
| 结果概要卡片 | `.result-card.is-error` | `background: linear-gradient(135deg, #fef2f2, #fee2e2)` |
| 表格分页栏 | `.table-pagination` | `border: 1px solid #e2e8f0; border-top: none; background: #fafbfc` |
| 失败工具栏 | `.failure-toolbar` | `background: #fef2f2; border-left: 3px solid #ef4444` |

#### 4.3.10.7 前端分页实现

导入结果数据量可能较大（数百甚至上千条），表格**必须**使用前端分页，禁止一次性渲染全部数据。

```js
// 分页状态
const successPage = reactive({ current: 1, size: 10 })
const failurePage = reactive({ current: 1, size: 10 })

// 前端分页 computed
const successPageData = computed(() => {
  if (!importResult.value?.successList?.length) return []
  const list = importResult.value.successList
  const start = (successPage.current - 1) * successPage.size
  return list.slice(start, start + successPage.size)
})

// 重置时机：open() / handleReset() / handleClose() / handleSuccess() 中都要重置 successPage.current = 1, failurePage.current = 1
```

#### 4.3.10.8 失败数据导出

失败数据子页签**必须**提供"导出失败数据"按钮，使用 `xlsx` 库前端生成 Excel 文件：

```js
function exportFailureData() {
  const data = importResult.value.failureList
  const cols = failureColumns.value
  const header = cols.map(c => c.label)
  const keys = cols.map(c => c.key)
  const rows = data.map(row => keys.map(k => row[k] ?? ''))
  const aoa = [header, ...rows]
  const ws = XLSX.utils.aoa_to_sheet(aoa)
  ws['!cols'] = cols.map(c => ({ wch: Math.max((c.width || 100) / 8, 10) }))
  const wb = XLSX.utils.book_new()
  XLSX.utils.book_append_sheet(wb, ws, '失败数据')
  XLSX.writeFile(wb, `导入失败数据_${new Date().getTime()}.xlsx`)
}
```

#### 4.3.10.9 禁止事项

| 禁止 | 说明 | 正确做法 |
|------|------|----------|
| 自行编写导入弹窗 | 各模块自己实现 el-dialog + el-upload | 统一使用 `@/components/ExcelImportDialog` |
| 结果区域堆叠在下方 | 上传区域和结果区域上下堆叠导致弹窗过长 | 使用顶层页签切换（上传 / 结果） |
| 表格不分页 | 直接 `:data="importResult.failureList"` 渲染全部数据 | 使用 `successPageData` / `failurePageData` computed 分页 |
| 导入后自动关闭弹窗 | 成功后 `visible = false` 用户看不到结果 | 导入后自动切换到结果页签，保持弹窗打开 |
| 错误信息只显示原始英文 | 直接展示 `error.message` | 使用用户友好的中文错误提示 |
| 无失败数据导出功能 | 失败数据只能看不能下载 | 提供"导出失败数据"按钮，前端生成 Excel |
| 弹窗宽度不一致 | 各页面传入不同 width | 统一 `720px` |
| 无导入说明 | 用户不清楚文件格式要求 | 通过 `tips` prop 传入说明列表 |
| 非模板文件无校验 | Controller 直接将 importExcel 结果传给 Service，非模板文件导致 NPE | 在 Controller 中校验 list 非 null/空/全 null，返回中文友好提示（见 4.3.10.10） |

#### 4.3.10.10 后端导入数据校验规范

> **必须在 Controller 的 `importData` 方法中，调用 `ExcelUtil.importExcel()` 之后、调用 Service 之前，对解析结果进行校验。**

**问题背景：** 当用户上传非模板格式的 Excel 文件（表头与模板不匹配）时，`ExcelUtil.importExcel()` 会返回包含 `null` 元素的 List，导致 Service 层调用 getter 方法时抛出 `NullPointerException`，前端显示英文堆栈信息，用户体验极差。

**强制校验代码模板：**

```java
ExcelUtil<XxxEntity> util = new ExcelUtil<>(XxxEntity.class);
List<XxxEntity> list = util.importExcel(file.getInputStream());
// ↓↓↓ 必须加以下校验 ↓↓↓
if (list == null || list.isEmpty() || list.stream().allMatch(java.util.Objects::isNull))
{
    return AjaxResult.error("导入失败！请使用系统提供的标准模板填写数据，不要使用非模板格式的文件。");
}
list.removeIf(java.util.Objects::isNull);
// ↑↑↑ 校验结束 ↑↑↑
String operName = getUsername();
return xxxService.importXxx(list, updateSupport, operName);
```

**校验要点：**

| 校验项 | 说明 |
|--------|------|
| `list == null` | 防止 ExcelUtil 返回 null（极端异常情况） |
| `list.isEmpty()` | 防止空列表（文件有行但表头完全不匹配时 list 可能非空但全 null，也可能为空） |
| `list.stream().allMatch(Objects::isNull)` | 防止表头不匹配时所有行都解析为 null 元素 |
| `list.removeIf(Objects::isNull)` | 清除可能混入的部分 null 元素（部分表头匹配时可能出现） |

**错误提示语标准：** 统一使用 `"导入失败！请使用系统提供的标准模板填写数据，不要使用非模板格式的文件。"`，禁止直接输出 `e.getMessage()` 或英文异常信息。

**Service 层补充要求：** Service 的 `importXxx` 方法中，循环体内必须使用 `try-catch` 包裹每行数据处理逻辑，异常时将该行加入 `failureList` 而非中断整批导入。

#### 4.3.10.11 导入明细列与模板对齐规范

> **`buildSuccessItem` 和 `buildFailureItem` 返回的字段列必须与导入模板（`@Excel` 注解字段）对齐，确保导出的失败数据可修正后直接重新导入。**

**问题背景：** 早期实现的 `buildFailureItem` / `buildSuccessItem` 仅返回 3~6 个字段，而导入模板可能有 10~30 列。导致两个问题：
1. 失败明细中出现了自动生成编码字段（如供应商编码、设备编号），该字段在导入失败时为空，展示无意义；
2. 导出的失败数据 Excel 列数远少于模板，用户无法直接修正后重新导入。

**强制规则：**

| 规则 | 说明 |
|------|------|
| **失败明细排除自动编码字段** | 系统自动生成的编码字段（如 `supplierCode`、`equipmentCode`、`customerNo`、`leadNo`、`materialCode`）在失败时为空，**不得**出现在 `buildFailureItem` 返回结果中 |
| **成功明细可保留自动编码字段** | `buildSuccessItem` 可以保留自动编码字段（因为成功时编码已生成），放在第一个位置 |
| **失败/成功明细列与 `@Excel` 注解对齐** | 明细项的字段集 = Domain 类中所有带 `@Excel` 注解且 `type ≠ EXPORT` 的字段 + `result` / `errorReason`。`EXPORT` 类型字段（仅导出用，导入时自动查询填充）在失败明细中可省略，但在成功明细中建议保留 |
| **字典字段转换为文字标签** | 明细中的字典类字段（`readConverterExp` 或 `dictType`）必须转换为文字标签展示，不得直接显示编码值。使用 `ExcelUtil.convertByExp()` 或 `DictUtils.getDictLabel()` |
| **日期/数值统一 `toString()`** | `Date`、`BigDecimal`、`Integer` 等类型字段在放入 Map 前必须做 `null` 判断并调用 `toString()`，避免序列化后显示为时间戳或科学计数法 |
| **前端 `importColumnLabels` 同步更新** | 后端明细列变化后，前端 `.vue` 文件中的 `importColumnLabels` 对象必须同步更新所有字段的中文标题映射 |

**`buildFailureItem` 代码模板：**

```java
/**
 * 构建失败明细项（列与导入模板对齐，去掉自动生成编码）
 */
private Map<String, Object> buildFailureItem(XxxEntity row, String errorReason)
{
    Map<String, Object> item = new LinkedHashMap<>();
    // ↓ 不包含自动编码字段（如 xxxCode），从用户填写的第一个字段开始
    item.put("name", row.getName() != null ? row.getName() : "");
    item.put("type", dictText(row.getType(), "0=类型A,1=类型B"));  // 字典转文字
    item.put("amount", row.getAmount() != null ? row.getAmount().toString() : "");  // 数值 toString
    item.put("date", row.getDate() != null ? row.getDate().toString() : "");  // 日期 toString
    // ... 其他所有 @Excel 字段
    item.put("errorReason", errorReason);  // 最后放错误原因
    return item;
}

/**
 * 将编码转换为文字标签（用于明细展示）
 */
private String dictText(String code, String converterExp)
{
    if (StringUtils.isEmpty(code)) { return ""; }
    String label = ExcelUtil.convertByExp(code, converterExp, ",");
    return StringUtils.isNotEmpty(label) ? label : code;
}
```

> 对于使用 `dictType` 而非 `readConverterExp` 的字典字段，`dictText` 方法应改用 `DictUtils.getDictLabel(dictType, code, "")`。

**`buildSuccessItem` 代码模板：**

```java
private Map<String, Object> buildSuccessItem(XxxEntity row, String result)
{
    Map<String, Object> item = new LinkedHashMap<>();
    // 成功时编码已生成，放在第一位
    item.put("xxxCode", row.getXxxCode() != null ? row.getXxxCode() : "");
    // 其余字段与 buildFailureItem 完全一致
    item.put("name", row.getName() != null ? row.getName() : "");
    // ... 与 buildFailureItem 相同的字段集
    item.put("result", result);  // 最后放结果
    return item;
}
```

**各模块自动编码字段排除清单：**

| 模块 | Domain 类 | 自动编码字段（失败明细排除） |
|------|-----------|------------------------------|
| 供应商 | `WmsSupplier` | `supplierCode` |
| 设备台账 | `DmsEquipment` | `equipmentCode` |
| 客户 | `MkCustomer` | `customerNo` |
| 线索 | `MkLead` | `leadNo` |
| 物料 | `WmsMaterial` | `materialCode` |
| BOM | `MmsBom` | `bomNo`（导入模板无此字段，无需排除） |
| 员工 | `HrEmployee` | 无自动编码（工号为用户填写） |
| 联系人 | `MkContact` | 无自动编码 |
| 参训人员 | `SafetyTrainingAttendee` | 无自动编码 |
| 请假余额 | `HrLeaveBalance` | 无自动编码 |
| 供货清单 | `PmsSupplierCatalog` | 无自动编码 |
| 盘点明细 | `WmsStockTakeDetail` | 无自动编码 |

**禁止事项（补充）：**

| 禁止 | 说明 | 正确做法 |
|------|------|----------|
| 失败明细包含自动编码字段 | 供应商编码等自动字段在失败时为空，展示无意义 | 从 `buildFailureItem` 中移除 |
| 明细列数少于模板 | 导出失败数据只有 4 列，用户无法修正后重新导入 | 所有 `@Excel` 字段（排除 EXPORT 类型）都应在明细中 |
| 字典字段显示编码值 | 用户看到 `0`/`1` 不知道含义 | 使用 `dictText()` 转换为文字标签 |
| 前端 `importColumnLabels` 未同步 | 后端新增了字段但前端无标题映射，表格显示英文 key | 后端改列后必须同步更新前端 `importColumnLabels` |
| Date/BigDecimal 直接放入 Map | 序列化后显示为时间戳或科学计数法 | `null` 判断 + `toString()` |

### 4.3.11 导出功能规范（**强制**）

> 全平台导出已于 2026-09 完成统一治理：日期格式化 106 处、字典转换 110+ 处、delFlag 转换 26 处、13 个 CSV 前端导出页改为 XLSX。后续新增导出必须遵循本节。

#### 一、统一格式：一律 XLSX，禁止 CSV

- **后端导出**（`ExcelUtil.exportExcel`）天然输出 XLSX，是标准模式（参考 `DmsWorkOrderController`）
- **前端取数导出**（需前端计算列/合并列的页面，如库存"仓库/库区/库位"合并列）必须使用 `@/utils/csvExport` 的 `downloadXlsx()`，**禁止使用 `downloadCsv()`**（保留仅作兼容）
- 导出文件命名：`{业务名}_${new Date().getTime()}.xlsx`

#### 二、字段一致性：导出列 = 列表列

- Domain 的 `@Excel` 字段集合必须与前端列表列（含列显隐面板）保持一致
- 新增列表列时同步检查：列表有 → `@Excel(name="同名中文")`；列表没有的内部字段（员工ID、组织ID、租户字段等）不得出现在导出中
- 前端计算列（如单位字典转换、多列合并）若后端 Domain 无对应存储字段，可用前端 `downloadXlsx` 模式保持所见即所得

#### 三、日期字段必须显式 dateFormat

```java
// ✅ 正确：日期时间字段
@JsonFormat(pattern = "yyyy-MM-dd HH:mm:ss")
@Excel(name = "报修时间", width = 30, dateFormat = "yyyy-MM-dd HH:mm:ss")
private Date reportTime;

// ✅ 正确：纯日期字段
@Excel(name = "发证日期", dateFormat = "yyyy-MM-dd")
private Date issueDate;

// ❌ 错误：缺 dateFormat，导出显示英文（Tue Aug 31 18:38:22 CST 2026）
@Excel(name = "报修时间", width = 30)
private Date reportTime;
```

**格式选择**：字段名含 `Time`/`clockIn`/`clockOut` 等时间语义 → `yyyy-MM-dd HH:mm:ss`；其余日期 → `yyyy-MM-dd`；有 `@JsonFormat` 时优先沿用其 pattern。

#### 四、字典/状态字段必须转换为描述

```java
// ✅ 方式1：关联字典（优先）
@Excel(name = "假别", dictType = "hr_leave_type")
private String leaveType;

// ✅ 方式2：readConverterExp 映射（无字典的简单枚举）
@Excel(name = "删除标志", readConverterExp = "0=正常,2=已删除")
private String delFlag;

// ❌ 错误：裸码值，用户看到 0/1/2 无法理解
@Excel(name = "假别")
private String leaveType;
```

**判定规则**：字段名含 `type/status/state/level/grade/flag/category/result/priority/severity/mode/form/method/source` 等枚举语义时，必须配 `dictType`（从 `sys_dict_type` 选取对应模块字典）或 `readConverterExp`。纯名称/编码/描述类字段（`*Name/*Code/*No/remark` 等）不需要。

**delFlag 统一口径**：所有带 `@Excel` 的 `delFlag` 统一 `readConverterExp = "0=正常,2=已删除"`。

#### 五、复杂内容字段用 handler 美化

含结构化内容（如 JSON 任务清单）的文本字段，导出时用自定义 handler 转换为可读文本（参考 `DmsFaultDescriptionExcelHandler` + `@Excel(handler = ...)`），handler 类实现 `com.ruoyi.common.utils.poi.ExcelHandlerAdapter` 接口。

#### 六、前端导出钩子统一

- 勾选导出：`proxy.withExportIds({...queryParams}, ids.value, '主键字段')`，后端按主键过滤；复合主键页面按复合键对象集合匹配
- 导出传参必须与列表查询一致（含 dateRange、Tab 状态筛选），否则导出口径与用户所见不符
- 导出超时已统一 5 分钟（`utils/request.js` timeout 300000），无需页面单独配置

### 4.3.12 前端错误提示规范（**强制**，2026-10-20 新增）

> 全平台 175 处静默 `.catch(() => {})` 已统一治理（DMS 32 / WMS 35 / MK 108）。后续新增与迭代**必须**遵循本节，禁止无差别静默吞异常。

#### 一、统一文案口径

请求失败提示**一律**采用：

```
{操作}失败：{后端原因}
```

- `{操作}`：动词短语，如「删除」「提交」「审批」「部署」「保存」「批量删除」「开始盘点」
- `{后端原因}`：优先 `e?.message`（后端 ServiceException 的中文提示），取不到再回退 `e`

```js
// ✅ 正确
.catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('删除失败：' + (e?.message || e)) })

// ❌ 禁止：静默吞异常
.catch(() => {})

// ❌ 禁止：无上下文
.catch(e => { proxy.$modal.msgError(e.message) })
```

#### 二、必须提示的失败（写操作，A 类）

以下操作失败**必须**给用户明确提示，否则用户会误以为成功：

| 类型 | 典型操作 |
|------|----------|
| 数据变更 | 新增 / 修改 / 保存 / 删除 / 批量删除 |
| 状态流转 | 提交 / 审批通过 / 驳回 / 作废 / 撤销 / 终止 / 归档 / 发布 |
| 业务动作 | 部署 / 执行移库 / 开始盘点 / 发货 / 签收 / 退货 / 领取 / 转化线索 / 兑现 |
| 数据生成 | 生成数据表 / 自动生成计划 / 自动取价 / 发票识别 |
| 文件操作 | 附件上传 / 导入 / 导出失败 |

#### 三、必须静默降级的失败（只读数据，B 类）

只读的统计、下拉、图表数据加载失败**不弹错误框**，但必须**显式赋值降级**，禁止只写 `catch(() => {})`：

```js
// ✅ 统计计数：重置为空对象，避免 Tab 显示 NaN/上次残留
listXxx().then(res => { statusCounts.value = counts }).catch(() => { statusCounts.value = {} })

// ✅ 下拉数据源：给出轻提示（不阻断主流程），并说明后果
listUser().then(res => { userOptions.value = res.rows })
  .catch(e => { proxy.$modal.msgWarning('用户列表加载失败，办理人下拉将为空：' + (e?.message || e)) })

// ✅ 图表数据：警告提示
getTrend().then(res => render(res.data)).catch(e => { proxy.$modal.msgWarning('趋势数据加载失败：' + (e?.message || e)) })

// ❌ 禁止：只写空 catch，失败后状态不确定
listXxx().then(...).catch(() => {})
```

#### 四、保持静默的场景（C 类，白名单）

**仅以下场景**允许 `.catch(() => {})`：

1. `proxy.$modal.confirm / prompt` 的**取消分支**（用户主动取消，不是错误）
2. `el-form.validateField` 等**校验 Promise**（失败由表单自身展示）
3. 已在内层 catch 给出提示后的**外层确认框取消**

**区分方法**（强制）：在会抛取消信号的操作中，用以下模式过滤：

```js
.catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('删除失败：' + (e?.message || e)) })
```

> Element Plus 的 `ElMessageBox.confirm/prompt` 在用户取消/reject 时抛 `'cancel'` 或 `'close'`，必须过滤，否则用户点「取消」也会看到错误提示。

#### 五、嵌套 Promise 的处理约定

批量操作、串行调用等嵌套结构，**内层必须提示，外层只过滤取消**：

```js
// ✅ 正确：内层报错，外层静默（外层拿到的是内层已处理的 Promise，或用户取消）
proxy.$modal.confirm('确认批量删除？').then(() => {
  return Promise.all(ids.value.map(id => del(id)))
}).then(() => { proxy.$modal.msgSuccess('删除成功'); getList() })
  .catch(e => { if (e !== 'cancel' && e !== 'close') proxy.$modal.msgError('批量删除失败：' + (e?.message || e)) })
```

#### 六、自查清单（提交前必查）

- [ ] 全局搜索 `.catch(() => {})`，确认每一处都属于 C 类白名单
- [ ] 所有写操作失败路径都有 `{操作}失败：{原因}` 提示
- [ ] 所有统计/下拉失败都显式赋降级值（不能只留空 catch）
- [ ] 取消/关闭信号已用 `e !== 'cancel' && e !== 'close'` 过滤
- [ ] 提示文案带操作动词，不出现「操作失败」「系统错误」这类无语境文案（除非确实是兜底）
- [ ] 未改动后端 message，直接透传 `e?.message`

### 4.3.13 树形勾选与筛选规范（**强制**，2026-10-29 新增）

> 起因：角色管理「修改/新增」弹窗菜单树中，先在搜索框筛选菜单（如「查询」）再点「全选」，结果整棵树的全部节点都被勾选，被过滤隐藏的菜单权限也一并带入。根因是全选按钮直接 `setCheckedNodes(全量节点数据)`，未感知筛选状态。后续所有含「搜索筛选 + 树形勾选」交互的页面（菜单权限树、部门树、业务分类树等）均须遵循本规范。

#### 一、强制规则

1. **全选/全不选必须感知筛选状态**：树组件存在搜索框（`el-tree` + `filter-node-method`）时，「全选/全不选」按钮**禁止**直接对全量节点数据调用 `setCheckedNodes(allNodes)`；必须只作用于**筛选命中的节点**。
2. **仅匹配自身名称的节点**：筛选命中集合只取**自身 label 命中搜索词**的节点；父级目录即使因子节点命中而被显示出来，也**不得**纳入全选集合——否则父子联动（`check-strictly` 为 false）开启时，勾选父目录会把未命中的隐藏子级一并勾上。
3. **父级权限靠半选兜底**：筛选全选只勾叶子/命中节点后，父级目录会自动呈半选状态；提交时统一用 `getCheckedKeys() + getHalfCheckedKeys()` 合并收集（现有 `getMenuAllCheckedKeys` 模式），父级权限 ID 不会丢失，无需显式勾选父级。
4. **无筛选时保持全量语义**：搜索框为空时，「全选」恢复为对全量节点数据 `setCheckedNodes(allNodes)` 的原始行为。
5. **过滤不改变数据**：`el-tree.filter()` 只隐藏不匹配节点，节点数据仍在 store 中；任何基于「当前可见节点」的批量操作，判定依据必须是筛选条件本身（label 匹配），不得依赖 DOM 可见性。

#### 二、标准实现（参考角色管理 `system/role/index.vue`）

```js
/** 树权限（全选/全不选）— 切换按钮 */
function toggleTreeNodeAll(type) {
  if (type == 'menu') {
    menuNodeAll.value = !menuNodeAll.value
    // 存在搜索筛选时，仅作用于筛选命中的节点，不影响被过滤隐藏的节点
    menuRef.value.setCheckedNodes(menuNodeAll.value ? getMenuFilterMatchedNodes() : [])
  } else if (type == 'dept') {
    deptNodeAll.value = !deptNodeAll.value
    deptRef.value.setCheckedNodes(deptNodeAll.value ? deptOptions.value : [])
  }
}

/** 获取树中匹配当前搜索条件的节点列表（无搜索时返回全部节点） */
function getMenuFilterMatchedNodes() {
  const text = (menuFilterText.value || "").trim()
  if (!text) return menuOptions.value
  const matched = []
  const walk = (list) => {
    list.forEach(item => {
      // 仅取自身名称命中的节点；父级目录若因子节点命中而显示，不参与全选，
      // 避免父子联动开启时把未命中的隐藏子级一并勾选
      if (item.label && item.label.indexOf(text) !== -1) {
        matched.push(item)
      }
      if (item.children && item.children.length) {
        walk(item.children)
      }
    })
  }
  walk(menuOptions.value)
  return matched
}
```

#### 三、禁止项

- **禁止**筛选生效时对全量节点 `setCheckedNodes(allNodes)` / `setCheckedKeys(allKeys)`（会把隐藏节点全勾上）
- **禁止**把因子节点命中而显示的父级目录纳入筛选全选集合（父子联动下会级联勾选隐藏子级）
- **禁止**通过遍历 DOM 可见节点（`node.visible`）做全选判定，必须以筛选条件匹配为准

#### 四、验证要求（提交前必查）

- 搜索关键词后点「全选」：实际勾选节点数必须等于筛选命中节点数，且勾选样本全部含关键词
- 清空搜索后点「全选」：恢复整树全选
- 筛选全选后直接提交：勾选 + 半选合并集合完整，父级权限 ID 不丢失
- 已验证基准：搜索「查询」后全选，1485 个可见节点命中 219 个，实际勾选精确 219/219

### 4.4 弹框选择器规范

> 详见 `design/picker-component-style-guide.md`

#### 4.4.1 人员/部门选择

表单中选人/选部门**必须**使用弹框选择器组件，禁止 `el-select` 下拉或 `el-tree-select`。

**人员选择：**

```vue
<!-- 1. 引入组件 -->
import UserPicker from '@/components/UserPicker/index.vue'

<!-- 2. 表单字段：只读输入框 + 搜索按钮 + 清除按钮 -->
<el-form-item label="采购员" prop="userId">
  <el-input v-model="form.userName" readonly placeholder="请选择采购员"
    style="width: 100%" @click="openUserPicker">
    <template #append>
      <el-button icon="Search" @click="openUserPicker" />
    </template>
    <template #suffix>
      <el-icon v-if="form.userName" class="clear-icon" @click.stop="clearUser">
        <CircleClose />
      </el-icon>
    </template>
  </el-input>
</el-form-item>

<!-- 3. 弹框组件放在 dialog 之后 -->
<user-picker ref="userPickerRef" title="选择采购员" @confirm="onUserPickerConfirm" />

<!-- 4. 脚本方法 -->
function openUserPicker() {
  proxy.$refs.userPickerRef.open(form.value.userId)
}
function onUserPickerConfirm(user) {
  form.value.userId = user.userId
  form.value.userName = user.nickName
  if (user.deptId) {
    form.value.deptId = user.deptId
    form.value.deptName = user.deptName
  }
}
function clearUser() {
  form.value.userId = undefined
  form.value.userName = undefined
}
```

**部门选择：**

```vue
import DeptPicker from '@/components/DeptPicker/index.vue'

<dept-picker ref="deptPickerRef" title="选择部门" :disabled-ids="[100]" @confirm="onDeptPickerConfirm" />

function openDeptPicker() {
  proxy.$refs.deptPickerRef.open(form.value.deptId)
}
function onDeptPickerConfirm(dept) {
  form.value.deptId = dept.deptId
  form.value.deptName = dept.deptName
}
function clearDept() {
  form.value.deptId = undefined
  form.value.deptName = undefined
}
```

**清除按钮样式：**

```css
.clear-icon {
  cursor: pointer;
  color: #c0c4cc;
  font-size: 14px;
}
.clear-icon:hover {
  color: #909399;
}
```

**reset 函数注意事项：**

```js
function reset() {
  form.value = {
    // ... 其他字段
    userId: undefined,
    userName: undefined,
    deptId: undefined,
    deptName: undefined,
  }
  proxy.resetForm('xxxRef')
}
```

**禁用场景（不使用弹框选择器）：**

1. 工具栏筛选下拉（如看板页面的「负责人筛选」）
2. 只读详情展示（仅展示文本）
3. 表格列展示（仅显示名称）

#### 4.4.2 业务实体选择（供应商/客户/物料）

表单中选择供应商、客户、物料等业务实体时，**必须**使用对应的弹框选择器组件，禁止 `el-select` 下拉。当实体数据量超过50条或需要展示多列信息辅助选择时，尤其必须使用弹框。

**组件清单：**

| 组件 | 路径 | 用途 |
|------|------|------|
| `MaterialPicker` | `@/components/MaterialPicker/index.vue` | 物料/产品选择 |
| `InventoryPicker` | `@/components/InventoryPicker/index.vue` | 库存物料选择（含批次/库位/可用量） |
| `SupplierPicker` | `@/components/SupplierPicker/index.vue` | 供应商选择 |
| `CustomerPicker` | `@/components/CustomerPicker/index.vue` | 客户选择 |

**供应商选择示例：**

```vue
<!-- 1. 引入组件 -->
import SupplierPicker from '@/components/SupplierPicker/index.vue'

<!-- 2. 表单字段：只读输入框 + 搜索/清除按钮（#append方式） -->
<el-form-item label="供应商" prop="supplierId">
  <el-input v-model="form.supplierName" readonly placeholder="请选择供应商"
    style="width: 100%" @click="openSupplierPicker">
    <template v-if="form.supplierName" #append>
      <el-button icon="CircleClose" @click.stop="clearSupplier" />
    </template>
    <template v-else #append>
      <el-button icon="Search" @click="openSupplierPicker" />
    </template>
  </el-input>
</el-form-item>

<!-- 3. 弹框组件放在 dialog 之后 -->
<supplier-picker ref="supplierPickerRef" title="选择供应商" @confirm="onSupplierPickerConfirm" />

<!-- 4. 脚本方法 -->
const supplierPickerRef = ref(null)
function openSupplierPicker() { supplierPickerRef.value.open(form.value.supplierId) }
function onSupplierPickerConfirm(supplier) {
  form.value.supplierId = supplier.supplierId
  form.value.supplierName = supplier.supplierName
}
function clearSupplier() {
  form.value.supplierId = undefined
  form.value.supplierName = undefined
}
```

> **按钮位置规范**：业务实体选择器使用 `#append` 方式放置搜索/清除按钮（区别于人员/部门使用 `#suffix`），与 BOM 管理产品选择保持一致。已选择时显示清除按钮（`CircleClose`），未选择时显示搜索按钮（`Search`）。

> **多选模式行点击规范（强制）**：多选模式的弹框选择器（使用 `el-table` 的 `type="selection"` 列）**必须**绑定 `@row-click` 事件，实现点击行任意位置切换勾选状态。`onRowClick` 中须判断 `column.type === 'selection'` 时跳过，避免双重切换。详见 `design/picker-component-style-guide.md` 第 7 节。

**何时使用弹框选择器 vs el-select：**

| 场景 | 控件 | 原因 |
|------|------|------|
| 供应商选择 | `SupplierPicker` 弹框 | 数据量大，需展示编码/名称/类型/联系人等多列 |
| 客户选择 | `CustomerPicker` 弹框 | 数据量大，需展示编号/名称/等级/状态等多列 |
| 物料/产品选择 | `MaterialPicker` 弹框 | 数据量大，需展示编码/名称/类型/规格/单位等多列 |
| 库存物料选择 | `InventoryPicker` 弹框 | 需展示物料+批次+库位+可用数量，适用于出库/移库 |
| 仓库选择 | `el-select filterable` | 数据量小（通常<20），名称即可表达 |
| 字典类型选择 | `el-select` | 固定字典项，数据量极小 |

### 4.5 Composables 复用

项目提供两个通用组合式函数：

| 函数 | 路径 | 用途 |
|------|------|------|
| `useColumnResize` | `@/composables/useColumnResize.js` | 表格列宽拖拽持久化（双重存储：localStorage + 后端，优先级：个人 > 全局 > 默认） |
| `useDetailCard` | `@/composables/useDetailCard.js` | 卡片折叠状态 + 金额格式化 |

---

## 五、UI/UX 设计规范

> 详见 `design/detail-page-style-guide.md`

### 5.1 详情页卡片式设计

将默认的 `el-collapse` + `el-descriptions` 平铺表格式详情页，重构为**卡片式详情页**。

**核心组件类名（统一 `rd-` 前缀）：**

| 类名 | 组件 |
|------|------|
| `rd-dialog` | el-dialog 样式覆盖 |
| `rd-detail-header` | 标题横幅 |
| `rd-page` | 页面容器 |
| `rd-card` / `rd-card-header` / `rd-card-body` | 卡片 |
| `rd-grid` / `rd-item` | 信息网格 |
| `rd-label` / `rd-value` | 字段标签与值 |
| `rd-amount` | 金额高亮 |
| `rd-timeline` | 时间线 |
| `rd-empty` | 空状态 |
| `rd-collapse-btn` | 折叠按钮 |

**全局样式文件：** `src/assets/styles/detail-page.scss`

### 5.2 标题横幅（Detail Header）

用于 el-dialog 的 `#header` 插槽，替代默认纯文字标题。

```html
<el-dialog v-model="open" width="1080px" append-to-body draggable class="rd-dialog">
  <template #header>
    <div class="rd-detail-header">
      <div class="rd-detail-header-icon">
        <!-- SVG 图标 18x18 -->
      </div>
      <span class="rd-detail-header-title">采购详情</span>
      <div class="rd-detail-header-sub" v-if="form.orderNo">
        <span class="rd-detail-header-divider"></span>
        <span class="rd-detail-header-no">编号：{{ form.orderNo }}</span>
        <dict-tag :options="pms_purchase_status" :value="form.status" />
      </div>
    </div>
  </template>
  <!-- 卡片内容 -->
</el-dialog>
```

**视觉规范：**
- 背景：`linear-gradient(135deg, #1e3a8a 0%, #2563eb 60%, #3b82f6 100%)`
- 图标块：36×36，半透明白底 `rgba(255,255,255,0.2)` + 毛玻璃
- 主标题：16px 白色粗体
- 编号：12px 半透明白色 `rgba(255,255,255,0.85)`，等宽数字

### 5.3 卡片（Card）

每个业务模块封装为独立卡片，支持折叠。

```html
<section class="rd-card">
  <div class="rd-card-header" @click="toggleCard('basic')">
    <div class="rd-card-title">
      <span class="rd-card-icon"><!-- SVG 18x18 --></span>
      基本信息
    </div>
    <button class="rd-collapse-btn" :class="{ 'is-collapsed': collapsedCards.basic }">
      <svg><!-- 折叠箭头 --></svg>
    </button>
  </div>
  <div class="rd-card-body" v-show="!collapsedCards.basic">
    <!-- 内容 -->
  </div>
</section>
```

### 5.4 信息网格（Info Grid）

替代 `el-descriptions`，用于卡片内字段展示。

```html
<div class="rd-grid">
  <div class="rd-item">
    <span class="rd-label">采购单号</span>
    <div class="rd-value">{{ detailData.orderNo }}</div>
  </div>
  <div class="rd-item">
    <span class="rd-label">状态</span>
    <div class="rd-value"><dict-tag :options="pms_purchase_status" :value="detailData.status" /></div>
  </div>
  <!-- 全宽字段 -->
  <div class="rd-item rd-item--full">
    <span class="rd-label">备注</span>
    <div class="rd-value">{{ detailData.remark || '暂无备注' }}</div>
  </div>
</div>
```

### 5.5 色彩系统

| 语义 | 色值 | 用途 |
|------|------|------|
| 主色 600 | `#2563EB` | 卡片图标色、主操作 |
| 主色 700 | `#1D4ED8` | 标题渐变中段 |
| 主色 900 | `#1E3A8A` | 标题渐变起点 |
| 主色 500 | `#3B82F6` | 标题渐变终点 |
| 成功 500 | `#10B981` | 通过、成功状态 |
| 错误 500 | `#EF4444` | 驳回、错误 |
| 金额红 | `#DC2626` | **详情页所有金额文字**（统一标红） |
| 警告 500 | `#F59E0B` | 审批意见引用块 |
| 灰色 900 | `#111827` | 卡片标题、字段值 |
| 灰色 500 | `#6B7280` | 字段标签 |
| 灰色 400 | `#9CA3AF` | 空状态、占位文字 |
| 灰色 200 | `#E5E7EB` | 卡片边框 |
| 灰色 50 | `#F9FAFB` | 卡片头部渐变起点 |
| 页面背景 | `#F8FAFC → #F1F5F9` | el-dialog body 渐变背景 |

### 5.6 金额展示规范（详情页统一标红）

详情页中**所有金额字段统一使用红色**显示，使金额在视觉上醒目突出。

**类名组合：**

```html
<!-- 大号金额（总金额/退货金额等关键字段） -->
<div class="rd-value rd-value--large rd-amount">￥{{ formatAmount(form.totalAmount) }}</div>

<!-- 普通金额（明细行单价/金额等） -->
<div class="rd-value rd-amount">￥{{ formatAmount(row.unitPrice) }}</div>
```

**视觉规范：**

| 属性 | 值 | 说明 |
|------|-----|------|
| 颜色 | `#DC2626` | 红色，所有金额统一 |
| 字重 | `700` | 粗体 |
| 字号（大号） | `18px` | `rd-value--large` + `rd-amount` |
| 字号（普通） | `14px` | `rd-amount` |
| 数字格式 | `tabular-nums` | 等宽数字对齐 |
| 前缀 | `￥` | 人民币符号 |
| 格式化 | `formatAmount(val)` | 千分位 + 两位小数 |

**全局样式定义：** `src/assets/styles/detail-page.scss`

```css
.rd-amount {
  font-variant-numeric: tabular-nums;
  font-weight: 700;
  color: #dc2626;       /* 统一红色 */
}
.rd-amount--negative {
  color: #dc2626;       /* 保留兼容，颜色一致 */
}
```

**使用约定：**

1. 详情页信息网格（`rd-grid`）中的金额字段，`rd-value` 上追加 `rd-amount` 类
2. 关键金额（总金额/退货金额等）追加 `rd-value--large` 放大字号
3. 明细表格中的金额列，用 `#default` 插槽 + `formatAmount`，可加内联 `style="color: #dc2626; font-weight: 700"` 或 `class="rd-amount"`
4. **不再区分正负金额**，所有金额统一红色（原 `rd-amount--negative` 保留兼容但颜色相同）
5. 金额为空或 0 时显示 `￥0.00`，不使用灰色占位

### 5.7 字体系统

| 层级 | 字号 | 字重 | 用途 |
|------|------|------|------|
| 标题横幅主标题 | 16px | 700 | "XX详情" |
| 卡片标题 | 16px | 700 | 基本信息、明细信息 |
| 字段值大 | 18px | 700 | 金额 |
| 字段值 | 14px | 500 | 普通字段内容 |
| 字段标签 | 12px | 500 | 字段名称 |
| 横幅编号 | 12px | 500 | 编号文字（等宽数字） |

### 5.8 间距系统

基础单位 **4px**，主要使用 8px 倍数：

| Token | 值 | 用途 |
|-------|-----|------|
| space-1 | 4px | 标签圆点 |
| space-2 | 8px | 标签与值间距 |
| space-3 | 12px | 卡片头部内边距 |
| space-4 | 16px | 卡片间距 |
| space-5 | 20px | 卡片主体内边距 |
| space-6 | 24px | 网格列间距 |

### 5.9 时间线（Timeline）

用于审批记录、操作日志等流程类信息。

```html
<div class="rd-timeline">
  <div class="rd-timeline-item">
    <div class="rd-timeline-dot rd-timeline-dot--success"></div>
    <div class="rd-timeline-content">
      <div class="rd-timeline-header">
        <span class="rd-timeline-title"><!-- el-tag 状态 --></span>
        <span class="rd-timeline-time">{{ time }}</span>
      </div>
      <div class="rd-timeline-body">
        <div class="rd-item"><!-- 信息项 --></div>
      </div>
      <div class="rd-timeline-comment" v-if="opinion">
        <strong>审批意见：</strong>{{ opinion }}
      </div>
    </div>
  </div>
</div>
```

### 5.10 空状态（Empty State）

```html
<div class="rd-empty">
  <svg class="rd-empty-icon" width="40" height="40"><!-- 图标 --></svg>
  <p class="rd-empty-text">暂无审批记录</p>
</div>
```

### 5.11 详情页注意事项

1. **字段不变原则**：改造只调整视觉样式，不增删数据字段，不修改业务逻辑
2. **状态展示**：统一使用 `dict-tag` 组件
3. **空值处理**：文本类空值显示"暂无XX"灰色斜体，数据类空值用空状态组件
4. **scoped 样式穿透**：el-dialog `append-to-body` 时，全局 `detail-page.scss` 已处理
5. **图标统一**：卡片图标 18×18 SVG，`stroke-width: 2`
6. **金额格式化**：所有金额用 `formatAmount(val)` 千分位两位小数
7. **金额标红**：详情页所有金额字段统一使用红色 `#DC2626` 显示，类名加 `rd-amount`（详见 5.6 节）
8. **空数据卡片默认折叠**：`collapsedCards.xxx = !res.data.xxx`
9. **弹框可拖拽**：详情 el-dialog 添加 `draggable` 属性
10. **明细表格居中对齐**：详情页内 el-table 所有列统一 `align="center"`，金额列用 `#default` 插槽 + `formatAmount`，金额文字标红

### 5.12 智能查询 / AI 问答类页面规范（强制，2026-09-17 新增）

> 适用于智能查询（NL2Query）、AI 问答等"单一输入 + 结果展示"型工具页面，参考实现 `src/views/ai/nlquery/index.vue`。

**页面结构（自上而下）：**

1. **顶部横幅（Hero）**：蓝色渐变 `linear-gradient(135deg, #1e3a8a 0%, #2563eb 60%, #3b82f6 100%)`，圆角 10px，含 40×40 半透明白底图标块、主标题（18px/700/白）+ 副标题（12px/rgba(255,255,255,.85)）；右侧安全/规则信息用半透明白底胶囊 badge（`rgba(255,255,255,.16)` + 边框 `rgba(255,255,255,.3)`）
2. **查询卡片（`rd-card`，内边距 20px）**：大号输入框（15px，聚焦 2px 主色描边）+ 主色查询按钮（`#2563EB`，hover `#1D4ED8`，圆角 8px，带播放图标）；下方"大家都在问"示例 chips：胶囊形，灰底 `#F9FAFB`/边框 `#E5E7EB`/文字 `#6B7280`，hover 与选中变蓝底 `#EFF6FF`/主色边框
3. **加载态**：分段思考进度（强制）——模拟真实链路四阶段"理解问题→检索相关数据表→生成查询语句→执行查询"，随时间逐步点亮打勾（约1.2s/阶段），实时显示已耗时秒数，返回后立即完成收尾；下方配骨架屏 shimmer（渐变 `#F1F5F9→#E5E7EB` 平移）
   - **加载态动效规范（2026-09-18 新增，强制）**：骨架屏禁止等宽等高的生硬灰色块，必须：① 行宽错落（如 92%/78%/85%）、行高渐变（12~16px、圆角 7px）模拟真实内容行；② shimmer 用缓动 `ease-in-out`、1.6s 周期、行间 0.18s 递延迟，渐变亮带居中（45% 峰值 `#E2E8F0`）而非两端生硬截断；③ 步骤条圆点白底描边，完成态加主色投影 `0 2px 6px rgba(37,99,235,.35)`，激活态加呼吸光晕 `box-shadow: 0 0 0 4px rgba(37,99,235,.12), 0 0 10px rgba(37,99,235,.25)`；④ 步骤连接线支持"流光"态：上一步刚完成、下一步进行中时，连接线上叠加左→右平移的高亮渐变条（`::after` + `translateX` 动画）；⑤ 头像图标块加脉冲圈动画（`box-shadow` 扩散渐隐，2s 循环）；⑥ 状态过渡统一 `cubic-bezier(0.16, 84, 0.44, 1)` 0.35s。参考实现：`src/views/ai/nlquery/index.vue` 加载态区块
4. **结果卡片**：`rd-card-title` + 行数统计（`tabular-nums`）+ SQL 开关按钮（主色文字按钮）；SQL 展示用深色终端风（背景 `#0F172A`、文字 `#7DD3FC`、等宽字体、圆角 8px）；结果表格加序号列 `#`，表头 `#F8FAFC`/600 字重，空值显示 `—`，数字列 `tabular-nums`
5. **空状态**：居中 `rd-empty`，48px 描边图标 + 引导文案

**强制约定：**

| 事项 | 要求 |
|------|------|
| 页面宽度 | 宽度 100% 自适应撑满容器（不设 max-width），随用户分辨率自动铺满；卡片间距 16px 纵向 flex 排列 |
| 颜色 | 严格使用 §5.5 色彩系统，主操作 `#2563EB`，不引入新色值 |
| 输入方式 | 回车与按钮均可触发；查询中禁用输入与示例按钮 |
| 安全提示 | 白名单表 / 只读 / 行数上限等规则必须在页面显性展示（横幅 badge），不得只在 tooltip |
| 可查表机制（2026-09-17 更新） | **黑名单 + 权限联动**：业务前缀表（`dms_/wms_/mk_/pms/qms/mms/biz_/ai_`）默认放行；`sys_` 表仅对具备 `system:`/`monitor:` 权限的用户开放，`flow_` 表仅对具备 `flow:`/`workflow:` 权限的用户开放（管理员 `*:*:*` 全通过）；日志/快照/技术表代码级排除（`sys_oper_log`/`sys_logininfor`/`sys_job_log`/`sys_data_change_log` 显式放行）；凭据类字段（`password/secret/api_key/token` 等）SQL 级硬拦截；黑名单参数 `ai.nl2query.blockedTables`（含 `sys_config`、`openapi_app`）优先级最高。旧参数 `ai.nl2query.tables` 仅作兜底 |
| 人员展示类表放开（2026-09-18 新增，强制） | 人员展示类系统表（`sys_user`/`sys_dept`/`sys_post`/`sys_role`/`sys_user_role`/`sys_user_post`/`sys_role_dept`）**不加入黑名单、不要求 system:/monitor: 管理权限，登录即可查**，用于自然语言查询中 JOIN 出销售员/操作人姓名、部门、岗位（与"业务视角呈现"规则配套）。敏感展示仍由 FORBIDDEN_COLUMNS 凭据字段 SQL 级硬拦截保障；此类表仅限展示用途，不得放宽至任何写操作场景 |
| SQL 可见性 | 默认隐藏，用户点击切换；SQL 仅只读展示，不提供复制为执行入口 |
| 结果列名 | **必须展示中文列名**：提示词强制 LLM 用字段中文注释作 `AS` 别名（禁止 `SELECT *`，计算列也须起直观中文名）；后端叠加兜底映射（结果列仍为原始字段名时，按 information_schema.COLUMN_COMMENT 重命名后再返回） |
| 业务视角呈现（2026-09-17 新增） | 结果必须"人能看懂"：查用户/操作人/审批人必须 JOIN 出昵称+部门名称（不能只给英文账号）；设备/物料/客户/供应商用名称而非编码；状态/类型代码值翻译为中文。SQL 执行失败时自动将数据库报错回喂 AI 修正重试一次（自愈） |
| 两阶段生成（2026-09-17 新增，强制） | 可查表超过 20 张时禁止把全量表结构塞进提示词：第一阶段先让 AI 从"表名(中文注释)"紧凑清单挑选相关表（≤8 张），第二阶段仅携带所选表字段明细生成 SQL。作用：提示词体积缩小 90%+，避免请求过大被模型服务重置（Connection reset）、显著提速 |
| 元数据缓存（2026-09-17 新增，强制） | information_schema 查询（表注释/字段注释）必须走内存缓存（TTL 5 分钟，单次全量加载），禁止每张表单独实时查询；表结构变更最迟 5 分钟生效 |
| 真流式进度（2026-09-17 新增，强制） | AI 长耗时操作必须提供 SSE 流式端点：后端用 `SseEmitter` 按真实执行阶段推送 `stage` 事件（understand/tables/sql/exec，start/done）+ 最终 `result` 事件；前端用 `fetch` + `ReadableStream` 解析（EventSource 不支持 POST/自定义头），失败自动降级到非流式接口。注意：`ruoyi-ai` 等业务模块无 spring-webmvc 依赖，SSE 端点须放在 `ruoyi-admin`；权限串必须在请求线程内先捕获再进异步线程 |
| 配置唯一入口（2026-09-17 新增，强制） | AI 参数（`ai.*` / `dms.ai.*`）唯一管理入口 = **AI中心 → AI配置** 页（底层同为 `sys_config` 表）；通用「参数设置」页面前端过滤隐藏 AI 参数，避免双入口混乱。新增 AI 配置项时必须同步在 AI 配置页增加表单项，禁止只建 sys_config 键 |
| 用户上下文与超时（2026-09-17 新增，强制） | 涉及"我/当前用户"的查询必须注入当前登录人上下文（账号/昵称/部门）进提示词，禁止 AI 猜测；SQL 执行必须带超时熔断（15 秒，Future+cancel），超时返回友好错误，禁止任何环节无限等待 |
| 空结果语义区分（2026-09-18 新增，强制） | **执行成功但 0 行 ≠ 查询失败**，两者提示必须区分：① SQL 执行成功但无数据时，提示必须用**信息型（info）**语气说明"查询对象可能尚无关联业务记录（如物料未入库、设备无工单记录）"，引导【查看 SQL】核对查询范围或到业务模块确认数据录入，禁止使用"请尝试调整问题表述"这类把责任归咎于用户问法的措辞；② 仅当确实超出可查范围/SQL 校验失败/执行失败时才用 warning 橙色提示。实现约定：后端（NL2SQL 路径 `AiNlQueryServiceImpl` 与工具路由路径 `AiToolRouteServiceImpl`）空结果时返回 `empty=true` + `emptyReason` 说明文案，且两条路径都要覆盖；前端空结果时用 `el-alert type="info"` 并展示"查看 SQL"切换按钮供用户核对 |
| AI 结论条（2026-09-18 新增，强制） | 查询成功后（NL2SQL 与工具路由两条路径）必须把结果回喂 AI 生成 1~3 句"说人话"的中文结论（`IAiNlQueryService.summarizeResult`，失败静默返回 null 降级为纯表格，禁止因总结失败报错）；结果放入 `summary` 字段，空结果时同时覆盖 `emptyReason`。前端在结果表格上方渲染浅蓝结论条（渐变 `#EFF6FF→#F0F9FF`、边框 `#BFDBFE`、文字 `#1E3A8A`、主色 AI 图标块），结论文本 14px/500 字重；流式进度增加第 5 阶段 `summary`（"生成结论"） |
| LIMIT 归一化检测（2026-09-18 新增，强制） | AI 常把 `LIMIT` 单独放一行（换行结尾）。`ensureLimit`/`validate` 检测 LIMIT 前必须先 `replaceAll("\\s+"," ")` 归一化再 `contains(" limit ")`，否则会误判缺失并重复追加成 `LIMIT 100 LIMIT 100` 语法错误（历史上多次"near 'LIMIT 100'"报错的根因） |
| SQL 完整性预检（2026-09-18 新增，强制） | AI 输出偶发被截断（token 超限/连接中断）。执行前必须预检：引号成对、括号配对、不以逗号/运算符结尾；不完整直接进 AI 修复流程（错误信息注明"AI输出可能被截断"），禁止把残缺 SQL 送数据库执行暴露含混语法错误 |
| 修复链路窄表（2026-09-18 新增，强制） | SQL 执行失败后的 AI 自动修复，提示词只喂"SQL 已引用表 + 问题关键词匹配表"（≤12 张），禁止回喂全量表结构（会撑爆 prompt 导致 Connection reset，修复必然失败）；修复调用失败自动重试一次；失败 SQL 与数据库根因必须以 ERROR 级落盘（logback 文件 appender 只收 INFO/ERROR，WARN 不落盘） |
| 模板描述收窄（2026-09-18 新增，强制） | `ai_tool` 工具描述必须写明"仅回答…类问题；…类问题不属于本工具"边界（尤其聚合排名类模板），防止"单台设备有没有工单"这类明细是非题被模板抢答后答非所问；新增模板时同步给出反例说明 |
| 是非题 SQL 生成规则（2026-09-18 新增，强制） | NL2SQL 提示词必须约定："有没有/是否存在/是否做过"类问题应到对应业务记录表（工单/故障/出入库等）用 `COUNT(*)` 计数直接回答有无，禁止改查设备/物料/客户等主档信息表 |
| 字段不变原则 | 样式改造不增删数据字段、不修改业务逻辑与接口 |
| 示例问题 | 以 chips 而非 el-link 平铺展示，点击即填充并查询 |

---

### 5.13 全局 AI 快捷搜索入口规范（强制，2026-09-19 新增，同日三次修订）

> 适用于布局框架级全局 AI 问答入口（AI 助手/知识库问答）。参考实现：`src/layout/components/AiAssistant/index.vue` + `src/layout/components/Navbar.vue`。

**设计定位（"输入框+发送按钮"入口 + 面板内双模式）：**

全局 AI 入口采用**所见即所得的问答框形态 + 面板内双能力模式**：常驻形态是"放大镜图标 + 占位提示 + 内嵌紫色圆形发送按钮"的输入框样式；展开后的面板头部提供「📖 知识问答 / 📊 数据查询」分段切换——一个入口聚合两种 AI 能力，用户不需要在菜单里分辨"该去哪个功能"。禁止做成与导航背景同色的低对比样式；纯文字按钮/纯图标按钮的可理解性不如输入框形态，不采用；禁止再在导航栏并列两个 AI 图标入口（必然产生"该点哪个"的歧义）。

**强制约定：**

| 事项 | 要求 |
|------|------|
| 位置 | 位于 Navbar **右侧功能区最左侧**（通知图标之前），与通知、头像成组；不放中间弹性区（navType 1/2/3 空间不稳定且视线焦点分散） |
| 入口形态 | 白底圆角输入框样式：高度 32px、圆角 16px、宽 260px、浅紫描边 `#c7b8f5`（1.5px）+ 紫色投影；左侧放大镜图标（紫色）、中间占位文案"请输入问题，AI 为您解答…"、右端内嵌 24px 紫色渐变圆形发送按钮（`#8b5cf6→#6366f1`）；hover/激活加深描边 + 外发光。**必须与导航背景形成清晰对比** |
| 双模式切换（2026-09-19 新增，强制） | 面板头部下方放分段切换条：胶囊按钮组「知识问答（默认）/ 数据查询」，选中态紫色渐变实底白字；右侧灰色小字提示当前模式能力边界；占位文案、空状态标题/描述/示例 chips、加载提示文案均随模式切换 |
| 模式持久化（2026-09-19 新增，强制） | 用户选择的模式须持久化 `localStorage`（键 `ai_assistant_mode`），下次打开面板记住上次选择；查询中禁止切换模式 |
| 会话隔离（2026-09-19 新增，强制） | 两种模式的对话历史独立存储于同一 messages 数组（`mode` 字段区分），渲染时只显示当前模式的消息；"清空当前会话"只清当前模式；禁止知识气泡与数据表格混排在同一时间线 |
| 历史记录归属（2026-09-19 新增，修订） | 两种模式各有独立落库历史：知识问答 `ai_qa_history`、数据查询 `ai_nlq_history`（建表脚本 `sql/add_ai_nlq_history.sql`，含 result_json 回放快照）；历史按钮两种模式均显示，抽屉标题/提示/数据源随当前模式切换，加载/清空调对应接口（`/ai/nlquery/history` vs `/ai/knowledge/history`）；数据查询历史点击回放从 resultJson 还原结论+表格+SQL，禁止混排两种模式的历史记录 |
| 数据模式渲染 | 数据查询结果以结构化消息渲染：AI 结论条（浅蓝底 `#f0f9ff`/边框 `#bfdbfe`）+ el-table 结果表（序号列、表头灰底 600 字重、空值 `—`、`tabular-nums`）+ 行数统计 + 「查看 SQL」开关（深色终端风 `#0F172A`/`#7DD3FC`/等宽字体）；空结果按 §5.12 空结果语义区分展示 emptyReason 信息型文案，禁止归咎用户问法 |
| 数据模式接口 | 面板内数据查询复用 `/ai/nlquery/query`（`nlQuery`，90s 超时），不新建后端接口；知识问答复用 `/ai/knowledge/qa` |
| 检索范围筛选（2026-09-19 修订） | 顶部轻量面板**不提供**检索范围（模块）筛选，固定检索全平台知识库（用户实测反馈该筛选无实际价值，徒增理解成本）；模块限定筛选仅在「AI知识库 → 知识问答」完整页保留 |
| 面板尺寸 | 宽 560px（容纳数据表格）、高 660px；弹出位置按入口 `getBoundingClientRect` 计算（入口右缘 - 560），`Math.max(12, …)` 兜底防出屏 |
| 交互语义 | 入口是"伪输入框"（div + role=button），点击任意处（含发送按钮）展开 AI 面板，真实输入在面板内完成；禁止在导航栏直接获得输入焦点 |
| 快捷键 | 不绑定全局快捷键（Ctrl+K 实测无效且易冲突，2026-09-19 移除）；如未来需要须先跨浏览器验证 |
| 响应式降级 | 视口宽 < 1200px 时自动收缩为 34px 紫色渐变图标按钮（`window.resize` 监听），不硬撑输入框 |
| 暗色模式 | 输入框底色 `rgba(255,255,255,.06)`，占位文字 `#6b7280`，描边与发送按钮不变 |
| 面板复用 | 面板一律复用现有 AI 助手对话面板（历史/检索范围/来源引用/文档预览），入口只换形态不改业务逻辑与接口；菜单中「智能查询」完整页保留作深度工作台（流式进度/大表格/导出），与顶部轻量面板是"快捷入口 vs 深度工作台"的分层关系，不算重复 |
| 字段不变原则 | 入口形态改造不增删数据字段、不修改后端接口 |

---

### 5.14 消息通知设置规范（强制，2026-09-19 新增）

> 适用于消息中心「通知设置」及一切"通知开关"类功能。参考实现：`src/views/system/message/index.vue` + `SysMessageController` + `sys_message_setting` 表。

**设计定位：**

通知开关必须**落库并有真实生效点**。平台当前仅有站内通知（铃铛+消息中心），开关的生效点 = 顶部铃铛 `listTop` 的消息类型过滤（列表+未读红点同步过滤）；消息中心页面的完整列表不受影响（设置只控制"提醒"，不控制"记录"）。

**强制约定：**

| 事项 | 要求 |
|------|------|
| 存储 | `sys_message_setting` 按用户隔离（每人一行，4 个类型开关 char(1) 默认 '1'），读接口无记录时兜底返回全开 |
| 生效点（2026-09-19 修订） | 开关同时作用于两处：① 顶部铃铛 `listTop` 与 `selectUnreadCount` 按 `notifyTypes` 过滤；② 消息中心列表查询按 `messageTypes`（多值 in，GET 逗号参数，Controller 转换）过滤，左侧分类导航隐藏已关闭类型，"全部"计数按放行类型求和。历史记录不删除，重新打开开关即恢复可见 |
| 生效点（兜底） | `listTop`/`selectUnreadCount` 全关时注入哨兵值 '-1' 保证空结果，禁止空列表被 `<if>` 跳过导致全量放行 |
| 安全 | 保存接口强制 `body.userId = 当前登录人`，禁止改他人设置；权限沿用 `system:message:*` |
| 禁止虚假开关 | 平台无邮件/短信推送能力，禁止出现"邮件通知"等无实际效果的开关；未来接入新渠道时随能力一并加开关 |
| 前端交互 | 打开设置弹窗时从后端加载设置 + 各类型未读数；保存后立即刷新铃铛（`messageStore.loadNoticeTop`）；加载/保存均需 loading 态 |
| 样式 | 弹窗头部渐变横幅（图标块+标题+副标题说明生效范围）；设置行带分类彩色图标块（与消息中心左侧分类同图标同配色：绿系统/红预警/橙审批/蓝待办）+ 名称 + 未读数胶囊 + 描述 + 开关；行 hover 浅底、圆角卡片式，对齐消息中心设计语言 |
| 记录规范沉淀 | 此类"开关无实际效果"的功能被用户识别后，必须立即落地真实逻辑或移除，禁止保留摆设式交互 |

---

## 六、跨模块协作规范

### 6.0 AI能力接入规范（强制，2026-09-15新增）

> 所有业务模块接入AI能力必须通过 `ruoyi-ai` 公共模块，禁止自行发起LLM HTTP请求。

| 事项 | 要求 |
|------|------|
| 调用入口 | 统一 `AiClient.chat(module, feature, prompt)` 或 `chatWithTemplate(...)`；禁止业务模块自带 HttpClient 调模型 |
| 状态处理 | 业务方按 `AiResult` 状态渲染：success 用结果 / 其余走降级备选逻辑，业务不中断 |
| 配置键 | `ai.*` 系（平台总开关/模块开关 `ai.module.<m>.enabled`/功能开关 `ai.feature.<m>.<f>`）；旧 `dms.ai.*` 兼容一个版本周期后移除 |
| 提示词 | 模板存 `sys_config`（`ai.prompt.<m>.<f>`），可热更新；代码内默认模板仅作兜底 |
| 脱敏 | `SensitiveDataMasker` 在 AiClient 内强制执行，业务方无需关心 |
| 审计 | AiClient 自动落库 `ai_call_log`（module/feature/操作人/状态/耗时/提示词摘要） |
| 前端接入 | 统一组件 `components/AiAssist/AiAssistButton.vue` + `AiResultPanel.vue`；结果面板必须带"AI 结果仅供参考，请确认后使用"声明 |
| 按钮位置 | AI 按钮（如"AI比价摘要"）禁止放在详情弹窗底部或页脚附近；必须置于其所解读的数据区块（卡片头部右侧，`margin-left:auto`）或页首操作区，`AiResultPanel` 内联展示在该区块 body 顶部，保证"数据与结论同屏"；按钮用 `size="small"` 以适配卡片头部高度 |
| API Key | 保存后任何接口不得回显（明文/掩码均禁止），仅返回 `apiKeyConfigured` 布尔 |
| 数据权限 | `ai_call_log` 属统计/追溯类，豁免 dept_id（仅 `ai:center:*` 权限控制） |
| AI中心 | 一级菜单（/ai），含 AI配置/用量统计/调用日志；权限 `ai:center:*` 仅授管理员/管理层 |
| 功能中文展示 | 用量统计/调用日志等面向用户的页面，`feature` 英文标识必须经中文映射展示（如 `repair_assistant`→智能报修解析），未知标识回退显示原始值并 tooltip 说明；映射表维护在 `ruoyi-ui/src/views/ai/usage/index.vue` 的 `featureNames`，新增 feature 调用点时同步补充 |
| 统计看板规范 | 统计/看板类页面标准结构：①顶部操作栏（时间范围 radio + 刷新按钮 + 自动刷新开关）②异常预警横幅区（服务异常/模型抖动/人员过量使用/限额拦截，后端 `buildAlerts` 检测，红/橙/蓝三级样式+脉冲圆点动画）③KPI 指标卡（数字滚动动画+悬停上浮，左侧色条区分）④图表区用 ECharts（趋势=分模块堆叠面积+耗时双Y轴折线、占比=玫瑰环形图、状态=环形+中心成功率、时段=24小时渐变柱、排行=横向渐变条形/成功失败堆叠）；图表须 window resize 自适应、组件卸载时 dispose 并清理定时器 |

详见：`doc/plans/ruoyi-ai模块实施记录.md` 与《AI功能体系规划与实施方案》§3.6 业务零侵入红线。

### 6.1 模块依赖关系

```
ruoyi-common（基础工具）
    ↑
ruoyi-system（系统管理）
    ↑
ruoyi-mk（营销管理 + 编号规则服务）
    ↑
ruoyi-wms（仓库管理）
    ↑
ruoyi-dms（设备管理）
ruoyi-pms（采购管理）← 依赖 mk（编号）和 wms（供应商/物料/入库）
    ↑
ruoyi-admin（启动入口，聚合所有模块）
```

### 6.2 跨模块数据引用

| 场景 | 引用方 | 被引用方 | 方式 |
|------|--------|----------|------|
| 编号生成 | 所有模块 | ruoyi-mk | `IMkNumberRuleService.generateNumber()` |
| 供应商/物料 | pms 采购 | ruoyi-wms | SQL JOIN `wms_supplier` / `wms_material` |
| 入库联动 | pms 采购 | ruoyi-wms | 调用 `IWmsInboundOrderService` |
| 备件/库存 | dms 设备 | ruoyi-wms | SQL JOIN `wms_inventory` |
| 用户/部门 | 所有模块 | ruoyi-system | `SecurityUtils.getUserId()` / `SecurityUtils.getUsername()` |

### 6.2.1 共用表：供应商表 `wms_supplier`

`wms_supplier` 表由 WMS 和 PMS **共用**，不另建 `pms_supplier` 表。该表已扩展为全量供应商主数据表，包含以下信息分区：

| 信息分区 | 关键字段 | 说明 |
|---------|---------|------|
| 基本信息 | `supplier_code`, `supplier_name`, `supplier_short_name`, `supplier_type`, `supplier_level`, `unified_credit_code` | 编码自动生成（`IMkNumberRuleService`），类型/等级使用字典 |
| 联系信息 | `contact_person`, `contact_phone`, `email`, `fax`, `website`, `postcode`, `address` | 标准联系渠道 |
| 企业信息 | `legal_person`, `registered_capital`, `enterprise_nature`, `business_scope`, `established_date` | 工商登记信息 |
| 财务/开票 | `bank_name`, `bank_branch`, `bank_account`, `tax_number`, `invoice_title`, `invoice_address`, `invoice_phone` | 用于采购结算与开票 |
| 采购信息 | `payment_method`, `payment_days`, `settlement_type`, `currency`, `delivery_cycle`, `min_order_amount`, `cooperation_date`, `qualification_status` | 采购商务条款 |

**新增字典类型（7个）：**

| 字典类型 | 说明 | 示例值 |
|---------|------|--------|
| `wms_supplier_type` | 供应商类型 | 厂商/经销商/代理商/服务商 |
| `wms_supplier_level` | 供应商等级 | A(战略)/B(优秀)/C(合格)/D(待改进) |
| `wms_enterprise_nature` | 企业性质 | 国企/民企/外资/合资/个体 |
| `wms_payment_method` | 付款方式 | 现结/月结/预付 |
| `wms_settlement_type` | 结算方式 | 银行转账/承兑汇票/现金 |
| `wms_currency` | 结算币种 | CNY/USD/EUR |
| `wms_qualification_status` | 资质状态 | 未审核/已审核/审核不通过 |

> **升级脚本**：执行 `sql/wms_supplier_enhance.sql` 完成字段扩展和字典初始化。

### 6.3 编号规则模块标记

`mk_number_rule` 表 `module` 字段标记所属模块：

```sql
UPDATE mk_number_rule SET module='pms' WHERE rule_code LIKE 'pms_%';
```

---

## 七、SQL 脚本管理规范

### 7.1 脚本存放位置

所有 SQL 脚本放在 `RuoYi-Vue3/sql/` 目录。

### 7.2 命名规范

| 类型 | 命名 | 说明 |
|------|------|------|
| 全量建表 | `pms_all.sql` | 包含 DDL + 字典 + 菜单 + 基础数据 |
| 编号规则 | `pms_number_rule.sql` | `mk_number_rule` 表初始化 |
| 增量补充 | `pms_supplement.sql` | 后续迭代新增字段/菜单 |
| 功能增强 | `pms_xxx_enhance.sql` | 特定功能增强 |
| 权限修复 | `pms_role_menu_fix.sql` | 角色菜单权限修复 |

### 7.3 脚本编写规范

```sql
-- =============================================
-- PMS 采购管理子系统 - 全量SQL脚本
-- 包含：N张业务表 + 字典类型 + 菜单权限 + 编号规则
-- =============================================

-- =============================================
-- 一、业务表 DDL
-- =============================================

-- 1. 采购订单表
DROP TABLE IF EXISTS pms_purchase_order;
CREATE TABLE pms_purchase_order (
    -- ...
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='采购订单表';

-- =============================================
-- 二、字典数据
-- =============================================

-- =============================================
-- 三、菜单权限
-- =============================================

-- =============================================
-- 四、编号规则
-- =============================================
```

**脚本约定：**
- 使用 `DROP TABLE IF EXISTS` + `CREATE TABLE` 便于重复执行
- 字典插入使用 `WHERE NOT EXISTS` 避免重复
- 菜单插入后给 `admin` 角色分配权限
- 使用分段注释 `-- ====` 划分区域
- **建表语句必须显式声明 `COLLATE=utf8mb4_general_ci`（强制，详见 3.6 数据库字符集规范）**

---

### 3.6 数据库字符集与排序规则规范（**强制**，2026-10-21 新增）

#### 3.6.1 背景与问题

历史库中存在三种排序规则混用：

| 排序规则 | 来源 | 典型表 |
|---------|------|--------|
| `utf8mb4_general_ci` | 早期建表 / 库默认 | WMS、DMS 等早期模块 |
| `utf8mb4_0900_ai_ci` | MySQL 8.0 默认（建表未声明 COLLATE） | QMS、PDM、MK、PMS 等后期模块 |
| `utf8_bin` | Flowable 流程引擎自带脚本 | `act_ge_*`、`act_hi_*`、`act_id_*`、`act_re_*`、`act_ru_*` |

**后果**：不同排序规则的表做 JOIN 时，MySQL 无法自动裁决，直接报错：

```
ERROR 1267 (HY000): Illegal mix of collations
(utf8mb4_general_ci,IMPLICIT) and (utf8mb4_0900_ai_ci,IMPLICIT) for operation '='
```

典型故障：QMS IQC 自动生成定时任务（每日 01:00）因 `qms_insp_task`（`0900_ai_ci`）JOIN 其他模块表（`general_ci`）而失败。

#### 3.6.2 强制规则

1. **所有建表语句必须显式声明排序规则**，不得依赖库默认或 MySQL 版本默认：

```sql
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci COMMENT='xxx表';
```

2. **禁止使用 `utf8mb4_0900_ai_ci`**：该规则是 MySQL 8.0 默认值，在不同 MySQL 版本/环境间不可移植，且与存量表冲突。
3. **禁止使用 `utf8_bin`**：除 Flowable 引擎自带表外，业务表一律不用。
4. **字段级不单独声明 `COLLATE`**：统一继承表级设置，避免列级与表级不一致。
5. **新建库统一**：`CREATE DATABASE ... DEFAULT CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;`

#### 3.6.3 存量库检查

新建环境或排查问题时，用以下语句检查是否存在排序规则混用（应只返回一种结果）：

```sql
-- 表级检查
SELECT table_collation, COUNT(*) AS table_count
  FROM information_schema.tables
 WHERE table_schema = DATABASE() AND table_type = 'BASE TABLE'
 GROUP BY table_collation ORDER BY table_count DESC;

-- 列级检查
SELECT collation_name, COUNT(*) AS column_count
  FROM information_schema.columns
 WHERE table_schema = DATABASE() AND collation_name IS NOT NULL
 GROUP BY collation_name ORDER BY column_count DESC;
```

#### 3.6.4 统一修复脚本

存量库统一为 `utf8mb4_general_ci` 使用 `sql/fix_collation_unify.sql`，要点：

- **必须临时关闭外键检查**：Flowable 引擎表存在 65 个外键约束（如 `ACT_FK_BYTEARR_DEPL`），逐表转换时外键两端排序规则瞬间不一致会触发 `ERROR 3780 (HY000): Referencing column ... are incompatible`。脚本在同一会话内 `SET FOREIGN_KEY_CHECKS = 0;` 整批转换，完成后恢复并校验外键完整性。
- **执行前必须全库备份**：字符集转换不可逆，原排序规则信息不可恢复。
- **业务低峰执行**：409 张表转换需数分钟，期间锁表。
- **脚本幂等**：自动跳过已是 `utf8mb4_general_ci` 的表，可重复执行。

#### 3.6.5 新模块上线检查项

| 检查项 | 要求 |
|-------|------|
| 建表脚本 | 每条 `CREATE TABLE` 含 `COLLATE=utf8mb4_general_ci` |
| 上线后验证 | 执行 3.6.3 的检查语句，确认库内只有一种排序规则 |
| 跨模块 JOIN | 对涉及新模块的跨表 JOIN 做一次实跑验证，确认无 error 1267 |
| 环境同步 | 标准库、各分支库（cfsp / dwx / lyjs / ylsp）全部执行 |

---

## 八、开发清单

开发新模块时，按以下顺序执行：

| 步骤 | 内容 | 产出 |
|------|------|------|
| 1 | 创建 Maven 模块 | `ruoyi-pms/pom.xml` |
| 2 | 根 `pom.xml` + `ruoyi-admin/pom.xml` 注册模块 | 修改 2 个 pom.xml |
| 3 | 编写 SQL 建表脚本 | `sql/pms_all.sql` |
| 4 | 初始化编号规则 | `sql/pms_number_rule.sql` |
| 5 | 初始化字典数据 | `sys_dict_type` / `sys_dict_data` |
| 6 | 初始化菜单权限 | `sys_menu` + `sys_role_menu` |
| 7 | 后端：Domain 实体类 | `domain/PmsXxx.java` |
| 8 | 后端：Mapper 接口 + XML | `mapper/PmsXxxMapper.java` + `mapper/pms/PmsXxxMapper.xml` |
| 9 | 后端：Service 接口 + 实现 | `service/IPmsXxxService.java` + `impl/PmsXxxServiceImpl.java` |
| 10 | 后端：Controller | `controller/PmsXxxController.java` |
| 11 | 前端：API 层 | `src/api/pms/xxx.js` |
| 12 | 前端：列表页 | `src/views/pms/xxx/index.vue` |
| 13 | 前端：详情页（如有独立详情页） | `src/views/pms/xxx/detail.vue` |
| 14 | 人员/部门选择器适配 | 使用 `UserPicker` / `DeptPicker` 组件 |
| 15 | Dashboard 统计页面（可选） | `controller/PmsDashboardController.java` + `views/pms/dashboard/index.vue` |
| 16 | 定时任务（如有） | `task/PmsXxxTask.java` + Quartz 配置 |
| 17 | 开放接口（如需对接外部系统） | `controller/OpenPmsController.java` |
| 18 | 测试 & 联调 | — |

---

## 附录：已有模块清单

### 后端模块

| 模块 | 路径 | 主要功能 |
|------|------|----------|
| `ruoyi-common` | `com.ruoyi.common` | 通用工具、注解、异常、常量 |
| `ruoyi-framework` | `com.ruoyi.framework` | 框架核心配置、安全、数据源 |
| `ruoyi-system` | `com.ruoyi.system` | 系统管理（用户/角色/菜单/部门/字典） |
| `ruoyi-quartz` | `com.ruoyi.quartz` | 定时任务 |
| `ruoyi-generator` | `com.ruoyi.generator` | 代码生成器 |
| `ruoyi-dms` | `com.ruoyi.dms` | 设备管理（设备/工单/巡检/备件/保养） |
| `ruoyi-wms` | `com.ruoyi.wms` | 仓库管理（入库/出库/库存/物料/供应商/盘点/移库） |
| `ruoyi-mk` | `com.ruoyi.mk` | 营销管理（客户/线索/商机/订单/合同/回款/活动 + 编号规则） |

### 前端公共组件

| 组件 | 路径 | 用途 |
|------|------|------|
| `UserPicker` | `@/components/UserPicker/index.vue` | 人员选择弹框 |
| `DeptPicker` | `@/components/DeptPicker/index.vue` | 部门选择弹框 |
| `MaterialPicker` | `@/components/MaterialPicker/index.vue` | 物料/产品选择弹框 |
| `InventoryPicker` | `@/components/InventoryPicker/index.vue` | 库存物料选择弹框（含批次/库位/可用量） |
| `SupplierPicker` | `@/components/SupplierPicker/index.vue` | 供应商选择弹框 |
| `CustomerPicker` | `@/components/CustomerPicker/index.vue` | 客户选择弹框 |
| `DictTag` | `@/components/DictTag/index.vue` | 字典标签展示 |
| `Pagination` | `@/components/Pagination/index.vue` | 分页组件 |
| `RightToolbar` | `@/components/RightToolbar/index.vue` | 表格右侧工具栏 |
| `FileUpload` | `@/components/FileUpload/index.vue` | 文件上传 |
| `ImageUpload` | `@/components/ImageUpload/index.vue` | 图片上传 |
| `Editor` | `@/components/Editor/index.vue` | 富文本编辑器 |
| `ExcelImportDialog` | `@/components/ExcelImportDialog/index.vue` | Excel 导入弹框 |

### 前端 Composables

| 函数 | 路径 | 用途 |
|------|------|------|
| `useColumnResize` | `@/composables/useColumnResize.js` | 表格列宽拖拽持久化（双重存储：localStorage + 后端 `sys_table_config`，优先级：个人 > 全局 > 默认） |
| `useDetailCard` | `@/composables/useDetailCard.js` | 卡片折叠状态 + 金额格式化 |

### 设计规范文档

| 文档 | 路径 | 用途 |
|------|------|------|
| 统一开发规范 | `design/unified-development-standards.md` | 本文档 |
| 列表页样式规范 | `design/list-page-style-guide.md` | 查询列表页面标准样式布局（含列宽持久化机制说明 6.2 节） |
| 详情页样式规范 | `design/detail-page-style-guide.md` | 详情页卡片式设计 |
| 选择器组件规范 | `design/picker-component-style-guide.md` | 人员/部门/供应商/客户/物料选择弹框 |

---

> **版本：** v1.4
> **更新日期：** 2026-09-03
> **更新内容：**
> - v1.4 新增后端导入数据校验规范（4.3.10.10）：非模板文件校验、null 元素清除、中文友好提示
> - v1.3 新增 Excel 数据导入弹窗规范（4.3.10）：顶层页签布局、前端分页、失败数据导出、后端接口返回格式
> - v1.2 更新列宽拖拽持久化规范（双重存储 + 优先级：个人 > 全局 > 默认）
> **适用范围：** EDOP 平台所有业务模块

## 流程表单「先建后设计」规则（补充）

- 新建表单允许 `fields_json` 为空数组/空串（先建表单、后设计字段）；`validateFields` 对空字段直接放行，仅在存在字段时校验命名与合法性。
- 后端打包注意：仅 `-pl ruoyi-admin package` 在依赖模块类未变化时可能跳过重建 fat jar，导致嵌套旧模块 jar 被打包。凡 install 过依赖模块，必须使用 `-pl ruoyi-admin clean package` 强制重建（clean 前需先停止占用 jar 的后端进程）。

## 系统授权打包工具隔离规范（强制，2026-12-03 新增）

- **背景**：系统授权采用泛微模式（密文 `.lic` 授权文件 + RSA 签名），签发工具为**厂商侧离线工具** `tools/license-packer.html`（仓库根目录 `tools/`，不属于任何前端/后端模块）。
- **强制规则（严禁遗漏）**：
  1. `license-packer.html` 及其私钥、密钥备份文件**严禁进入生产环境打包**——包括前端 `dist` 构建产物、后端 jar、7 个生产部署目录（D:\EDOP\CFSP / DWX / YLSP / YDDF / JSLY / YHNY / master）及任何交付给客户的安装包/数据盘。
  2. 前端构建只打包 `ruoyi-ui` 模块；`tools/` 目录位于仓库根，任何打包脚本、robocopy/复制部署、压缩交付都不得包含 `tools/`。打包后必须抽查 dist 产物中不存在 `license-packer.html`。
  3. **RSA 私钥仅保留在厂商侧**（当前备份于开发机 `E:\AIcode\EDOP\RuoYi\tools\` 与 `D:\EDOP\tools\edop_license_private_key_备份.txt`），客户环境部署包中只内置验签公钥（已硬编码于 `LicenseManager.LICENSE_PUBLIC_KEY`）。
  4. `D:\EDOP\tools\` 为厂商工具专用目录，与各应用部署目录物理隔离，仅存放：签发工具 HTML、私钥备份、测试用 `.lic` 文件；同步/备份该机器数据到客户环境前须先剔除该目录。
  5. 生产环境授权管理页面（系统管理-系统设置-系统授权，路由 `/licenseActivate`）仅支持**导入**授权文件，无签发能力，属于正常交付内容，勿与厂商签发工具混淆。
- **参考实现**：`RuoYi-Vue3/ruoyi-admin/src/main/java/com/ruoyi/web/core/license/LicenseManager.java`（解密/验签）、`tools/license-packer.html`（签发，Web Crypto RSASSA-PKCS1-v1_5 + AES-256-GCM，种子与后端一致）。

## 表单字段名自动生成规范（强制，2026-09-18 新增）

- **场景**：所有包含「字段显示名 + 数据库字段名称」录入的界面（如流程表单的字段编辑表格、批量添加字段弹窗、单字段添加对话框），在用户填写中文显示名时，必须自动生成数据库字段名称建议值，且允许用户手工修改。
- **生成规则**：取中文逐字拼音首字母拼接，非中文字符原样保留，统一小写；仅保留 `a-z0-9_`，并保证以字母开头，最长 30 位。示例：`合同名称→htmc`、`申请日期→sqrq`、`物料清单BOM→wlqdbom`。
- **实现方式**：统一使用项目已有依赖 `pinyin-pro`：`pinyin(label, { pattern: 'first', toneType: 'none', type: 'array', nonZh: 'concurrent' }).join('')` 后做上述清洗，不得引入其他拼音库或自造映射表。
- **覆盖策略**：生成的字段名仅在「字段为空」或「当前值本身就是自动生成」时回填；一旦用户手工修改过数据库字段名称，后续修改显示名不再覆盖用户输入（以 `autoField` 标记位实现）。用户手动编辑字段名输入框时须将标记位置为 false。
- **交互文案**：数据库字段名称输入框的占位提示应写明「小写英文，如 htmc（自动取首字母，可修改）」，让用户明确该值可改。
- **参考实现**：`ruoyi-ui/src/views/flowable/form/index.vue` 中 `toFieldInitials` / `autoFillFieldName` 函数及批量添加、添加字段两处绑定。

## 表单数据库字段名重复校验规范（强制，2026-09-18 新增）

- **场景**：流程表单设计编辑保存、批量添加字段确认、单字段添加确认时，必须校验同一张表内数据库字段名称不得重复。
- **查重范围**：按「所属表 + 字段名」查重——主表（`main`）与各明细表（`dt1/dt2…`）是独立物理表，跨表允许同名；同表内重复必须拦截。
- **前端拦截点**（三处，缺一不可）：
  1. 设计编辑保存（`submitForm`）：保存前全量遍历 `fields`，按 `table.field` 查重，提示「字段名[xxx]在主表/明细表 dtN 中重复出现（显示名A / 显示名B）」；
  2. 批量添加确认（`confirmBatchAdd`）：先校验批量行之间互不重复，再与当前表已有字段比对，禁止追加；
  3. 单字段添加确认（`confirmAddField`）：与当前表已有字段比对。
- **后端兜底**：`FlowFormServiceImpl.validateFields` 必须做同样的按表查重（`Set<table + "." + field>`），前端校验不可作为唯一防线。
- **参考实现**：`ruoyi-ui/src/views/flowable/launch/index.vue`（`submitForm`/`confirmBatchAdd`/`confirmAddField`）、`ruoyi-flowable/.../FlowFormServiceImpl.java#validateFields`。

## 流程表单发起页字段渲染规范（2026-09-18 新增）

- **统一渲染类型**：发起页加载 `fieldsJson` 后必须经 `normalizeField` 归一化为 `rtype`，同时兼容新版 `{form,dtype}` 与旧版 `{type}` 两种结构；`select` 的 `options` 兼容字符串（逗号/顿号/分号分隔）与数组。
- **表现形式 → 控件映射**（缺一不可）：单行文本框→`el-input`；多行文本框→`el-input type="textarea"` 3行；选择框→`el-select`；Check框→`el-checkbox`（存储 `'1'/'0'`，列类型 varchar）；浏览按钮→只读输入框 +「浏览…」按钮 + 人员多选弹窗（存储逗号分隔姓名，复用 `/system/user/list`）；附件上传→全局 `FileUpload` 组件（存储逗号分隔文件 URL）；`dtype=date`→`el-date-picker`（`type=date`）；`dtype=time`→`el-time-picker`（`value-format="HH:mm:ss"`）；`dtype=datetime`→`el-date-picker`（`type=datetime`）；`dtype=float/int`→`el-input-number`。
- **字段英文名强制小写**：`^[a-z][a-z0-9_]{0,39}$`（历史数据中 `leaveType/startDate/endDate` 等大写字段名需修正为 `leave_type/start_date/end_date` 风格）。
- **参考实现**：`ruoyi-ui/src/views/flowable/launch/index.vue` 中 `normalizeField` 及发起弹窗控件分支、`openBrowse/confirmBrowse`。

## 流程表单字段类型体系规范（强制，2026-09-18 新增，对标泛微 e9）

### 字段表现形式全集（FORM_OPTIONS）
单行文本框 / 多行文本框 / 浏览按钮 / Check框 / 选择框 / 附件上传 / **日期框** / **时间框** / **日期时间框** / **数字框** / **单选框** / **开关框** / **评分框**。

### 数据类型（dtype）与表现形式联动
- `date`（表现形式"日期框"）→ 数据库 `date` 列；`time`（表现形式"时间框"）→ 数据库 `time` 列（只存时分秒，值格式 `HH:mm:ss`）；`datetime`（表现形式"日期时间框"）→ 数据库 `datetime` 列。日期/时间/日期时间/数字类表现形式的 dtype 锁定不可改。
- 时间框渲染统一用 `el-time-picker`（`value-format="HH:mm:ss"`），与加班流程 `biz_hr_overtime.start_time` 等 `time` 列口径一致；不得用 `el-date-picker` 的 `datetime` 冒充时间框。
- 多行文本框 dtype 固定 `text`，长度上限放开至 8000；**长度 >4000 时数据库自动落 `text` 类型列**（避免 varchar 上限）。
- 普通文本长度上限 2000 → 8000。

### 多行文本行数（rows）
- 默认 **4 行**（约 4 个单行文本高度），用户可自定义 1-20 行；渲染端 `el-input type="textarea" :rows="f.rows || 4"`，设计器保存 `rows` 属性。

### 浏览按钮（browse）多数据源
- 数据源类型（browseType）：人员/部门/岗位/角色/物料/客户/供应商/合同/自定义，共 9 种。
- 前端以 `BROWSE_SOURCES` 注册表配置驱动：`{ label, api, columns[], valueKey, labelKey }`；弹窗支持关键字搜索、多选、双击即选。
- **存储值与显示值分离（泛微式）**：落库存实际编码/ID（如 `userName`/`customerNo`/`materialCode`），多选逗号分隔；界面回显名称。
- 新增主数据源 = 在 `BROWSE_SOURCES` 加一行配置（表单设计器下拉自动出现），必须核对 `valueKey/labelKey` 与实际后端列表接口字段名一致。
- 值字段核对基准（2026-09-18）：user→userName、dept→deptId、post→postCode、role→roleId、material→materialCode、customer→**customerNo**（非 customerCode）、supplier→supplierCode、contract→contractNo。

### 选择框键值分离（泛微式）
- 选项定义格式：`selectOptions: [{ label: '显示值', value: '存储值' }]`；设计器录入用「显示值:存储值」每行一对（省略存储值则存显示值）。
- 渲染端下拉 `label` 显示中文、`value` 存实际值；提交数据库存 value。
- 旧数据兼容：旧版 `options` 逗号字符串自动转为 label=value 的 selectOptions（`normalizeFields` 统一处理），含冒号的旧串按「显示值:存储值」解析。

### 附件上传（attach）类型约束
- `attachType`：不限类型/图片(image/*)/文档(doc、pdf、xls…)/自定义后缀；`attachLimit` 最大数量 1-20，默认 5。
- 渲染端接入项目 FileUpload 组件的 `fileType`（后缀数组）与 `limit` props，不得自造上传组件。

### 切换表现形式的默认值策略
- 设计器切换 form 时按 `FORM_DEFAULTS` 预置 dtype/length/rows/browseType/attachType/attachLimit/selectOptions/scale；保留用户已填的 label/field/table/order/required。
- 新增字段、批量添加行、编辑切换三处行为必须一致（`applyFormDefaults` 统一实现）。

### 数据库 DDL 映射（FlowFormServiceImpl#columnType）
- `datetime`→datetime、`date`→date、`float`→decimal(18,s)、`int`→int、`text` 长度>4000→text、其余→varchar(n)。

### 参考实现
- 设计器：`ruoyi-ui/src/views/flowable/form/index.vue`（FORM_OPTIONS/DTYPE_OPTIONS/BROWSE_TYPES/ATTACH_TYPES/FORM_DEFAULTS/applyFormDefaults/selectOptionsText/setSelectOptions/normalizeFields）
- 渲染端：`ruoyi-ui/src/views/flowable/launch/index.vue`（normalizeField/parseOptionPair/BROWSE_SOURCES/openBrowse/loadBrowseData/confirmBrowse/attachAccept/browseTypeLabel）
- 后端：`ruoyi-flowable/.../FlowFormServiceImpl.java#columnType`

## 主子表单明细最少一行交互规范（强制，2026-09-18 新增）

### 适用范围
所有新增/编辑弹窗中带明细表（detailList）的主子表单：领料管理、退料管理、采购申请、退货管理等。明细为业务必填（至少一行）的页面。

### 强制规则
1. **删除前置阻止**：明细表「操作」列的行删除按钮，当明细只剩最后一行时必须立即阻止删除并给出警告提示，例如 `proxy.$modal.msgWarning('退料明细必须至少保留一条，不能删除最后一行')`；不允许删空后再提交时报错。
2. **提交兜底校验保留**：submitForm 中 `detailList.length === 0` 的校验仍需保留，作为双保险。
3. **提示文案**：使用 `$modal.msgWarning`（警告级），文案格式为「XX明细必须至少保留一条，不能删除最后一行」。
4. **只读/确认弹窗**：确认弹窗中的明细表不提供删除按钮，无需该防护。

### 标准实现
```js
function removeDetail(index) {
  if (!form.value.detailList || form.value.detailList.length <= 1) {
    proxy.$modal.msgWarning('退料明细必须至少保留一条，不能删除最后一行');
    return;
  }
  form.value.detailList.splice(index, 1);
}
```

### 参考实现
- 退料管理：`ruoyi-ui/src/views/mms/return/index.vue`（removeDetail）
- 领料管理：`ruoyi-ui/src/views/mms/issue/index.vue`（removeDetail）

## HR组织与岗位主数据唯一数据源规范（强制，2026-09-18 新增）

### 结论

HR 模块组织与岗位的唯一数据源为系统管理表，**禁止业务模块自建组织树/岗位表**：

| 主数据 | 唯一数据源 | 状态 |
|--------|-----------|------|
| 组织/部门 | `sys_dept` | 唯一；`biz_hr_organization` 已删除 |
| 岗位 | `sys_post` | 唯一；`biz_hr_position` 已删除 |
| 员工档案 | `biz_hr_employee`（独立表） | 合理保留：员工档案含大量 HR 专有字段（考勤/合同/薪酬关联），与登录账号 `sys_user` 分离是正确设计 |

### 强制规则

1. **字段语义一致性**：`biz_hr_employee.org_id` 实际存储 `sys_dept.dept_id`、`position_id` 实际存储 `sys_post.post_id`，字段注释必须标注真实语义（已更新）；后续新增关联字段命名与注释必须与真实数据源一致，禁止名实不符
2. **菜单复用**：人力资源下的"组织架构""岗位管理"菜单组件直接复用 `system/dept/index`、`system/post/index`，不重复开发页面
3. **选择器**：HR 相关页面选部门/岗位一律使用基于 sys_dept / sys_post 的选择器（DeptPicker、PositionPicker 调 `@/api/system/post`），禁止新建基于业务表的选择器
4. **AI 智能查询**：nl2query 提示词已固化该数据口径（`AiNlQueryServiceImpl` 第 9 条），后续如出现新的跨表 ID 语义差异，同样以"已知数据口径"形式固化进提示词
5. **新模块约束**：任何新业务模块需要组织/岗位维度时，直接引用 sys_dept/sys_post，确需扩展属性时在业务侧加扩展表按主键关联，不得复制主数据

## 批次追溯谱系融合规范（强制，2026-09-19 新增）

### 背景与结论

生产管控的批次追溯已与 QMS 谱系引擎（`qms_lot_genealogy`）融合：MMS 生产事件（领料/完工入库）自动写入谱系表，追溯树、完整度看板、断点清单、降级追溯统一由 QMS 引擎提供。**禁止任何模块另建批次追溯链路或平行谱系表**。

### 谱系事件接入规范（业务模块→谱系）

1. **唯一入口**：业务模块写谱系一律调用 `IQmsTraceService.recordGenealogyEvent()`（幂等），禁止直接 INSERT `qms_lot_genealogy`
2. **幂等键**：`source_type + source_no` 唯一标识一条业务谱系事件，重复调用自动跳过：
   - `feeding`：source_no = 领料单号-明细序号（如 `LL20260919001-1`）
   - `complete`：source_no = 完工入库单号
   - 新增事件类型沿用 `sourceType` 枚举约定并在此登记
3. **断点策略**：批次号未登记时不阻断业务主流程，写入谱系并置 `break_flag=1`（break_reason 标注原因，如"发料未录批次"），由完整度看板暴露；**禁止在生产流程上做强拦截**
4. **失败隔离**：谱系写入属尽力而为语义，失败只记 ERROR 日志不抛异常阻断发料/完工主流程；跨模块联动统一封装为独立 SyncService（参考 `MmsGenealogySyncServiceImpl`），禁止在业务 Service 内直接 try-catch 散写
5. **单据撤销**：业务单据删除/取消时必须调用 `revokeGenealogyEvent()` 逻辑删除对应谱系
6. **产出回填**：下游单据确认产生产出批次后调用 `backfillChildBatchByWorkOrder()` 回填上游断点谱系的 child_batch_no
7. **口径统一**：谱系 `child_batch_no`（产出批次）一律取完工入库单的真实批次号，**禁止用工单号充当批次号**

### 追溯页面规范

1. **权限挂载**：业务模块转发 QMS 追溯接口时权限挂本模块标识（如 `mms:trace:query`），生产用户无需授予质量模块权限
2. **追溯树弹窗**：正/反向追溯用 el-dialog + el-tree（default-expand-all），节点必须展示批次号、工序（opName）、工单号、物料、数量、供应商；断点节点红色 tag 标注原因；检验/NCR 关联数量用 tag 展示
3. **降级兜底**：谱系无数据时提示并提供"降级追溯"入口（fallbackTrace，按业务单据 batch_no 辅助关联），不得只显示空白
4. **无批次拦截**：投入批次为拼接串（如"领料-物料编码"）时禁止发起正向追溯，前端 msgWarning 提示补录批次

### 已接入事件清单

| 事件 | sourceType | 触发点 | sourceNo 规则 |
|------|-----------|--------|---------------|
| 领料确认 | feeding | `MmsIssueServiceImpl.confirmIssue` | 领料单号-明细序号 |
| 报工审核通过 | report | `MmsWorkReportServiceImpl.auditWorkReport`（status=1 时） | 报工单号 |
| 完工入库确认 | complete | `MmsFinishReceiptServiceImpl.confirmFinishReceipt`（回填 feeding+report 全部断点） | 完工入库单号 |
| 领料删除 | — | `MmsIssueServiceImpl.deleteIssueByIds` → revoke | 按 sourceNo 前缀 |
| 完工入库删除 | — | `MmsFinishReceiptServiceImpl.deleteFinishReceiptByIds` → revoke | 完工入库单号 |

新增生产/质量事件接入时必须同步更新本清单。

## 消息中心分类图标样式规范（强制，2026-09-19 新增）

### 结论

消息中心（`src/views/system/message/index.vue`）左侧分类导航与通知设置弹窗的分类图标统一采用**圆形实色底 + 白色图标**（对齐移动端消息中心视觉惯例），替代此前的浅色底深色图标圆角方块。

### 强制规则

1. **图标形态**：分类 glyph 一律 `width/height 30px; border-radius 50%`，图标白色，字号 14px；通知设置弹窗 setting-glyph 同为圆形（34px）实色底白图标，与左侧分类同图标同配色
2. **分类配色**（与消息类型绑定，全站一致）：
   | 分类 | 底色 | 图标 |
   |------|------|------|
   | 全部消息 | `#64748b` 石板灰 | 白 |
   | 系统通知 | `#ef4444` 红 | 白 |
   | 业务预警 | `#f59e0b` 橙 | 白 |
   | 审批消息 | `#10b981` 绿 | 白 |
   | 待办事项 | `#3b82f6` 蓝 | 白 |
   | 已读消息 | `#94a3b8` 灰 | 白 |
3. **未读热态**：has-hot 分类保留红色计数徽章 + glyph 红色光环（`box-shadow: 0 0 0 3px rgba(239,68,68,.08)`）
4. **侧栏宽度**：消息中心 inbox 两栏布局左栏固定 280px
5. **适用范围**：后续任何"分类导航/消息类型图标"类页面（如新业务模块消息入口）沿用同一形态与配色映射，禁止混用浅底方块与实色圆形两种风格

## 消息中心分类导航间距与圆角规范（修订，2026-09-19 定稿）

> 本条为「消息中心分类图标样式规范」的间距/圆角定稿修订，冲突处以本条为准。

### 最终定稿样式（分类导航 .cat）

1. **左右间距**：分类背景块距侧栏边框内侧 **4px**（`margin: 0 4px`；侧栏 `.side` 容器 padding 归零）——接近贴边但保留呼吸感，禁止恢复大间距（此前 25px 缺陷）也禁止完全压死（0px）
2. **圆角**：分类背景块 `border-radius: 8px` 圆角矩形（选中/hover 态同圆角），视觉圆滑；指示条不顶出圆弧
3. **行高**：`padding: 9px 10px`（约 48px 行高），图标 30px 圆形实色白图标——**调整间距类需求禁止顺带压缩行高/图标**（用户明确只动左右间距）
4. **选中态**：brand-50 底色圆角块，无内描边；左侧 3px 圆角指示条位于分类块外缘（left: -4px 相对块内）

### ⚠️ 全局样式陷阱（重要）

RuoYi 全局 `assets/styles/index.scss:104` 有元素选择器 `aside { padding: 8px 24px; background:#eef1f6; ... }`，会命中**所有页面**的 `<aside>` 标签。任何用 `<aside>` 做侧栏/分类导航的页面必须显式覆盖（padding/background/margin-bottom/border-radius/display/line-height），否则会出现"莫名 24px 侧边距"且源码内搜索不到。消息中心参考实现：`src/views/system/message/index.vue` 的 `.sys-message-page .side` 规则。

### 排查方法沉淀

页面样式改动"看不到效果"时：先 curl dev 服务确认下发 CSS 含新值（服务端正常），再怀疑浏览器缓存/Service Worker（本项目注册了 sw.js，需 DevTools → Application → Unregister SW + Clear site data），最后用 Playwright `getComputedStyle` 实测渲染值定位真正生效的规则来源（本次即全局 aside 规则导致四轮调整无效）。

## 消息卡片内容摘要规范（2026-09-19 定稿）

消息中心右侧消息卡片（`src/views/system/message/index.vue` 的 `.msg`）必须在卡片上直接展示消息内容摘要，用户无需点开详情即可了解消息主体：

1. **卡片结构**（对齐 `design/退货列表及消息示例/消息中心.html` 与移动端消息中心参考）：
   - 左：32px 类型图标（与分类配色映射一致的实色底）
   - 中：meta 行（类型标签/业务来源/单据号）→ **title 标题行 → desc 摘要行（messageContent 原文，最多 2 行，超出 line-clamp 截断）→ 级别徽章**
   - 右：时间 + 操作按钮（查看/标为已读）
2. **desc 摘要行强制规则**：`.desc-text` 必须 `flex:1; min-width:0` 且 `-webkit-line-clamp: 2` 截断——摘要占满剩余宽度、限两行，级别徽章 `flex-shrink:0` 始终可见
3. **禁止只显示标签不显示正文**：此前缺陷是 desc 行仅渲染"已处理"标记和级别徽章、`messageContent` 从未输出——任何消息/通知类卡片不得复现"有摘要容器无摘要内容"的空壳结构
4. 后端 `SysMessageMapper` 列表查询已带 `message_content` 字段，卡片摘要无需额外接口

## 消息卡片关键字段高亮规范（2026-09-19 定稿）

消息卡片摘要（desc-text）必须对关键字段做视觉高亮，用户扫读即可抓住重点（对齐规范示例 .em/.mono 设计）：

1. **两类高亮样式**：
   - `hl-mono`（单号/编号类）：等宽字体 + brand-700 紫字 + brand-50 底 + 圆角小胶囊——订单号、工单号、批次号、CAPA 号等业务编号
   - `hl-em`（关键值类）：ink-900 加粗不加底——金额、日期时间、「」引号内对象名（计划名/客户名/设备名）、冒号枚举值（设备：xx / 故障类型：xx / 优先级：xx / 数量：xx）
2. **实现方式**：`highlightContent(text)` 纯前端正则管道（先 HTML 转义再逐类 replace，防注入），`v-html` 渲染；参考实现 `src/views/system/message/index.vue`
3. **禁止事项**：
   - 高亮前必须转义 `& < >`，禁止对未转义内容 v-html
   - 金额正则必须锚定单位（元/万元/¥），避免把普通数字误高亮
   - 单号正则必须 `\b` 词边界 + 大写字母开头，避免命中普通英文单词
4. **踩坑记录**：通过 bash heredoc 写入含 `\b` 的正则时，`'\b'` 会被 bash 二次转义成控制字符 0x08 导致正则失效且极难排查——写入 JS 正则转义须用 write_file/编辑工具而非 heredoc 内嵌 Python 字符串

## 报工谱系事件接入说明（2026-09-19 补充）

1. **触发点**：报工**审核通过**时写入（`auditWorkReport` status=1），待审核/驳回不写——谱系只记已确认的事实；幂等键 sourceNo = 报工单号
2. **字段映射**：`opId/opName`=工序、`lineName`=产能单元（resourceName）、`operator`=报工人、`qtyOut`=合格数、remark 带班组；parentBatchNo 为空 → 断点"报工无批次"（breakReason），完工入库后按工单统一回填产出批次
3. **回填范围**：完工确认时的 `backfillChildBatchByWorkOrder(null, ...)` 回填该工单**全部类型**断点谱系（feeding + report），不限定 sourceType
4. **撤销说明**：已审核报工不允许删除（业务规则），故报工谱系无删除撤销路径；如未来放开删除须同步调用 revoke("report", reportNo)

## 批次号强制必填规范（2026-09-19 定稿）

批次追溯谱系上线后，批次号策略从"事后断点暴露"升级为"提交时强制校验"：

1. **领料确认**（`confirmIssue`）：每行明细批次号必填，前后端双重校验（前端 submitConfirm 即时拦截提示到行 + 后端 ServiceException 兜底，报错带行号和物料编码）；领料明细表格批次号列头带红星必填标识
2. **完工入库确认**（`confirmFinishReceipt`）：批次号必填（前端 confirmForm 校验 + 后端兜底），完工确认弹窗批次号表单项 required 标注、placeholder 说明用途
3. **报工**：不要求批次（报工无批次概念，谱系断点由完工回填机制自动闭合）
4. **兜底链**：即使历史/异常数据绕过前端，谱系侧 recordGenealogyEvent 仍会记断点进完整度看板——三层保障：前端拦截 → 后端拦截 → 谱系断点暴露

## 批次追溯列表谱系融合规范（2026-09-19 定稿）

批次追溯列表（`MmsBatchTraceMapper`）的批次号必须与谱系表口径一致，保证列表行可直接发起正反向追溯：

1. **产出批次**：优先取谱系 complete 事件真实完工批次（按工单最新 trace_time），无谱系回退工单号
2. **投入批次**：优先取谱系 feeding 事件真实领料批次（按工单+物料匹配，排除断点占位行），无谱系回退退料单号/'领料-物料编码'拼接串
3. **batchIn 筛选**：同时匹配拼接串与谱系真实批次（EXISTS 子查询）
4. **跨库排序规则**：qms_lot_genealogy 已统一为 utf8mb4_general_ci（与 MMS 业务表一致）——新表建表必须与业务主库 collation 一致，否则跨表 JOIN/子查询报 "Illegal mix of collations"
5. **数据分层说明**：历史工单（未走谱系联动）列表仍显示拼接串，前端已有无批次拦截+降级追溯兜底；新工单走 领料→报工→完工 联动后列表自动显示真实批次

## 敏感配置单一真源规范（强制，2026-09-20 新增）

### 背景

`ruoyi.fileEncryptionKey`（文件加密密钥）等敏感配置存在于三处配置文件（jar 打包内、deploy 模板、现网部署副本），Spring Boot 运行时只会加载其中一份生效，**不存在"主份+备份份同时起作用"的机制**。多份并存的真实风险是"抄写漂移"——上传路径曾在两份配置中不一致，导致头像文件写入目录与读取目录分叉（2026-09-19 问题）；密钥若漂移，后果是**全部历史加密文件无法解密**。

### 真源定义

| 环境 | 唯一真源 |
|---|---|
| 本地开发 | `ruoyi-admin/src/main/resources/application.yml`（打包内配置） |
| 交付部署 | `deploy/config/application.yml`（仓库模板，交付时复制为现网配置） |
| 现网运行 | `D:\EDOP\app\application.yml`（外部配置，覆盖 jar 内同名配置） |

**运行时以实际加载的那份为唯一真源**；仓库内其余文件仅是同一值的同步副本，修改任何一份必须同步其余副本。

### 强制规则

1. **密钥三处必须一致**：修改 `fileEncryptionKey` 后，须同步更新 打包内 yml、deploy 模板、现网 yml 三处并核对一致，缺一即可能触发回退默认密钥导致解密失败（`FileStorageUtils` 仅在配置缺失/过短时回退 `DEFAULT_KEY`，且解密侧**无双密钥兜底**）
2. **密钥变更即迁移**：密钥一经投入使用禁止随意更换；确需更换（如疑似泄露），必须先用旧密钥批量解密存量文件、再用新密钥重新加密落库，迁移完成并抽验通过后才切换配置重启，否则历史头像/附件全部无法打开
3. **密钥备份**：当前密钥备份于 `deploy/config/fileEncryptionKey-backup.md`（含变更记录与恢复说明）；密钥丢失等价于全部加密文件永久无法解密，备份文件与代码同库保存但禁止提交到任何公开仓库
4. **新敏感配置遵循同一模式**：后续新增密钥/凭据类配置（对称密钥、签名密钥等）一律按本节"三处同步+备份+变更即迁移"执行；API Key 类第三方凭据仍走 sys_config 的 ENC: 加密存储链路（SecureKeyUtils），不入 yml
5. **部署交付核对项**：每次交付打包须核对三处 `fileEncryptionKey` 与备份文件记录一致（grep 比对即可），并确认现网 yml 未遗漏该项（2026-09-20 曾发现现网配置缺该项，运行时静默回退默认密钥，已补齐）

### 现状基线（2026-09-20）

- 当前密钥：`EDOP2026SecureK3y!`（AES-128，取前 16 字节）
- 三处配置已统一为该值；`D:\EDOP\app\application.yml` 已补齐该项
- 密钥用途：上传文件落盘加密（FileStorageUtils，GZIP+AES，EDOPENC 格式）+ sys_config 敏感配置加密（SecureKeyUtils，ENC: 前缀格式）

## 关键必填项与日期先后校验规范（2026-09-20 定稿）

新增/编辑弹窗的字段校验策略统一为"关键必填项前端必填 + 日期类先后关系前端即时拦截 + 后端兜底"：

1. **关键必填项**：弹窗内业务主键字段（标题、主审人、审核范围等）一律 `required: true` + 表单项带 `prop`，placeholder 说明填写用途；表格内必填列头带红星标识
2. **日期先后即时拦截**：结束日期表单 validator 比较开始/结束日期（YYYY-MM-DD 字符串比较即可），报错提示明确；同时开始日期 @change 时若已有结束日期早于新开始日期，直接清空结束日期，早于开始日期的日选项由 `disabled-date` 禁用
3. **后端兜底**：Service 保存前统一 `validateXxx(plan)` 方法：逐项校验关键必填（报错提示与前端口径一致）+ 日期先后关系（`before` 判断），失败抛 `ServiceException`
4. **必填口径一致性**：前端 rules 字段清单必须与后端 validateXxx 逐项对齐；新增必填字段时两处同步修改，禁止只改一端

## 文件上传根目录配置规范（强制，2026-09-20 新增）

上传根目录（`ruoyi.profile`）**禁止**在代码中硬编码绝对路径，必须遵循「可注入 + 可配置 + 自检 + 可迁移」四原则，避免更改程序目录或配置被覆盖后出现「文件在 A 目录、程序读 B 目录」的静默分叉。

### 配置优先级（从高到低）

1. **环境变量 `EDOP_UPLOAD_PATH`** — 最高优先级，适合容器化/多环境部署
2. **数据库配置 `system.upload.path`** — 管理端页面可改，保存后**即时生效**（无需重启）
3. **配置文件 `application.yml`** — 兜底默认值

配置写法（必须使用占位符，禁止写死）：

```yaml
ruoyi:
  # 优先级：环境变量 EDOP_UPLOAD_PATH > 外部 application.yml > 此默认值
  profile: ${EDOP_UPLOAD_PATH:D:/ruoyi/uploadPath}
```

### 启动自检（强制）

应用启动时必须校验上传根目录，**不可写则终止启动**，禁止带病运行：

```java
// RuoYiApplication.main 中，Spring 容器启动后立即执行
try {
    String dbPath = readUploadPathFromDb(context);   // 数据库配置优先
    if (dbPath != null) RuoYiConfig.updateProfile(dbPath);
    RuoYiConfig.validateAndPrepareProfile();          // 不存在则创建，不可写则抛异常
    log.info("上传根目录自检通过: {}（来源: {}）", profile, source);
} catch (Exception e) {
    log.error("上传根目录自检失败，程序退出: {}", e.getMessage());
    context.close();
    System.exit(1);   // 明确失败，不静默降级
}
```

自检项：目录不存在 → 自动创建；路径被文件占用 → 报错；不可写 → 报错并退出。

### 管理端配置页（强制）

上传路径**必须**提供管理端配置页面（挂载于「系统管理」下），包含：

| 功能 | 要求 |
|------|------|
| 当前生效路径展示 | 显示生效路径 + 配置来源（环境变量/数据库/配置文件）+ 目录状态 + 占用统计 |
| 路径修改 | 校验绝对路径、拦截系统目录（`C:/Windows`、`/etc` 等）、自动创建、保存后即时生效 |
| 文件迁移 | 把旧目录文件迁移到新目录，已存在同大小文件跳过，返回成功/失败统计 |
| 环境变量提示 | 若由环境变量指定，页面必须**禁用修改**并明确提示原因 |

**权限标识**：`system:uploadPath:query` / `system:uploadPath:edit` / `system:uploadPath:migrate`

**接口约定**：

| 接口 | 方法 | 说明 |
|------|------|------|
| `/system/upload-path/info` | GET | 查询生效路径、来源、目录状态、占用统计 |
| `/system/upload-path/update` | PUT | 修改路径（校验 + 自动创建 + 即时生效） |
| `/system/upload-path/migrate` | POST | 迁移文件到当前路径 |

### 数据库只存相对路径（强制）

业务表存储文件路径时**只能存相对路径**（如 `ai/knowledge/xxx.docx`），读取时用 `RuoYiConfig.getProfile() + file_path` 拼接。禁止存储绝对路径，否则切换上传目录后历史数据全部失效。

### 目录迁移操作顺序（强制）

修改上传路径后，**必须**按以下顺序操作，否则历史文件读取失败：

1. 页面修改上传路径（新目录自动创建）
2. 执行「文件迁移」（旧目录 → 新目录）
3. 验证业务功能（文件下载、预览正常）
4. 确认无误后自行清理旧目录（迁移不会删除源目录）

参考实现：`RuoYiConfig.validateAndPrepareProfile`（自检）、`RuoYiApplication.main`（启动加载）、`UploadPathController`（管理接口）、`views/system/uploadPath/index.vue`（配置页）。

## 流程表单「页面设计」（类Excel布局设计器）交互规范（强制，2026-09-29 新增，对标泛微 e9 布局设计）

流程表单在「表单管理 → 设计 → 页面设计」页签提供类 Excel 布局设计器（参照 `views/flowable/form/index.vue`）。后续同类可视化设计器开发必须遵循以下交互与数据规范。

### 数据模型（强制）

布局存储在 `flow_form.layout_json`（列类型 text），结构与 `fields_json` 并存，禁止改为其他存储方式：

```json
{
  "sections": [
    { "title": "基本信息", "rows": [
      [ { "field": "htmc", "span": 12 }, { "field": "htje", "span": 12 } ],
      [ { "note": "有出差报销的必须填写出差天数", "span": 24 } ]
    ] }
  ]
}
```

- 单元格两类：字段单元格 `{field, span}`、说明行单元格 `{note, span}`（说明行不占用字段、不存值）
- `span` 取值仅允许 `6 / 8 / 12 / 24`（对应 1/4、1/3、1/2、整行宽），其他值解析时归一为默认
- 解析必须容错（`normalizeLayout`）：非法 JSON、空行、无效单元格一律跳过，禁止抛错
- **兼容规则**：无 `layout_json` 或为空的存量表单，发起页与详情页必须回退为按字段顺序单栏渲染，禁止报错

### 设计器交互（强制，类 Excel）

| 交互 | 要求 |
|------|------|
| Excel 网格画布 | 必须有列标尺（标签列 + 4 个内容列）和单元格边框网格，视觉对标 Excel |
| 字段池 | 右侧固定面板列出**未布局**主表字段；支持**拖拽**到画布任意位置 + **双击**追加到末行 |
| 拖放落点 | 单元格（插到其后）、行空白（追加到该行末尾）、分组（新建行）、画布底部（新建分组）；已布局字段拖动可换位/插入 |
| 单元格属性 | 点选单元格后右侧属性面板设置：宽度（1/4、1/3、1/2、整行）、重新选择字段、说明文字、删除单元格 |
| 说明行 | 工具栏「插入说明行」生成整行说明单元格，用于流程填写提示（如：有出差报销的必须填写出差天数） |
| 行操作 | 每行悬停显示上移/下移/插入/删除，操作按钮默认低透明度、悬停渐显 |
| 分组操作 | 分组标题行内直接编辑（点击即改，不弹框）、上移/下移、删除分组 |
| 自动布局 | 必须提供「自动布局」按钮：按两栏（每行 2 个字段、span=12）一键生成，生成后可继续拖拽调整 |
| 预览 | 必须提供「预览效果」：渲染样式必须与发起页实际效果一致（含分组标题、分栏、说明行） |

### 渲染职责（强制）

| 页面 | 规则 |
|------|------|
| 发起流程页 | 按 `layout_json` 分组分栏渲染（复用字段控件链）；说明行渲染为黄色提示条（`#fffbeb` 底 + `#fcd34d` 虚线边框）；未布局字段自动落入「其他信息」区，明细表字段归入「明细信息」区 |
| 审批详情（FlowDetail） | 按布局分组展示字段值；说明行**自动跳过**，仅展示字段值 |
| 布局中字段已删除 | 渲染时跳过该单元格，禁止报错 |

### 禁止事项

- 禁止在发起页/详情页硬编码字段顺序，必须走布局解析 + 回退链
- 禁止把布局塞进 `fields_json`（字段定义与页面布局分离存储）
- 禁止删除存量布局结构（旧 span 取值、旧字段引用必须兼容跳过）
