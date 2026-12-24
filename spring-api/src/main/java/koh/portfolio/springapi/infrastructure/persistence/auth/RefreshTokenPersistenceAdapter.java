package koh.portfolio.springapi.infrastructure.persistence.auth;

import koh.portfolio.springapi.domain.auth.model.RefreshToken;
import koh.portfolio.springapi.domain.auth.port.RefreshTokenRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Repository;

import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.util.HexFormat;
import java.util.Optional;

@Repository
@RequiredArgsConstructor
public class RefreshTokenPersistenceAdapter implements RefreshTokenRepository {
    private final RefreshTokenJpaRepository refreshTokenJpaRepository;
    private final RefreshTokenMapper refreshTokenMapper;

    @Override
    public RefreshToken save(RefreshToken refreshToken) {
        RefreshTokenEntity savedEntity = refreshTokenJpaRepository.save(refreshTokenMapper.toEntity(new RefreshToken(
                refreshToken.getId(),
                refreshToken.getUserId(),
                hash(refreshToken.getToken()),
                refreshToken.getExpiresAt(),
                refreshToken.isRevoked(),
                refreshToken.getCreatedAt(),
                refreshToken.getReplacedTokenId()
        )));

        return refreshTokenMapper.toDomain(savedEntity);
    }

    @Override
    public Optional<RefreshToken> findByToken(String token) {
        return refreshTokenJpaRepository.findByToken(hash(token))
                .map(refreshTokenMapper::toDomain);
    }

    @Override
    public int revokeAllByUserId(Long userId) {
        return refreshTokenJpaRepository.revokeAllActiveTokensByUserId(userId);
    }

    @Override
    public int revokeByToken(String token) {
        return refreshTokenJpaRepository.revokeByToken(hash(token));
    }

    @Override
    public boolean existsUnusedReplacement(Long tokenId) {
        return refreshTokenJpaRepository.existsByReplacedTokenIdAndRevokedFalse(tokenId);
    }

    @Override
    public int revokeUnusedReplacement(Long tokenId) {
        return refreshTokenJpaRepository.revokeByReplacedTokenId(tokenId);
    }

    // DBの内容が漏れても使えないよう、SHA-256（hex）だけを保存する（docs/09 §3-3）。
    // Tokenは署名付きの推測できない値なので、パスワードのようなソルトや低速なハッシュは要らない。V17の変換と同じ形式
    static String hash(String token) {
        try {
            byte[] digest = MessageDigest.getInstance("SHA-256").digest(token.getBytes(StandardCharsets.UTF_8));
            return HexFormat.of().formatHex(digest);
        } catch (NoSuchAlgorithmException e) {
            throw new IllegalStateException(e);
        }
    }

    @Override
    public void deleteAllByUserId(Long userId) {
        refreshTokenJpaRepository.deleteAllByUserId(userId);
    }
}
