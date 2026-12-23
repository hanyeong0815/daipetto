-- 病院・予約機能の廃止

-- 予約由来の通知を削除する（残すと NotificationType に読み込めない）
DELETE FROM notifications
WHERE reservation_id IS NOT NULL
   OR notification_type IN ('RESERVATION_APPROVED', 'RESERVATION_REJECTED', 'TREATMENT_COMPLETED');

ALTER TABLE notifications DROP CONSTRAINT fk_notifications_reservation;
ALTER TABLE notifications DROP COLUMN reservation_id;

-- 参照する側から順に削除する
DROP TABLE hospital_admins;
DROP TABLE reservations;
DROP TABLE hospital_schedules;
DROP TABLE hospital_business_hours;
DROP TABLE hospitals;

-- 廃止した病院管理者は最小権限の一般ユーザーにする（updated_at はJST）
UPDATE users
SET role = 'ROLE_USER',
    updated_at = CURRENT_TIMESTAMP AT TIME ZONE 'Asia/Tokyo'
WHERE role = 'ROLE_HOSPITAL_ADMIN';
