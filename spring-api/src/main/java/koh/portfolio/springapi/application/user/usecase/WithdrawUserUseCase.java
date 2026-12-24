package koh.portfolio.springapi.application.user.usecase;

public interface WithdrawUserUseCase {
    void execute(Long userId, String password);
}
