package koh.portfolio.springapi.application.pet.service;

import jakarta.persistence.EntityManager;
import koh.portfolio.springapi.application.healthrecord.service.DeleteHealthRecordService;
import koh.portfolio.springapi.application.vaccination.service.DeleteVaccinationService;
import koh.portfolio.springapi.domain.notification.model.NotificationType;
import koh.portfolio.springapi.domain.pet.model.PetGender;
import koh.portfolio.springapi.domain.pet.model.PetType;
import koh.portfolio.springapi.domain.user.model.Role;
import koh.portfolio.springapi.domain.user.model.UserStatus;
import koh.portfolio.springapi.domain.vaccination.model.VaccinationStatus;
import koh.portfolio.springapi.infrastructure.persistence.healthrecord.HealthRecordEntity;
import koh.portfolio.springapi.infrastructure.persistence.healthrecord.HealthRecordMapperImpl;
import koh.portfolio.springapi.infrastructure.persistence.healthrecord.HealthRecordPersistenceAdapter;
import koh.portfolio.springapi.infrastructure.persistence.notification.NotificationEntity;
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
import org.springframework.context.annotation.Import;
import org.springframework.core.io.ClassPathResource;
import org.springframework.jdbc.datasource.DataSourceUtils;
import org.springframework.jdbc.datasource.init.ScriptUtils;
import org.springframework.core.io.support.EncodedResource;
import org.springframework.test.context.ActiveProfiles;

import javax.sql.DataSource;
import java.time.LocalDate;
import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;

// H2 上で実際の更新クエリと V18 を通す。PostgreSQL の挙動と同時実行はここでは確認しない
@DataJpaTest
@ActiveProfiles("test")
@Import({
        DeletePetService.class, DeleteHealthRecordService.class, DeleteVaccinationService.class,
        UserPersistenceAdapter.class, UserMapperImpl.class,
        PetPersistenceAdapter.class, PetMapperImpl.class,
        HealthRecordPersistenceAdapter.class, HealthRecordMapperImpl.class,
        VaccinationPersistenceAdapter.class, VaccinationMapperImpl.class,
        NotificationPersistenceAdapter.class, NotificationMapperImpl.class
})
class EraseOnDeleteTest {

    private static final LocalDateTime PAST = LocalDateTime.of(2026, 1, 1, 0, 0);

    @Autowired private DeletePetService deletePet;
    @Autowired private DeleteHealthRecordService deleteRecord;
    @Autowired private DeleteVaccinationService deleteVaccination;
    @Autowired private VaccinationPersistenceAdapter vaccinations;
    @Autowired private EntityManager em;
    @Autowired private DataSource dataSource;

    private record Data(Long userId, Long petId, Long recordId, Long vaccinationId, Long notificationId) {}

    private <T> Long persist(T entity) {
        em.persist(entity);
        return (Long) em.getEntityManagerFactory().getPersistenceUnitUtil().getIdentifier(entity);
    }

    private Long user(String email, LocalDateTime deletedAt) {
        return persist(UserEntity.builder().email(email).password("x").nickname("nick").role(Role.ROLE_USER)
                .status(UserStatus.ACTIVE).createdAt(PAST).updatedAt(PAST).deletedAt(deletedAt).build());
    }

    private Data data(Long userId, String petName, LocalDateTime petDeletedAt, LocalDateTime childDeletedAt) {
        Long petId = persist(PetEntity.builder().userId(userId).name(petName).petType(PetType.CAT)
                .gender(PetGender.FEMALE).breed("Fold").microchipNumber("123456789012345")
                .createdAt(PAST).updatedAt(PAST).deletedAt(petDeletedAt).build());
        Long recordId = persist(HealthRecordEntity.builder().petId(petId).symptom("cough").memo("memo")
                .recordedDate(LocalDate.of(2026, 1, 1)).createdAt(PAST).updatedAt(PAST).deletedAt(childDeletedAt).build());
        Long vaccinationId = persist(VaccinationEntity.builder().petId(petId).vaccineName("混合ワクチン")
                .scheduledDate(LocalDate.of(2026, 10, 1)).status(VaccinationStatus.SCHEDULED)
                .createdAt(PAST).updatedAt(PAST).deletedAt(childDeletedAt).build());
        Long notificationId = persist(NotificationEntity.builder().userId(userId).vaccinationId(vaccinationId)
                .notificationType(NotificationType.VACCINATION).title("t").message("Momo").createdAt(PAST).build());
        return new Data(userId, petId, recordId, vaccinationId, notificationId);
    }

    private <T> T reload(Class<T> type, Long id) {
        em.clear();
        return em.find(type, id);
    }

    private void assertUntouched(Data d) {
        PetEntity pet = reload(PetEntity.class, d.petId());
        assertThat(pet.getName()).isEqualTo("Momo");
        assertThat(pet.getBreed()).isEqualTo("Fold");
        assertThat(pet.getMicrochipNumber()).isEqualTo("123456789012345");
        assertThat(pet.getDeletedAt()).isNull();
        assertRecordUntouched(d);
        assertVaccinationUntouched(d);
    }

    private void assertRecordUntouched(Data d) {
        HealthRecordEntity record = reload(HealthRecordEntity.class, d.recordId());
        assertThat(record.getSymptom()).isEqualTo("cough");
        assertThat(record.getMemo()).isEqualTo("memo");
        assertThat(record.getDeletedAt()).isNull();
    }

    private void assertVaccinationUntouched(Data d) {
        VaccinationEntity vaccination = reload(VaccinationEntity.class, d.vaccinationId());
        assertThat(vaccination.getVaccineName()).isEqualTo("混合ワクチン");
        assertThat(vaccination.getDeletedAt()).isNull();
        assertThat(reload(NotificationEntity.class, d.notificationId())).isNotNull();
    }

    private void assertRecordErased(Data d) {
        HealthRecordEntity record = reload(HealthRecordEntity.class, d.recordId());
        assertThat(record.getSymptom()).isNull();
        assertThat(record.getMemo()).isNull();
        assertThat(record.getDeletedAt()).isNotNull();
        assertThat(record.getRecordedDate()).isEqualTo(LocalDate.of(2026, 1, 1));
    }

    private void assertVaccinationErased(Data d) {
        VaccinationEntity vaccination = reload(VaccinationEntity.class, d.vaccinationId());
        assertThat(vaccination.getVaccineName()).isEqualTo("削除済み");
        assertThat(vaccination.getDeletedAt()).isNotNull();
        assertThat(vaccination.getStatus()).isEqualTo(VaccinationStatus.SCHEDULED);
        assertThat(reload(NotificationEntity.class, d.notificationId())).isNull();
    }

    private void assertPetErased(Data d, String name) {
        PetEntity pet = reload(PetEntity.class, d.petId());
        assertThat(pet.getName()).isEqualTo(name);
        assertThat(pet.getBreed()).isNull();
        assertThat(pet.getMicrochipNumber()).isNull();
        assertThat(pet.getDeletedAt()).isNotNull();
        assertThat(pet.getPetType()).isEqualTo(PetType.CAT);
    }

    @Test
    @DisplayName("ペット削除で本人のペット・記録・予定の記述と通知が消え、他は変わらない")
    void delete_pet_erases_only_that_pet() {
        Long userId = user("a@example.com", null);
        Data target = data(userId, "Momo", null, null);
        Data sibling = data(userId, "Momo", null, null);
        Data other = data(user("b@example.com", null), "Momo", null, null);

        deletePet.execute(userId, target.petId());

        assertPetErased(target, "削除済み");
        assertRecordErased(target);
        assertVaccinationErased(target);
        assertUntouched(sibling);
        assertUntouched(other);
    }

    @Test
    @DisplayName("先に削除した記録・予定の削除日時は、ペット削除と退会で変わらず、記述は消える")
    void deleted_children_keep_their_first_deletion_time() {
        Long userId = user("a@example.com", null);
        Data byPet = data(userId, "Momo", null, PAST);
        Data byWithdrawal = data(userId, "Momo", null, PAST);

        deletePet.execute(userId, byPet.petId());
        assertRecordErased(byPet);
        assertVaccinationErased(byPet);
        assertThat(reload(HealthRecordEntity.class, byPet.recordId()).getDeletedAt()).isEqualTo(PAST);
        assertThat(reload(VaccinationEntity.class, byPet.vaccinationId()).getDeletedAt()).isEqualTo(PAST);

        vaccinations.eraseVaccineNamesByUserId(userId, LocalDateTime.now());
        VaccinationEntity erased = reload(VaccinationEntity.class, byWithdrawal.vaccinationId());
        assertThat(erased.getVaccineName()).isEqualTo("削除済み");
        assertThat(erased.getDeletedAt()).isEqualTo(PAST);
    }

    @Test
    @DisplayName("健康記録・接種予定の削除は、対象の記述と通知だけを消す")
    void delete_record_and_vaccination_erase_only_target() {
        Long userId = user("a@example.com", null);
        Data target = data(userId, "Momo", null, null);
        Data sibling = data(userId, "Momo", null, null);

        deleteRecord.execute(userId, target.recordId());
        assertRecordErased(target);
        assertVaccinationUntouched(target);

        deleteVaccination.execute(userId, target.vaccinationId());
        assertVaccinationErased(target);
        assertThat(reload(PetEntity.class, target.petId()).getName()).isEqualTo("Momo");
        assertUntouched(sibling);
    }

    @Test
    @DisplayName("V18は過去の削除済みデータだけを消し、有効なデータは変えない")
    void v18_erases_only_deleted_rows() {
        Long userId = user("a@example.com", null);
        Data live = data(userId, "Momo", null, null);
        Data deletedPet = data(userId, "Momo", PAST, null);
        Data deletedChildren = data(userId, "Momo", null, PAST);
        Data withdrawn = data(user("w@example.com", PAST), "退会済み", PAST, null);
        em.flush();

        ScriptUtils.executeSqlScript(DataSourceUtils.getConnection(dataSource), new EncodedResource(
                new ClassPathResource("db/migration/V18__erase_deleted_text.sql"), "UTF-8"));

        assertUntouched(live);
        assertPetErased(deletedPet, "削除済み");
        assertRecordErased(deletedPet);
        assertVaccinationErased(deletedPet);
        assertThat(reload(PetEntity.class, deletedChildren.petId()).getName()).isEqualTo("Momo");
        assertRecordErased(deletedChildren);
        assertVaccinationErased(deletedChildren);
        assertThat(reload(HealthRecordEntity.class, deletedChildren.recordId()).getDeletedAt()).isEqualTo(PAST);
        assertPetErased(withdrawn, "退会済み");
        assertRecordErased(withdrawn);
        assertVaccinationErased(withdrawn);
    }
}
