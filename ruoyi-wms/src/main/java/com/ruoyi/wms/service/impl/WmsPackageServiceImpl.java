package com.ruoyi.wms.service.impl;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.service.IMkNumberRuleService;
import com.ruoyi.wms.domain.WmsPackage;
import com.ruoyi.wms.mapper.WmsPackageMapper;
import com.ruoyi.wms.service.IWmsPackageService;

/**
 * 包装台账 Service实现
 *
 * @author ruoyi
 */
@Service
public class WmsPackageServiceImpl implements IWmsPackageService
{
    @Autowired
    private WmsPackageMapper packageMapper;

    @Autowired
    private IMkNumberRuleService mkNumberRuleService;

    @Override
    public List<WmsPackage> selectPackageList(WmsPackage pkg)
    {
        return packageMapper.selectPackageList(pkg);
    }

    @Override
    public WmsPackage selectPackageById(Long packageId)
    {
        return packageMapper.selectPackageById(packageId);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertPackage(WmsPackage pkg)
    {
        if (StringUtils.isEmpty(pkg.getMaterialName()))
        {
            throw new ServiceException("产品名称不能为空");
        }
        if (pkg.getPackageQty() == null || pkg.getPackageQty() <= 0)
        {
            throw new ServiceException("包装件数必须大于0");
        }
        // 包装单号自动生成（编号规则 wms_package）
        if (StringUtils.isEmpty(pkg.getPackageCode()))
        {
            pkg.setPackageCode(mkNumberRuleService.generateNumber("wms_package"));
        }
        // 包装时间默认当前
        if (pkg.getPackageTime() == null)
        {
            pkg.setPackageTime(DateUtils.getNowDate());
        }
        pkg.setDelFlag("0");
        pkg.setCreateBy(SecurityUtils.getUsername());
        return packageMapper.insertPackage(pkg);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updatePackage(WmsPackage pkg)
    {
        return packageMapper.updatePackage(pkg);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deletePackageByIds(Long[] packageIds)
    {
        return packageMapper.deletePackageByIds(packageIds);
    }
}
