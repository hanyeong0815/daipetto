package koh.portfolio.springapi.domain.notification.model;

import lombok.Getter;
import lombok.RequiredArgsConstructor;

@Getter
@RequiredArgsConstructor
public enum NotificationType {
    // ワクチン接種リマインダーScheduler が生成する（08_State_Design §11）。本文は対象ごとに組み立てる
    VACCINATION("ワクチン接種予定");

    private final String title;
}
