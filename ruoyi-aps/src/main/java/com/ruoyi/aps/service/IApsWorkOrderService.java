package com.ruoyi.aps.service;

import java.util.List;
import java.util.Map;
import com.ruoyi.aps.domain.ApsWorkOrder;
import com.ruoyi.aps.domain.ApsWoProgress;

/**
 * 生产工单 Service 接口
 *
 * @author ruoyi
 */
public interface IApsWorkOrderService
{
    public List<ApsWorkOrder> selectWoList(ApsWorkOrder wo);

    public ApsWorkOrder selectWoById(Long woId);

    /** 订单生产跟踪：按订单号查询工单列表及进度 */
    public Map<String, Object> trackByOrderNo(String orderNo);

    public int insertWo(ApsWorkOrder wo);

    public int updateWo(ApsWorkOrder wo);

    /** 工单关闭（执行中/已下发可关闭） */
    public int closeWo(Long woId, String reason);

    /** 工单作废 */
    public int voidWo(Long woId, String reason);

    public int deleteWoByIds(Long[] woIds);

    /** 进度回传（开放接口/手工共入口：累计完成量、首次开工、完工联动） */
    public int reportProgress(ApsWoProgress progress);

    public List<ApsWoProgress> selectProgressByWoId(Long woId);

    /** 工序进度汇总 */
    public List<Map<String, Object>> selectProcessProgress(Long woId);
}
