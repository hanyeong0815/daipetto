package koh.portfolio.springapi.application.auth.service;

import koh.portfolio.springapi.application.auth.dto.RefreshTokenDto.RefreshTokenRequest;
import koh.portfolio.springapi.application.auth.dto.RefreshTokenDto.RefreshTokenResponse;
import koh.portfolio.springapi.common.exception.CustomException;
import koh.portfolio.springapi.domain.auth.exception.AuthErrorCode;
import koh.portfolio.springapi.domain.auth.model.RefreshToken;
import koh.portfolio.springapi.domain.auth.port.RefreshTokenRepository;
import koh.portfolio.springapi.domain.user.model.Role;
import koh.portfolio.springapi.domain.user.model.User;
import koh.portfolio.springapi.domain.user.model.UserStatus;
import koh.portfolio.springapi.domain.user.port.UserRepository;
import koh.portfolio.springapi.infrastructure.security.jwt.JwtProvider;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.InOrder;

import java.time.LocalDateTime;
import java.util.Optional;

import static org.assertj.core.api.Assertions.*;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class RefreshTokenServiceTest {

    private RefreshTokenRepository refreshTokenRepository;
    private UserRepository userRepository;
    private JwtProvider jwtProvider;

    private RefreshTokenService refreshTokenService;

    @BeforeEach
    void setUp() {
        refreshTokenRepository = mock(RefreshTokenRepository.class);
        userRepository = mock(UserRepository.class);
        jwtProvider = mock(JwtProvider.class);

        refreshTokenService = new RefreshTokenService(
                refreshTokenRepository,
                userRepository,
                jwtProvider
        );
    }

    @Test
    @DisplayName("有効なRefresh Tokenの場合、新しいAccess TokenとRefresh Tokenを返却する")
    void refresh_token_success() {
        // given
        Long userId = 1L;
        String currentRefreshTokenValue = "current-refresh-token";
        String newAccessToken = "new-access-token";
        String newRefreshTokenValue = "new-refresh-token";
        LocalDateTime now = LocalDateTime.now();
        LocalDateTime currentExpiresAt = now.plusDays(7);
        LocalDateTime newExpiresAt = now.plusDays(14);

        RefreshToken currentRefreshToken = new RefreshToken(
                1L,
                userId,
                currentRefreshTokenValue,
                currentExpiresAt,
                false,
                now.minusDays(1),
                null
        );

        User user = new User(
                userId,
                "test@example.com",
                "$2a$encoded-password",
                "hanyeong",
                Role.ROLE_USER,
                UserStatus.ACTIVE,
                now.minusDays(10),
                now.minusDays(1),
                null
        );

        RefreshToken savedRefreshToken = RefreshToken.issue(
                userId,
                newRefreshTokenValue,
                newExpiresAt,
                null
        );

        when(refreshTokenRepository.findByToken(currentRefreshTokenValue))
                .thenReturn(Optional.of(currentRefreshToken));
        when(jwtProvider.getUserId(currentRefreshTokenValue))
                .thenReturn(userId);
        when(userRepository.findById(userId))
                .thenReturn(Optional.of(user));
        when(jwtProvider.createAccessToken(user.getId(), user.getEmail(), user.getRole()))
                .thenReturn(newAccessToken);
        when(jwtProvider.createRefreshToken(userId))
                .thenReturn(newRefreshTokenValue);
        when(jwtProvider.getRefreshTokenExpiresAt())
                .thenReturn(newExpiresAt);
        when(refreshTokenRepository.save(any(RefreshToken.class)))
                .thenReturn(savedRefreshToken);
        when(refreshTokenRepository.revokeByToken(currentRefreshTokenValue))
                .thenReturn(1);

        RefreshTokenRequest request = new RefreshTokenRequest(currentRefreshTokenValue);

        // when
        RefreshTokenResponse response = refreshTokenService.execute(request);

        // then
        assertThat(response.accessToken()).isEqualTo(newAccessToken);
        assertThat(response.refreshToken()).isEqualTo(newRefreshTokenValue);

        verify(refreshTokenRepository).findByToken(currentRefreshTokenValue);
        verify(jwtProvider).getUserId(currentRefreshTokenValue);
        verify(userRepository).findById(userId);
        verify(refreshTokenRepository).revokeByToken(currentRefreshTokenValue);
        verify(refreshTokenRepository).save(any(RefreshToken.class));

        // 旧Token失効・後続Token発行より先にユーザー行を排他取得していること
        // （同時実行のlogout/loginの一括revokeと直列化するため）
        InOrder inOrder = inOrder(userRepository, refreshTokenRepository);
        inOrder.verify(userRepository).lockForSessionUpdate(userId);
        inOrder.verify(refreshTokenRepository).revokeByToken(currentRefreshTokenValue);
        inOrder.verify(refreshTokenRepository).save(any(RefreshToken.class));
    }

    @Test
    @DisplayName("存在しないRefresh Tokenの場合、AUTH-003例外が発生する")
    void refresh_token_fail_when_token_not_found() {
        // given
        String requestRefreshToken = "not-found-refresh-token";

        when(refreshTokenRepository.findByToken(requestRefreshToken))
                .thenReturn(Optional.empty());

        RefreshTokenRequest request = new RefreshTokenRequest(requestRefreshToken);

        // when & then
        assertThatThrownBy(() -> refreshTokenService.execute(request))
                .isInstanceOf(CustomException.class)
                .satisfies(exception -> {
                    CustomException customException = (CustomException) exception;
                    assertThat(customException.getErrorCode().code())
                            .isEqualTo(AuthErrorCode.INVALID_REFRESH_TOKEN.code());
                });

        verify(refreshTokenRepository).findByToken(requestRefreshToken);
        verify(jwtProvider, never()).getUserId(anyString());
        verify(refreshTokenRepository, never()).revokeByToken(anyString());
        verify(refreshTokenRepository, never()).save(any(RefreshToken.class));
    }

    @Test
    @DisplayName("失効済みRefresh Tokenの場合、AUTH-003例外が発生する")
    void refresh_token_fail_when_token_revoked() {
        // given
        String requestRefreshToken = "revoked-refresh-token";
        LocalDateTime now = LocalDateTime.now();

        RefreshToken revokedToken = new RefreshToken(
                1L,
                1L,
                requestRefreshToken,
                now.plusDays(7),
                true,
                now.minusDays(1),
                null
        );

        when(refreshTokenRepository.findByToken(requestRefreshToken))
                .thenReturn(Optional.of(revokedToken));

        RefreshTokenRequest request = new RefreshTokenRequest(requestRefreshToken);

        // when & then
        assertThatThrownBy(() -> refreshTokenService.execute(request))
                .isInstanceOf(CustomException.class)
                .satisfies(exception -> {
                    CustomException customException = (CustomException) exception;
                    assertThat(customException.getErrorCode().code())
                            .isEqualTo(AuthErrorCode.INVALID_REFRESH_TOKEN.code());
                });

        verify(refreshTokenRepository).findByToken(requestRefreshToken);
        verify(jwtProvider, never()).getUserId(anyString());
        verify(refreshTokenRepository, never()).revokeByToken(anyString());
        verify(refreshTokenRepository, never()).save(any(RefreshToken.class));
    }

    @Test
    @DisplayName("期限切れRefresh Tokenの場合、AUTH-004例外が発生する")
    void refresh_token_fail_when_token_expired() {
        // given
        String requestRefreshToken = "expired-refresh-token";
        LocalDateTime now = LocalDateTime.now();

        RefreshToken expiredToken = new RefreshToken(
                1L,
                1L,
                requestRefreshToken,
                now.minusMinutes(1),
                false,
                now.minusDays(1),
                null
        );

        when(refreshTokenRepository.findByToken(requestRefreshToken))
                .thenReturn(Optional.of(expiredToken));

        RefreshTokenRequest request = new RefreshTokenRequest(requestRefreshToken);

        // when & then
        assertThatThrownBy(() -> refreshTokenService.execute(request))
                .isInstanceOf(CustomException.class)
                .satisfies(exception -> {
                    CustomException customException = (CustomException) exception;
                    assertThat(customException.getErrorCode().code())
                            .isEqualTo(AuthErrorCode.EXPIRED_REFRESH_TOKEN.code());
                });

        verify(refreshTokenRepository).findByToken(requestRefreshToken);
        verify(jwtProvider, never()).getUserId(anyString());
        verify(refreshTokenRepository, never()).revokeByToken(anyString());
        verify(refreshTokenRepository, never()).save(any(RefreshToken.class));
    }

    @Test
    @DisplayName("同時リフレッシュで既に消費されていた場合、失効0件となりAUTH-003例外が発生する")
    void refresh_token_fail_when_already_consumed_concurrently() {
        // given
        Long userId = 1L;
        String requestRefreshToken = "raced-refresh-token";
        LocalDateTime now = LocalDateTime.now();

        RefreshToken currentRefreshToken = new RefreshToken(
                1L,
                userId,
                requestRefreshToken,
                now.plusDays(7),
                false,
                now.minusDays(1),
                null
        );

        User user = new User(
                userId,
                "test@example.com",
                "$2a$encoded-password",
                "hanyeong",
                Role.ROLE_USER,
                UserStatus.ACTIVE,
                now.minusDays(10),
                now.minusDays(1),
                null
        );

        when(refreshTokenRepository.findByToken(requestRefreshToken))
                .thenReturn(Optional.of(currentRefreshToken));
        when(jwtProvider.getUserId(requestRefreshToken))
                .thenReturn(userId);
        when(userRepository.findById(userId))
                .thenReturn(Optional.of(user));
        // 先行トランザクションが同じトークンを消費済み
        when(refreshTokenRepository.revokeByToken(requestRefreshToken))
                .thenReturn(0);

        RefreshTokenRequest request = new RefreshTokenRequest(requestRefreshToken);

        // when & then
        assertThatThrownBy(() -> refreshTokenService.execute(request))
                .isInstanceOf(CustomException.class)
                .satisfies(exception -> {
                    CustomException customException = (CustomException) exception;
                    assertThat(customException.getErrorCode().code())
                            .isEqualTo(AuthErrorCode.INVALID_REFRESH_TOKEN.code());
                });

        verify(refreshTokenRepository).revokeByToken(requestRefreshToken);
        verify(refreshTokenRepository, never()).save(any(RefreshToken.class));
    }

    @Test
    @DisplayName("停止中ユーザーの場合、AUTH-002例外が発生する")
    void refresh_token_fail_when_user_suspended() {
        // given
        Long userId = 1L;
        String requestRefreshToken = "valid-refresh-token";
        LocalDateTime now = LocalDateTime.now();

        RefreshToken currentRefreshToken = new RefreshToken(
                1L,
                userId,
                requestRefreshToken,
                now.plusDays(7),
                false,
                now.minusDays(1),
                null
        );

        User suspendedUser = new User(
                userId,
                "test@example.com",
                "$2a$encoded-password",
                "hanyeong",
                Role.ROLE_USER,
                UserStatus.SUSPENDED,
                now.minusDays(10),
                now.minusDays(1),
                null
        );

        when(refreshTokenRepository.findByToken(requestRefreshToken))
                .thenReturn(Optional.of(currentRefreshToken));
        when(jwtProvider.getUserId(requestRefreshToken))
                .thenReturn(userId);
        when(userRepository.findById(userId))
                .thenReturn(Optional.of(suspendedUser));

        RefreshTokenRequest request = new RefreshTokenRequest(requestRefreshToken);

        // when & then
        assertThatThrownBy(() -> refreshTokenService.execute(request))
                .isInstanceOf(CustomException.class)
                .satisfies(exception -> {
                    CustomException customException = (CustomException) exception;
                    assertThat(customException.getErrorCode().code())
                            .isEqualTo(AuthErrorCode.SUSPENDED_ACCOUNT.code());
                });

        verify(refreshTokenRepository).findByToken(requestRefreshToken);
        verify(jwtProvider).getUserId(requestRefreshToken);
        verify(userRepository).findById(userId);
        verify(refreshTokenRepository, never()).revokeByToken(anyString());
        verify(refreshTokenRepository, never()).save(any(RefreshToken.class));
    }

    @Test
    @DisplayName("有効なRefresh Tokenだがユーザーが存在しない場合、AUTH-001例外が発生し後続Tokenは発行されない")
    void refresh_token_fail_when_user_not_found() {
        // given
        Long userId = 1L;
        String requestRefreshToken = "valid-refresh-token";
        LocalDateTime now = LocalDateTime.now();

        RefreshToken currentRefreshToken = new RefreshToken(
                1L,
                userId,
                requestRefreshToken,
                now.plusDays(7),
                false,
                now.minusDays(1),
                null
        );

        when(refreshTokenRepository.findByToken(requestRefreshToken))
                .thenReturn(Optional.of(currentRefreshToken));
        when(jwtProvider.getUserId(requestRefreshToken))
                .thenReturn(userId);
        when(userRepository.findById(userId))
                .thenReturn(Optional.empty());

        RefreshTokenRequest request = new RefreshTokenRequest(requestRefreshToken);

        // when & then
        assertThatThrownBy(() -> refreshTokenService.execute(request))
                .isInstanceOf(CustomException.class)
                .satisfies(exception -> {
                    CustomException customException = (CustomException) exception;
                    assertThat(customException.getErrorCode().code())
                            .isEqualTo(AuthErrorCode.AUTH_FAILED.code());
                });

        verify(userRepository).findById(userId);
        verify(userRepository, never()).lockForSessionUpdate(anyLong());
        verify(refreshTokenRepository, never()).revokeByToken(anyString());
        verify(refreshTokenRepository, never()).save(any(RefreshToken.class));
        verify(jwtProvider, never()).createRefreshToken(anyLong());
    }

    @Test
    @DisplayName("失効済みでも後続Tokenが未使用なら、後続を失効させて発行し直す（応答が届かなかった場合の再送）")
    void refresh_token_resend_when_replacement_unused() {
        LocalDateTime now = LocalDateTime.now();
        when(refreshTokenRepository.findByToken("previous")).thenReturn(Optional.of(
                new RefreshToken(7L, 1L, "previous", now.plusDays(7), true, now.minusDays(1), null)));
        when(refreshTokenRepository.existsUnusedReplacement(7L)).thenReturn(true);
        when(jwtProvider.getUserId("previous")).thenReturn(1L);
        when(userRepository.findById(1L)).thenReturn(Optional.of(new User(
                1L, "test@example.com", "$2a$encoded-password", "hanyeong", Role.ROLE_USER,
                UserStatus.ACTIVE, now.minusDays(10), now.minusDays(1), null)));
        when(refreshTokenRepository.revokeByToken("previous")).thenReturn(0);
        when(refreshTokenRepository.revokeUnusedReplacement(7L)).thenReturn(1);
        when(jwtProvider.createRefreshToken(1L)).thenReturn("resent");

        assertThat(refreshTokenService.execute(new RefreshTokenRequest("previous")).refreshToken())
                .isEqualTo("resent");

        InOrder inOrder = inOrder(userRepository, refreshTokenRepository);
        inOrder.verify(userRepository).lockForSessionUpdate(1L);
        inOrder.verify(refreshTokenRepository).revokeUnusedReplacement(7L);
        inOrder.verify(refreshTokenRepository).save(argThat(t -> t.getReplacedTokenId().equals(7L)));
    }
}
