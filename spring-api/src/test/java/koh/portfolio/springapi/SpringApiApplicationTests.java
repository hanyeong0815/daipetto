package koh.portfolio.springapi;

import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;

import static org.assertj.core.api.Assertions.assertThat;

@ActiveProfiles("test")
@SpringBootTest
class SpringApiApplicationTests {

    @Test
    void contextLoads() {
    }

    @Test
    @DisplayName("ログイン・再発行の回数制限の既定値は docs/09 §12-1 と同じ")
    void auth_rate_limit_defaults(
            @Value("${auth-rate-limit.per-account}") int perAccount,
            @Value("${auth-rate-limit.per-ip}") int perIp
    ) {
        assertThat(perAccount).isEqualTo(5);
        assertThat(perIp).isEqualTo(30);
    }

}
