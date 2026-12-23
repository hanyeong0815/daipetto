package koh.portfolio.springapi.application.user.dto;

import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;
import lombok.Builder;

import java.nio.charset.StandardCharsets;

public record RegisterUserDto() {
        public record RegisterUserRequest(
                @Email(message = "メールアドレス形式で入力してください。")
                @NotBlank(message = "メールアドレスを入力してください。")
                @Size(max = 255, message = "メールアドレスは255文字以内で入力してください。")
                String email,

                @NotBlank(message = "パスワードを入力してください。")
                @Size(min = 8, max = 100, message = "パスワードは8文字以上100文字以内で入力してください。")
                @Pattern(regexp = "(?s)(?=.*[A-Za-z])(?=.*[0-9]).*", message = "パスワードは英字と数字の両方を含めてください。")
                String password,

                @NotBlank(message = "ニックネームを入力してください。")
                @Size(max = 50, message = "ニックネームは50文字以内で入力してください。")
                String nickname
        ) {
                // BCryptはUTF-8で72バイトを超えるパスワードをハッシュ化できない
                @AssertTrue(message = "パスワードは72バイト以内で入力してください。")
                private boolean isPasswordWithinByteLimit() {
                        return password == null || password.getBytes(StandardCharsets.UTF_8).length <= 72;
                }
        }

        @Builder
        public record RegisterUserResponse(
                Long userId
        ) {}
}
