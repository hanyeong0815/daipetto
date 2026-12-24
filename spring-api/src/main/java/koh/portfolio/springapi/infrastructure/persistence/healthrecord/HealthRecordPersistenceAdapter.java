package koh.portfolio.springapi.infrastructure.persistence.healthrecord;

import koh.portfolio.springapi.domain.healthrecord.model.HealthRecord;
import koh.portfolio.springapi.domain.healthrecord.port.HealthRecordRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Repository;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

@Repository
@RequiredArgsConstructor
public class HealthRecordPersistenceAdapter implements HealthRecordRepository {
    private final HealthRecordJpaRepository healthRecordJpaRepository;
    private final HealthRecordMapper healthRecordMapper;

    @Override
    public HealthRecord save(HealthRecord healthRecord) {
        HealthRecordEntity savedEntity = healthRecordJpaRepository.save(healthRecordMapper.toEntity(healthRecord));

        return healthRecordMapper.toDomain(savedEntity);
    }

    @Override
    public Optional<HealthRecord> findById(Long id) {
        return healthRecordJpaRepository.findByIdAndDeletedAtIsNull(id)
                .map(healthRecordMapper::toDomain);
    }

    @Override
    public Optional<HealthRecord> findByIdForUpdate(Long id) {
        return healthRecordJpaRepository.findByIdForUpdate(id)
                .map(healthRecordMapper::toDomain);
    }

    @Override
    public List<HealthRecord> findAllByPetId(Long petId) {
        return healthRecordJpaRepository.findAllByPetIdAndDeletedAtIsNullOrderByRecordedDateDescIdDesc(petId)
                .stream().map(healthRecordMapper::toDomain).toList();
    }

    @Override
    public boolean softDelete(Long id, LocalDateTime deletedAt) {
        return healthRecordJpaRepository.softDeleteById(id, deletedAt) == 1;
    }

    @Override
    public void softDeleteAllByPetId(Long petId, LocalDateTime deletedAt) {
        healthRecordJpaRepository.softDeleteAllByPetId(petId, deletedAt);
    }

    @Override
    public boolean updateContent(HealthRecord healthRecord) {
        return healthRecordJpaRepository.updateContent(
                healthRecord.getId(),
                healthRecord.getWeight(),
                healthRecord.getSymptom(),
                healthRecord.getMemo(),
                healthRecord.getRecordedDate(),
                healthRecord.getUpdatedAt()
        ) == 1;
    }

    @Override
    public void eraseFreeTextByUserId(Long userId, LocalDateTime updatedAt) {
        healthRecordJpaRepository.eraseFreeTextByUserId(userId, updatedAt);
    }
}
