package koh.portfolio.springapi.application.user.service;

import koh.portfolio.springapi.application.user.usecase.WithdrawUserUseCase;
import koh.portfolio.springapi.common.exception.Preconditions;
import koh.portfolio.springapi.domain.auth.port.RefreshTokenRepository;
import koh.portfolio.springapi.domain.healthrecord.port.HealthRecordRepository;
import koh.portfolio.springapi.domain.notification.port.NotificationRepository;
import koh.portfolio.springapi.domain.pet.port.PetRepository;
import koh.portfolio.springapi.domain.user.exception.UserErrorCode;
import koh.portfolio.springapi.domain.user.model.Role;
import koh.portfolio.springapi.domain.user.model.User;
import koh.portfolio.springapi.domain.user.port.UserRepository;
import koh.portfolio.springapi.domain.vaccination.port.VaccinationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;
import java.util.UUID;

@Service
@RequiredArgsConstructor
public class WithdrawUserService implements WithdrawUserUseCase {
    static final String WITHDRAWN_NICKNAME = "退会済みユーザー";
    static final String WITHDRAWN_PET_NAME = "退会済み";

    private final UserRepository userRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final NotificationRepository notificationRepository;
    private final PetRepository petRepository;
    private final HealthRecordRepository healthRecordRepository;
    private final VaccinationRepository vaccinationRepository;
    private final PasswordEncoder passwordEncoder;

    @Override
    @Transactional
    public void execute(Long userId, String password) {
        // ログイン・再発行・ペット登録・リマインダーと直列化する
        userRepository.lockForSessionUpdate(userId);

        // このトランザクションは排他取得より前にユーザーを読まないため、排他取得後の状態・権限が得られる。
        // 権限変更は同じ行のUPDATEなので、ここから先は退会の確定を待つ
        User user = userRepository.findById(userId)
                .filter(found -> found.getDeletedAt() == null)
                .orElseThrow(UserErrorCode.NO_SUCH_USER::defaultException);

        Preconditions.validate(passwordEncoder.matches(password, user.getPassword()), UserErrorCode.WRONG_PASSWORD);
        Preconditions.validate(user.getRole() != Role.ROLE_SYSTEM_ADMIN, UserErrorCode.ADMIN_CANNOT_WITHDRAW);

        LocalDateTime now = LocalDateTime.now();

        vaccinationRepository.cancelAllScheduledByUserId(userId, now);
        vaccinationRepository.eraseVaccineNamesByUserId(userId, now);
        healthRecordRepository.eraseFreeTextByUserId(userId, now);
        petRepository.anonymizeAllByUserId(userId, WITHDRAWN_PET_NAME, now);
        notificationRepository.deleteAllByUserId(userId);
        refreshTokenRepository.deleteAllByUserId(userId);

        // パスワードは捨てる乱数のハッシュにし、どの入力にも一致させない
        Preconditions.validate(
                userRepository.withdraw(
                        userId,
                        "withdrawn-" + UUID.randomUUID() + "@withdrawn.invalid",
                        passwordEncoder.encode(UUID.randomUUID().toString()),
                        WITHDRAWN_NICKNAME,
                        now
                ),
                UserErrorCode.NO_SUCH_USER
        );
    }
}
