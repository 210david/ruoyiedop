package com.ruoyi.mms.mapper;

import java.util.List;
import com.ruoyi.mms.domain.MmsRoute;
import com.ruoyi.mms.domain.MmsRouteProcess;
import com.ruoyi.mms.domain.MmsRouteVersionLog;

public interface MmsRouteMapper {
    public List<MmsRoute> selectRouteList(MmsRoute route);
    public MmsRoute selectRouteById(Long routeId);
    public int insertRoute(MmsRoute route);
    public int updateRoute(MmsRoute route);
    public int deleteRouteByIds(Long[] routeIds);
    public List<MmsRouteProcess> selectRouteProcessByRouteId(Long routeId);
    public int insertRouteProcess(MmsRouteProcess rp);
    public int deleteRouteProcessByRouteId(Long routeId);
    public int updateRouteStatus(MmsRoute route);
    public List<MmsRouteVersionLog> selectVersionLogByRouteId(Long routeId);
    public int insertVersionLog(MmsRouteVersionLog log);

    /**
     * 统计同一产品已审核（生效）的工艺路线数量
     * 用于唯一性校验：同一产品同一时间只能有一条已审核路线
     */
    public int countAuditedByProductId(Long productId);

    /**
     * 查询物料类型（1=半成品 2=成品，用于工艺路线产品类型校验）
     */
    public String selectMaterialTypeById(Long materialId);

    /**
     * 根据产品ID查询已审核（生效）的工艺路线
     */
    public MmsRoute selectRouteByProductId(Long productId);

    /**
     * 根据来源编号查询同步路线（工艺设计下发幂等 upsert 用）
     */
    public MmsRoute selectRouteBySourceNo(String sourceNo);
}
