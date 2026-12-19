package com.ruoyi.oa.task;

import java.util.Calendar;
import java.util.Date;
import java.util.List;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Component;
import com.ruoyi.common.utils.DateUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.system.service.ISysConfigService;
import com.ruoyi.oa.mapper.OaRemindMapper;
import com.ruoyi.oa.mapper.OaVehicleInsuranceMapper;

/**
 * 车辆保险到期提醒定时任务
 *
 * 提醒记录统一写入到期提醒中心表 biz_safety_remind（安全生产 → 到期提醒台账），
 * 提醒类型为 9（车辆保险到期），与证照等提醒共用同一套展示与处理逻辑。
 *
 * 每次执行先按到期日期回写保单状态（有效/即将到期/已过期），再生成到期提醒，
 * 「即将到期」的判定天数取「提醒配置」中的提前提醒天数（sys_config: oa.vehicle.insurance.remind.days）。
 *
 * 调用方式：在Quartz定时任务中配置
 * - Bean名称: oaVehicleRemindTask
 * - 方法: scanVehicleInsuranceRemind
 * - cron表达式建议: 0 0 8 * * ? （每天早上8点执行）
 *
 * @author ruoyi
 */
@Component("oaVehicleRemindTask")
public class OaVehicleRemindTask
{
    private static final Logger log = LoggerFactory.getLogger(OaVehicleRemindTask.class);

    /** 默认提前提醒天数 */
    private static final int DEFAULT_REMIND_DAYS = 30;

    /** 车辆保险到期提前提醒天数配置键（可在车辆管理列表页「提醒配置」中设置） */
    public static final String INSURANCE_REMIND_DAYS_KEY = "oa.vehicle.insurance.remind.days";

    /** 到期提醒中心：车辆保险到期类型 */
    private static final String REMIND_TYPE_VEHICLE_INSURANCE = "9";

    @Autowired
    private ISysConfigService sysConfigService;

    @Autowired
    private OaRemindMapper oaRemindMapper;

    @Autowired
    private OaVehicleInsuranceMapper oaVehicleInsuranceMapper;

    /**
     * 扫描车辆保险到期提醒
     */
    public void scanVehicleInsuranceRemind()
    {
        log.info("===== 开始执行车辆保险到期提醒扫描 =====");
        refreshInsuranceStatus();
        int remindDays = getRemindDays();
        List<java.util.Map<String, Object>> list = oaRemindMapper.selectVehicleInsuranceExpireList();
        int count = 0;
        Date now = DateUtils.getNowDate();
        for (java.util.Map<String, Object> row : list)
        {
            Long vehicleId = Long.parseLong(String.valueOf(row.get("vehicleId")));
            String plateNo = String.valueOf(row.get("plateNo"));
            Date insuranceExpire = (Date) row.get("insuranceExpire");
            if (insuranceExpire == null) continue;
            int days = daysBetween(now, insuranceExpire);
            if (days >= 0 && days <= remindDays)
            {
                createRemind(vehicleId, plateNo,
                        "车辆「" + plateNo + "」的保险将于" + DateUtils.parseDateToStr("yyyy-MM-dd", insuranceExpire) + "到期，剩余" + days + "天",
                        insuranceExpire, days);
                count++;
            }
        }
        log.info("车辆保险到期提醒（提前{}天）：{}条", remindDays, count);
    }

    /**
     * 按到期日期回写保单状态：到期日早于今天为已过期，今天起 N 天内为即将到期，其余为有效。
     * 判定天数与「提醒配置」一致；仅更新状态发生变化的记录。
     */
    public void refreshInsuranceStatus()
    {
        int remindDays = getRemindDays();
        int rows = oaVehicleInsuranceMapper.refreshInsuranceStatus(remindDays);
        log.info("车辆保险状态回写完成（提前{}天判定即将到期）：更新{}条", remindDays, rows);
    }

    /**
     * 创建提醒记录（去重：同类型同关联对象已存在未处理提醒时刷新内容，避免每天重复生成）
     */
    private void createRemind(Long vehicleId, String plateNo, String content, Date expireDate, int days)
    {
        String remindType = REMIND_TYPE_VEHICLE_INSURANCE;
        java.util.Map<String, Object> existing = oaRemindMapper.selectUnhandledRemind(remindType, vehicleId);
        if (existing != null && existing.get("remindId") != null)
        {
            oaRemindMapper.refreshRemindContent(
                    Long.parseLong(String.valueOf(existing.get("remindId"))), content, days, expireDate, notifyLevel(days));
        }
        else
        {
            oaRemindMapper.insertRemind(remindType, vehicleId, plateNo, content, expireDate, days, notifyLevel(days));
        }
    }

    private String notifyLevel(int days)
    {
        return days < 0 ? "2" : (days <= 7 ? "1" : "0");
    }

    /**
     * 读取提前提醒天数配置（sys_config），未配置或非法时返回默认值
     */
    public int getRemindDays()
    {
        try
        {
            String val = sysConfigService.selectConfigByKey(INSURANCE_REMIND_DAYS_KEY);
            if (StringUtils.isNotEmpty(val))
            {
                int days = Integer.parseInt(val.trim());
                if (days > 0 && days <= 365) return days;
            }
        }
        catch (Exception e)
        {
            log.warn("读取车辆保险提醒周期配置失败，使用默认{}天", DEFAULT_REMIND_DAYS);
        }
        return DEFAULT_REMIND_DAYS;
    }

    /**
     * 计算两个日期之间的天数（now - target）
     * 正数表示还没到期，负数表示已过期
     */
    private int daysBetween(Date now, Date target)
    {
        Calendar calNow = Calendar.getInstance();
        calNow.setTime(now);
        calNow.set(Calendar.HOUR_OF_DAY, 0);
        calNow.set(Calendar.MINUTE, 0);
        calNow.set(Calendar.SECOND, 0);
        calNow.set(Calendar.MILLISECOND, 0);

        Calendar calTarget = Calendar.getInstance();
        calTarget.setTime(target);
        calTarget.set(Calendar.HOUR_OF_DAY, 0);
        calTarget.set(Calendar.MINUTE, 0);
        calTarget.set(Calendar.SECOND, 0);
        calTarget.set(Calendar.MILLISECOND, 0);

        long diff = calTarget.getTimeInMillis() - calNow.getTimeInMillis();
        return (int) (diff / (1000 * 60 * 60 * 24));
    }
}
