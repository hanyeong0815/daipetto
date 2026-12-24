package koh.portfolio.springapi.infrastructure.security;

import koh.portfolio.springapi.domain.user.model.Role;
import koh.portfolio.springapi.domain.user.model.UserStatus;
import koh.portfolio.springapi.infrastructure.persistence.user.UserEntity;
import koh.portfolio.springapi.infrastructure.persistence.user.UserJpaRepository;
import koh.portfolio.springapi.infrastructure.security.jwt.JwtProvider;
import org.junit.jupiter.api.AfterEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.webmvc.test.autoconfigure.AutoConfigureMockMvc;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.test.context.ActiveProfiles;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.ResultActions;

import java.time.LocalDateTime;
import java.util.ArrayList;
import java.util.List;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.header;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

@ActiveProfiles("test")
@SpringBootTest
@AutoConfigureMockMvc
class SecurityChainTest {

    @Autowired
    private MockMvc mockMvc;

    @Autowired
    private UserJpaRepository userJpaRepository;

    @Autowired
    private JwtProvider jwtProvider;

    private final List<UserEntity> created = new ArrayList<>();

    @AfterEach
    void tearDown() {
        userJpaRepository.deleteAll(created);
    }

    private UserEntity user(Role role, UserStatus status) {
        UserEntity user = userJpaRepository.save(UserEntity.builder()
                .email("chain-" + role + "-" + status + "@example.com")
                .password("hashed")
                .nickname("chain")
                .role(role)
                .status(status)
                .createdAt(LocalDateTime.now())
                .updatedAt(LocalDateTime.now())
                .build());
        created.add(user);
        return user;
    }

    private String accessToken(UserEntity user) {
        return jwtProvider.createAccessToken(user.getId(), user.getEmail(), user.getRole());
    }

    private ResultActions getUsers(String token) throws Exception {
        return mockMvc.perform(get("/api/v1/admin/users").header("Authorization", "Bearer " + token));
    }

    @Test
    @DisplayName("未認証は401で、Swagger UIのURLも公開しない")
    void anonymous_is_rejected() throws Exception {
        for (String url : List.of("/api/v1/admin/users", "/swagger-ui/index.html", "/v3/api-docs")) {
            mockMvc.perform(get(url)).andExpect(status().isUnauthorized())
                    .andExpect(jsonPath("$.code").value("AUTH-001"));
        }
    }

    @Test
    @DisplayName("一般ユーザーは管理APIで403")
    void user_is_forbidden_from_admin_api() throws Exception {
        getUsers(accessToken(user(Role.ROLE_USER, UserStatus.ACTIVE))).andExpect(status().isForbidden())
                .andExpect(jsonPath("$.code").value("AUTH-005"));
    }

    @Test
    @DisplayName("システム管理者は200で、セキュリティヘッダーが付く")
    void system_admin_succeeds_with_security_headers() throws Exception {
        String token = accessToken(user(Role.ROLE_SYSTEM_ADMIN, UserStatus.ACTIVE));

        mockMvc.perform(get("/api/v1/admin/users").secure(true).header("Authorization", "Bearer " + token))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.success").value(true))
                .andExpect(header().string("X-Content-Type-Options", "nosniff"))
                .andExpect(header().string("X-Frame-Options", "DENY"))
                .andExpect(header().string("Cache-Control", "no-cache, no-store, max-age=0, must-revalidate"))
                .andExpect(header().exists("Strict-Transport-Security"));
    }

    @Test
    @DisplayName("停止されたユーザーの発行済みAccess Tokenは401")
    void suspended_user_token_is_rejected() throws Exception {
        getUsers(accessToken(user(Role.ROLE_SYSTEM_ADMIN, UserStatus.SUSPENDED))).andExpect(status().isUnauthorized());
    }

    @Test
    @DisplayName("Refresh TokenはBearer認証に使えない")
    void refresh_token_is_not_accepted_as_bearer() throws Exception {
        UserEntity admin = user(Role.ROLE_SYSTEM_ADMIN, UserStatus.ACTIVE);

        getUsers(jwtProvider.createRefreshToken(admin.getId())).andExpect(status().isUnauthorized());
    }
}
