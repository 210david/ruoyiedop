package com.ruoyi.pjm.task;

import java.math.BigDecimal;
import java.text.SimpleDateFormat;
import java.util.List;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.pjm.mapper.PjmDashboardMapper;
import com.ruoyi.system.service.ISysConfigService;
import com.ruoyi.system.utils.MessageHelper;

/**
 * 质保金到期提醒定时任务
 *
 * 每天扫描质保即将到期（或已到期）且质保金未收完的项目，
 * 写入消息中心（同项目已有未处理提醒时跳过，避免重复轰炸）。
 * 质保金全部收回后由回款 Service 调用 markHandled 自动关闭提醒。
 *
 * 任务注册：sys_job.invoke_target = pjmWarrantyRemindTask.scanWarrantyDue
 *
 * @author ruoyi
 */
@Component("pjmWarrantyRemindTask")
public class PjmWarrantyRemindTask
{
    private static final Logger log = LoggerFactory.getLogger(PjmWarrantyRemindTask.class);

    /** 提前提醒天数配置（sys_config），未配置时默认 30 天 */
    private static final String CONFIG_REMIND_DAYS = "pjm.warranty.remind.days";
    private static final int DEFAULT_REMIND_DAYS = 30;

    @Autowired
    private PjmDashboardMapper dashboardMapper;

    @Autowired
    private ISysConfigService configService;

    @Autowired
    private MessageHelper messageHelper;

    /**
     * 扫描质保金到期项目并生成消息中心提醒
     */
    public void scanWarrantyDue()
    {
        int days = resolveRemindDays();
        List<Map<String, Object>> list = dashboardMapper.selectWarrantyReminderList(days);
        if (list == null || list.isEmpty())
        {
            log.info("[质保金提醒] 无即将到期项目，提前 {} 天扫描结束", days);
            return;
        }

        int sent = 0;
        int skipped = 0;
        for (Map<String, Object> row : list)
        {
            Long projectId = longOf(row.get("projectId"));
            if (projectId == null)
            {
                continue;
            }
            // 同项目已有未处理提醒，跳过，避免每天重复发送
            if (dashboardMapper.countOpenWarrantyRemind(projectId) > 0)
            {
                skipped++;
                continue;
            }

            BigDecimal warranty = decOf(row.get("warrantyAmount"));
            BigDecimal received = decOf(row.get("warrantyReceivedAmount"));
            BigDecimal pending = warranty.subtract(received).max(BigDecimal.ZERO);
            if (pending.compareTo(BigDecimal.ZERO) <= 0)
            {
                continue;
            }

            String projectName = text(row.get("projectName"));
            String projectNo = text(row.get("projectNo"));
            String endDate = formatDate(row.get("warrantyEndDate"));
            String title = "【质保金】到期收回提醒";
            String content = "项目「" + projectName + "（" + projectNo + "）」质保金待收回 ¥"
                    + pending.toPlainString() + "，质保到期日 " + endDate + "，请及时跟进回款。";

            messageHelper.sendMessage(title, content, "4", "2", "pjm", projectId,
                    "/project/payment", null, "warranty", "项目回款");
            sent++;
        }
        log.info("[质保金提醒] 扫描完成：命中 {} 个项目，新发送 {} 条，跳过已有提醒 {} 条", list.size(), sent, skipped);
    }

    private int resolveRemindDays()
    {
        try
        {
            String value = configService.selectConfigByKey(CONFIG_REMIND_DAYS);
            if (value != null && !value.trim().isEmpty())
            {
                return Integer.parseInt(value.trim());
            }
        }
        catch (Exception e)
        {
            log.warn("读取质保金提醒天数配置失败，使用默认 {} 天", DEFAULT_REMIND_DAYS, e);
        }
        return DEFAULT_REMIND_DAYS;
    }

    private String formatDate(Object value)
    {
        if (value == null)
        {
            return "-";
        }
        if (value instanceof java.util.Date)
        {
            return new SimpleDateFormat("yyyy-MM-dd").format((java.util.Date) value);
        }
        return String.valueOf(value);
    }

    private Long longOf(Object value)
    {
        if (value instanceof Number)
        {
            return ((Number) value).longValue();
        }
        try
        {
            return value == null ? null : Long.valueOf(String.valueOf(value));
        }
        catch (Exception e)
        {
            return null;
        }
    }

    private BigDecimal decOf(Object value)
    {
        if (value == null)
        {
            return BigDecimal.ZERO;
        }
        if (value instanceof BigDecimal)
        {
            return (BigDecimal) value;
        }
        try
        {
            return new BigDecimal(String.valueOf(value));
        }
        catch (Exception e)
        {
            return BigDecimal.ZERO;
        }
    }

    private String text(Object value)
    {
        return value == null ? "" : String.valueOf(value);
    }
}
