package koh.portfolio.springapi.infrastructure.persistence.notification;

import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.time.LocalDateTime;
import java.util.List;

public interface NotificationJpaRepository extends JpaRepository<NotificationEntity, Long> {
    List<NotificationEntity> findAllByUserIdOrderByCreatedAtDesc(Long userId);

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("update NotificationEntity set read = true, readAt = :readAt where id = :id and read = false")
    int markAsRead(@Param("id") Long id, @Param("readAt") LocalDateTime readAt);

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("delete from NotificationEntity where userId = :userId")
    void deleteAllByUserId(@Param("userId") Long userId);

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("delete from NotificationEntity where vaccinationId = :vaccinationId")
    void deleteAllByVaccinationId(@Param("vaccinationId") Long vaccinationId);

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("delete from NotificationEntity where vaccinationId in "
            + "(select v.id from VaccinationEntity v where v.petId = :petId)")
    void deleteAllByPetId(@Param("petId") Long petId);
}
