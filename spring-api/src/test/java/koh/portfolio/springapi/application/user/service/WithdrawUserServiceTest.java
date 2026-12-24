package koh.portfolio.springapi.application.user.service;

import jakarta.persistence.EntityManager;
import koh.portfolio.springapi.common.exception.CustomException;
import koh.portfolio.springapi.domain.auth.model.RefreshToken;
import koh.portfolio.springapi.domain.auth.port.RefreshTokenRepository;
import koh.portfolio.springapi.domain.healthrecord.model.HealthRecord;
import koh.portfolio.springapi.domain.healthrecord.port.HealthRecordRepository;
import koh.portfolio.springapi.domain.notification.model.Notification;
import koh.portfolio.springapi.domain.notification.port.NotificationRepository;
import koh.portfolio.springapi.domain.pet.model.Pet;
import koh.portfolio.springapi.domain.pet.model.PetGender;
import koh.portfolio.springapi.domain.pet.model.PetType;
import koh.portfolio.springapi.domain.pet.port.PetRepository;
import koh.portfolio.springapi.domain.user.model.Role;
import koh.portfolio.springapi.domain.user.model.User;
import koh.portfolio.springapi.domain.user.port.UserRepository;
import koh.portfolio.springapi.domain.vaccination.model.Vaccination;
import koh.portfolio.springapi.domain.vaccination.model.VaccinationStatus;
import koh.portfolio.springapi.domain.vaccination.port.VaccinationRepository;
import koh.portfolio.springapi.infrastructure.persistence.auth.RefreshTokenMapperImpl;
import koh.portfolio.springapi.infrastructure.persistence.auth.RefreshTokenPersistenceAdapter;
import koh.portfolio.springapi.infrastructure.persistence.healthrecord.HealthRecordEntity;
import koh.portfolio.springapi.infrastructure.persistence.healthrecord.HealthRecordMapperImpl;
import koh.portfolio.springapi.infrastructure.persistence.healthrecord.HealthRecordPersistenceAdapter;
import koh.portfolio.springapi.infrastructure.persistence.notification.NotificationMapperImpl;
import koh.portfolio.springapi.infrastructure.persistence.notification.NotificationPersistenceAdapter;
import koh.portfolio.springapi.infrastructure.persistence.pet.PetEntity;
import koh.portfolio.springapi.infrastructure.persistence.pet.PetMapperImpl;
import koh.portfolio.springapi.infrastructure.persistence.pet.PetPersistenceAdapter;
import koh.portfolio.springapi.infrastructure.persistence.user.UserEntity;
import koh.portfolio.springapi.infrastructure.persistence.user.UserMapperImpl;
import koh.portfolio.springapi.infrastructure.persistence.user.UserPersistenceAdapter;
import koh.portfolio.springapi.infrastructure.persistence.vaccination.VaccinationEntity;
import koh.portfolio.springapi.infrastructure.persistence.vaccination.VaccinationMapperImpl;
import koh.portfolio.springapi.infrastructure.persistence.vaccination.VaccinationPersistenceAdapter;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.data.jpa.test.autoconfigure.DataJpaTest;
import org.springframework.boot.test.context.TestConfiguration;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Import;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.test.context.ActiveProfiles;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

// H2 上で実際の更新クエリを通す。PostgreSQL の挙動と同時実行はここでは確認しない
@DataJpaTest
@ActiveProfiles("test")
@Import({
        WithdrawUserService.class, WithdrawUserServiceTest.Encoder.class,
        UserPersistenceAdapter.class, UserMapperImpl.class,
        RefreshTokenPersistenceAdapter.class, RefreshTokenMapperImpl.class,
        NotificationPersistenceAdapter.class, NotificationMapperImpl.class,
        PetPersistenceAdapter.class, PetMapperImpl.class,
        HealthRecordPersistenceAdapter.class, HealthRecordMapperImpl.class,
        VaccinationPersistenceAdapter.class, VaccinationMapperImpl.class
})
class WithdrawUserServiceTest {

    @TestConfiguration
    static class Encoder {
        @Bean
        PasswordEncoder passwordEncoder() {
            return new BCryptPasswordEncoder(4);
        }
    }

    @Autowired private WithdrawUserService service;
    @Autowired private UserRepository users;
    @Autowired private RefreshTokenRepository tokens;
    @Autowired private NotificationRepository notifications;
    @Autowired private PetRepository pets;
    @Autowired private HealthRecordRepository records;
    @Autowired private VaccinationRepository vaccinations;
    @Autowired private PasswordEncoder encoder;
    @Autowired private EntityManager em;

    private record Data(Long userId, Long petId, Long deletedPetId, Long recordId, Long deletedRecordId,
                        Long scheduledId, Long completedId) {}

    private Data data(String email, Role role) {
        LocalDateTime past = LocalDateTime.of(2026, 1, 1, 0, 0);
        User registered = User.register(email, encoder.encode("password123"), "nick");
        Long userId = users.save(new User(null, email, registered.getPassword(), "nick", role,
                registered.getStatus(), past, past, null)).getId();
        Long petId = pets.save(pet(userId, null)).getId();
        Long deletedPetId = pets.save(pet(userId, past)).getId();
        Long recordId = records.save(record(petId, null)).getId();
        Long deletedRecordId = records.save(record(deletedPetId, past)).getId();
        Long scheduledId = vaccinations.save(Vaccination.create(petId, "混合ワクチン", LocalDate.of(2026, 10, 10))).getId();
        Long completedId = vaccinations.save(
                Vaccination.create(petId, "狂犬病", LocalDate.of(2026, 10, 1)).complete(LocalDate.of(2026, 10, 1))).getId();
        notifications.save(Notification.forVaccination(userId, scheduledId, "Momo"));
        tokens.save(RefreshToken.issue(userId, "token-" + email, LocalDateTime.now().plusDays(1), null));
        return new Data(userId, petId, deletedPetId, recordId, deletedRecordId, scheduledId, completedId);
    }

    private static Pet pet(Long userId, LocalDateTime deletedAt) {
        LocalDateTime now = LocalDateTime.of(2026, 1, 1, 0, 0);
        return new Pet(null, userId, "Momo", PetType.CAT, null, PetGender.FEMALE, new BigDecimal("4.50"),
                "Fold", true, "123456789012345", now, now, deletedAt);
    }

    private static HealthRecord record(Long petId, LocalDateTime deletedAt) {
        LocalDateTime now = LocalDateTime.of(2026, 1, 1, 0, 0);
        return new HealthRecord(null, petId, new BigDecimal("4.50"), "cough", "memo", LocalDate.of(2026, 1, 1),
                now, now, deletedAt);
    }

    private <T> T reload(Class<T> type, Long id) {
        em.clear();
        return em.find(type, id);
    }

    @Test
    @DisplayName("退会すると、論理削除済みを含む本人の行だけが匿名化・削除される（W-01）")
    void withdraw_anonymizes_only_own_rows() {
        Data own = data("own@example.com", Role.ROLE_USER);
        Data other = data("other@example.com", Role.ROLE_USER);

        service.execute(own.userId(), "password123");

        UserEntity user = reload(UserEntity.class, own.userId());
        assertThat(user.getEmail()).matches("withdrawn-[0-9a-f-]{36}@withdrawn\\.invalid");
        assertThat(user.getNickname()).isEqualTo("退会済みユーザー");
        assertThat(encoder.matches("password123", user.getPassword())).isFalse();
        assertThat(user.getDeletedAt()).isNotNull().isEqualTo(user.getUpdatedAt());
        assertThat(users.findStatusById(own.userId())).isNull();
        assertThat(users.existsByEmail("own@example.com")).isFalse();
        assertThat(users.search(null, null, null, 0, 10)).extracting(User::getId).containsExactly(other.userId());

        for (Long petId : new Long[]{own.petId(), own.deletedPetId()}) {
            PetEntity pet = reload(PetEntity.class, petId);
            assertThat(pet.getName()).isEqualTo("退会済み");
            assertThat(pet.getMicrochipNumber()).isNull();
            assertThat(pet.getDeletedAt()).isNotNull();
            assertThat(pet.getBreed()).isNull();
        }
        // 削除済みペットの削除日時は変えない
        assertThat(reload(PetEntity.class, own.deletedPetId()).getDeletedAt())
                .isEqualTo(LocalDateTime.of(2026, 1, 1, 0, 0));

        for (Long recordId : new Long[]{own.recordId(), own.deletedRecordId()}) {
            HealthRecordEntity record = reload(HealthRecordEntity.class, recordId);
            assertThat(record.getMemo()).isNull();
            assertThat(record.getSymptom()).isNull();
            assertThat(record.getWeight()).isEqualByComparingTo("4.50");
        }

        assertThat(reload(VaccinationEntity.class, own.scheduledId()).getStatus()).isEqualTo(VaccinationStatus.CANCELLED);
        for (Long id : new Long[]{own.scheduledId(), own.completedId()}) {
            assertThat(reload(VaccinationEntity.class, id).getVaccineName()).isEqualTo("削除済み");
        }
        assertThat(reload(VaccinationEntity.class, own.completedId()).getStatus()).isEqualTo(VaccinationStatus.COMPLETED);
        assertThat(notifications.findAllByUserId(own.userId())).isEmpty();
        assertThat(tokens.findByToken("token-own@example.com")).isEmpty();

        assertThat(reload(UserEntity.class, other.userId()).getEmail()).isEqualTo("other@example.com");
        assertThat(reload(PetEntity.class, other.petId()).getName()).isEqualTo("Momo");
        assertThat(reload(PetEntity.class, other.petId()).getBreed()).isEqualTo("Fold");
        assertThat(reload(VaccinationEntity.class, other.scheduledId()).getVaccineName()).isEqualTo("混合ワクチン");
        assertThat(reload(HealthRecordEntity.class, other.recordId()).getMemo()).isEqualTo("memo");
        assertThat(reload(VaccinationEntity.class, other.scheduledId()).getStatus()).isEqualTo(VaccinationStatus.SCHEDULED);
        assertThat(notifications.findAllByUserId(other.userId())).hasSize(1);
        assertThat(tokens.findByToken("token-other@example.com")).isPresent();

        // 二重実行
        assertCode(() -> service.execute(own.userId(), "password123"), "USER-003");
    }

    @Test
    @DisplayName("パスワード違いはUSER-006、管理者はUSER-007で、何も変わらない（W-02, W-03）")
    void withdraw_rejected_changes_nothing() {
        Data user = data("user@example.com", Role.ROLE_USER);
        Data admin = data("admin@example.com", Role.ROLE_SYSTEM_ADMIN);

        assertCode(() -> service.execute(user.userId(), "wrong"), "USER-006");
        assertCode(() -> service.execute(admin.userId(), "password123"), "USER-007");

        for (Data d : new Data[]{user, admin}) {
            assertThat(reload(UserEntity.class, d.userId()).getDeletedAt()).isNull();
            assertThat(reload(PetEntity.class, d.petId()).getName()).isEqualTo("Momo");
            assertThat(reload(VaccinationEntity.class, d.scheduledId()).getStatus()).isEqualTo(VaccinationStatus.SCHEDULED);
            assertThat(notifications.findAllByUserId(d.userId())).hasSize(1);
        }
    }

    private static void assertCode(org.assertj.core.api.ThrowableAssert.ThrowingCallable call, String code) {
        assertThatThrownBy(call).isInstanceOfSatisfying(CustomException.class,
                e -> assertThat(e.getErrorCode().code()).isEqualTo(code));
    }
}
