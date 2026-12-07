package com.ruoyi.safety.mapper;

import java.util.List;
import java.util.Map;
import com.ruoyi.safety.domain.SafetyRemind;

public interface SafetyRemindMapper {
    public SafetyRemind selectSafetyRemindById(Long remindId);
    public List<SafetyRemind> selectSafetyRemindList(SafetyRemind safetyRemind);
    public int insertSafetyRemind(SafetyRemind safetyRemind);
    public int updateSafetyRemind(SafetyRemind safetyRemind);
    public int deleteSafetyRemindByIds(Long[] remindIds);
    public int deleteSafetyRemindById(Long remindId);
    public int countByStatus(String remindStatus);

    /**
     * 查询同类型同关联对象下未处理的提醒（用于定时扫描去重，避免每天重复生成）
     */
    public SafetyRemind selectUnhandledRemind(@org.apache.ibatis.annotations.Param("remindType") String remindType,
                                              @org.apache.ibatis.annotations.Param("relatedId") Long relatedId);

    /**
     * 按提醒ID刷新提醒内容/剩余天数/到期日/通知级别（去重更新用）
     */
    public int refreshRemindContent(SafetyRemind safetyRemind);

    /**
     * 到期提醒按类型统计
     */
    public List<Map<String, Object>> selectRemindCountByType();

    /**
     * 即将到期提醒列表（未来30天）
     */
    public List<Map<String, Object>> selectUpcomingReminds();
}