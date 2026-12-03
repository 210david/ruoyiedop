package com.ruoyi.system.mapper;

/**
 * 用户引导完成记录 Mapper
 *
 * 记录每个用户「平台使用引导」的完成状态，供系统启用引导功能使用。
 * 表结构见 sql/upgrade_20261128_setup_guide.sql（sys_user_guide_done）。
 *
 * @author ruoyi
 */
public interface SysUserGuideMapper
{
    /**
     * 查询用户是否已完成引导（0=未完成，>0=已完成）
     */
    public int selectDoneByUserId(Long userId);

    /**
     * 标记用户引导完成（不存在则插入，存在则刷新时间）
     */
    public int upsertDone(Long userId);

    /**
     * 统计已完成引导的用户数
     */
    public int countDone();

    /**
     * 清空全部用户完成记录（管理员重置全员引导）
     */
    public int deleteAll();
}
