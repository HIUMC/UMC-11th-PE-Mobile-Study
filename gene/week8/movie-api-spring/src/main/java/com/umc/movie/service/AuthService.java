package com.umc.movie.service;

import com.umc.movie.auth.JwtProvider;
import com.umc.movie.domain.Member;
import com.umc.movie.dto.LoginRequest;
import com.umc.movie.dto.LoginResponse;
import com.umc.movie.exception.ApiException;
import com.umc.movie.repository.MemberRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class AuthService {

    private final MemberRepository memberRepository;
    private final PasswordEncoder passwordEncoder;
    private final JwtProvider jwtProvider;

    public LoginResponse login(LoginRequest request) {
        // 이메일이 없는 경우와 비밀번호가 틀린 경우를 구분하지 않습니다.
        // 구분해서 알려주면 "이 이메일은 가입돼 있다"는 정보를 흘리게 됩니다.
        Member member = memberRepository.findByEmail(request.email().trim())
                .filter(found -> passwordEncoder.matches(request.password(), found.getPassword()))
                .orElseThrow(() -> new ApiException(HttpStatus.UNAUTHORIZED, "AUTH4011",
                        "이메일 또는 비밀번호가 올바르지 않습니다."));

        return new LoginResponse(member.getNickname(), jwtProvider.createAccessToken(member.getId()));
    }
}
