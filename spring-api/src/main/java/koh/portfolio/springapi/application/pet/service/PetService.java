package koh.portfolio.springapi.application.pet.service;

import koh.portfolio.springapi.application.pet.dto.PetDto.CreatePetRequest;
import koh.portfolio.springapi.application.pet.dto.PetDto.CreatePetResponse;
import koh.portfolio.springapi.application.pet.dto.PetDto.PetSummary;
import koh.portfolio.springapi.application.pet.usecase.CreatePetUseCase;
import koh.portfolio.springapi.application.pet.usecase.GetPetListUseCase;
import koh.portfolio.springapi.common.exception.Preconditions;
import koh.portfolio.springapi.domain.auth.exception.AuthErrorCode;
import koh.portfolio.springapi.domain.pet.model.Pet;
import koh.portfolio.springapi.domain.pet.port.PetRepository;
import koh.portfolio.springapi.domain.user.port.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
public class PetService implements CreatePetUseCase, GetPetListUseCase {
    private final PetRepository petRepository;
    private final UserRepository userRepository;

    @Override
    @Transactional
    public CreatePetResponse execute(Long userId, CreatePetRequest request) {
        // 退会と直列化し、認証後に退会が確定したリクエストではペットを作らない
        userRepository.lockForSessionUpdate(userId);
        Preconditions.validate(userRepository.findStatusById(userId) != null, AuthErrorCode.AUTH_FAILED);

        Pet pet = Pet.create(
                userId,
                request.name(),
                request.petType(),
                request.birthDate(),
                request.gender(),
                request.weight(),
                request.breed(),
                request.neutered(),
                request.microchipNumber()
        );

        Pet savedPet = petRepository.save(pet);

        return CreatePetResponse.builder()
                .petId(savedPet.getId())
                .build();
    }

    @Override
    public List<PetSummary> execute(Long userId) {
        List<Pet> petList = petRepository.findAllByUserId(userId);

        return petList.stream()
                .map(
                        pet -> PetSummary.builder()
                                .id(pet.getId())
                                .name(pet.getName())
                                .petType(pet.getPetType())
                                .weight(pet.getWeight())
                                .breed(pet.getBreed())
                                .build()
                )
                .toList();
    }
}
