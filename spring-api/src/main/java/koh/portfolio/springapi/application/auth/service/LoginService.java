package koh.portfolio.springapi.application.auth.service;

import koh.portfolio.springapi.application.auth.dto.LoginDto.LoginRequest;
import koh.portfolio.springapi.application.auth.dto.LoginDto.LoginResponse;
import koh.portfolio.springapi.application.auth.usecase.LoginUseCase;
import koh.portfolio.springapi.domain.auth.exception.AuthErrorCode;
import koh.portfolio.springapi.domain.auth.model.RefreshToken;
import koh.portfolio.springapi.domain.auth.port.RefreshTokenRepository;
import koh.portfolio.springapi.domain.user.model.User;
import koh.portfolio.springapi.domain.user.model.UserStatus;
import koh.portfolio.springapi.domain.user.port.UserRepository;
import koh.portfolio.springapi.infrastructure.security.jwt.JwtProvider;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import static koh.portfolio.springapi.common.exception.Preconditions.validate;

@Service
@RequiredArgsConstructor
public class LoginService implements LoginUseCase {
    // どのパスワードにも対応しない照合用のハッシュ。コストは PasswordEncoderConfig と同じ12にする
    static final String DUMMY_PASSWORD_HASH = "$2a$12$abcdefghijklmnopqrstuuabcdefghijklmnopqrstuvwxyzABCDE";

    private final UserRepository userRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtProvider jwtProvider;

    @Override
    @Transactional
    public LoginResponse execute(LoginRequest request) {
        User user = userRepository.findByEmail(request.email()).orElse(null);

        // 存在しないメールアドレスでも同じコストの照合を行い、応答時間で有無が分からないようにする
        boolean passwordMatched = passwordEncoder.matches(
                request.password(),
                user != null ? user.getPassword() : DUMMY_PASSWORD_HASH
        );

        validate(
                user != null && passwordMatched,
                AuthErrorCode.AUTH_FAILED
        );

        // 停止中であることは、正しいパスワードを知っている本人にだけ伝える
        validate(
                !user.isSuspended(),
                AuthErrorCode.SUSPENDED_ACCOUNT
        );

        String accessToken = jwtProvider.createAccessToken(
                user.getId(),
                user.getEmail(),
                user.getRole()
        );

        String refreshTokenValue = jwtProvider.createRefreshToken(user.getId());

        // 同一ユーザーのrefresh / logoutと直列化してから失効させる（REVIEW-002 R-01）
        userRepository.lockForSessionUpdate(user.getId());

        // 排他取得後に最新の状態を読み直す。最初の読み取り後に管理者の停止が確定していた場合は
        // トークンを発行しない（停止の後に有効なRefresh Tokenを残さない、REVIEW-001 R-01）
        UserStatus status = userRepository.findStatusById(user.getId());
        // 退会が確定していた場合は、存在しないメールアドレスと同じ応答にする
        validate(status != null, AuthErrorCode.AUTH_FAILED);
        validate(status == UserStatus.ACTIVE, AuthErrorCode.SUSPENDED_ACCOUNT);

        refreshTokenRepository.revokeAllByUserId(user.getId());

        RefreshToken refreshToken = RefreshToken.issue(
                user.getId(),
                refreshTokenValue,
                jwtProvider.getRefreshTokenExpiresAt(),
                null
        );

        refreshTokenRepository.save(refreshToken);

        return LoginResponse.builder()
                .accessToken(accessToken)
                .refreshToken(refreshTokenValue)
                .role(user.getRole())
                .build();
    }
}
