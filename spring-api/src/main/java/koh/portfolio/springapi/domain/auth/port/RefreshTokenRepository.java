package koh.portfolio.springapi.domain.auth.port;

import koh.portfolio.springapi.domain.auth.model.RefreshToken;

import java.util.Optional;

public interface RefreshTokenRepository {
    RefreshToken save(RefreshToken refreshToken);
    Optional<RefreshToken> findByToken(String token);
    int revokeAllByUserId(Long userId);
    // 失効できた件数を返す。Refresh Token rotation の単一消費を保証するために呼び出し側で1件を要求する
    int revokeByToken(String token);

    // tokenIdの代わりに発行され、まだ使われていない（失効していない）Tokenの有無と、その失効
    boolean existsUnusedReplacement(Long tokenId);
    int revokeUnusedReplacement(Long tokenId);

    // 退会したユーザーのTokenは残さず削除する
    void deleteAllByUserId(Long userId);
}
