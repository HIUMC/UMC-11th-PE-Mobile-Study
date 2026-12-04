package com.umc.movie.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.umc.movie.domain.Member;

import java.time.LocalDateTime;

public record MemberResponse(
        String email,
        String nickname,
        @JsonFormat(pattern = "yyyy-MM-dd'T'HH:mm:ss") LocalDateTime createdAt
) {
    public static MemberResponse from(Member member) {
        return new MemberResponse(member.getEmail(), member.getNickname(), member.getCreatedAt());
    }
}
