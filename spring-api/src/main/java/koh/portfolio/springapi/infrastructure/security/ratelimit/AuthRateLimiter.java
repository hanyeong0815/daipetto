package koh.portfolio.springapi.infrastructure.security.ratelimit;

import koh.portfolio.springapi.common.exception.Preconditions;
import koh.portfolio.springapi.domain.auth.exception.AuthErrorCode;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.Clock;
import java.util.HashMap;
import java.util.Locale;
import java.util.Map;

// 会員登録・ログイン・Token再発行の回数制限（docs/09 §12-1）。携帯回線では多数の利用者が同じIPを共有するため、
// 厳しい制限は「IP + メールアドレス」に、IP全体には緩い制限をかける。メールアドレスだけで数えると、
// 他人が本人のログインを止められるので行わない
// ponytail: プロセス内の1分固定枠。枠の境目では最大2倍まで通る。複数台構成にするときは Redis 等へ移す
@Component
public class AuthRateLimiter {
    private final int perAccount;
    private final int perIp;
    private final Clock clock;
    private final Map<String, Integer> counts = new HashMap<>();
    private long currentMinute;

    @Autowired
    public AuthRateLimiter(
            @Value("${auth-rate-limit.per-account}") int perAccount,
            @Value("${auth-rate-limit.per-ip}") int perIp
    ) {
        this(perAccount, perIp, Clock.systemUTC());
    }

    AuthRateLimiter(int perAccount, int perIp, Clock clock) {
        this.perAccount = perAccount;
        this.perIp = perIp;
        this.clock = clock;
    }

    public void checkLogin(String ip, String email) {
        checkIp(ip);
        check("login " + client(ip) + " " + email.toLowerCase(Locale.ROOT), perAccount);
    }

    // 登録ごとに違うメールアドレスを使えるため、IPだけで数える
    public void checkRegister(String ip) {
        checkIp(ip);
        check("register " + client(ip), perAccount);
    }

    public void checkRefresh(String ip) {
        checkIp(ip);
    }

    // 退会時のパスワード確認。本人の認証済みリクエストなのでユーザーIDだけで数え、IP全体には含めない
    public void checkPasswordConfirmation(Long userId) {
        check("password " + userId, perAccount);
    }

    private void checkIp(String ip) {
        check("ip " + client(ip), perIp);
    }

    private synchronized void check(String key, int limit) {
        clearExpired();
        Preconditions.validate(counts.merge(key, 1, Integer::sum) <= limit, AuthErrorCode.TOO_MANY_REQUESTS);
    }

    // 次の要求が無くても、IPとメールアドレスをメモリに残さない（プライバシーポリシーの「2分以内」）
    @Scheduled(fixedRate = 60_000)
    synchronized void clearExpired() {
        long minute = clock.millis() / 60_000;
        if (minute != currentMinute) {
            currentMinute = minute;
            counts.clear();
        }
    }

    // IPv6 は1契約に /64 が割り当てられるため、先頭64ビットで数える（Tomcat は省略なしの8区切りで返す）
    private static String client(String ip) {
        String[] groups = ip.split(":");
        return groups.length == 8 ? String.join(":", groups[0], groups[1], groups[2], groups[3]) : ip;
    }
}
