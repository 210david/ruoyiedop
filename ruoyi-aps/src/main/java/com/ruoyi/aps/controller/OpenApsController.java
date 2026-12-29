package com.ruoyi.aps.controller;

import java.util.List;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.annotation.Anonymous;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.exception.ServiceException;
import com.ruoyi.aps.domain.ApsWorkOrder;
import com.ruoyi.aps.domain.ApsWoProgress;
import com.ruoyi.aps.mapper.ApsWorkOrderMapper;
import com.ruoyi.aps.service.IApsWorkOrderService;

/**
 * APS 开放接口 Controller
 *
 * 供生产执行侧（MES终端/采集网关/第三方系统）经 X-API-Key 鉴权调用（openapi_app 表登记），
 * 不占用登录会话。注意：本 Controller 直接使用 Mapper 查询，
 * 绕开 Service 层 @DataScope 数据权限（其依赖登录用户，开放接口无会话）。
 * 与生产管控（mms）零代码耦合：mms 或外部系统按本接口约定回传进度即可。
 *
 * @author ruoyi
 */
@Anonymous
@RestController
@RequestMapping("/openapi/aps")
public class OpenApsController extends BaseController
{
    @Autowired
    private ApsWorkOrderMapper woMapper;

    @Autowired
    private IApsWorkOrderService woService;

    /**
     * 按工单号查询工单（执行侧核对工单信息与引用工艺）
     */
    @GetMapping("/wo/{woNo}")
    public AjaxResult getByWoNo(@PathVariable("woNo") String woNo)
    {
        ApsWorkOrder wo = woMapper.selectWoByWoNo(woNo);
        if (wo == null)
        {
            return error("工单不存在：" + woNo);
        }
        return success(wo);
    }

    /**
     * 进度回传（生产执行侧报工：工序、合格数量、不合格数量、报工人）
     * 实现层无 @DataScope，可安全在无会话上下文调用
     */
    @PostMapping("/progress")
    public AjaxResult reportProgress(@RequestBody ApsWoProgress progress)
    {
        if (progress.getWoId() == null)
        {
            return error("缺少工单ID（woId），请先按工单号查询获取");
        }
        try
        {
            progress.setSource("openapi");
            return toAjax(woService.reportProgress(progress));
        }
        catch (ServiceException e)
        {
            return error(e.getMessage());
        }
    }
}
