package koh.portfolio.springapi.infrastructure.persistence.auth;

import koh.portfolio.springapi.domain.auth.model.RefreshToken;
import koh.portfolio.springapi.domain.auth.port.RefreshTokenRepository;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.context.annotation.Import;
import org.springframework.test.context.ActiveProfiles;

import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;

@DataJpaTest
@ActiveProfiles("test")
@Import({
        RefreshTokenPersistenceAdapter.class,
        RefreshTokenMapperImpl.class
})
class RefreshTokenPersistenceAdapterTest {

    @Autowired
    private RefreshTokenRepository refreshTokenRepository;

    @Autowired
    private RefreshTokenJpaRepository refreshTokenJpaRepository;

    @Test
    @DisplayName("ユーザーの有効なRefresh Tokenをすべて失効状態に更新する")
    void revoke_all_active_tokens_by_user_id() {
        // given
        Long userId = 1L;
        LocalDateTime now = LocalDateTime.now();

        refreshTokenJpaRepository.save(RefreshTokenEntity.builder()
                .userId(userId)
                .token(RefreshTokenPersistenceAdapter.hash("token-1"))
                .expiresAt(now.plusDays(14))
                .revoked(false)
                .createdAt(now)
                .build());

        refreshTokenJpaRepository.save(RefreshTokenEntity.builder()
                .userId(userId)
                .token(RefreshTokenPersistenceAdapter.hash("token-2"))
                .expiresAt(now.plusDays(14))
                .revoked(false)
                .createdAt(now)
                .build());

        refreshTokenJpaRepository.save(RefreshTokenEntity.builder()
                .userId(999L)
                .token(RefreshTokenPersistenceAdapter.hash("other-user-token"))
                .expiresAt(now.plusDays(14))
                .revoked(false)
                .createdAt(now)
                .build());

        // when
        refreshTokenRepository.revokeAllByUserId(userId);

        // then
        assertThat(refreshTokenJpaRepository.findByToken(RefreshTokenPersistenceAdapter.hash("token-1")))
                .get()
                .extracting(RefreshTokenEntity::isRevoked)
                .isEqualTo(true);

        assertThat(refreshTokenJpaRepository.findByToken(RefreshTokenPersistenceAdapter.hash("token-2")))
                .get()
                .extracting(RefreshTokenEntity::isRevoked)
                .isEqualTo(true);

        assertThat(refreshTokenJpaRepository.findByToken(RefreshTokenPersistenceAdapter.hash("other-user-token")))
                .get()
                .extracting(RefreshTokenEntity::isRevoked)
                .isEqualTo(false);
    }

    @Test
    @DisplayName("Refresh TokenはSHA-256だけを保存し、元の値で検索できる")
    void save_refresh_token() {
        // given
        LocalDateTime expiresAt = LocalDateTime.now().plusDays(14);

        RefreshToken refreshToken = RefreshToken.issue(
                1L,
                "refresh-token",
                expiresAt,
                null
        );

        // when
        RefreshToken savedRefreshToken = refreshTokenRepository.save(refreshToken);

        // then
        assertThat(savedRefreshToken.getId()).isNotNull();
        assertThat(savedRefreshToken.getUserId()).isEqualTo(1L);
        // SHA-256("refresh-token")。平文は保存しない
        assertThat(savedRefreshToken.getToken())
                .isEqualTo("0eb17643d4e9261163783a420859c92c7d212fa9624106a12b510afbec266120");
        assertThat(refreshTokenRepository.findByToken("refresh-token")).isPresent();
        assertThat(savedRefreshToken.isRevoked()).isFalse();
    }

    @Test
    @DisplayName("指定したRefresh Tokenのみ失効状態に更新する")
    void revoke_by_token() {
        // given
        Long userId = 1L;
        LocalDateTime now = LocalDateTime.now();

        refreshTokenJpaRepository.save(RefreshTokenEntity.builder()
                .userId(userId)
                .token(RefreshTokenPersistenceAdapter.hash("target-token"))
                .expiresAt(now.plusDays(14))
                .revoked(false)
                .createdAt(now)
                .build());

        refreshTokenJpaRepository.save(RefreshTokenEntity.builder()
                .userId(userId)
                .token(RefreshTokenPersistenceAdapter.hash("other-token"))
                .expiresAt(now.plusDays(14))
                .revoked(false)
                .createdAt(now)
                .build());

        // when
        int revokedCount = refreshTokenRepository.revokeByToken("target-token");

        // then
        assertThat(revokedCount).isEqualTo(1);

        assertThat(refreshTokenJpaRepository.findByToken(RefreshTokenPersistenceAdapter.hash("target-token")))
                .get()
                .extracting(RefreshTokenEntity::isRevoked)
                .isEqualTo(true);

        assertThat(refreshTokenJpaRepository.findByToken(RefreshTokenPersistenceAdapter.hash("other-token")))
                .get()
                .extracting(RefreshTokenEntity::isRevoked)
                .isEqualTo(false);
    }

    @Test
    @DisplayName("既に失効済みのRefresh Tokenを再度失効させると0件を返却する（rotationの単一消費）")
    void revoke_by_token_returns_zero_when_already_revoked() {
        // given
        LocalDateTime now = LocalDateTime.now();

        refreshTokenJpaRepository.save(RefreshTokenEntity.builder()
                .userId(1L)
                .token(RefreshTokenPersistenceAdapter.hash("rotation-token"))
                .expiresAt(now.plusDays(14))
                .revoked(false)
                .createdAt(now)
                .build());

        // when
        int firstCall = refreshTokenRepository.revokeByToken("rotation-token");
        int secondCall = refreshTokenRepository.revokeByToken("rotation-token");

        // then
        assertThat(firstCall).isEqualTo(1);
        assertThat(secondCall).isZero();
    }

    @Test
    @DisplayName("代わりに発行したTokenは、使われる（失効する）までだけ再送の対象になる")
    void unused_replacement() {
        LocalDateTime expiresAt = LocalDateTime.now().plusDays(14);
        Long previousId = refreshTokenRepository.save(RefreshToken.issue(1L, "previous", expiresAt, null)).getId();
        assertThat(refreshTokenRepository.existsUnusedReplacement(previousId)).isFalse();

        refreshTokenRepository.save(RefreshToken.issue(1L, "next", expiresAt, previousId));
        assertThat(refreshTokenRepository.existsUnusedReplacement(previousId)).isTrue();

        assertThat(refreshTokenRepository.revokeUnusedReplacement(previousId)).isEqualTo(1);
        assertThat(refreshTokenRepository.findByToken("next")).get().extracting(RefreshToken::isRevoked).isEqualTo(true);
        assertThat(refreshTokenRepository.existsUnusedReplacement(previousId)).isFalse();
        assertThat(refreshTokenRepository.revokeUnusedReplacement(previousId)).isZero();
    }
}
