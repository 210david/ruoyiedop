package com.ruoyi.pdm.service.impl;

import java.util.Date;
import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.annotation.DataScope;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.pdm.domain.PdmCraft;
import com.ruoyi.pdm.domain.PdmDocVersion;
import com.ruoyi.pdm.domain.PdmProduct;
import com.ruoyi.pdm.mapper.PdmCraftMapper;
import com.ruoyi.pdm.mapper.PdmProductMapper;
import com.ruoyi.pdm.service.IPdmCraftService;
import com.ruoyi.pdm.service.IPdmDocVersionService;

/**
 * 工艺档案 Service 实现
 *
 * 版本机制挂接（pdm_doc_version biz_type=4）：
 * 新增自动创建 V1.0 版本（未生效）→ 发布 makeEffective（依据=工艺发布）→ 旧版本转历史；
 * 已发布工艺修订自动小版本升版并回到“编制中”，原生效版本保持有效（车间仍可引用）。
 *
 * @author ruoyi
 */
@Service
public class PdmCraftServiceImpl implements IPdmCraftService
{
    @Autowired
    private PdmCraftMapper craftMapper;

    @Autowired
    private PdmProductMapper productMapper;

    @Autowired
    private IPdmDocVersionService docVersionService;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    @DataScope(deptAlias = "pdm_craft")
    public List<PdmCraft> selectCraftList(PdmCraft craft)
    {
        return craftMapper.selectCraftList(craft);
    }

    @Override
    public PdmCraft selectCraftById(Long craftId)
    {
        PdmCraft craft = craftMapper.selectCraftById(craftId);
        if (craft != null)
        {
            craft.setParamList(craftMapper.selectParamByCraftId(craftId));
            craft.setSpecList(craftMapper.selectSpecByCraftId(craftId));
        }
        return craft;
    }

    @Override
    public PdmCraft selectEffectiveCraftByProductCode(String productCode)
    {
        return craftMapper.selectEffectiveCraftByProductCode(productCode);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertCraft(PdmCraft craft)
    {
        if (StringUtils.isEmpty(craft.getCraftName()))
        {
            throw new ServiceException("请填写工艺名称");
        }
        PdmProduct product = checkProduct(craft.getProductId());
        // 保存即取号，编号生成后不可修改
        craft.setCraftNo(mkNumberRuleService.generateNumber("pdm_craft"));
        craft.setCraftStatus("0");
        craft.setProductCode(product.getProductCode());
        craft.setProductName(product.getMaterialName());
        craft.setCreateBy(SecurityUtils.getUsername());
        craft.setCreateTime(DateUtils.getNowDate());
        int rows = craftMapper.insertCraft(craft);
        saveDetails(craft);
        // 自动创建 V1.0 版本记录（未生效）
        createCraftVersion(craft.getCraftId(), "初始版本", craft.getFileUrl(), false);
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateCraft(PdmCraft craft)
    {
        PdmCraft exist = craftMapper.selectCraftById(craft.getCraftId());
        if (exist == null)
        {
            throw new ServiceException("工艺档案不存在或已删除");
        }
        // 已停用工艺为终态保留追溯，不允许修改
        if ("2".equals(exist.getCraftStatus()))
        {
            throw new ServiceException("工艺【" + exist.getCraftNo() + "】已停用，不允许修改，如需调整请先恢复");
        }
        // 已发布工艺修订：自动小版本升版并回到“编制中”，原生效版本保持有效
        if ("1".equals(exist.getCraftStatus()))
        {
            String fileUrl = craft.getFileUrl() != null ? craft.getFileUrl() : exist.getFileUrl();
            createCraftVersion(craft.getCraftId(), "已发布工艺修订，自动升版", fileUrl, false);
            craft.setCraftStatus("0");
        }
        // 编号与关联产品不允许修改
        craft.setCraftNo(null);
        craft.setProductId(null);
        craft.setProductCode(null);
        craft.setProductName(null);
        int rows = craftMapper.updateCraft(craft);
        if (craft.getParamList() != null)
        {
            saveDetails(craft);
        }
        return rows;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int publishCraft(Long craftId, String remark)
    {
        PdmCraft exist = craftMapper.selectCraftById(craftId);
        if (exist == null)
        {
            throw new ServiceException("工艺档案不存在或已删除");
        }
        if ("1".equals(exist.getCraftStatus()))
        {
            throw new ServiceException("工艺【" + exist.getCraftNo() + "】已发布，重复发布请先修订升版");
        }
        if ("2".equals(exist.getCraftStatus()))
        {
            throw new ServiceException("工艺【" + exist.getCraftNo() + "】已停用，不允许发布");
        }
        // 校验工艺内容完整性：至少一条加工参数或操作规范
        List<com.ruoyi.pdm.domain.PdmCraftParam> params = craftMapper.selectParamByCraftId(craftId);
        List<com.ruoyi.pdm.domain.PdmCraftSpec> specs = craftMapper.selectSpecByCraftId(craftId);
        if ((params == null || params.isEmpty()) && (specs == null || specs.isEmpty()))
        {
            throw new ServiceException("工艺【" + exist.getCraftNo() + "】未维护加工参数或操作规范，请先完善工艺内容再发布");
        }
        // 发布时同步当前工艺文件到最新版本记录
        PdmDocVersion latest = docVersionService.selectLatestVersion("4", craftId);
        if (latest == null)
        {
            throw new ServiceException("工艺版本记录缺失，无法发布");
        }
        PdmDocVersion sync = new PdmDocVersion();
        sync.setVersionId(latest.getVersionId());
        sync.setFileUrl(exist.getFileUrl());
        docVersionService.updateVersion(sync);
        // 版本生效（依据=工艺发布，旧版本自动转历史）
        docVersionService.makeEffective(latest.getVersionId(), "3",
                StringUtils.isNotEmpty(remark) ? remark : exist.getCraftNo());
        PdmCraft up = new PdmCraft();
        up.setCraftId(craftId);
        up.setCraftStatus("1");
        up.setVersionNo(latest.getVersionNo());
        up.setPublishTime(new Date());
        up.setPublishBy(SecurityUtils.getUsername());
        up.setUpdateBy(SecurityUtils.getUsername());
        return craftMapper.updateCraft(up);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteCraftByIds(Long[] craftIds)
    {
        for (Long craftId : craftIds)
        {
            PdmCraft exist = craftMapper.selectCraftById(craftId);
            if (exist != null && ("1".equals(exist.getCraftStatus()) || "2".equals(exist.getCraftStatus())))
            {
                throw new ServiceException("工艺【" + exist.getCraftNo() + "】已发布/已停用，不允许删除；已发布工艺调整请先修订升版，已停用保留用于历史追溯");
            }
        }
        return craftMapper.deleteCraftByIds(craftIds);
    }

    /** 停用工艺（已发布 → 已停用；生命周期终止动作，版本记录保持不变） */
    @Override
    @Transactional(rollbackFor = Exception.class)
    public int disableCraft(Long craftId, String remark)
    {
        PdmCraft exist = craftMapper.selectCraftById(craftId);
        if (exist == null)
        {
            throw new ServiceException("工艺档案不存在或已删除");
        }
        if (!"1".equals(exist.getCraftStatus()))
        {
            throw new ServiceException("仅「已发布」工艺允许停用；编制中工艺可直接删除");
        }
        PdmCraft up = new PdmCraft();
        up.setCraftId(craftId);
        up.setCraftStatus("2");
        up.setRemark(remark);
        up.setUpdateBy(SecurityUtils.getUsername());
        return craftMapper.updateCraft(up);
    }

    /** 恢复工艺（已停用 → 已发布，用于误停用或产品复产） */
    @Override
    @Transactional(rollbackFor = Exception.class)
    public int enableCraft(Long craftId)
    {
        PdmCraft exist = craftMapper.selectCraftById(craftId);
        if (exist == null)
        {
            throw new ServiceException("工艺档案不存在或已删除");
        }
        if (!"2".equals(exist.getCraftStatus()))
        {
            throw new ServiceException("仅「已停用」工艺允许恢复");
        }
        PdmCraft up = new PdmCraft();
        up.setCraftId(craftId);
        up.setCraftStatus("1");
        up.setUpdateBy(SecurityUtils.getUsername());
        return craftMapper.updateCraft(up);
    }

    /** 创建工艺版本记录 */
    private int createCraftVersion(Long craftId, String versionDesc, String fileUrl, boolean majorUpgrade)
    {
        PdmDocVersion version = new PdmDocVersion();
        version.setBizType("4");
        version.setBizId(craftId);
        version.setVersionDesc(versionDesc);
        version.setFileUrl(fileUrl);
        version.setCreateBy(SecurityUtils.getUsername());
        return docVersionService.createVersion(version, majorUpgrade);
    }

    /** 校验产品档案 */
    private PdmProduct checkProduct(Long productId)
    {
        if (productId == null)
        {
            throw new ServiceException("请选择关联产品档案");
        }
        PdmProduct product = productMapper.selectProductById(productId);
        if (product == null)
        {
            throw new ServiceException("产品档案不存在或已删除");
        }
        return product;
    }

    /** 保存加工参数与操作规范明细（全量替换） */
    private void saveDetails(PdmCraft craft)
    {
        craftMapper.deleteParamByCraftId(craft.getCraftId());
        List<com.ruoyi.pdm.domain.PdmCraftParam> params = craft.getParamList();
        if (params != null && !params.isEmpty())
        {
            int order = 1;
            for (com.ruoyi.pdm.domain.PdmCraftParam p : params)
            {
                if (StringUtils.isEmpty(p.getProcessName()) || StringUtils.isEmpty(p.getParamKey()))
                {
                    throw new ServiceException("加工参数明细存在未填写工序名称或参数名称的行");
                }
                p.setCraftId(craft.getCraftId());
                p.setOrderNum(order++);
            }
            craftMapper.batchInsertParam(params);
        }
        craftMapper.deleteSpecByCraftId(craft.getCraftId());
        List<com.ruoyi.pdm.domain.PdmCraftSpec> specs = craft.getSpecList();
        if (specs != null && !specs.isEmpty())
        {
            int order = 1;
            for (com.ruoyi.pdm.domain.PdmCraftSpec s : specs)
            {
                if (StringUtils.isEmpty(s.getProcessName()) || StringUtils.isEmpty(s.getSpecContent()))
                {
                    throw new ServiceException("操作规范明细存在未填写工序名称或规范内容的行");
                }
                s.setCraftId(craft.getCraftId());
                s.setOrderNum(order++);
            }
            craftMapper.batchInsertSpec(specs);
        }
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public java.util.Map<String, Object> importCrafts(java.util.List<PdmCraft> craftList)
    {
        java.util.Map<String, Object> result = new java.util.HashMap<>();
        int total = craftList == null ? 0 : craftList.size();
        int success = 0;
        java.util.List<String> failRows = new java.util.ArrayList<>();
        if (craftList != null)
        {
            int rowNo = 1;
            for (PdmCraft craft : craftList)
            {
                rowNo++;
                try
                {
                    if (StringUtils.isEmpty(craft.getCraftName()))
                    {
                        throw new ServiceException("工艺名称为空");
                    }
                    // 按产品编码匹配产品档案（方案表4：挂接对应产品档案）
                    if (StringUtils.isNotEmpty(craft.getProductCode()))
                    {
                        PdmProduct q = new PdmProduct();
                        q.setProductCode(craft.getProductCode());
                        java.util.List<PdmProduct> products = productMapper.selectProductList(q);
                        if (products != null && !products.isEmpty())
                        {
                            craft.setProductId(products.get(0).getProductId());
                            craft.setProductName(products.get(0).getMaterialName());
                        }
                        else
                        {
                            throw new ServiceException("产品编码 " + craft.getProductCode() + " 未匹配到产品档案");
                        }
                    }
                    else
                    {
                        throw new ServiceException("产品编码为空");
                    }
                    craft.setCraftNo(mkNumberRuleService.generateNumber("pdm_craft"));
                    craft.setCraftStatus("0");
                    craft.setCreateBy(SecurityUtils.getUsername());
                    craft.setCreateTime(DateUtils.getNowDate());
                    craftMapper.insertCraft(craft);
                    // 自动创建 V1.0 版本记录（与手工新增一致）
                    createCraftVersion(craft.getCraftId(), "历史文档批量导入", craft.getFileUrl(), false);
                    success++;
                }
                catch (Exception e)
                {
                    failRows.add("第" + rowNo + "行（" + (craft == null ? "-" : craft.getCraftName()) + "）：" + e.getMessage());
                }
            }
        }
        result.put("total", total);
        result.put("success", success);
        result.put("fail", failRows.size());
        result.put("failRows", failRows);
        return result;
    }
}
