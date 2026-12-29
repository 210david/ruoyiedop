package com.ruoyi.system.mapper;

import java.util.List;
import org.apache.ibatis.annotations.Param;
import com.ruoyi.system.domain.SysPushSubscription;

/**
 * 移动端 Web Push 订阅 数据层
 *
 * @author ruoyi
 */
public interface SysPushSubscriptionMapper
{
    /** 按端点精确查（幂等登记用） */
    public SysPushSubscription selectByEndpoint(String endpoint);

    /** 查用户全部启用中的订阅 */
    public List<SysPushSubscription> selectEnabledByUserId(Long userId);

    /** 新增订阅 */
    public int insertSubscription(SysPushSubscription subscription);

    /** 重新启用旧端点并刷新密钥 */
    public int reactivateSubscription(SysPushSubscription subscription);

    /** 推送成功后更新最近推送时间 */
    public int updateLastPushTime(@Param("id") Long id);

    /** 推送端点已失效（404/410）：停用 */
    public int markDisabled(@Param("id") Long id);

    /** 删除订阅（退订） */
    public int deleteByEndpoint(String endpoint);

    /** 删除当前用户的指定端点订阅（防越权删除他人订阅） */
    public int deleteByUserIdAndEndpoint(@Param("userId") Long userId, @Param("endpoint") String endpoint);

    /** 角色消息：查拥有指定角色且已订阅推送的用户ID列表 */
    public List<Long> selectEnabledUserIdsByRoleKey(@Param("roleKey") String roleKey);

    /** 全员消息：查全部已订阅推送的用户ID列表 */
    public List<Long> selectEnabledUserIds();
}
