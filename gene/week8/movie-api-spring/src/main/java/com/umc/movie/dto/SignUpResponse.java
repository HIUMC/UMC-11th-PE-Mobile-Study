package com.umc.movie.dto;

import com.umc.movie.domain.Member;

public record SignUpResponse(Long memberId, String email, String nickname) {
    public static SignUpResponse from(Member member) {
        return new SignUpResponse(member.getId(), member.getEmail(), member.getNickname());
    }
}
