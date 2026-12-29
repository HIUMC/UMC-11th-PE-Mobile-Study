package com.umc.movie.auth;

import com.umc.movie.exception.ApiException;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.cors.CorsUtils;
import org.springframework.web.servlet.HandlerInterceptor;

/**
 * 토큰이 필요한 API 앞에 서 있는 관문입니다.
 * 여기서 던진 ApiException도 GlobalExceptionHandler가 받아 공통 응답 형식으로 바꿔줍니다.
 */
@Component
@RequiredArgsConstructor
public class JwtAuthInterceptor implements HandlerInterceptor {

    public static final String MEMBER_ID_ATTRIBUTE = "loginMemberId";
    private static final String BEARER_PREFIX = "Bearer ";

    private final JwtProvider jwtProvider;

    @Override
    public boolean preHandle(HttpServletRequest request, HttpServletResponse response, Object handler) {
        if (CorsUtils.isPreFlightRequest(request)) {
            return true; // 브라우저의 OPTIONS 사전 요청은 토큰 없이 통과
        }

        String header = request.getHeader(HttpHeaders.AUTHORIZATION);
        if (header == null || header.isBlank()) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "AUTH4010", "로그인이 필요합니다.");
        }
        if (!header.startsWith(BEARER_PREFIX)) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "AUTH4013", "Authorization 헤더는 'Bearer {token}' 형식이어야 합니다.");
        }

        Long memberId = jwtProvider.parseMemberId(header.substring(BEARER_PREFIX.length()).trim());
        request.setAttribute(MEMBER_ID_ATTRIBUTE, memberId);
        return true;
    }
}
