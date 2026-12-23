package koh.portfolio.springapi.infrastructure.security.ratelimit;

import koh.portfolio.springapi.domain.auth.exception.AuthErrorCode;
import koh.portfolio.springapi.domain.auth.exception.AuthException;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mockito.Mockito;

import java.time.Clock;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatCode;
import static org.assertj.core.api.Assertions.catchThrowableOfType;
import static org.mockito.Mockito.when;

class AuthRateLimiterTest {
    private final Clock clock = Mockito.mock(Clock.class);
    private final AuthRateLimiter limiter = new AuthRateLimiter(2, 4, clock);

    @Test
    @DisplayName("同じIP・メールアドレスのログインは上限を超えると AUTH-007、大文字小文字は区別しない")
    void login_is_limited_per_ip_and_email() {
        limiter.checkLogin("10.0.0.1", "a@example.com");
        limiter.checkLogin("10.0.0.1", "A@example.com");

        assertLimited(() -> limiter.checkLogin("10.0.0.1", "a@example.com"));
        assertAllowed(() -> limiter.checkLogin("10.0.0.1", "b@example.com"));
        assertAllowed(() -> limiter.checkLogin("10.0.0.2", "a@example.com"));
    }

    @Test
    @DisplayName("メールアドレスを変えても、ログインと再発行の合計がIPの上限を超えると AUTH-007")
    void ip_total_is_limited() {
        for (int i = 0; i < 3; i++) {
            limiter.checkLogin("10.0.0.1", i + "@example.com");
        }
        limiter.checkRefresh("10.0.0.1");

        assertLimited(() -> limiter.checkRefresh("10.0.0.1"));
        assertLimited(() -> limiter.checkLogin("10.0.0.1", "new@example.com"));
        assertAllowed(() -> limiter.checkRefresh("10.0.0.2"));
    }

    @Test
    @DisplayName("次の1分で制限が解ける")
    void limit_resets_every_minute() {
        for (int i = 0; i < 4; i++) {
            limiter.checkRefresh("10.0.0.1");
        }
        assertLimited(() -> limiter.checkRefresh("10.0.0.1"));

        when(clock.millis()).thenReturn(59_999L);
        assertLimited(() -> limiter.checkRefresh("10.0.0.1"));

        when(clock.millis()).thenReturn(60_000L);

        assertAllowed(() -> limiter.checkRefresh("10.0.0.1"));
    }

    @Test
    @DisplayName("IPv6は同じ /64 をまとめて数える")
    void ipv6_is_limited_per_prefix() {
        for (int i = 0; i < 4; i++) {
            limiter.checkRefresh("2001:db8:0:1:0:0:0:" + i);
        }

        assertLimited(() -> limiter.checkRefresh("2001:db8:0:1:ffff:0:0:9"));
        assertAllowed(() -> limiter.checkRefresh("2001:db8:0:2:0:0:0:1"));
    }

    @Test
    @DisplayName("IPv6のログインも、同じ /64 とメールアドレスの組で数える")
    void ipv6_login_is_limited_per_prefix() {
        limiter.checkLogin("2001:db8:0:1:0:0:0:1", "a@example.com");
        limiter.checkLogin("2001:db8:0:1:0:0:0:2", "a@example.com");

        assertLimited(() -> limiter.checkLogin("2001:db8:0:1:0:0:0:3", "a@example.com"));
    }

    private static void assertAllowed(org.assertj.core.api.ThrowableAssert.ThrowingCallable call) {
        assertThatCode(call).doesNotThrowAnyException();
    }

    private static void assertLimited(org.assertj.core.api.ThrowableAssert.ThrowingCallable call) {
        AuthException exception = catchThrowableOfType(AuthException.class, call);
        assertThat(exception.getErrorCode()).isEqualTo(AuthErrorCode.TOO_MANY_REQUESTS);
    }

    @Test
    @DisplayName("退会のパスワード確認はユーザーIDごとに数え、IPの上限には含めない")
    void password_confirmation_is_limited_per_user() {
        limiter.checkPasswordConfirmation(1L);
        limiter.checkPasswordConfirmation(1L);

        assertLimited(() -> limiter.checkPasswordConfirmation(1L));
        for (long userId = 2; userId <= 10; userId++) {
            long id = userId;
            assertAllowed(() -> limiter.checkPasswordConfirmation(id));
        }
        assertAllowed(() -> limiter.checkRefresh("10.0.0.1"));
    }
}
