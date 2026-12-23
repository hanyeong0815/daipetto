package koh.portfolio.springapi.infrastructure.persistence.user;

import koh.portfolio.springapi.domain.user.exception.UserErrorCode;
import koh.portfolio.springapi.domain.user.model.Role;
import koh.portfolio.springapi.domain.user.model.User;
import koh.portfolio.springapi.domain.user.model.UserStatus;
import koh.portfolio.springapi.domain.user.port.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Repository;

import java.sql.SQLException;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Locale;
import java.util.Optional;

@Repository
@RequiredArgsConstructor
public class UserPersistenceAdapter implements UserRepository {
    private final UserJpaRepository userJpaRepository;
    private final UserMapper userMapper;

    @Override
    public boolean existsByEmail(String email) {
        return userJpaRepository.existsByEmail(email);
    }

    @Override
    public User save(User user) {
        try {
            return userMapper.toDomain(userJpaRepository.save(userMapper.toEntity(user)));
        } catch (DataIntegrityViolationException e) {
            // 事前の存在確認を同時にすり抜けた登録は、一意制約で負けた側をUSER-001にする
            if (user.getId() == null && isDuplicateEmail(e)) {
                throw UserErrorCode.EMAIL_ALREADY_USED.defaultException();
            }
            throw e;
        }
    }

    // 23505 = unique_violation。PostgreSQL は制約名（V1 の users_email_key）、H2 は列名 "(email" で判定する
    private boolean isDuplicateEmail(DataIntegrityViolationException e) {
        if (!(e.getMostSpecificCause() instanceof SQLException cause) || !"23505".equals(cause.getSQLState())) {
            return false;
        }
        String message = cause.getMessage().toLowerCase(Locale.ROOT);
        return message.contains("users_email_key") || message.contains("(email");
    }

    @Override
    public Optional<User> findByEmail(String email) {
        return userJpaRepository.findByEmail(email)
                .map(userMapper::toDomain);
    }

    @Override
    public Optional<User> findById(Long id) {
        return userJpaRepository.findById(id)
                .map(userMapper::toDomain);
    }

    @Override
    public void lockForSessionUpdate(Long userId) {
        userJpaRepository.findByIdForUpdate(userId);
    }

    @Override
    public UserStatus findStatusById(Long id) {
        return userJpaRepository.findStatusById(id).orElse(null);
    }

    @Override
    public List<User> search(String keyword, Role role, UserStatus status, int page, int size) {
        return userJpaRepository.search(keyword, role, status, PageRequest.of(page, size)).stream()
                .map(userMapper::toDomain)
                .toList();
    }

    @Override
    public long count(String keyword, Role role, UserStatus status) {
        return userJpaRepository.countBySearch(keyword, role, status);
    }

    @Override
    public boolean updateStatus(Long id, UserStatus status, LocalDateTime updatedAt) {
        return userJpaRepository.updateStatus(id, status, updatedAt) == 1;
    }

    @Override
    public boolean updateRole(Long id, Role role, LocalDateTime updatedAt) {
        return userJpaRepository.updateRole(id, role, updatedAt) == 1;
    }

    @Override
    public boolean withdraw(Long id, String email, String password, String nickname, LocalDateTime withdrawnAt) {
        return userJpaRepository.withdraw(id, email, password, nickname, withdrawnAt) == 1;
    }
}
