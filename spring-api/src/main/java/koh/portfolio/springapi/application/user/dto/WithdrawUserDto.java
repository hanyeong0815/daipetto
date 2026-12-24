package koh.portfolio.springapi.application.user.dto;

import jakarta.validation.constraints.NotBlank;

public record WithdrawUserDto() {
    public record WithdrawUserRequest(
            @NotBlank(message = "パスワードを入力してください。")
            String password
    ) {}
}
