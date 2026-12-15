package com.sbc.api;

import java.util.List;
import java.util.UUID;

import com.sbc.dto.OwnerBusinessRequest;
import com.sbc.service.OwnerBusinessService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.PositiveOrZero;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.context.annotation.Profile;
import org.springframework.dao.OptimisticLockingFailureException;
import org.springframework.http.HttpStatus;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/owner/businesses")
@Profile("!prod")
@ConditionalOnProperty(name = "sbc.owner-writes.enabled", havingValue = "true")
public class OwnerBusinessController {

    private final OwnerBusinessService businesses;

    public OwnerBusinessController(OwnerBusinessService businesses) {
        this.businesses = businesses;
    }

    @GetMapping
    public List<OwnerBusinessService.Result> getOwnedBusinesses(@AuthenticationPrincipal Jwt jwt) {
        return businesses.getOwnedBusinesses(jwt);
    }

    @GetMapping("/{id}")
    public OwnerBusinessService.Result getOwnedBusiness(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id) {
        return businesses.getOwnedBusiness(jwt, id);
    }

    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    public OwnerBusinessService.Result create(@AuthenticationPrincipal Jwt jwt,
                                              @Valid @RequestBody OwnerBusinessRequest.Create request) {
        return businesses.create(jwt, request);
    }

    @PutMapping("/{id}")
    public OwnerBusinessService.Result update(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
                                              @Valid @RequestBody OwnerBusinessRequest.Update request) {
        return businesses.update(jwt, id, request);
    }

    @DeleteMapping("/{id}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    public void delete(@AuthenticationPrincipal Jwt jwt, @PathVariable UUID id,
                       @RequestParam @PositiveOrZero long expectedVersion) {
        businesses.delete(jwt, id, expectedVersion);
    }

    @ExceptionHandler(OptimisticLockingFailureException.class)
    @ResponseStatus(HttpStatus.CONFLICT)
    public void optimisticConflict() {
    }
}
