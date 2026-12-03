package com.ruoyi.web.controller.system;

import java.util.HashMap;
import java.util.List;
import java.util.Map;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import com.ruoyi.common.core.controller.BaseController;
import com.ruoyi.common.core.domain.AjaxResult;
import com.ruoyi.common.core.domain.entity.SysDept;
import com.ruoyi.common.core.domain.entity.SysUser;
import com.ruoyi.common.utils.SecurityUtils;
import com.ruoyi.common.utils.StringUtils;
import com.ruoyi.system.domain.SysModule;
import com.ruoyi.system.mapper.SysUserGuideMapper;
import com.ruoyi.system.service.ISysConfigService;
import com.ruoyi.system.service.ISysDeptService;
import com.ruoyi.system.service.ISysModuleService;
import com.ruoyi.system.service.ISysUserService;

/**
 * 系统启用引导 Controller
 *
 * 面向两类用户的双模式引导：
 * 1. 管理员模式（系统启用引导）：欢迎 → 企业信息 → 组织架构 → 管理员安全 → 模块启用/引导设置
 * 2. 普通用户模式（平台使用引导）：欢迎 → 平台导览 → 账号安全 → 开始使用
 *
 * 状态持久化：
 * - 引导总开关（sys.setup.guide.enabled）：sys_config，管理员可开/关；关闭后所有用户不再自动弹出
 * - 管理员完成标记（sys.setup.guide.done）：sys_config
 * - 普通用户完成标记：sys_user_guide_done（按用户记录，重置全员后可重新引导）
 *
 * @author ruoyi
 */
@RestController
@RequestMapping("/system/setupGuide")
public class SetupGuideController extends BaseController
{
    /** 引导总开关（sys_config 键）：true=启用（默认），false=关闭 */
    private static final String CONFIG_KEY_ENABLED = "sys.setup.guide.enabled";

    /** 管理员引导完成标记（sys_config 键） */
    private static final String CONFIG_KEY_ADMIN_DONE = "sys.setup.guide.done";

    @Autowired
    private ISysConfigService configService;

    @Autowired
    private ISysDeptService deptService;

    @Autowired
    private ISysUserService userService;

    @Autowired
    private ISysModuleService moduleService;

    @Autowired
    private SysUserGuideMapper userGuideMapper;

    /**
     * 查询引导状态（所有登录用户可访问）
     * 返回 mode（admin/user）、guideEnabled、completed 及对应模式的概况数据
     */
    @GetMapping("/status")
    public AjaxResult status()
    {
        Map<String, Object> result = new HashMap<>();
        boolean isAdmin = SecurityUtils.isAdmin(getUserId());
        boolean guideEnabled = !"false".equalsIgnoreCase(configService.selectConfigByKey(CONFIG_KEY_ENABLED));
        result.put("guideEnabled", guideEnabled);
        result.put("isAdmin", isAdmin);

        if (isAdmin)
        {
            result.put("mode", "admin");
            result.put("completed", "true".equalsIgnoreCase(configService.selectConfigByKey(CONFIG_KEY_ADMIN_DONE)));

            // 企业信息：根部门名称作为企业名称
            SysDept root = deptService.selectDeptById(100L);
            result.put("companyName", root != null ? root.getDeptName() : "");
            result.put("companyConfigured", root != null && StringUtils.isNotEmpty(root.getDeptName()));

            // 组织架构：部门数量
            List<SysDept> depts = deptService.selectDeptList(new SysDept());
            result.put("deptCount", depts != null ? depts.size() : 0);

            // 模块启用情况
            SysModule query = new SysModule();
            query.setStatus("0");
            List<SysModule> enabled = moduleService.selectModuleList(query);
            result.put("enabledModuleCount", enabled != null ? enabled.size() : 0);
        }
        else
        {
            result.put("mode", "user");
            result.put("completed", userGuideMapper.selectDoneByUserId(getUserId()) > 0);

            // 用户概况：姓名、部门、角色
            SysUser user = userService.selectUserByUserName(getUsername());
            if (user != null)
            {
                result.put("nickName", user.getNickName());
                result.put("deptName", user.getDept() != null ? user.getDept().getDeptName() : "");
                List<String> roleNames = new java.util.ArrayList<>();
                if (user.getRoles() != null)
                {
                    for (com.ruoyi.common.core.domain.entity.SysRole role : user.getRoles())
                    {
                        roleNames.add(role.getRoleName());
                    }
                }
                result.put("roleNames", roleNames);
            }
        }
        return success(result);
    }

    /**
     * 标记当前用户引导完成（所有登录用户可访问）
     */
    @PostMapping("/complete")
    public AjaxResult complete()
    {
        if (SecurityUtils.isAdmin(getUserId()))
        {
            configService.updateConfigByKeyForced(CONFIG_KEY_ADMIN_DONE, "true");
        }
        else
        {
            userGuideMapper.upsertDone(getUserId());
        }
        return success("引导已完成");
    }

    /**
     * 查询引导设置（仅超级管理员）：总开关、管理员完成状态、普通用户完成进度
     */
    @GetMapping("/setting")
    public AjaxResult setting()
    {
        if (!SecurityUtils.isAdmin(getUserId()))
        {
            return error("仅超级管理员可查看引导设置");
        }
        Map<String, Object> result = new HashMap<>();
        result.put("guideEnabled", !"false".equalsIgnoreCase(configService.selectConfigByKey(CONFIG_KEY_ENABLED)));
        result.put("adminCompleted", "true".equalsIgnoreCase(configService.selectConfigByKey(CONFIG_KEY_ADMIN_DONE)));
        result.put("userDoneCount", userGuideMapper.countDone());
        result.put("userTotalCount", userService.selectUserList(new SysUser()).size());
        return success(result);
    }

    /**
     * 保存引导设置（仅超级管理员）：开启/关闭自动引导
     */
    @PostMapping("/setting")
    public AjaxResult saveSetting(@RequestBody Map<String, String> body)
    {
        if (!SecurityUtils.isAdmin(getUserId()))
        {
            return error("仅超级管理员可修改引导设置");
        }
        String enabled = body.get("guideEnabled");
        if (!"true".equals(enabled) && !"false".equals(enabled))
        {
            return error("参数 guideEnabled 仅支持 true/false");
        }
        configService.updateConfigByKeyForced(CONFIG_KEY_ENABLED, enabled);
        return success("true".equals(enabled) ? "引导已开启，未完成的用户下次登录将自动进入引导" : "引导已关闭，所有用户不再自动进入引导");
    }

    /**
     * 重置全员引导（仅超级管理员）：管理员标记与所有用户完成记录清空，下次登录重新进入引导
     */
    @PostMapping("/resetAll")
    public AjaxResult resetAll()
    {
        if (!SecurityUtils.isAdmin(getUserId()))
        {
            return error("仅超级管理员可重置引导");
        }
        configService.updateConfigByKeyForced(CONFIG_KEY_ADMIN_DONE, "false");
        int cleared = userGuideMapper.deleteAll();
        return success("已重置引导：管理员标记已清除，已清除 " + cleared + " 个用户的完成记录");
    }
}
