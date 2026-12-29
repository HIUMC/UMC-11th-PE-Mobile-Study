package com.umc.movie.controller;

import com.umc.movie.auth.LoginMemberId;
import com.umc.movie.common.ApiResponse;
import com.umc.movie.dto.*;
import com.umc.movie.service.MemberService;
import com.umc.movie.service.RatingService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@RequestMapping("/v7/members")
@RequiredArgsConstructor
public class MemberController {

    private final MemberService memberService;
    private final RatingService ratingService;

    // 회원가입 (토큰 불필요)
    @PostMapping
    public ResponseEntity<ApiResponse<SignUpResponse>> signUp(@Valid @RequestBody SignUpRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.created(memberService.signUp(request)));
    }

    // 내 정보 조회
    @GetMapping("/me")
    public ApiResponse<MemberResponse> getMe(@LoginMemberId Long memberId) {
        return ApiResponse.ok(memberService.getMe(memberId));
    }

    // 내 정보 수정
    @PatchMapping("/me")
    public ApiResponse<MemberResponse> updateMe(@LoginMemberId Long memberId,
                                               @Valid @RequestBody UpdateMemberRequest request) {
        return ApiResponse.ok(memberService.updateMe(memberId, request));
    }

    // 내 평점 목록 (명세 외 보조 API: 앱의 "내 평점" 화면용)
    @GetMapping("/me/ratings")
    public ApiResponse<List<RatingResponse>> getMyRatings(@LoginMemberId Long memberId) {
        return ApiResponse.ok(ratingService.getMyRatings(memberId));
    }
}
