package com.umc.movie.auth;

import com.umc.movie.exception.ApiException;
import io.jsonwebtoken.ExpiredJwtException;
import io.jsonwebtoken.JwtException;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;

import javax.crypto.SecretKey;
import java.nio.charset.StandardCharsets;
import java.util.Date;

@Component
public class JwtProvider {

    private final SecretKey key;
    private final long accessExpirationSeconds;

    public JwtProvider(@Value("${jwt.secret}") String secret,
                       @Value("${jwt.access-expiration}") long accessExpirationSeconds) {
        byte[] bytes = secret.getBytes(StandardCharsets.UTF_8);
        if (bytes.length < 32) {
            throw new IllegalStateException("JWT_SECRET은 최소 32자 이상이어야 합니다.");
        }
        this.key = Keys.hmacShaKeyFor(bytes);
        this.accessExpirationSeconds = accessExpirationSeconds;
    }

    /** 토큰의 subject에 memberId를 담습니다. 이제 "내가 누구인지"는 토큰이 알려줍니다. */
    public String createAccessToken(Long memberId) {
        Date now = new Date();
        Date expiresAt = new Date(now.getTime() + accessExpirationSeconds * 1000);
        return Jwts.builder()
                .subject(String.valueOf(memberId))
                .issuedAt(now)
                .expiration(expiresAt)
                .signWith(key)
                .compact();
    }

    /** 서명과 만료를 검증하고 memberId를 꺼냅니다. */
    public Long parseMemberId(String token) {
        try {
            String subject = Jwts.parser()
                    .verifyWith(key)
                    .build()
                    .parseSignedClaims(token)
                    .getPayload()
                    .getSubject();
            return Long.valueOf(subject);
        } catch (ExpiredJwtException e) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "AUTH4012", "토큰이 만료되었습니다. 다시 로그인해 주세요.");
        } catch (JwtException | IllegalArgumentException e) {
            throw new ApiException(HttpStatus.UNAUTHORIZED, "AUTH4013", "유효하지 않은 토큰입니다.");
        }
    }
}
