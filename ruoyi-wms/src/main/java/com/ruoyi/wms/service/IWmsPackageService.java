package com.ruoyi.wms.service;

import java.util.List;
import com.ruoyi.wms.domain.WmsPackage;

public interface IWmsPackageService {
    public List<WmsPackage> selectPackageList(WmsPackage pkg);
    public WmsPackage selectPackageById(Long packageId);
    public int insertPackage(WmsPackage pkg);
    public int updatePackage(WmsPackage pkg);
    public int deletePackageByIds(Long[] packageIds);
}
