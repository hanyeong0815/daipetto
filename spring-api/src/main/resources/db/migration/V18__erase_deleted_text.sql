-- 過去に論理削除した行の個人の記述を消す。削除されていないデータは変えない。復元はできない

UPDATE vaccinations
SET vaccine_name = '削除済み',
    deleted_at = COALESCE(deleted_at, CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Tokyo')
WHERE deleted_at IS NOT NULL
   OR pet_id IN (SELECT id FROM pets WHERE deleted_at IS NOT NULL);

UPDATE health_records
SET symptom = NULL,
    memo = NULL,
    deleted_at = COALESCE(deleted_at, CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Tokyo')
WHERE deleted_at IS NOT NULL
   OR pet_id IN (SELECT id FROM pets WHERE deleted_at IS NOT NULL);

-- 退会者のペット名（退会済み）は残す
UPDATE pets
SET name = CASE
               WHEN user_id IN (SELECT id FROM users WHERE deleted_at IS NOT NULL) THEN name
               ELSE '削除済み'
           END,
    breed = NULL,
    microchip_number = NULL
WHERE deleted_at IS NOT NULL;

DELETE FROM notifications
WHERE vaccination_id IN (SELECT id FROM vaccinations WHERE deleted_at IS NOT NULL);
