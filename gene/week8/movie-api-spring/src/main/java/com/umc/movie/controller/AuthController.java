package com.umc.movie.controller;

import com.umc.movie.common.ApiResponse;
import com.umc.movie.dto.LoginRequest;
import com.umc.movie.dto.LoginResponse;
import com.umc.movie.service.AuthService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.web.bind.annotation.*;

@RestController
@RequestMapping("/v7/auth")
@RequiredArgsConstructor
public class AuthController {

    private final AuthService authService;

    // 명사형 자원 경로 원칙의 의도된 예외입니다 (원칙대로라면 POST /auth/tokens)
    @PostMapping("/login")
    public ApiResponse<LoginResponse> login(@Valid @RequestBody LoginRequest request) {
        return ApiResponse.ok(authService.login(request));
    }
}
