package com.ruoyi.flowable.service;

import java.sql.Timestamp;
import java.time.LocalDateTime;
import java.time.format.DateTimeFormatter;
import java.util.ArrayList;
import java.util.Base64;
import java.util.Date;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.alibaba.fastjson2.JSON;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;

/**
 * 流程实例回收站服务
 *
 * 流程监控删除流程实例前，先对 Flowable 历史表及关联数据做全量快照归档到
 * flow_recycle_bin（JSON），删除后可在「系统管理 - 系统回收站 - 流程回收站」
 * 中查看、恢复（按快照原样回插历史表）或彻底删除。
 *
 * 快照覆盖（恢复时按此顺序回插，先主后从）：
 *   ACT_HI_PROCINST 流程实例历史
 *   ACT_HI_ACTINST  活动历史
 *   ACT_HI_TASKINST 任务历史
 *   ACT_HI_VARINST  变量历史
 *   ACT_GE_BYTEARRAY 变量二进制内容（变量历史 BYTEARRAY_ID_ 引用）
 *   ACT_HI_IDENTITYLINK 参与人历史
 *   ACT_HI_COMMENT  审批意见
 *   flow_instance_ext 流程实例扩展（标题等）
 *   flow_cc 抄送记录
 *
 * @author ruoyi
 */
@Service
public class FlowRecycleBinService
{
    private static final Logger log = LoggerFactory.getLogger(FlowRecycleBinService.class);

    private static final DateTimeFormatter TS_FMT = DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss.SSS");

    /** 快照表与恢复顺序（先被引用，后引用者）：BYTEARRAY -> PROCINST -> VARINST -> ACTINST -> TASKINST -> IDENTITYLINK -> COMMENT -> EXT -> CC */
    private static final String[] SNAPSHOT_ORDER = {
        "ACT_GE_BYTEARRAY", "ACT_HI_PROCINST", "ACT_HI_VARINST", "ACT_HI_ACTINST",
        "ACT_HI_TASKINST", "ACT_HI_IDENTITYLINK", "ACT_HI_COMMENT",
        "flow_instance_ext", "flow_cc"
    };

    @Autowired
    private JdbcTemplate jdbcTemplate;

    // ==================== 快照归档 ====================

    /**
     * 删除流程实例前做快照归档（重复删除同一实例时覆盖旧快照）
     *
     * @return 归档记录 ID
     */
    @Transactional
    public long snapshotAndRecord(String instanceId, String deletedBy)
    {
        if (StringUtils.isEmpty(instanceId))
        {
            throw new ServiceException("流程实例标识不能为空");
        }
        List<Map<String, Object>> procinst = selectRows("ACT_HI_PROCINST", instanceId);
        if (procinst.isEmpty())
        {
            throw new ServiceException("流程实例历史不存在，无法归档");
        }
        try
        {
            Map<String, Object> snap = new LinkedHashMap<>();
            // 变量二进制内容：历史变量 BYTEARRAY_ID_ 引用的大对象
            snap.put("ACT_GE_BYTEARRAY", selectRows("SELECT b.* FROM ACT_GE_BYTEARRAY b WHERE b.ID_ IN "
                    + "(SELECT v.BYTEARRAY_ID_ FROM ACT_HI_VARINST v WHERE v.PROC_INST_ID_ = ? AND v.BYTEARRAY_ID_ IS NOT NULL)", instanceId));
            snap.put("ACT_HI_PROCINST", procinst);
            snap.put("ACT_HI_VARINST", selectRows("ACT_HI_VARINST", instanceId));
            snap.put("ACT_HI_ACTINST", selectRows("ACT_HI_ACTINST", instanceId));
            snap.put("ACT_HI_TASKINST", selectRows("ACT_HI_TASKINST", instanceId));
            snap.put("ACT_HI_IDENTITYLINK", selectRows("ACT_HI_IDENTITYLINK", instanceId));
            snap.put("ACT_HI_COMMENT", selectRows("ACT_HI_COMMENT", instanceId));
            snap.put("flow_instance_ext", selectRows("SELECT * FROM flow_instance_ext WHERE instance_id = ?", instanceId));
            snap.put("flow_cc", selectRows("SELECT * FROM flow_cc WHERE instance_id = ?", instanceId));
            String snapshot = JSON.toJSONString(snap);

            // 元数据
            Map<String, Object> procRow = procinst.get(0);
            String procDefId = str(procRow.get("PROC_DEF_ID_"));
            String processName = "";
            String processKey = "";
            if (StringUtils.isNotEmpty(procDefId))
            {
                List<Map<String, Object>> defs = jdbcTemplate.queryForList(
                        "SELECT NAME_, KEY_ FROM ACT_RE_PROCDEF WHERE ID_ = ?", procDefId);
                if (!defs.isEmpty())
                {
                    processName = str(defs.get(0).get("NAME_"));
                    processKey = str(defs.get(0).get("KEY_"));
                }
            }
            String title = processName;
            String startUser = str(procRow.get("START_USER_"));
            String startUserName = "";
            List<Map<String, Object>> exts = (List<Map<String, Object>>) snap.get("flow_instance_ext");
            if (!exts.isEmpty())
            {
                String extTitle = str(exts.get(0).get("title"));
                if (StringUtils.isNotEmpty(extTitle))
                {
                    title = extTitle;
                }
            }
            if (StringUtils.isNotEmpty(startUser))
            {
                List<Map<String, Object>> users = jdbcTemplate.queryForList(
                        "SELECT nick_name FROM sys_user WHERE user_id = ? UNION ALL SELECT nick_name FROM sys_user WHERE login_name = ?",
                        startUser, startUser);
                if (!users.isEmpty())
                {
                    startUserName = str(users.get(0).get("nick_name"));
                }
            }

            // 同实例旧快照覆盖
            jdbcTemplate.update("DELETE FROM flow_recycle_bin WHERE instance_id = ?", instanceId);
            jdbcTemplate.update("INSERT INTO flow_recycle_bin (instance_id, process_key, process_name, title, business_key, "
                    + "start_user, start_user_name, start_time, end_time, snapshot, deleted_by, deleted_time) "
                    + "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, now())",
                    instanceId,
                    StringUtils.isEmpty(processKey) ? extValue(exts, "process_key") : processKey,
                    processName, title,
                    str(procRow.get("BUSINESS_KEY_")).isEmpty() ? extValue(exts, "business_key") : str(procRow.get("BUSINESS_KEY_")),
                    startUser, startUserName,
                    toTs(procRow.get("START_TIME_")), toTs(procRow.get("END_TIME_")), snapshot, deletedBy);
            Long id = jdbcTemplate.queryForObject("SELECT recycle_id FROM flow_recycle_bin WHERE instance_id = ?", Long.class, instanceId);
            log.info("流程实例删除前已归档到回收站: instanceId={}, recycleId={}, 操作人={}", instanceId, id, deletedBy);
            return id == null ? 0L : id;
        }
        catch (ServiceException e)
        {
            throw e;
        }
        catch (Exception e)
        {
            log.error("流程回收站快照失败，已中止删除: instanceId={}", instanceId, e);
            throw new ServiceException("流程删除前快照归档失败，已取消删除：" + e.getMessage());
        }
    }

    private String extValue(List<Map<String, Object>> exts, String key)
    {
        return exts.isEmpty() ? "" : str(exts.get(0).get(key));
    }

    /** 单表快照查询（时间/日期统一转字符串，保证 JSON 往返后可原样回插） */
    @SuppressWarnings("unchecked")
    private List<Map<String, Object>> selectRows(String table, String instanceId)
    {
        String sql = table.startsWith("ACT_") && table.contains("BYTEARRAY")
                ? table
                : (table.startsWith("ACT_") ? "SELECT * FROM " + table + " WHERE PROC_INST_ID_ = ?"
                    : table);
        List<Map<String, Object>> rows = jdbcTemplate.queryForList(sql, instanceId);
        List<Map<String, Object>> normalized = new ArrayList<>();
        for (Map<String, Object> row : rows)
        {
            Map<String, Object> out = new LinkedHashMap<>();
            for (Map.Entry<String, Object> en : row.entrySet())
            {
                out.put(en.getKey(), normalize(en.getValue()));
            }
            normalized.add(out);
        }
        return normalized;
    }

    /** 时间类型转字符串（JSON 往返安全） */
    private Object normalize(Object value)
    {
        if (value instanceof Timestamp || value instanceof Date)
        {
            return new Timestamp(((Date) value).getTime()).toLocalDateTime().format(TS_FMT);
        }
        if (value instanceof LocalDateTime)
        {
            return ((LocalDateTime) value).format(TS_FMT);
        }
        return value;
    }

    private String str(Object value)
    {
        return value == null ? "" : String.valueOf(value);
    }

    private Object toTs(Object value)
    {
        value = normalize(value);
        return value == null ? null : String.valueOf(value);
    }

    // ==================== 查询 ====================

    /** 回收站列表（分页 + 关键字） */
    public Map<String, Object> list(String keyword, int pageNum, int pageSize)
    {
        StringBuilder where = new StringBuilder(" WHERE 1 = 1");
        List<Object> args = new ArrayList<>();
        if (StringUtils.isNotEmpty(keyword))
        {
            where.append(" AND (title LIKE ? OR process_name LIKE ? OR instance_id LIKE ? OR start_user_name LIKE ? OR deleted_by LIKE ?)");
            String like = "%" + keyword.trim() + "%";
            for (int i = 0; i < 5; i++)
            {
                args.add(like);
            }
        }
        Integer total = jdbcTemplate.queryForObject("SELECT COUNT(*) FROM flow_recycle_bin" + where, Integer.class, args.toArray());
        String sql = "SELECT recycle_id, instance_id, process_key, process_name, title, business_key, start_user, start_user_name, "
                + "start_time, end_time, deleted_by, deleted_time, LENGTH(snapshot) AS snapshot_size FROM flow_recycle_bin"
                + where + " ORDER BY deleted_time DESC LIMIT " + (pageNum - 1) * pageSize + ", " + pageSize;
        Map<String, Object> result = new LinkedHashMap<>();
        result.put("rows", jdbcTemplate.queryForList(sql, args.toArray()));
        result.put("total", total == null ? 0 : total);
        return result;
    }

    /** 详情（快照各表行数摘要，不含快照正文） */
    @SuppressWarnings("unchecked")
    public Map<String, Object> detail(long recycleId)
    {
        List<Map<String, Object>> rows = jdbcTemplate.queryForList("SELECT recycle_id, instance_id, process_key, process_name, title, "
                + "business_key, start_user, start_user_name, start_time, end_time, deleted_by, deleted_time FROM flow_recycle_bin "
                + "WHERE recycle_id = ?", recycleId);
        if (rows.isEmpty())
        {
            throw new ServiceException("回收站记录不存在或已被清理");
        }
        Map<String, Object> result = new LinkedHashMap<>(rows.get(0));
        List<Map<String, Object>> snapRow = jdbcTemplate.queryForList("SELECT snapshot FROM flow_recycle_bin WHERE recycle_id = ?", recycleId);
        Map<String, Object> counts = new LinkedHashMap<>();
        if (!snapRow.isEmpty() && snapRow.get(0).get("snapshot") != null)
        {
            try
            {
                Map<String, Object> snap = JSON.parseObject(String.valueOf(snapRow.get(0).get("snapshot")), Map.class);
                for (String t : SNAPSHOT_ORDER)
                {
                    Object list = snap.get(t);
                    counts.put(t, list == null ? 0 : ((List<?>) list).size());
                }
            }
            catch (Exception ignored)
            {
            }
        }
        result.put("snapshotCounts", counts);
        return result;
    }

    // ==================== 恢复 / 彻底删除 ====================

    /**
     * 从快照恢复流程实例（按快照原样回插 Flowable 历史表及关联数据）
     */
    @Transactional
    public int restore(long recycleId, String operator)
    {
        List<Map<String, Object>> rows = jdbcTemplate.queryForList(
                "SELECT instance_id, snapshot FROM flow_recycle_bin WHERE recycle_id = ?", recycleId);
        if (rows.isEmpty())
        {
            throw new ServiceException("回收站记录不存在或已被清理");
        }
        String instanceId = str(rows.get(0).get("instance_id"));
        Integer exists = jdbcTemplate.queryForObject(
                "SELECT COUNT(*) FROM ACT_HI_PROCINST WHERE PROC_INST_ID_ = ?", Integer.class, instanceId);
        if (exists != null && exists > 0)
        {
            throw new ServiceException("流程实例 " + instanceId + " 已存在（可能已恢复过），无法重复恢复");
        }
        // 删除流程实例时不会清理扩展表/抄送表（历史遗留），恢复前先清掉残留行，避免主键冲突
        jdbcTemplate.update("DELETE FROM flow_instance_ext WHERE instance_id = ?", instanceId);
        jdbcTemplate.update("DELETE FROM flow_cc WHERE instance_id = ?", instanceId);
        String snapJson = str(rows.get(0).get("snapshot"));
        if (StringUtils.isEmpty(snapJson))
        {
            throw new ServiceException("快照数据为空，无法恢复");
        }
        Map<String, Object> snap;
        try
        {
            snap = JSON.parseObject(snapJson);
        }
        catch (Exception e)
        {
            throw new ServiceException("快照数据解析失败，无法恢复：" + e.getMessage());
        }
        int restored = 0;
        for (String table : SNAPSHOT_ORDER)
        {
            Object listObj = snap.get(table);
            if (!(listObj instanceof List) || ((List<?>) listObj).isEmpty())
            {
                continue;
            }
            for (Object obj : (List<?>) listObj)
            {
                @SuppressWarnings("unchecked")
                Map<String, Object> row = (Map<String, Object>) obj;
                insertRow(table, row);
                restored++;
            }
        }
        jdbcTemplate.update("DELETE FROM flow_recycle_bin WHERE recycle_id = ?", recycleId);
        log.info("流程实例已从回收站恢复: instanceId={}, 回插记录={} 条, 操作人={}", instanceId, restored, operator);
        return 1;
    }

    /** 单行回插（ACT_GE_BYTEARRAY.BYTES_ 为 base64 字符串需还原为二进制） */
    private void insertRow(String table, Map<String, Object> row)
    {
        if (row.isEmpty())
        {
            return;
        }
        StringBuilder cols = new StringBuilder();
        StringBuilder marks = new StringBuilder();
        List<Object> params = new ArrayList<>();
        for (Map.Entry<String, Object> en : row.entrySet())
        {
            if (cols.length() > 0)
            {
                cols.append(", ");
                marks.append(", ");
            }
            cols.append("`").append(en.getKey()).append("`");
            marks.append("?");
            Object value = en.getValue();
            if (value != null && "BYTES_".equals(en.getKey()))
            {
                value = Base64.getDecoder().decode(String.valueOf(value));
            }
            params.add(value);
        }
        jdbcTemplate.update("INSERT INTO `" + table + "` (" + cols + ") VALUES (" + marks + ")", params.toArray());
    }

    /** 彻底删除快照记录（物理 DELETE，不可恢复） */
    public int purge(List<Long> recycleIds)
    {
        if (recycleIds == null || recycleIds.isEmpty())
        {
            throw new ServiceException("请选择要操作的数据");
        }
        StringBuilder marks = new StringBuilder();
        List<Object> args = new ArrayList<>();
        for (Long id : recycleIds)
        {
            if (id == null || id <= 0)
            {
                throw new ServiceException("非法的数据标识");
            }
            if (marks.length() > 0)
            {
                marks.append(",");
            }
            marks.append("?");
            args.add(id);
        }
        return jdbcTemplate.update("DELETE FROM flow_recycle_bin WHERE recycle_id IN (" + marks + ")", args.toArray());
    }
}
