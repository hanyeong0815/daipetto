package koh.portfolio.springapi.presentation.user;

import jakarta.servlet.http.HttpServletRequest;
import jakarta.validation.Valid;
import koh.portfolio.springapi.application.auth.usecase.GetMyProfileUseCase;
import koh.portfolio.springapi.application.user.dto.GetMyProfileDto.MyProfileResponse;
import koh.portfolio.springapi.application.user.dto.RegisterUserDto.RegisterUserRequest;
import koh.portfolio.springapi.application.user.dto.RegisterUserDto.RegisterUserResponse;
import koh.portfolio.springapi.application.user.dto.WithdrawUserDto.WithdrawUserRequest;
import koh.portfolio.springapi.application.user.usecase.RegisterUserUseCase;
import koh.portfolio.springapi.application.user.usecase.WithdrawUserUseCase;
import koh.portfolio.springapi.common.response.ApiResponse;
import koh.portfolio.springapi.domain.auth.exception.AuthErrorCode;
import koh.portfolio.springapi.infrastructure.security.ratelimit.AuthRateLimiter;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.core.Authentication;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/users")
@RequiredArgsConstructor
public class UserController {
    private final RegisterUserUseCase registerUserUseCase;
    private final GetMyProfileUseCase getMyProfileUseCase;
    private final WithdrawUserUseCase withdrawUserUseCase;
    private final AuthRateLimiter authRateLimiter;

    @PostMapping()
    public ResponseEntity<ApiResponse<RegisterUserResponse>> register(
            @Valid @RequestBody RegisterUserRequest request,
            HttpServletRequest httpRequest
    ) {
        authRateLimiter.checkRegister(httpRequest.getRemoteAddr());

        RegisterUserResponse response = registerUserUseCase.execute(request);

        return ResponseEntity
                .status(HttpStatus.CREATED)
                .body(ApiResponse.success(response));
    }

    @GetMapping("/me")
    public ResponseEntity<ApiResponse<MyProfileResponse>> me(Authentication authentication) {
        if (authentication == null || !(authentication.getPrincipal() instanceof Long userId)) {
            throw AuthErrorCode.AUTH_FAILED.defaultException();
        }

        MyProfileResponse response = getMyProfileUseCase.execute(userId);

        return ResponseEntity.ok(ApiResponse.success(response));
    }

    @PostMapping("/me/withdrawal")
    public ResponseEntity<ApiResponse<Void>> withdraw(
            @Valid @RequestBody WithdrawUserRequest request,
            Authentication authentication
    ) {
        Long userId = (Long) authentication.getPrincipal();

        authRateLimiter.checkPasswordConfirmation(userId);
        withdrawUserUseCase.execute(userId, request.password());

        return ResponseEntity.ok(ApiResponse.success(null, "退会しました。"));
    }
}
