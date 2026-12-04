package com.umc.movie.controller;

import com.umc.movie.auth.LoginMemberId;
import com.umc.movie.common.ApiResponse;
import com.umc.movie.dto.CreateRatingRequest;
import com.umc.movie.dto.RatingResponse;
import com.umc.movie.dto.UpdateRatingRequest;
import com.umc.movie.service.RatingService;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

/** 6주차 /members/{memberId}/ratings → 7주차 /ratings. memberId는 토큰이 알려줍니다. */
@RestController
@RequestMapping("/v7/ratings")
@RequiredArgsConstructor
public class RatingController {

    private final RatingService ratingService;

    @PostMapping
    public ResponseEntity<ApiResponse<RatingResponse>> create(@LoginMemberId Long memberId,
                                                              @Valid @RequestBody CreateRatingRequest request) {
        return ResponseEntity.status(HttpStatus.CREATED).body(ApiResponse.created(ratingService.create(memberId, request)));
    }

    @PatchMapping("/{ratingId}")
    public ApiResponse<RatingResponse> update(@LoginMemberId Long memberId,
                                              @PathVariable Long ratingId,
                                              @Valid @RequestBody UpdateRatingRequest request) {
        return ApiResponse.ok(ratingService.update(memberId, ratingId, request));
    }

    // 6주차 204 → 7주차 200. 공통 응답 형식을 유지하려고 result에 null을 담습니다.
    @DeleteMapping("/{ratingId}")
    public ApiResponse<Void> delete(@LoginMemberId Long memberId, @PathVariable Long ratingId) {
        ratingService.delete(memberId, ratingId);
        return ApiResponse.ok(null);
    }
}
