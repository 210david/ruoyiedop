package com.ruoyi.system.service.recycle.impl;

import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.system.mapper.recycle.SysRecycleBinMapper;
import com.ruoyi.system.service.recycle.ISysRecycleBinService;
import com.ruoyi.system.service.recycle.RecycleBinRegistry;

/**
 * 数据回收站 服务实现
 *
 * 所有动态表名/列名均先经 RecycleBinRegistry 白名单校验；
 * 主键值、关键字等用户输入通过 #{} 预编译占位传递。
 *
 * @author ruoyi
 */
@Service
public class SysRecycleBinServiceImpl implements ISysRecycleBinService
{
    @Autowired
    private SysRecycleBinMapper recycleBinMapper;

    /** 白名单表条目校验，非法表名直接拒绝 */
    private RecycleBinRegistry.TableEntry requireEntry(String tableName)
    {
        RecycleBinRegistry.TableEntry entry = RecycleBinRegistry.get(tableName);
        if (entry == null)
        {
            throw new ServiceException("非法的数据表：" + tableName);
        }
        return entry;
    }

    /** 主键值格式校验：仅允许数字，防止注入 */
    private List<String> checkIds(List<String> ids)
    {
        if (ids == null || ids.isEmpty())
        {
            throw new ServiceException("请选择要操作的数据");
        }
        List<String> result = new ArrayList<>();
        for (String id : ids)
        {
            if (id == null || !id.matches("^\\d{1,19}$"))
            {
                throw new ServiceException("非法的数据标识：" + id);
            }
            result.add(id);
        }
        return result;
    }

    /** 单条记录的查询列（主键 + 展示列 + 审计列） */
    private List<String> listCols(RecycleBinRegistry.TableEntry entry)
    {
        List<String> cols = new ArrayList<>();
        cols.add(entry.getPk());
        for (String col : entry.getDisplay())
        {
            if (!cols.contains(col))
            {
                cols.add(col);
            }
        }
        cols.add("create_by");
        cols.add("create_time");
        cols.add("update_by");
        cols.add("update_time");
        return cols;
    }

    /**
     * 回收站数据量概览
     */
    @Override
    public List<Map<String, Object>> overview()
    {
        List<String> registered = new ArrayList<>();
        for (RecycleBinRegistry.TableEntry entry : RecycleBinRegistry.all())
        {
            registered.add(entry.getTable());
        }
        // 仅统计当前库实际存在的表：分支环境按模块裁剪后白名单中缺表自动跳过
        List<String> tables = recycleBinMapper.selectExistingTables(registered);
        if (tables.isEmpty())
        {
            return new ArrayList<>();
        }
        Map<String, Long> countMap = new HashMap<>();
        for (Map<String, Object> row : recycleBinMapper.countAllTables(tables))
        {
            countMap.put(String.valueOf(row.get("tableName")), ((Number) row.get("deletedCount")).longValue());
        }

        List<Map<String, Object>> result = new ArrayList<>();
        for (RecycleBinRegistry.TableEntry entry : RecycleBinRegistry.all())
        {
            // 当前库不存在的表（分支环境按模块裁剪）直接跳过，避免树节点可见但查询报错
            if (!tables.contains(entry.getTable()))
            {
                continue;
            }
            Map<String, Object> item = new LinkedHashMap<>();
            item.put("table", entry.getTable());
            item.put("module", entry.getModule());
            item.put("moduleLabel", RecycleBinRegistry.MODULE_LABELS.get(entry.getModule()));
            item.put("label", entry.getLabel());
            item.put("deletedCount", countMap.getOrDefault(entry.getTable(), 0L));
            item.put("category", entry.getCategory());
            item.put("categoryLabel", RecycleBinRegistry.CATEGORY_LABELS.get(entry.getCategory()));
            item.put("restorable", entry.isRestorable());
            result.add(item);
        }
        return result;
    }

    /**
     * 分页查询某表回收站数据
     */
    @Override
    public Map<String, Object> listRows(String tableName, String keyword, int pageNum, int pageSize)
    {
        RecycleBinRegistry.TableEntry entry = requireEntry(tableName);
        List<String> cols = listCols(entry);

        long total;
        List<Map<String, Object>> rows;
        try
        {
            total = recycleBinMapper.countDeletedRows(entry.getTable(), keyword, cols);
            rows = recycleBinMapper.selectDeletedRows(entry.getTable(), entry.getPk(), cols, keyword);
        }
        catch (org.springframework.jdbc.BadSqlGrammarException e)
        {
            // 白名单已注册但当前库未建表（分支环境模块裁剪）：给出友好提示而非 SQL 报错
            throw new ServiceException("【" + entry.getLabel() + "】数据表在当前系统未启用（" + entry.getTable() + " 不存在）");
        }

        // LIMIT 200 预查后内存分页（回收站数据量有限，避免动态 LIMIT 拼接）
        int fromIndex = Math.max(0, (pageNum - 1) * pageSize);
        int toIndex = Math.min(rows.size(), fromIndex + pageSize);
        List<Map<String, Object>> pageRows = fromIndex < rows.size() ? rows.subList(fromIndex, toIndex) : new ArrayList<>();

        Map<String, Object> result = new HashMap<>();
        result.put("total", total);
        result.put("rows", pageRows);
        result.put("table", entry.getTable());
        result.put("label", entry.getLabel());
        result.put("pk", entry.getPk());
        result.put("display", entry.getDisplay());
        result.put("category", entry.getCategory());
        result.put("categoryLabel", RecycleBinRegistry.CATEGORY_LABELS.get(entry.getCategory()));
        result.put("restorable", entry.isRestorable());
        return result;
    }

    /**
     * 恢复记录（del_flag 置回 '0'）
     */
    @Override
    public int restore(String tableName, List<String> ids, String updateBy)
    {
        RecycleBinRegistry.TableEntry entry = requireEntry(tableName);
        // 恢复范围控制：仅核心基础数据/核心业务数据支持恢复，一般数据暂不开放恢复
        if (!entry.isRestorable())
        {
            throw new ServiceException("【" + entry.getLabel() + "】为一般业务数据，暂不支持恢复，仅可查询与彻底删除");
        }
        List<String> checkedIds = checkIds(ids);
        return recycleBinMapper.restoreRows(entry.getTable(), entry.getPk(), checkedIds, updateBy);
    }

    /**
     * 彻底删除记录（物理 DELETE）
     */
    @Override
    public int purge(String tableName, List<String> ids)
    {
        RecycleBinRegistry.TableEntry entry = requireEntry(tableName);
        List<String> checkedIds = checkIds(ids);
        return recycleBinMapper.purgeRows(entry.getTable(), entry.getPk(), checkedIds);
    }

    /**
     * 单条记录详情（含全部列）
     */
    @Override
    public Map<String, Object> detail(String tableName, String id)
    {
        RecycleBinRegistry.TableEntry entry = requireEntry(tableName);
        checkIds(Arrays.asList(id));
        return recycleBinMapper.selectRowDetail(entry.getTable(), entry.getPk(), id);
    }
}
