package koh.portfolio.springapi.presentation.user;

import static org.mockito.Mockito.verifyNoInteractions;
import tools.jackson.databind.ObjectMapper;
import koh.portfolio.springapi.application.auth.usecase.GetMyProfileUseCase;
import koh.portfolio.springapi.application.user.dto.GetMyProfileDto.MyProfileResponse;
import koh.portfolio.springapi.application.user.dto.RegisterUserDto.RegisterUserRequest;
import koh.portfolio.springapi.application.user.dto.RegisterUserDto.RegisterUserResponse;
import koh.portfolio.springapi.application.user.usecase.RegisterUserUseCase;
import koh.portfolio.springapi.application.user.usecase.WithdrawUserUseCase;
import koh.portfolio.springapi.infrastructure.security.ratelimit.AuthRateLimiter;
import koh.portfolio.springapi.domain.auth.exception.AuthErrorCode;
import koh.portfolio.springapi.domain.user.exception.UserErrorCode;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import koh.portfolio.springapi.common.exception.GlobalExceptionHandler;
import koh.portfolio.springapi.domain.user.model.Role;
import koh.portfolio.springapi.domain.user.model.UserStatus;
import koh.portfolio.springapi.infrastructure.security.jwt.JwtAuthenticationFilter;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.webmvc.test.autoconfigure.WebMvcTest;
import org.springframework.test.context.bean.override.mockito.MockitoBean;
import org.springframework.context.annotation.ComponentScan;
import org.springframework.context.annotation.FilterType;
import org.springframework.context.annotation.Import;
import org.springframework.http.MediaType;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.test.web.servlet.MockMvc;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(
        controllers = UserController.class,
        excludeFilters = @ComponentScan.Filter(
                type = FilterType.ASSIGNABLE_TYPE,
                classes = JwtAuthenticationFilter.class
        )
)
@AutoConfigureMockMvc(addFilters = false)
@Import(GlobalExceptionHandler.class)
class UserControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private ObjectMapper objectMapper;

    @MockitoBean
    private RegisterUserUseCase registerUserUseCase;

    @MockitoBean
    private GetMyProfileUseCase getMyProfileUseCase;

    @MockitoBean
    private WithdrawUserUseCase withdrawUserUseCase;

    @MockitoBean
    private AuthRateLimiter authRateLimiter;

    @Test
    @DisplayName("POST /api/v1/users - 会員登録成功")
    void register_success() throws Exception {
        RegisterUserRequest request = new RegisterUserRequest(
                "test@example.com",
                "password123",
                "hanyeong"
        );

        when(registerUserUseCase.execute(any(RegisterUserRequest.class)))
                .thenReturn(new RegisterUserResponse(1L));

        mockMvc.perform(post("/api/v1/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isCreated())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.userId").value(1));
    }

    @Test
    @DisplayName("POST /api/v1/users - Validation失敗")
    void register_validation_fail() throws Exception {
        RegisterUserRequest request = new RegisterUserRequest(
                "",
                "123",
                ""
        );

        mockMvc.perform(post("/api/v1/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(request)))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.success").value(false))
                .andExpect(jsonPath("$.code").value("VALIDATION-001"));
    }

    @Test
    @DisplayName("GET /api/v1/users/me - 自分のプロフィール取得成功")
    void get_my_profile_success() throws Exception {
        // given
        Long userId = 1L;

        MyProfileResponse response = new MyProfileResponse(
                userId,
                "test@example.com",
                "hanyeong",
                Role.ROLE_USER,
                UserStatus.ACTIVE
        );

        when(getMyProfileUseCase.execute(userId)).thenReturn(response);

        UsernamePasswordAuthenticationToken authentication =
                new UsernamePasswordAuthenticationToken(userId, null, List.of());

        // when & then
        mockMvc.perform(get("/api/v1/users/me")
                        .principal(authentication))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(jsonPath("$.data.userId").value(1))
                .andExpect(jsonPath("$.data.email").value("test@example.com"))
                .andExpect(jsonPath("$.data.nickname").value("hanyeong"))
                .andExpect(jsonPath("$.data.role").value("ROLE_USER"))
                .andExpect(jsonPath("$.data.status").value("ACTIVE"));
    }

    @Test
    @DisplayName("POST /api/v1/users - パスワードの英数字混在・72バイト上限、メールの255文字上限は400（VALIDATION-001）")
    void register_rejects_policy_violations() throws Exception {
        String longEmail = "a".repeat(64) + "@" + ("b".repeat(63) + ".").repeat(3) + "com";
        String[][] cases = {
                {"test@example.com", "password", "パスワードは英字と数字の両方を含めてください。"},
                {"test@example.com", "12345678", "パスワードは英字と数字の両方を含めてください。"},
                {"test@example.com", "a1" + "x".repeat(71), "パスワードは72バイト以内で入力してください。"},
                {"test@example.com", "a1" + "あ".repeat(24), "パスワードは72バイト以内で入力してください。"},
                {longEmail, "password123", null},
        };
        for (String[] c : cases) {
            var result = mockMvc.perform(post("/api/v1/users")
                            .contentType(MediaType.APPLICATION_JSON)
                            .content(objectMapper.writeValueAsString(new RegisterUserRequest(c[0], c[1], "hanyeong"))))
                    .andExpect(status().isBadRequest())
                    .andExpect(jsonPath("$.code").value("VALIDATION-001"));
            if (c[2] != null) {
                result.andExpect(jsonPath("$.message").value(c[2]));
            }
        }

        verifyNoInteractions(registerUserUseCase);
    }

    @Test
    @DisplayName("POST /api/v1/users - ちょうど72バイトのパスワードは受け付ける")
    void register_accepts_72_byte_password() throws Exception {
        when(registerUserUseCase.execute(any(RegisterUserRequest.class))).thenReturn(new RegisterUserResponse(1L));

        mockMvc.perform(post("/api/v1/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content(objectMapper.writeValueAsString(
                                new RegisterUserRequest("test@example.com", "a1" + "x".repeat(70), "hanyeong"))))
                .andExpect(status().isCreated());
    }

    private static final UsernamePasswordAuthenticationToken PRINCIPAL =
            new UsernamePasswordAuthenticationToken(1L, null, List.of(new SimpleGrantedAuthority("ROLE_USER")));

    @Test
    @DisplayName("POST /api/v1/users/me/withdrawal - 回数確認の後に退会し、200を返す")
    void withdraw_success() throws Exception {
        mockMvc.perform(post("/api/v1/users/me/withdrawal")
                        .principal(PRINCIPAL)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"password\":\"password123\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true));

        var order = org.mockito.Mockito.inOrder(authRateLimiter, withdrawUserUseCase);
        order.verify(authRateLimiter).checkPasswordConfirmation(1L);
        order.verify(withdrawUserUseCase).execute(1L, "password123");
    }

    @Test
    @DisplayName("POST /api/v1/users - 回数超過は429でユースケースを呼ばない")
    void register_rate_limited() throws Exception {
        org.mockito.Mockito.doThrow(AuthErrorCode.TOO_MANY_REQUESTS.defaultException())
                .when(authRateLimiter).checkRegister("127.0.0.1");

        mockMvc.perform(post("/api/v1/users")
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"email\":\"test@example.com\",\"password\":\"password123\",\"nickname\":\"tester\"}"))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("AUTH-007"));

        verifyNoInteractions(registerUserUseCase);
    }

    @Test
    @DisplayName("POST /api/v1/users/me/withdrawal - 回数超過は429でユースケースを呼ばない")
    void withdraw_rate_limited() throws Exception {
        org.mockito.Mockito.doThrow(AuthErrorCode.TOO_MANY_REQUESTS.defaultException())
                .when(authRateLimiter).checkPasswordConfirmation(1L);

        mockMvc.perform(post("/api/v1/users/me/withdrawal")
                        .principal(PRINCIPAL)
                        .contentType(MediaType.APPLICATION_JSON)
                        .content("{\"password\":\"password123\"}"))
                .andExpect(status().isTooManyRequests())
                .andExpect(jsonPath("$.code").value("AUTH-007"));

        verifyNoInteractions(withdrawUserUseCase);
    }

    @Test
    @DisplayName("POST /api/v1/users/me/withdrawal - パスワード違いは400 USER-006、管理者は409 USER-007")
    void withdraw_business_errors() throws Exception {
        org.mockito.Mockito.doThrow(UserErrorCode.WRONG_PASSWORD.defaultException())
                .when(withdrawUserUseCase).execute(1L, "wrong");
        org.mockito.Mockito.doThrow(UserErrorCode.ADMIN_CANNOT_WITHDRAW.defaultException())
                .when(withdrawUserUseCase).execute(1L, "admin");

        mockMvc.perform(post("/api/v1/users/me/withdrawal").principal(PRINCIPAL)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"password\":\"wrong\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("USER-006"));
        mockMvc.perform(post("/api/v1/users/me/withdrawal").principal(PRINCIPAL)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"password\":\"admin\"}"))
                .andExpect(status().isConflict())
                .andExpect(jsonPath("$.code").value("USER-007"));
    }

    @Test
    @DisplayName("POST /api/v1/users/me/withdrawal - パスワード未入力はVALIDATION-001")
    void withdraw_validation_fail() throws Exception {
        mockMvc.perform(post("/api/v1/users/me/withdrawal").principal(PRINCIPAL)
                        .contentType(MediaType.APPLICATION_JSON).content("{\"password\":\"\"}"))
                .andExpect(status().isBadRequest())
                .andExpect(jsonPath("$.code").value("VALIDATION-001"));

        verifyNoInteractions(withdrawUserUseCase);
    }
}
