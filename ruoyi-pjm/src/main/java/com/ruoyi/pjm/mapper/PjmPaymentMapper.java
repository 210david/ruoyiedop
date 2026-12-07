package com.ruoyi.pjm.mapper;

import java.util.List;
import org.apache.ibatis.annotations.Select;
import com.ruoyi.pjm.domain.PjmPayment;

/**
 * 项目收款记录Mapper接口
 */
public interface PjmPaymentMapper
{
    public List<PjmPayment> selectPaymentList(PjmPayment pjmPayment);

    public PjmPayment selectPaymentById(Long paymentId);

    public int insertPayment(PjmPayment pjmPayment);

    public int updatePayment(PjmPayment pjmPayment);

    public int deletePaymentByIds(Long[] paymentIds);

    /** 按项目汇总回款 */
    public List<PjmPayment> selectPaymentSummary(PjmPayment pjmPayment);

    /**
     * 项目质保金是否仍未收完：1=有未收（含未设置质保金时返回 0），0=已收完
     * 用于质保金收完后自动关闭消息中心提醒
     */
    @Select("SELECT CASE WHEN IFNULL(p.warranty_amount, 0) > "
            + "IFNULL((SELECT SUM(pm.amount) FROM pjm_payment pm "
            + "WHERE pm.project_id = p.project_id AND pm.del_flag = '0' AND pm.receipt_type = '2'), 0) "
            + "THEN 1 ELSE 0 END FROM pjm_project p WHERE p.project_id = #{projectId}")
    public Integer countWarrantyOutstanding(Long projectId);
}
