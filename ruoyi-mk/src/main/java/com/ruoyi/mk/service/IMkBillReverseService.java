package com.ruoyi.mk.service;

import java.util.Map;
import com.ruoyi.mk.domain.billing.BillReverseRequest;

/**
 * 单据冲红 Service 接口
 *
 * @author ruoyi
 */
public interface IMkBillReverseService
{
    /** 冲红：生成镜像负数单，库存往来对冲；冲红不触发价格回写 */
    public Map<String, Object> reverse(BillReverseRequest request);
}
