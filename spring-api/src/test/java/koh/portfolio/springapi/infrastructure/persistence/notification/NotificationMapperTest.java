package koh.portfolio.springapi.infrastructure.persistence.notification;

import koh.portfolio.springapi.domain.notification.model.Notification;
import koh.portfolio.springapi.domain.notification.model.NotificationType;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.mapstruct.factory.Mappers;

import java.time.LocalDateTime;

import static org.assertj.core.api.Assertions.assertThat;

class NotificationMapperTest {

    private final NotificationMapper notificationMapper = Mappers.getMapper(NotificationMapper.class);

    @Test
    @DisplayName("DomainをEntityに変換できる")
    void domain_to_entity() {
        // given
        LocalDateTime now = LocalDateTime.now();
        Notification domain = new Notification(1L, 10L, 100L, NotificationType.VACCINATION,
                "ワクチン接種予定", "ワクチン接種予定日が近づいています。", false, now, null);

        // when
        NotificationEntity entity = notificationMapper.toEntity(domain);

        // then
        assertThat(entity.getId()).isEqualTo(1L);
        assertThat(entity.getUserId()).isEqualTo(10L);
        assertThat(entity.getVaccinationId()).isEqualTo(100L);
        assertThat(entity.getNotificationType()).isEqualTo(NotificationType.VACCINATION);
        assertThat(entity.getTitle()).isEqualTo("ワクチン接種予定");
        assertThat(entity.isRead()).isFalse();
        assertThat(entity.getReadAt()).isNull();
    }

    @Test
    @DisplayName("EntityをDomainに変換できる")
    void entity_to_domain() {
        // given
        LocalDateTime now = LocalDateTime.now();
        NotificationEntity entity = NotificationEntity.builder()
                .id(1L)
                .userId(10L)
                .vaccinationId(100L)
                .notificationType(NotificationType.VACCINATION)
                .title("ワクチン接種予定")
                .message("ワクチン接種予定日が近づいています。")
                .read(true)
                .createdAt(now)
                .readAt(now)
                .build();

        // when
        Notification domain = notificationMapper.toDomain(entity);

        // then
        assertThat(domain.getId()).isEqualTo(1L);
        assertThat(domain.getUserId()).isEqualTo(10L);
        assertThat(domain.getNotificationType()).isEqualTo(NotificationType.VACCINATION);
        assertThat(domain.getVaccinationId()).isEqualTo(100L);
        assertThat(domain.isRead()).isTrue();
        assertThat(domain.getReadAt()).isEqualTo(now);
    }
}
