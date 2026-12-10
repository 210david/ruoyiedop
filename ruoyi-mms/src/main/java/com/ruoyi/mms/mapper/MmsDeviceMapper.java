package com.ruoyi.mms.mapper;

import java.util.List;
import com.ruoyi.mms.domain.MmsDevice;

/**
 * 称重工位设备 Mapper
 *
 * @author ruoyi
 */
public interface MmsDeviceMapper
{
    public List<MmsDevice> selectDeviceList(MmsDevice device);
    public MmsDevice selectDeviceById(Long id);
    public MmsDevice selectDeviceByCode(String deviceCode);
    public int insertDevice(MmsDevice device);
    public int updateDevice(MmsDevice device);
    public int deleteDeviceByIds(Long[] ids);
}
