package com.ruoyi.fin.service.impl;

import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.fin.domain.FinAsset;
import com.ruoyi.fin.engine.FinNumberGenerator;
import com.ruoyi.fin.mapper.FinAssetMapper;
import com.ruoyi.fin.service.IFinAssetService;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;

/**
 * 财务固定资产 Service 实现
 *
 * @author ruoyi
 */
@Service
public class FinAssetServiceImpl implements IFinAssetService
{
    @Autowired
    private FinAssetMapper assetMapper;

    @Autowired
    private FinNumberGenerator numberGenerator;

    @Override
    public FinAsset selectAssetById(Long assetId)
    {
        return assetMapper.selectAssetById(assetId);
    }

    @Override
    public List<FinAsset> selectAssetList(FinAsset asset)
    {
        return assetMapper.selectAssetList(asset);
    }

    /**
     * 计算折旧联动字段。
     *
     * <p>年限平均法：月折旧额 = 原值 × (1 - 残值率%) / 使用年限 / 12；
     * 其余折旧方法暂按相同口径给出参考值，月末计提以财务手工调整为准。
     * 资产净值 = 原值 - 累计折旧。</p>
     */
    private void refreshDepFields(FinAsset asset)
    {
        BigDecimal original = asset.getOriginalValue() == null ? BigDecimal.ZERO : asset.getOriginalValue();
        BigDecimal salvageRate = asset.getSalvageRate() == null ? BigDecimal.ZERO : asset.getSalvageRate();
        int life = (asset.getUsefulLife() == null || asset.getUsefulLife() <= 0) ? 1 : asset.getUsefulLife();
        BigDecimal accumulated = asset.getAccumulatedDep() == null ? BigDecimal.ZERO : asset.getAccumulatedDep();

        BigDecimal monthly = BigDecimal.ZERO;
        if (original.compareTo(BigDecimal.ZERO) > 0 && asset.getDepMethod() != null)
        {
            monthly = original.multiply(BigDecimal.ONE.subtract(salvageRate.divide(new BigDecimal("100"), 6, RoundingMode.HALF_UP)))
                    .divide(new BigDecimal(life), 6, RoundingMode.HALF_UP)
                    .divide(new BigDecimal("12"), 2, RoundingMode.HALF_UP);
        }
        asset.setMonthlyDep(monthly.max(BigDecimal.ZERO));
        asset.setNetValue(original.subtract(accumulated));
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int insertAsset(FinAsset asset)
    {
        if (asset.getAssetCode() == null || asset.getAssetCode().trim().isEmpty())
        {
            asset.setAssetCode(numberGenerator.generate(FinNumberGenerator.RULE_ASSET));
        }
        else if (assetMapper.checkCodeUnique(asset.getAssetCode(), null) > 0)
        {
            throw new ServiceException("资产编号已存在：" + asset.getAssetCode());
        }
        if (asset.getAccumulatedDep() == null)
        {
            asset.setAccumulatedDep(BigDecimal.ZERO);
        }
        refreshDepFields(asset);
        asset.setStatus(asset.getStatus() == null ? FinAsset.STATUS_IN_USE : asset.getStatus());
        asset.setCreateBy(SecurityUtils.getUsername());
        return assetMapper.insertAsset(asset);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateAsset(FinAsset asset)
    {
        FinAsset exist = assetMapper.selectAssetById(asset.getAssetId());
        if (exist == null)
        {
            throw new ServiceException("固定资产不存在或已删除");
        }
        if (assetMapper.checkCodeUnique(asset.getAssetCode(), asset.getAssetId()) > 0)
        {
            throw new ServiceException("资产编号已存在：" + asset.getAssetCode());
        }
        refreshDepFields(asset);
        asset.setUpdateBy(SecurityUtils.getUsername());
        return assetMapper.updateAsset(asset);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int deleteAssetByIds(Long[] assetIds)
    {
        if (assetIds == null || assetIds.length == 0)
        {
            return 0;
        }
        return assetMapper.deleteAssetByIds(assetIds);
    }
}
