package koh.portfolio.springapi.application.notification.service;

import koh.portfolio.springapi.application.notification.dto.NotificationDto.NotificationResponse;
import koh.portfolio.springapi.common.exception.CustomException;
import koh.portfolio.springapi.domain.notification.exception.NotificationErrorCode;
import koh.portfolio.springapi.domain.notification.model.Notification;
import koh.portfolio.springapi.domain.notification.model.NotificationType;
import koh.portfolio.springapi.domain.notification.port.NotificationRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;

import java.time.LocalDateTime;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.*;

class NotificationServiceTest {

    private NotificationRepository notificationRepository;
    private NotificationService notificationService;

    private final Long userId = 1L;
    private final Long notificationId = 100L;
    private final Long vaccinationId = 10L;

    @BeforeEach
    void setUp() {
        notificationRepository = mock(NotificationRepository.class);
        notificationService = new NotificationService(notificationRepository);
    }

    private Notification notification(Long ownerId, boolean read) {
        LocalDateTime now = LocalDateTime.now();
        return new Notification(notificationId, ownerId, vaccinationId, NotificationType.VACCINATION,
                NotificationType.VACCINATION.getTitle(), "ワクチン接種予定日が近づいています。",
                read, now, read ? now : null);
    }

    // -------------------------------------------------------------- getList

    @Test
    @DisplayName("NOTI-T004: 通知一覧取得時、ユーザー別の通知を返却する")
    void get_notification_list_success() {
        // given
        when(notificationRepository.findAllByUserId(userId)).thenReturn(List.of(notification(userId, false)));

        // when
        List<NotificationResponse> result = notificationService.execute(userId);

        // then
        assertThat(result).hasSize(1);
        assertThat(result.get(0).notificationId()).isEqualTo(notificationId);
        assertThat(result.get(0).type()).isEqualTo(NotificationType.VACCINATION);
        assertThat(result.get(0).title()).isEqualTo("ワクチン接種予定");
        assertThat(result.get(0).isRead()).isFalse();
    }

    // ----------------------------------------------------------- markAsRead

    @Test
    @DisplayName("NOTI-T005: 通知既読処理時、is_readをtrueに更新する")
    void mark_as_read_success() {
        // given
        when(notificationRepository.findById(notificationId)).thenReturn(Optional.of(notification(userId, false)));
        when(notificationRepository.markAsRead(anyLong(), any(LocalDateTime.class))).thenReturn(true);

        // when
        notificationService.execute(userId, notificationId);

        // then
        verify(notificationRepository).markAsRead(eq(notificationId), any(LocalDateTime.class));
    }

    @Test
    @DisplayName("既読済みの通知を再度既読にしても例外にしない（冪等）")
    void mark_as_read_is_idempotent() {
        // given
        when(notificationRepository.findById(notificationId)).thenReturn(Optional.of(notification(userId, true)));
        when(notificationRepository.markAsRead(anyLong(), any(LocalDateTime.class))).thenReturn(false);

        // when & then
        notificationService.execute(userId, notificationId);

        verify(notificationRepository).markAsRead(eq(notificationId), any(LocalDateTime.class));
    }

    @Test
    @DisplayName("存在しない通知の既読処理時、NOTIFICATION-001例外が発生する")
    void mark_as_read_fail_when_not_found() {
        // given
        when(notificationRepository.findById(notificationId)).thenReturn(Optional.empty());

        // when & then
        assertThatThrownBy(() -> notificationService.execute(userId, notificationId))
                .isInstanceOf(CustomException.class)
                .satisfies(e -> assertThat(((CustomException) e).getErrorCode().code())
                        .isEqualTo(NotificationErrorCode.NOTIFICATION_NOT_FOUND.code()));

        verify(notificationRepository, never()).markAsRead(anyLong(), any(LocalDateTime.class));
    }

    @Test
    @DisplayName("他ユーザーの通知の既読処理時、NOTIFICATION-002例外が発生する")
    void mark_as_read_fail_when_not_owner() {
        // given
        when(notificationRepository.findById(notificationId)).thenReturn(Optional.of(notification(999L, false)));

        // when & then
        assertThatThrownBy(() -> notificationService.execute(userId, notificationId))
                .isInstanceOf(CustomException.class)
                .satisfies(e -> assertThat(((CustomException) e).getErrorCode().code())
                        .isEqualTo(NotificationErrorCode.NOT_NOTIFICATION_OWNER.code()));

        verify(notificationRepository, never()).markAsRead(anyLong(), any(LocalDateTime.class));
    }
}
