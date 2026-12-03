package com.ruoyi.system.service.recycle;

import java.util.List;
import java.util.Map;

/**
 * 数据回收站 服务接口
 *
 * @author ruoyi
 */
public interface ISysRecycleBinService
{
    /**
     * 查询回收站数据量概览（各表已删除条数）
     *
     * @return 概览列表（table / module / label / deletedCount）
     */
    public List<Map<String, Object>> overview();

    /**
     * 分页查询某表回收站数据
     *
     * @param tableName 表名
     * @param keyword   关键字（可空）
     * @param pageNum   页码
     * @param pageSize  每页条数
     * @return total + rows
     */
    public Map<String, Object> listRows(String tableName, String keyword, int pageNum, int pageSize);

    /**
     * 恢复记录
     *
     * @param tableName 表名
     * @param ids       主键值列表
     * @param updateBy  操作人
     * @return 恢复行数
     */
    public int restore(String tableName, List<String> ids, String updateBy);

    /**
     * 彻底删除记录
     *
     * @param tableName 表名
     * @param ids       主键值列表
     * @return 删除行数
     */
    public int purge(String tableName, List<String> ids);

    /**
     * 查询单条记录详情（全部列）
     *
     * @param tableName 表名
     * @param id        主键值
     * @return 行数据（列名 -> 值）
     */
    public Map<String, Object> detail(String tableName, String id);
}
