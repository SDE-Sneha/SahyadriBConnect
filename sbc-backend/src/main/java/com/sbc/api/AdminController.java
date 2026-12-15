package com.sbc.api;

import java.util.List;
import java.util.UUID;

import com.sbc.service.ApprovalService;
import com.sbc.service.ApprovalService.Action;
import com.sbc.service.ApprovalService.Review;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.PositiveOrZero;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Profile;
import org.springframework.dao.OptimisticLockingFailureException;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/admin/businesses")
@Profile("!prod") // Why !prod
@ConditionalOnProperty(name = "sbc.owner-writes.enabled", havingValue = "true")
public class AdminController {

    public record Decision(@NotNull @PositiveOrZero Long expectedVersion, String reason) {}

    private final ApprovalService approvals;

    public AdminController(ApprovalService approvals) {
        this.approvals = approvals;
    }

    @GetMapping
    public List<Review> pending(@AuthenticationPrincipal Jwt jwt) {
        return approvals.pending(jwt);
    }

    @PutMapping("/{id}/approve")
    public Review approve(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
                          @Valid @RequestBody Decision decision) {
        return approvals.moderate(jwt, id, decision.expectedVersion(), Action.APPROVE, decision.reason());
    }

    @PutMapping("/{id}/reject")
    public Review reject(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
                         @Valid @RequestBody Decision decision) {
        return approvals.moderate(jwt, id, decision.expectedVersion(), Action.REJECT, decision.reason());
    }

    @PutMapping("/{id}/suspend")
    public Review suspend(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
                          @Valid @RequestBody Decision decision) {
        return approvals.moderate(jwt, id, decision.expectedVersion(), Action.SUSPEND, decision.reason());
    }

    @PutMapping("/{id}/reinstate")
    public Review reinstate(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
                            @Valid @RequestBody Decision decision) {
        return approvals.moderate(jwt, id, decision.expectedVersion(), Action.REINSTATE, decision.reason());
    }

    @ExceptionHandler(OptimisticLockingFailureException.class)
    @ResponseStatus(HttpStatus.CONFLICT)
    public void optimisticConflict() {
    }
}
