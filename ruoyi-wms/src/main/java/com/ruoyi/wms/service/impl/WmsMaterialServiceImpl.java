package com.ruoyi.wms.service.impl;

import java.math.BigDecimal;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.domain.entity.SysDictData;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.DictUtils;
import com.ruoyi.common.utils.ImportErrorUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.wms.domain.WmsMaterial;
import com.ruoyi.wms.domain.WmsGoodsCategory;
import com.ruoyi.wms.mapper.WmsMaterialMapper;
import com.ruoyi.wms.mapper.WmsGoodsCategoryMapper;
import com.ruoyi.wms.service.IWmsMaterialService;
import com.ruoyi.mk.service.IMkNumberRuleService;

@Service
public class WmsMaterialServiceImpl implements IWmsMaterialService
{
    @Autowired
    private WmsMaterialMapper wmsMaterialMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Autowired
    private WmsGoodsCategoryMapper goodsCategoryMapper;

    @Override
    public List<WmsMaterial> selectMaterialList(WmsMaterial material)
    {
        return wmsMaterialMapper.selectMaterialList(material);
    }

    @Override
    public WmsMaterial selectMaterialById(Long materialId)
    {
        return wmsMaterialMapper.selectMaterialById(materialId);
    }

    @Override
    public WmsMaterial selectMaterialByCode(String materialCode)
    {
        return wmsMaterialMapper.selectMaterialByCode(materialCode);
    }

    @Override
    public int insertMaterial(WmsMaterial material)
    {
        // 校验安全库存上限不能小于下限
        validateSafetyStock(material);
        // 计价参考成本价：非负、统一 2 位小数（金额精度规范）
        normalizeCostPrice(material);
        // 校验效期管理为"是"时保质期天数和临期预警必填
        validateExpiryManage(material);
        if (StringUtils.isEmpty(material.getMaterialCode()))
        {
            material.setMaterialCode(generateMaterialCode(material.getMaterialType()));
        }
        if (!checkMaterialCodeUnique(material))
        {
            throw new ServiceException("新增物料'" + material.getMaterialName() + "'失败，物料编码已存在");
        }
        material.setDelFlag("0");
        return wmsMaterialMapper.insertMaterial(material);
    }

    /**
     * 生成物料编码（支持动态前缀）
     * 通过传入 materialType 参数，由编号规则服务根据配置的动态前缀映射决定前缀
     */
    private String generateMaterialCode(String materialType)
    {
        Map<String, String> params = new HashMap<>();
        if (StringUtils.isNotEmpty(materialType))
        {
            params.put("materialType", materialType);
        }
        return mkNumberRuleService.generateNumber("wms_material", params);
    }

    @Override
    public int updateMaterial(WmsMaterial material)
    {
        // 校验安全库存上限不能小于下限
        validateSafetyStock(material);
        // 计价参考成本价：非负、统一 2 位小数（金额精度规范）
        normalizeCostPrice(material);
        // 校验效期管理为"是"时保质期天数和临期预警必填
        validateExpiryManage(material);
        if (!checkMaterialCodeUnique(material))
        {
            throw new ServiceException("修改物料'" + material.getMaterialName() + "'失败，物料编码已存在");
        }
        return wmsMaterialMapper.updateMaterial(material);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateMaterialCategory(List<Long> materialIds, Long goodsCategoryId, String operName)
    {
        if (materialIds == null || materialIds.isEmpty())
        {
            throw new ServiceException("请选择要设置商品分类的商品");
        }
        // 去空去重，避免重复ID被当成多个商品校验
        List<Long> ids = materialIds.stream().filter(Objects::nonNull).distinct().toList();
        if (ids.isEmpty())
        {
            throw new ServiceException("请选择要设置商品分类的商品");
        }
        if (ids.size() > 500)
        {
            throw new ServiceException("单次最多设置 500 个商品，请分批操作");
        }
        if (goodsCategoryId != null)
        {
            WmsGoodsCategory category = goodsCategoryMapper.selectCategoryById(goodsCategoryId);
            if (category == null || !"0".equals(category.getDelFlag()))
            {
                throw new ServiceException("商品分类不存在或已删除，请刷新分类树后重试");
            }
        }
        Long[] arr = ids.toArray(new Long[0]);
        // 防止把已删除/不存在的商品当成功处理，数量不符直接整批回滚
        int alive = wmsMaterialMapper.countMaterialByIds(arr);
        if (alive != ids.size())
        {
            throw new ServiceException("所选商品中有 " + (ids.size() - alive) + " 个已不存在或已删除，请刷新列表后重试");
        }
        return wmsMaterialMapper.updateMaterialCategory(arr, goodsCategoryId, operName);
    }

    @Override
    public int deleteMaterialByIds(Long[] materialIds)
    {
        return wmsMaterialMapper.deleteMaterialByIds(materialIds);
    }

    @Override
    public boolean checkMaterialCodeUnique(WmsMaterial material)
    {
        Long materialId = material.getMaterialId() == null ? -1L : material.getMaterialId();
        WmsMaterial info = wmsMaterialMapper.selectMaterialByCode(material.getMaterialCode());
        if (info != null && info.getMaterialId().longValue() != materialId.longValue())
        {
            return false;
        }
        return true;
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public AjaxResult importMaterial(List<WmsMaterial> materialList, Boolean isUpdateSupport, String updateKey, String operName)
    {
        if (StringUtils.isNull(materialList) || materialList.size() == 0)
        {
            return AjaxResult.error("导入物料数据不能为空！");
        }
        // 默认按物料名称匹配
        if (StringUtils.isEmpty(updateKey))
        {
            updateKey = "materialName";
        }
        int successNum = 0;
        int failureNum = 0;
        List<Map<String, Object>> successList = new ArrayList<>();
        List<Map<String, Object>> failureList = new ArrayList<>();
        for (WmsMaterial row : materialList)
        {
            try
            {
                // 1. 基础校验：物料名称不能为空
                if (StringUtils.isEmpty(row.getMaterialName()))
                {
                    throw new RuntimeException("物料名称不能为空");
                }
                // 2. 字典类字段合法性校验
                validateDictFields(row);
                // 2.1 商品分类落库：成品按分类名称解析 goodsCategoryId（不存在则自动建到根节点下）
                resolveGoodsCategory(row, operName);
                // 3. 效期管理校验
                validateExpiryManage(row);
                // 4. 安全库存校验
                validateSafetyStock(row);
                // 计价参考成本价校验（负数拒绝、2 位规整）
                normalizeCostPrice(row);
                // 5. 根据匹配字段校验并查找已存在的物料
                String matchValue = getMatchValue(row, updateKey);
                if (StringUtils.isEmpty(matchValue))
                {
                    String fieldLabel = getMatchFieldLabel(updateKey);
                    throw new RuntimeException("匹配字段「" + fieldLabel + "」不能为空");
                }
                WmsMaterial matchedMaterial = findMaterialByMatchKey(updateKey, matchValue);

                if (matchedMaterial != null)
                {
                    if (isUpdateSupport)
                    {
                        row.setMaterialId(matchedMaterial.getMaterialId());
                        // 保留原编码不被覆盖
                        if (StringUtils.isEmpty(row.getMaterialCode()))
                        {
                            row.setMaterialCode(matchedMaterial.getMaterialCode());
                        }
                        row.setUpdateBy(operName);
                        wmsMaterialMapper.updateMaterial(row);
                        successNum++;
                        successList.add(buildSuccessItem(row, "更新成功"));
                    }
                    else
                    {
                        failureNum++;
                        failureList.add(buildFailureItem(row, "物料已存在（" + getMatchFieldLabel(updateKey) + ": " + matchValue + "），未勾选更新选项"));
                    }
                }
                else
                {
                    // 新增：自动生成编码，设置默认值
                    row.setMaterialCode(generateMaterialCode(row.getMaterialType()));
                    // 编码查重：编码规则序号位数不足或回绕时可能生成已存在的编码，提前拦截，
                    // 避免数据库唯一键冲突后把 SQL 异常透给用户
                    if (!checkMaterialCodeUnique(row))
                    {
                        throw new ServiceException("系统生成的物料编码「" + row.getMaterialCode() + "」已存在，"
                            + "常见原因是编码规则可用序号不足，请检查后台编码规则设置后重新导入");
                    }
                    row.setDelFlag("0");
                    if (StringUtils.isEmpty(row.getStatus()))
                    {
                        row.setStatus("0");
                    }
                    if (StringUtils.isEmpty(row.getIsBatchManage()))
                    {
                        row.setIsBatchManage("0");
                    }
                    if (StringUtils.isEmpty(row.getIsExpiryManage()))
                    {
                        row.setIsExpiryManage("0");
                    }
                    row.setCreateBy(operName);
                    wmsMaterialMapper.insertMaterial(row);
                    successNum++;
                    successList.add(buildSuccessItem(row, "导入成功"));
                }
            }
            catch (Exception e)
            {
                failureNum++;
                failureList.add(buildFailureItem(row, ImportErrorUtils.friendly(e)));
            }
        }

        // 构建返回结果（结构化明细）
        AjaxResult ajax = AjaxResult.success();
        ajax.put("successNum", successNum);
        ajax.put("failureNum", failureNum);
        ajax.put("successList", successList);
        ajax.put("failureList", failureList);
        if (failureNum > 0 && successNum == 0)
        {
            ajax.put("code", 500);
            ajax.put("msg", "导入失败，共 " + failureNum + " 条数据异常");
        }
        else if (failureNum > 0)
        {
            ajax.put("msg", "部分导入成功：成功 " + successNum + " 条，失败 " + failureNum + " 条");
        }
        else
        {
            ajax.put("msg", "导入成功，共 " + successNum + " 条");
        }
        return ajax;
    }

    /**
     * 构建成功明细项
     */
    private Map<String, Object> buildSuccessItem(WmsMaterial row, String result)
    {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("materialCode", row.getMaterialCode() != null ? row.getMaterialCode() : "");
        item.put("materialName", row.getMaterialName() != null ? row.getMaterialName() : "");
        item.put("specModel", row.getSpecModel() != null ? row.getSpecModel() : "");
        item.put("unit", dictText(row.getUnit(), UNIT_REVERSE));
        item.put("materialType", dictText(row.getMaterialType(), materialTypeValueToLabel()));
        item.put("goodsCategoryName", row.getGoodsCategoryName() != null ? row.getGoodsCategoryName() : "");
        item.put("barcode", row.getBarcode() != null ? row.getBarcode() : "");
        item.put("isBatchManage", dictText(row.getIsBatchManage(), YES_NO_REVERSE));
        item.put("isExpiryManage", dictText(row.getIsExpiryManage(), YES_NO_REVERSE));
        item.put("shelfLifeDays", row.getShelfLifeDays() != null ? row.getShelfLifeDays() : "");
        item.put("safetyStockMin", row.getSafetyStockMin() != null ? row.getSafetyStockMin() : "");
        item.put("safetyStockMax", row.getSafetyStockMax() != null ? row.getSafetyStockMax() : "");
        item.put("status", dictText(row.getStatus(), STATUS_REVERSE));
        item.put("result", result);
        return item;
    }

    /**
     * 构建失败明细项（失败原因放在第一列，便于用户无需横向滚动即可看到）
     */
    private Map<String, Object> buildFailureItem(WmsMaterial row, String errorReason)
    {
        Map<String, Object> item = new LinkedHashMap<>();
        item.put("errorReason", errorReason);
        item.put("materialName", row.getMaterialName() != null ? row.getMaterialName() : "");
        item.put("specModel", row.getSpecModel() != null ? row.getSpecModel() : "");
        item.put("unit", dictText(row.getUnit(), UNIT_REVERSE));
        item.put("materialType", dictText(row.getMaterialType(), materialTypeValueToLabel()));
        item.put("goodsCategoryName", row.getGoodsCategoryName() != null ? row.getGoodsCategoryName() : "");
        item.put("barcode", row.getBarcode() != null ? row.getBarcode() : "");
        item.put("isBatchManage", dictText(row.getIsBatchManage(), YES_NO_REVERSE));
        item.put("isExpiryManage", dictText(row.getIsExpiryManage(), YES_NO_REVERSE));
        item.put("shelfLifeDays", row.getShelfLifeDays() != null ? row.getShelfLifeDays() : "");
        item.put("safetyStockMin", row.getSafetyStockMin() != null ? row.getSafetyStockMin() : "");
        item.put("safetyStockMax", row.getSafetyStockMax() != null ? row.getSafetyStockMax() : "");
        item.put("status", dictText(row.getStatus(), STATUS_REVERSE));
        return item;
    }

    /**
     * 获取匹配字段的值
     */
    private String getMatchValue(WmsMaterial row, String updateKey)
    {
        switch (updateKey)
        {
            case "materialCode":
                return row.getMaterialCode();
            case "materialName":
            default:
                return row.getMaterialName();
        }
    }

    /**
     * 获取匹配字段的中文标签
     */
    private String getMatchFieldLabel(String updateKey)
    {
        switch (updateKey)
        {
            case "materialCode":
                return "物料编码";
            case "materialName":
            default:
                return "物料名称";
        }
    }

    /**
     * 根据匹配字段查找已存在的物料
     */
    private WmsMaterial findMaterialByMatchKey(String updateKey, String matchValue)
    {
        WmsMaterial query = new WmsMaterial();
        switch (updateKey)
        {
            case "materialCode":
                // 物料编码有唯一索引，直接精确查询
                return wmsMaterialMapper.selectMaterialByCode(matchValue);
            case "materialName":
            default:
                query.setMaterialName(matchValue);
                break;
        }
        List<WmsMaterial> candidates = wmsMaterialMapper.selectMaterialList(query);
        // 精确匹配（selectMaterialList 用 LIKE，这里筛选精确匹配）
        for (WmsMaterial m : candidates)
        {
            String val = getMatchValue(m, updateKey);
            if (val != null && val.equals(matchValue))
            {
                return m;
            }
        }
        return null;
    }

    /** 物料类型字典类型（取值以字典为准，禁止硬编码：4 类口径 成品=1，6 类口径 成品=2） */
    private static final String MATERIAL_TYPE_DICT = "wms_material_type";

    /** 物料类型 标签→编码：按字典实时解析 */
    private Map<String, String> materialTypeLabelToValue()
    {
        Map<String, String> map = new LinkedHashMap<>();
        List<SysDictData> dicts = DictUtils.getDictCache(MATERIAL_TYPE_DICT);
        if (dicts != null)
        {
            for (SysDictData d : dicts)
            {
                if (d.getDictLabel() != null && d.getDictValue() != null)
                {
                    map.put(d.getDictLabel().trim(), d.getDictValue());
                }
            }
        }
        return map;
    }

    /** 物料类型 编码→标签：按字典实时解析 */
    private Map<String, String> materialTypeValueToLabel()
    {
        Map<String, String> map = new LinkedHashMap<>();
        List<SysDictData> dicts = DictUtils.getDictCache(MATERIAL_TYPE_DICT);
        if (dicts != null)
        {
            for (SysDictData d : dicts)
            {
                if (d.getDictLabel() != null && d.getDictValue() != null)
                {
                    map.put(d.getDictValue(), d.getDictLabel().trim());
                }
            }
        }
        return map;
    }

    /** 是否为「成品」：按字典标签判断，避免数字口径变化导致误判 */
    private boolean isFinishedType(String materialType)
    {
        if (StringUtils.isEmpty(materialType))
        {
            return false;
        }
        String label = DictUtils.getDictLabel(MATERIAL_TYPE_DICT, materialType);
        return label != null && "成品".equals(label.trim());
    }
    /** 计量单位 文字→数字 映射表 */
    private static final Map<String, String> UNIT_MAP = new HashMap<>();
    /** 计量单位 数字→文字 映射表（用于导入结果展示） */
    private static final Map<String, String> UNIT_REVERSE = new HashMap<>();
    static {
        UNIT_MAP.put("个", "0");
        UNIT_MAP.put("件", "1");
        UNIT_MAP.put("箱", "2");
        UNIT_MAP.put("kg", "3");
        UNIT_MAP.put("公斤", "3");
        UNIT_MAP.put("吨", "4");
        UNIT_MAP.put("米", "5");
        UNIT_REVERSE.put("0", "个");
        UNIT_REVERSE.put("1", "件");
        UNIT_REVERSE.put("2", "箱");
        UNIT_REVERSE.put("3", "kg");
        UNIT_REVERSE.put("4", "吨");
        UNIT_REVERSE.put("5", "米");
    }
    /** 是/否 文字→数字 映射表 */
    private static final Map<String, String> YES_NO_MAP = new HashMap<>();
    /** 是/否 数字→文字 映射表（用于导入结果展示） */
    private static final Map<String, String> YES_NO_REVERSE = new HashMap<>();
    static {
        YES_NO_MAP.put("是", "1");
        YES_NO_MAP.put("否", "0");
        YES_NO_MAP.put("Y", "1");
        YES_NO_MAP.put("N", "0");
        YES_NO_REVERSE.put("0", "否");
        YES_NO_REVERSE.put("1", "是");
    }
    /** 状态 文字→数字 映射表 */
    private static final Map<String, String> STATUS_MAP = new HashMap<>();
    /** 状态 数字→文字 映射表（用于导入结果展示） */
    private static final Map<String, String> STATUS_REVERSE = new HashMap<>();
    static {
        STATUS_MAP.put("正常", "0");
        STATUS_MAP.put("停用", "1");
        STATUS_REVERSE.put("0", "正常");
        STATUS_REVERSE.put("1", "停用");
    }

    /**
     * 商品分类落库（导入用）：成品必填，把 Excel 中填写的「商品分类」名称解析为 goodsCategoryId。
     * 仅成品类型生效，非成品清空分类与条码；分类不存在时自动创建到根节点「全部商品」下。
     */
    private void resolveGoodsCategory(WmsMaterial row, String operName)
    {
        // 商品分类和基本条码仅对成品类型有意义（与管家婆商品分类一致）
        if (!isFinishedType(row.getMaterialType()))
        {
            row.setGoodsCategoryId(null);
            row.setGoodsCategoryName(null);
            row.setBarcode(null);
            return;
        }
        // 成品商品分类必填，与新增/修改表单口径保持一致
        String name = row.getGoodsCategoryName() == null ? "" : row.getGoodsCategoryName().trim();
        if (StringUtils.isEmpty(name))
        {
            throw new RuntimeException("成品的商品分类不能为空，请填写分类名称");
        }
        WmsGoodsCategory query = new WmsGoodsCategory();
        query.setCategoryName(name);
        List<WmsGoodsCategory> exists = goodsCategoryMapper.selectCategoryList(query);
        if (exists != null && !exists.isEmpty())
        {
            row.setGoodsCategoryId(exists.get(0).getCategoryId());
            return;
        }
        // 自动创建：挂到根节点（parent_id=0 或名为"全部商品"的节点）下
        Long parentId = 0L;
        WmsGoodsCategory rootQuery = new WmsGoodsCategory();
        rootQuery.setParentId(0L);
        List<WmsGoodsCategory> roots = goodsCategoryMapper.selectCategoryList(rootQuery);
        if (roots != null && !roots.isEmpty())
        {
            parentId = roots.get(0).getCategoryId();
        }
        WmsGoodsCategory created = new WmsGoodsCategory();
        created.setParentId(parentId);
        created.setCategoryName(name);
        created.setOrderNum(99);
        created.setStatus("0");
        created.setCreateBy(operName);
        created.setRemark("物料导入自动创建");
        goodsCategoryMapper.insertCategory(created);
        row.setGoodsCategoryId(created.getCategoryId());
    }

    /**
     * 校验并转换字典类字段（导入用）
     * ExcelUtil 会按 @Excel(dictType) 把中文标签转成编码（如"成品"→"2"），
     * 但手工粘贴或非标准模板可能直接是中文。这里统一兼容两种输入，
     * 最终都归一化为数据库存储的编码。
     */
    private void validateDictFields(WmsMaterial row)
    {
        // 物料类型：兼容"成品"与"2"
        String materialType = row.getMaterialType();
        if (StringUtils.isNotEmpty(materialType))
        {
            String code = normalizeDict(materialType, materialTypeLabelToValue(), materialTypeValueToLabel());
            if (code == null)
            {
                throw new RuntimeException("物料类型值不合法，请填写文字：原材料、半成品、成品、辅料、服务、工程（或留空）");
            }
            row.setMaterialType(code);
        }
        // 计量单位：兼容"个"与"0"
        String unit = row.getUnit();
        if (StringUtils.isNotEmpty(unit))
        {
            String code = normalizeDict(unit, UNIT_MAP, UNIT_REVERSE);
            if (code == null)
            {
                // 硬编码映射未覆盖时，兜底查系统字典 wms_unit（支持任意新增单位）
                code = resolveUnitBySysDict(unit);
            }
            if (code == null)
            {
                throw new RuntimeException("计量单位值不合法，请填写系统字典中已有的单位（如：个、件、箱、kg、吨、米、瓶、袋、坛、张等），或留空");
            }
            row.setUnit(code);
        }
        // 效期管理：兼容"是"与"1"
        String isExpiryManage = row.getIsExpiryManage();
        if (StringUtils.isNotEmpty(isExpiryManage))
        {
            String code = normalizeDict(isExpiryManage, YES_NO_MAP, YES_NO_REVERSE);
            if (code == null)
            {
                throw new RuntimeException("效期管理值不合法，请填写文字：是 或 否（或留空）");
            }
            row.setIsExpiryManage(code);
        }
        // 批次管理
        String isBatchManage = row.getIsBatchManage();
        if (StringUtils.isNotEmpty(isBatchManage))
        {
            String code = normalizeDict(isBatchManage, YES_NO_MAP, YES_NO_REVERSE);
            if (code == null)
            {
                throw new RuntimeException("批次管理值不合法，请填写文字：是 或 否（或留空）");
            }
            row.setIsBatchManage(code);
        }
        // 状态：兼容"正常"与"0"
        String status = row.getStatus();
        if (StringUtils.isNotEmpty(status))
        {
            String code = normalizeDict(status, STATUS_MAP, STATUS_REVERSE);
            if (code == null)
            {
                throw new RuntimeException("状态值不合法，请填写文字：正常 或 停用（或留空）");
            }
            row.setStatus(code);
        }
        // 保质期天数校验
        Integer shelfLifeDays = row.getShelfLifeDays();
        if (shelfLifeDays != null && shelfLifeDays < 0)
        {
            throw new RuntimeException("保质期天数必须为非负整数");
        }
        // 临期预警天数校验
        Integer expiryAlertDays = row.getExpiryAlertDays();
        if (expiryAlertDays != null && expiryAlertDays < 0)
        {
            throw new RuntimeException("临期预警天数必须为非负整数");
        }
    }

    /** 兜底：按系统字典 wms_unit（标签→编码）解析，覆盖字典里新增的任意单位 */
    private String resolveUnitBySysDict(String val)
    {
        try
        {
            List<SysDictData> dicts = DictUtils.getDictCache("wms_unit");
            if (dicts == null || dicts.isEmpty())
            {
                return null;
            }
            String v = val.trim();
            for (SysDictData d : dicts)
            {
                if (v.equals(d.getDictLabel()))
                {
                    return d.getDictValue();
                }
            }
            for (SysDictData d : dicts)
            {
                if (v.equals(d.getDictValue()))
                {
                    return d.getDictValue();
                }
            }
        }
        catch (Exception ignored)
        {
        }
        return null;
    }

    /**
     * 归一化字典值：中文标签或编码 → 统一编码。
     * ExcelUtil 按 dictType 转换后的值已经是编码，手工填写则可能是中文。
     */    private String normalizeDict(String val, Map<String, String> labelToCode, Map<String, String> codeToLabel)
    {
        if (StringUtils.isEmpty(val))
        {
            return null;
        }
        String v = val.trim();
        if (labelToCode.containsKey(v))
        {
            return labelToCode.get(v);
        }
        // 已是编码（反向表里存在）则直接接受
        if (codeToLabel.containsKey(v))
        {
            return v;
        }
        return null;
    }

    /**
     * 将数字编码转为文字描述（用于导入结果展示）
     * @param code 数字编码
     * @param codeToText 数字→文字映射表
     * @return 文字描述，如果为空或未找到则返回原始值
     */
    private String dictText(String code, Map<String, String> codeToText)
    {
        if (StringUtils.isEmpty(code))
        {
            return "";
        }
        String text = codeToText.get(code);
        return text != null ? text : code;
    }

    /**
     * 校验效期管理为"是"时保质期天数和临期预警必填，且临期预警不能大于保质期天数
     */
    private void validateExpiryManage(WmsMaterial material)
    {
        // 批次管理是效期管理的父开关：启用效期管理必须同时启用批次管理（服务端兜底联动）
        if ("1".equals(material.getIsExpiryManage()) && !"1".equals(material.getIsBatchManage()))
        {
            material.setIsBatchManage("1");
        }
        if ("1".equals(material.getIsExpiryManage()))
        {
            if (material.getShelfLifeDays() == null)
            {
                throw new ServiceException("效期管理为「是」时，保质期天数不能为空");
            }
            if (material.getExpiryAlertDays() == null)
            {
                throw new ServiceException("效期管理为「是」时，临期预警天数不能为空");
            }
            if (material.getExpiryAlertDays() > material.getShelfLifeDays())
            {
                throw new ServiceException("临期预警天数不能大于保质期天数");
            }
        }
    }

    /**
     * 校验并规整「计价参考成本价」
     *
     * <p>该字段是不含税金额，统一保留 2 位小数（HALF_UP）。
     * 负数直接拒绝：兜底价参与加权平均，负价会污染整个物料成本。</p>
     */
    private void normalizeCostPrice(WmsMaterial material)
    {
        BigDecimal costPrice = material.getCostPrice();
        if (costPrice == null)
        {
            return;
        }
        if (costPrice.compareTo(BigDecimal.ZERO) < 0)
        {
            throw new ServiceException("计价参考成本价不能为负数");
        }
        material.setCostPrice(costPrice.setScale(2, java.math.RoundingMode.HALF_UP));
    }

    /**
     * 校验安全库存上限不能小于安全库存下限
     */
    private void validateSafetyStock(WmsMaterial material)
    {
        BigDecimal min = material.getSafetyStockMin();
        BigDecimal max = material.getSafetyStockMax();
        if (min != null && max != null && max.compareTo(min) < 0)
        {
            throw new ServiceException("安全库存上限不能小于安全库存下限");
        }
    }
}
