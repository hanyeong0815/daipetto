package koh.portfolio.springapi.domain.pet.port;

import koh.portfolio.springapi.domain.pet.model.Pet;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

public interface PetRepository {
    Pet save(Pet pet);
    Optional<Pet> findById(Long id);
    List<Pet> findAllByUserId(Long userId);
    // 論理削除と同時に名前・品種・マイクロチップ番号を消す
    void softDelete(Long id, LocalDateTime deletedAt);

    // プロフィール列だけを、論理削除されていない行に限って更新する。
    // エンティティ全体を保存すると、読み取り後にcommitされた削除を deleted_at=NULL で取り消してしまう
    boolean updateProfile(Pet pet);

    // 退会：論理削除済みを含むユーザーの全ペットの名前を置き換え、品種・マイクロチップ番号を消して論理削除する
    void anonymizeAllByUserId(Long userId, String name, LocalDateTime deletedAt);
}
