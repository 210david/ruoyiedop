package com.ruoyi.mms.service;

import java.util.List;
import com.ruoyi.mms.domain.MmsRoute;
import com.ruoyi.mms.domain.MmsRouteProcess;
import com.ruoyi.mms.domain.MmsRouteVersionLog;

/**
 * 工艺路线 Service接口
 *
 * @author ruoyi
 */
public interface IMmsRouteService
{
    public List<MmsRoute> selectRouteList(MmsRoute route);
    public MmsRoute selectRouteById(Long RouteId);

    /** 自动生成路线编号（非事务方法，独立于insertRoute事务） */
    public String generateRouteNo();
    public int insertRoute(MmsRoute route);
    public int updateRoute(MmsRoute route);
    public int deleteRouteByIds(Long[] RouteIds);
    public List<MmsRouteProcess> selectRouteProcessByRouteId(Long RouteId);

    /** 提交审核（草稿→待审核） */
    public int enableRoute(Long routeId);
    /** 审核路线（待审核→已审核/已驳回） */
    public int auditRoute(Long routeId, String auditAction, String auditRemark);
    /** 停用路线（草稿/待审核/已审核→已停用） */
    public int disableRoute(Long routeId);
    /** 复制路线为新版本 */
    public MmsRoute copyRoute(Long routeId);
    /** 版本变更记录 */
    public List<MmsRouteVersionLog> selectVersionLogByRouteId(Long routeId);

    /**
     * 接收工艺设计模块下发的工艺路线（跨模块衔接点，参考 receiveMbom 模式）
     * 按 sourceNo（pdm 路线编号）幂等 upsert：首次落库为已审核生效，重复下发全量刷新；
     * disable=true 时将已同步路线置停用。
     * @return 同步后的 mms_route.route_id
     */
    public Long receiveRouting(MmsRoute route);
    /** 工艺设计侧停用/删除时联动停用已同步路线（幂等） */
    public int disableRoutingBySourceNo(String sourceNo);
    /** 按来源编号查询同步路线（用于校验/回显） */
    public MmsRoute selectRouteBySourceNo(String sourceNo);
}
