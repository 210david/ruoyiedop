package com.ruoyi.mk.service.impl;

import java.util.List;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.mk.domain.MkApprovalSwitch;
import com.ruoyi.mk.mapper.MkApprovalSwitchMapper;
import com.ruoyi.mk.service.IMkApprovalSwitchService;

/**
 * 业务审批开关 Service实现
 *
 * 提交单据是高频操作，开关读取走本地 TTL 缓存（60秒），
 * 切换开关后最多 60 秒内生效；管理页切换会主动清缓存立即生效。
 *
 * @author ruoyi
 */
@Service
public class MkApprovalSwitchServiceImpl implements IMkApprovalSwitchService
{
    /** 缓存 TTL：60秒 */
    private static final long CACHE_TTL_MS = 60_000L;

    /** 开关编码 -> audit_enabled 本地缓存 */
    private final Map<String, CacheEntry> cache = new ConcurrentHashMap<>();

    @Autowired
    private MkApprovalSwitchMapper mkApprovalSwitchMapper;

    @Override
    public boolean isEnabled(String switchKey)
    {
        if (StringUtils.isEmpty(switchKey))
        {
            // 未登记的编码默认走人工审批，安全兜底
            return true;
        }
        CacheEntry entry = cache.get(switchKey);
        long now = System.currentTimeMillis();
        if (entry == null || now - entry.time > CACHE_TTL_MS)
        {
            MkApprovalSwitch sw = mkApprovalSwitchMapper.selectSwitchByKey(switchKey);
            String enabled = (sw == null || StringUtils.isEmpty(sw.getAuditEnabled())) ? "1" : sw.getAuditEnabled();
            entry = new CacheEntry(enabled, now);
            cache.put(switchKey, entry);
        }
        // '1'=启用审批（需人工审批）；'0'=关闭审批（自动通过）；未登记默认需审批
        return !"0".equals(entry.value);
    }

    @Override
    public List<MkApprovalSwitch> selectSwitchList(MkApprovalSwitch sw)
    {
        return mkApprovalSwitchMapper.selectSwitchList(sw);
    }

    @Override
    @Transactional(rollbackFor = Exception.class)
    public int updateSwitch(MkApprovalSwitch sw)
    {
        if (sw.getSwitchId() == null)
        {
            throw new ServiceException("开关ID不能为空");
        }
        MkApprovalSwitch db = mkApprovalSwitchMapper.selectSwitchById(sw.getSwitchId());
        if (db == null)
        {
            throw new ServiceException("审批开关不存在");
        }
        if (!"0".equals(sw.getAuditEnabled()) && !"1".equals(sw.getAuditEnabled()))
        {
            throw new ServiceException("开关状态不合法（1启用审批 0关闭审批自动通过）");
        }
        sw.setUpdateBy(com.ruoyi.common.utils.SecurityUtils.getUsername());
        int rows = mkApprovalSwitchMapper.updateSwitch(sw);
        // 切换后立即清缓存，保证管理页操作即时生效
        cache.remove(db.getSwitchKey());
        return rows;
    }

    /** 本地缓存条目 */
    private static class CacheEntry
    {
        final String value;
        final long time;

        CacheEntry(String value, long time)
        {
            this.value = value;
            this.time = time;
        }
    }
}
