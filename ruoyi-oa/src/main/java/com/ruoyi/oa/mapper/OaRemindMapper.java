package com.ruoyi.oa.mapper;

import java.util.Date;
import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * OA 到期提醒 Mapper（提醒统一写入到期提醒中心表 biz_safety_remind，
 * 与安全生产模块共用存储，避免跨模块代码依赖）
 */
public interface OaRemindMapper
{
    /**
     * 查询所有保险到期日期非空且未报废的车辆（轻量字段，供定时扫描使用）
     */
    List<Map<String, Object>> selectVehicleInsuranceExpireList();

    /**
     * 查询同类型同关联对象下未处理的提醒（去重用）
     *
     * @return remindId 供更新使用，无则返回 null
     */
    Map<String, Object> selectUnhandledRemind(@Param("remindType") String remindType,
                                              @Param("relatedId") Long relatedId);

    /**
     * 新增提醒记录
     */
    int insertRemind(@Param("remindType") String remindType,
                     @Param("relatedId") Long relatedId,
                     @Param("relatedName") String relatedName,
                     @Param("remindContent") String remindContent,
                     @Param("expireDate") Date expireDate,
                     @Param("remindDays") Integer remindDays,
                     @Param("notifyLevel") String notifyLevel);

    /**
     * 刷新未处理提醒的内容/剩余天数/到期日/通知级别
     */
    int refreshRemindContent(@Param("remindId") Long remindId,
                             @Param("remindContent") String remindContent,
                             @Param("remindDays") Integer remindDays,
                             @Param("expireDate") Date expireDate,
                             @Param("notifyLevel") String notifyLevel);
}
