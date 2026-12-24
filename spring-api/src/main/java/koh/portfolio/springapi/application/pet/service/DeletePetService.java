package koh.portfolio.springapi.application.pet.service;

import koh.portfolio.springapi.application.pet.usecase.DeletePetUseCase;
import koh.portfolio.springapi.common.exception.Preconditions;
import koh.portfolio.springapi.domain.pet.exception.PetErrorCode;
import koh.portfolio.springapi.domain.pet.model.Pet;
import koh.portfolio.springapi.domain.pet.port.PetRepository;
import koh.portfolio.springapi.domain.healthrecord.port.HealthRecordRepository;
import koh.portfolio.springapi.domain.notification.port.NotificationRepository;
import koh.portfolio.springapi.domain.user.port.UserRepository;
import koh.portfolio.springapi.domain.vaccination.port.VaccinationRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDateTime;

@Service
@RequiredArgsConstructor
public class DeletePetService implements DeletePetUseCase {
    private final PetRepository petRepository;
    private final UserRepository userRepository;
    private final HealthRecordRepository healthRecordRepository;
    private final VaccinationRepository vaccinationRepository;
    private final NotificationRepository notificationRepository;

    @Override
    @Transactional
    public void execute(Long userId, Long petId) {
        // 記録・予定の登録、リマインダー、二重削除と直列化する
        userRepository.lockForSessionUpdate(userId);

        Pet pet = petRepository.findById(petId)
                .orElseThrow(PetErrorCode.PET_NOT_FOUND::defaultException);

        Preconditions.validate(pet.getUserId().equals(userId), PetErrorCode.NOT_PET_OWNER);

        LocalDateTime now = LocalDateTime.now();

        // 行ロックの順は予定→記録→ペット→通知（退会と同じ）
        vaccinationRepository.softDeleteAllByPetId(petId, now);
        healthRecordRepository.softDeleteAllByPetId(petId, now);
        petRepository.softDelete(petId, now);
        notificationRepository.deleteAllByPetId(petId);
    }
}
