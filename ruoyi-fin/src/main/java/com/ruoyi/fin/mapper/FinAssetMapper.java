package com.ruoyi.fin.mapper;

import com.ruoyi.fin.domain.FinAsset;
import org.apache.ibatis.annotations.Param;

import java.util.List;

/**
 * 财务固定资产 Mapper
 *
 * @author ruoyi
 */
public interface FinAssetMapper
{
    public FinAsset selectAssetById(Long assetId);

    public List<FinAsset> selectAssetList(FinAsset asset);

    public int checkCodeUnique(@Param("assetCode") String assetCode, @Param("assetId") Long assetId);

    public int insertAsset(FinAsset asset);

    public int updateAsset(FinAsset asset);

    public int deleteAssetByIds(Long[] assetIds);
}
