package com.ruoyi.fin.service;

import com.ruoyi.fin.domain.FinAsset;

import java.util.List;

/**
 * 财务固定资产 Service
 *
 * @author ruoyi
 */
public interface IFinAssetService
{
    public FinAsset selectAssetById(Long assetId);

    public List<FinAsset> selectAssetList(FinAsset asset);

    public int insertAsset(FinAsset asset);

    public int updateAsset(FinAsset asset);

    public int deleteAssetByIds(Long[] assetIds);
}
