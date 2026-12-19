package com.ruoyi.web.controller.system;

import java.util.ArrayList;
import java.util.List;
import java.util.Set;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.validation.annotation.Validated;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseBody;
import org.springframework.web.bind.annotation.RestController;
import com.github.pagehelper.PageHelper;
import com.ruoyi.common.annotation.Log;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.domain.model.LoginUser;
import com.ruoyi.common.core.page.TableDataInfo;
import com.ruoyi.common.core.page.PageDomain;
import com.ruoyi.common.core.page.TableSupport;
import com.ruoyi.common.enums.BusinessType;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.system.domain.SysMessage;
import com.ruoyi.system.domain.SysMessageSetting;
import com.ruoyi.system.service.ISysMessageService;
import com.ruoyi.system.utils.MessageHelper;

/**
 * 消息中心 信息操作处理
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/system/message")
public class SysMessageController extends BaseController
{
    @Autowired
    private ISysMessageService messageService;

    @Autowired
    private MessageHelper messageHelper;

    /**
     * 获取消息列表（管理端，带当前用户已读状态）
     * 按当前用户的角色权限过滤可见消息
     */
    @PreAuthorize("@ss.hasPermi('system:message:list')")
    @GetMapping("/list")
    public TableDataInfo list(SysMessage message)
    {
        // 禁用PageHelper自动COUNT：消息列表SQL包含bizStatusExpr复杂子查询，
        // PageHelper生成的COUNT子查询通过Druid filter链时性能极差（16秒+），
        // 改用手动查询简单基表COUNT
        PageDomain pageDomain = TableSupport.buildPageRequest();
        Integer pageNum = pageDomain.getPageNum();
        Integer pageSize = pageDomain.getPageSize();
        if (pageNum == null) pageNum = 1;
        if (pageSize == null) pageSize = 10;
        PageHelper.startPage(pageNum, pageSize, false);
        Long userId = getUserId();
        List<String> roleKeys = getCurrentUserPermissions();
        // 通知设置放行类型（逗号分隔 GET 参数转多值 in 过滤；空=不过滤即全量）
        String typesParam = com.ruoyi.common.utils.ServletUtils.getParameter("messageTypes");
        if (typesParam != null && !typesParam.trim().isEmpty())
        {
            List<String> types = new ArrayList<>();
            for (String t : typesParam.split(","))
            {
                if (t != null && !t.trim().isEmpty())
                {
                    types.add(t.trim());
                }
            }
            if (!types.isEmpty())
            {
                message.setMessageTypes(types);
            }
        }
        List<SysMessage> list = messageService.selectMessageListWithReadStatus(message, userId, roleKeys);
        // 手动查询总数（简单COUNT，不走派生表子查询）
        long total = messageService.selectMessageListCount(message, userId, roleKeys);
        TableDataInfo rspData = new TableDataInfo();
        rspData.setCode(200);
        rspData.setMsg("查询成功");
        rspData.setRows(list);
        rspData.setTotal(total);
        return rspData;
    }

    /**
     * 根据消息ID获取详细信息（仅允许访问当前用户角色可见的消息）
     */
    @GetMapping(value = "/{messageId}")
    public AjaxResult getInfo(@PathVariable Long messageId)
    {
        SysMessage message = messageService.selectMessageById(messageId);
        if (message == null)
        {
            return error("消息不存在");
        }
        if (!hasMessageAccess(message))
        {
            // IMP-01：越权访问返回403语义
            return AjaxResult.error(403, "无权访问该消息");
        }
        return success(message);
    }

    /**
     * 新增消息
     */
    @PreAuthorize("@ss.hasPermi('system:message:add')")
    @Log(title = "消息中心", businessType = BusinessType.INSERT)
    @PostMapping
    public AjaxResult add(@Validated @RequestBody SysMessage message)
    {
        message.setCreateBy(getUsername());
        return toAjax(messageService.insertMessage(message));
    }

    /**
     * 首页顶部消息列表（带当前用户已读状态，最多10条）
     * 按当前用户的角色权限过滤可见消息；按通知设置过滤消息类型
     */
    @GetMapping("/listTop")
    @ResponseBody
    public AjaxResult listTop()
    {
        Long userId = getUserId();
        List<String> roleKeys = getCurrentUserPermissions();
        List<String> notifyTypes = messageService.resolveNotifyTypes(messageService.getNotifySetting(userId));
        List<SysMessage> list = messageService.selectMessageListTop(userId, roleKeys, 10, notifyTypes);
        int unreadCount = messageService.selectUnreadCount(userId, roleKeys, notifyTypes);
        AjaxResult result = AjaxResult.success(list);
        result.put("unreadCount", unreadCount);
        return result;
    }

    // ==================== 通知设置（2026-09-19） ====================

    /**
     * 获取当前用户通知设置（无记录返回默认全开）
     */
    @GetMapping("/notifySetting")
    @ResponseBody
    public AjaxResult getNotifySetting()
    {
        return success(messageService.getNotifySetting(getUserId()));
    }

    /**
     * 保存当前用户通知设置（按用户隔离，每人一行）
     */
    @Log(title = "消息通知设置", businessType = BusinessType.UPDATE)
    @PostMapping("/notifySetting")
    @ResponseBody
    public AjaxResult saveNotifySetting(@RequestBody SysMessageSetting body)
    {
        Long userId = getUserId();
        // 强制以当前登录人身份保存，防止改别人的设置
        body.setUserId(userId);
        return toAjax(messageService.saveNotifySetting(body));
    }

    /**
     * 标记消息已读（仅允许操作当前用户角色可见的消息）
     */
    @PostMapping("/markRead")
    @ResponseBody
    public AjaxResult markRead(Long messageId)
    {
        SysMessage message = messageService.selectMessageById(messageId);
        if (message == null)
        {
            return error("消息不存在");
        }
        if (!hasMessageAccess(message))
        {
            // IMP-01：越权操作返回403语义
            return AjaxResult.error(403, "无权操作该消息");
        }
        Long userId = getUserId();
        messageService.markRead(messageId, userId);
        return success();
    }

    /**
     * 批量标记已读（自动过滤掉当前用户不可见的消息）
     */
    @PostMapping("/markReadAll")
    @ResponseBody
    public AjaxResult markReadAll(String ids)
    {
        Long userId = getUserId();
        Long[] messageIds = com.ruoyi.common.core.text.Convert.toLongArray(ids);
        if (messageIds != null && messageIds.length > 0)
        {
            java.util.List<Long> accessible = new ArrayList<>();
            for (Long mid : messageIds)
            {
                SysMessage message = messageService.selectMessageById(mid);
                if (message != null && hasMessageAccess(message))
                {
                    accessible.add(mid);
                }
            }
            messageIds = accessible.toArray(new Long[0]);
        }
        messageService.markReadBatch(userId, messageIds);
        return success();
    }

    /**
     * 获取当前登录用户的权限标识列表
     * 用于消息的角色权限过滤
     * admin用户（拥有*:*:*通配符权限）返回null，表示不做权限过滤
     */
    private List<String> getCurrentUserPermissions()
    {
        LoginUser loginUser = SecurityUtils.getLoginUser();
        if (loginUser == null)
        {
            return new ArrayList<>();
        }
        Set<String> permissions = loginUser.getPermissions();
        if (permissions == null || permissions.isEmpty())
        {
            return new ArrayList<>();
        }
        // 如果用户拥有通配符权限（admin），返回null表示不做权限过滤
        if (permissions.contains("*:*:*"))
        {
            return null;
        }
        // 转为List供MyBatis使用
        return new ArrayList<>(permissions);
    }

    /**
     * 校验当前用户是否有权访问指定消息
     * 可见性规则与列表查询一致：admin全量可见；
     * 其他用户仅可见 recipient_role_key 为空（广播）或属于自身角色的消息
     */
    private boolean hasMessageAccess(SysMessage message)
    {
        // 指定接收人的消息（如流程待办）仅接收人本人可见，admin 也不能查看他人待办
        if (message.getRecipientId() != null)
        {
            return message.getRecipientId().equals(SecurityUtils.getUserId());
        }
        List<String> roleKeys = getCurrentUserPermissions();
        if (roleKeys == null)
        {
            // admin用户可见广播/角色消息
            return true;
        }
        String rk = message.getRecipientRoleKey();
        if (rk == null || rk.isEmpty())
        {
            // 广播消息，所有登录用户可见
            return true;
        }
        return roleKeys.contains(rk);
    }

    /**
     * 🧪 测试接口:手动触发一条消息,验证 MessageHelper → sys_message → WS SYSTEM_MESSAGE 推送链路
     * 实际业务(流程发起、审批、系统通知等)不需要调这个接口,业务模块直接注入 MessageHelper 即可
     *
     * POST /system/message/send
     * body: {
     *   "recipientId": 1,
     *   "messageType": "3",
     *   "messageLevel": "2",
     *   "bizSource": "flow",
     *   "bizId": "TEST-001",
     *   "bizEntryName": "请假申请-审批",
     *   "title": "流程待审批",
     *   "content": "张三请假3天,请审批"
     * }
     */
    @PostMapping("/send")
    public AjaxResult send(@RequestBody java.util.Map<String, Object> body)
    {
        Long recipientId = Long.valueOf(body.get("recipientId").toString());
        String title = (String) body.getOrDefault("title", "测试消息");
        String content = (String) body.getOrDefault("content", "这是一条测试消息");
        String messageType = (String) body.getOrDefault("messageType", "1");
        String messageLevel = (String) body.getOrDefault("messageLevel", "1");
        String bizSource = (String) body.getOrDefault("bizSource", "system");
        String bizIdStr = (String) body.getOrDefault("bizId", "");
        Long bizId = (bizIdStr != null && !bizIdStr.isEmpty()) ? Long.valueOf(bizIdStr) : null;
        String redirectUrl = (String) body.getOrDefault("redirectUrl", "");
        String bizEntryName = (String) body.getOrDefault("bizEntryName", "");
        try
        {
            // 参数签名: sendMessageToUser(title, content, type, level, bizSource, bizId, redirectUrl, recipientId, bizEntryName)
            messageHelper.sendMessageToUser(
                    title, content, messageType, messageLevel,
                    bizSource, bizId, redirectUrl, recipientId, bizEntryName
            );
            return AjaxResult.success("消息发送成功,已推送 WS SYSTEM_MESSAGE");
        }
        catch (Exception e)
        {
            logger.error("发送消息失败", e);
            return AjaxResult.error("发送失败: " + e.getMessage());
        }
    }
}
