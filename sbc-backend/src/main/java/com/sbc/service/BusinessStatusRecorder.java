package com.sbc.service;

import com.sbc.model.BusinessStatus;
import com.sbc.persistence.entity.AuditLogEntity;
import com.sbc.persistence.entity.BusinessEntity;
import com.sbc.persistence.entity.BusinessStatusHistoryEntity;
import com.sbc.persistence.entity.UserEntity;
import com.sbc.persistence.repository.AuditLogJpaRepository;
import com.sbc.persistence.repository.BusinessStatusHistoryJpaRepository;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;

@Component
public class BusinessStatusRecorder {

    private final BusinessStatusHistoryJpaRepository history;
    private final AuditLogJpaRepository audit;

    public BusinessStatusRecorder(BusinessStatusHistoryJpaRepository history, AuditLogJpaRepository audit) {
        this.history = history;
        this.audit = audit;
    }

    @Transactional(propagation = Propagation.MANDATORY)
    public void record(BusinessEntity business, UserEntity actor, BusinessStatus previous, String reason,
                       String action) {
        history.save(new BusinessStatusHistoryEntity(business, actor, previous, business.getStatus(),
                business.getVersion(), reason));
        audit.save(new AuditLogEntity(actor, action, AuditLogEntity.TargetType.BUSINESS, business.getId(), null));
    }
}
