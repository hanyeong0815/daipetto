package koh.portfolio.springapi.infrastructure.persistence.pet;

import koh.portfolio.springapi.domain.pet.model.PetGender;
import koh.portfolio.springapi.domain.pet.model.PetType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.math.BigDecimal;
import java.time.LocalDate;
import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

public interface PetJpaRepository extends JpaRepository<PetEntity, Long> {
    Optional<PetEntity> findByIdAndDeletedAtIsNull(Long id);

    List<PetEntity> findAllByUserIdAndDeletedAtIsNullOrderByIdAsc(Long userId);

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("update PetEntity set name = :name, breed = null, microchipNumber = null, deletedAt = :deletedAt "
            + "where id = :id and deletedAt is null")
    void softDeleteById(
            @Param("id") Long id,
            @Param("name") String name,
            @Param("deletedAt") LocalDateTime deletedAt
    );

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("update PetEntity set name = :name, petType = :petType, birthDate = :birthDate, gender = :gender, "
            + "weight = :weight, breed = :breed, neutered = :neutered, microchipNumber = :microchipNumber, "
            + "updatedAt = :updatedAt where id = :id and deletedAt is null")
    int updateProfile(
            @Param("id") Long id,
            @Param("name") String name,
            @Param("petType") PetType petType,
            @Param("birthDate") LocalDate birthDate,
            @Param("gender") PetGender gender,
            @Param("weight") BigDecimal weight,
            @Param("breed") String breed,
            @Param("neutered") boolean neutered,
            @Param("microchipNumber") String microchipNumber,
            @Param("updatedAt") LocalDateTime updatedAt
    );

    @Modifying(clearAutomatically = true, flushAutomatically = true)
    @Query("update PetEntity set name = :name, breed = null, microchipNumber = null, deletedAt = coalesce(deletedAt, :deletedAt), "
            + "updatedAt = :deletedAt where userId = :userId")
    void anonymizeAllByUserId(
            @Param("userId") Long userId,
            @Param("name") String name,
            @Param("deletedAt") LocalDateTime deletedAt
    );
}
