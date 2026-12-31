package com.ruoyi.aps.mapper;

import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.aps.domain.ApsWorkOrder;
import com.ruoyi.aps.domain.ApsWoProgress;

/**
 * 生产工单 Mapper 接口
 *
 * @author ruoyi
 */
public interface ApsWorkOrderMapper
{
    public List<ApsWorkOrder> selectWoList(ApsWorkOrder wo);

    public ApsWorkOrder selectWoById(Long woId);

    /** 按订单号查询工单列表（订单生产跟踪/出口订单进度查询） */
    public List<ApsWorkOrder> selectWoByOrderNo(String orderNo);

    public int insertWo(ApsWorkOrder wo);

    public int updateWo(ApsWorkOrder wo);

    public int deleteWoByIds(Long[] woIds);

    public int insertProgress(ApsWoProgress progress);

    public List<ApsWoProgress> selectProgressByWoId(Long woId);

    /** 累计报工数量（合格+不合格汇总） */
    public Map<String, Object> selectProgressSumByWoId(Long woId);

    /** 工序进度汇总（进度看板工序维度） */
    public List<Map<String, Object>> selectProcessProgressByWoId(Long woId);

    /** 按工单号精确查询（开放接口进度回传定位工单） */
    public ApsWorkOrder selectWoByWoNo(@Param("woNo") String woNo);

    /** 看板统计：状态计数 */
    public List<Map<String, Object>> selectStatusCount();
}
