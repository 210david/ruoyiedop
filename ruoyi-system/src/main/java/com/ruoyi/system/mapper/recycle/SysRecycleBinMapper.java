package com.ruoyi.system.mapper.recycle;

import java.util.List;
import java.util.Map;
import org.apache.ibatis.annotations.Param;

/**
 * 数据回收站 数据层
 *
 * 通过白名单注册表（RecycleBinRegistry）校验后的动态表名执行：
 * 已删除数据查询（del_flag='2'）、恢复（del_flag 置回 '0'）、彻底删除（物理 DELETE）。
 *
 * @author ruoyi
 */
public interface SysRecycleBinMapper
{
    /**
     * 查询某表回收站数据（del_flag='2'）
     *
     * @param tableName 表名（已通过白名单校验）
     * @param pk        主键列名
     * @param cols      查询列（主键 + 展示列 + 审计列）
     * @param keyword   关键字（模糊匹配展示列，可空）
     * @return 行数据列表（列名 -> 值）
     */
    public List<Map<String, Object>> selectDeletedRows(@Param("tableName") String tableName,
                                                       @Param("pk") String pk,
                                                       @Param("cols") List<String> cols,
                                                       @Param("keyword") String keyword);

    /**
     * 统计某表回收站数据条数
     *
     * @param tableName 表名（已通过白名单校验）
     * @param keyword   关键字（模糊匹配展示列，可空）
     * @param cols      查询列（用于关键字匹配）
     * @return 条数
     */
    public long countDeletedRows(@Param("tableName") String tableName,
                                 @Param("keyword") String keyword,
                                 @Param("cols") List<String> cols);

    /**
     * 恢复记录（del_flag 置回 '0'）
     *
     * @param tableName 表名（已通过白名单校验）
     * @param pk        主键列名
     * @param ids       主键值列表
     * @param updateBy  操作人
     * @return 影响行数
     */
    public int restoreRows(@Param("tableName") String tableName,
                           @Param("pk") String pk,
                           @Param("ids") List<String> ids,
                           @Param("updateBy") String updateBy);

    /**
     * 彻底删除记录（物理 DELETE）
     *
     * @param tableName 表名（已通过白名单校验）
     * @param pk        主键列名
     * @param ids       主键值列表
     * @return 影响行数
     */
    public int purgeRows(@Param("tableName") String tableName,
                         @Param("pk") String pk,
                         @Param("ids") List<String> ids);

    /**
     * 查询单条记录详情（含全部业务列）
     *
     * @param tableName 表名（已通过白名单校验）
     * @param pk        主键列名
     * @param id        主键值
     * @return 行数据（列名 -> 值）
     */
    public Map<String, Object> selectRowDetail(@Param("tableName") String tableName,
                                               @Param("pk") String pk,
                                               @Param("id") String id);

    /**
     * 查询全库各表回收站数据量（仅白名单内、del_flag='2' 且数据量大于 0 的表）
     *
     * @param tables 白名单表名列表
     * @return 表名 -> 数量
     */
    public List<Map<String, Object>> countAllTables(@Param("tables") List<String> tables);

    /**
     * 查询白名单中当前库实际存在的表（information_schema 校验）
     *
     * @param tables 白名单表名列表
     * @return 当前库中存在的表名列表
     */
    public List<String> selectExistingTables(@Param("tables") List<String> tables);
}
