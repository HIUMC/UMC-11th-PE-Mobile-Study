package com.umc.movie.controller;

import com.umc.movie.dto.ApiResponse;
import com.umc.movie.dto.CreateRatingRequest;
import com.umc.movie.dto.RatingResponse;
import com.umc.movie.dto.UpdateRatingRequest;
import com.umc.movie.interceptor.AuthInterceptor;
import com.umc.movie.config.SwaggerConfig;
import com.umc.movie.service.RatingService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;

@RestController
@Tag(name = "평점", description = "영화 평점 등록, 수정, 삭제와 유저별 조회 API")
@RequiredArgsConstructor // 클래스의 @RequestMapping("/members")를 지움. 남아 있으면 /members/ratings가 돼서 404
public class RatingController {

    private final RatingService ratingService;

    @Operation(summary = "유저별 평점 조회", description = "회원 한 명이 남긴 평점을 최신순으로 조회합니다. 토큰 없이 호출하는 공개 API입니다.")
    @ApiResponses({
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "200", description = "조회 성공. 공통 응답 없이 배열로 응답"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "404", description = "회원 없음, MEMBER404_1")
    })
    @GetMapping("/members/{memberId}/ratings") // 누구나 볼 수 있는 공개 목록이라 토큰 없이 그대로 둠. 클래스 매핑이 없어서 전체 경로로 적음
    public List<RatingResponse> getMemberRatings(@PathVariable Long memberId) { // 주소의 숫자를 Long으로 바꿔서 받음
        return ratingService.getRatingsByMember(memberId);
    }

    @Operation(summary = "평점 등록", description = "토큰의 주인인 회원이 TMDB 영화 하나에 1~5점 평점을 남깁니다. 토큰이 필요합니다.")
    @SecurityRequirement(name = SwaggerConfig.BEARER_AUTH)
    @ApiResponses({
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "201", description = "등록 성공, COMMON201"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "400", description = "입력값 검증 실패, COMMON4001"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "401", description = "토큰 없음 AUTH401_2, 무효 AUTH401_3, 만료 AUTH401_4"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "404", description = "회원 없음, MEMBER404_1"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "409", description = "이미 평점을 남긴 영화, RATING409_1")
    })
    @PostMapping("/ratings") // POST /ratings. 주소에서 memberId가 사라져서 클라이언트가 바꿔 보낼 수 없음
    public ResponseEntity<ApiResponse<RatingResponse>> create(
            @RequestAttribute(AuthInterceptor.MEMBER_ID) Long memberId, // 인터셉터가 토큰에서 꺼내 담아둔 값
            @Valid @RequestBody CreateRatingRequest request // 요청 Body는 그대로. 원래 memberId를 Body로 받지 않았음
    ) {
        RatingResponse response = ratingService.create(memberId, request);
        return ResponseEntity.status(201).body(ApiResponse.created("평점을 등록했습니다.", response));
    }

    @Operation(summary = "평점 수정", description = "내가 남긴 평점의 별점과 후기를 바꿉니다. 토큰이 필요합니다.")
    @SecurityRequirement(name = SwaggerConfig.BEARER_AUTH)
    @ApiResponses({
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "200", description = "수정 성공, COMMON200"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "400", description = "입력값 검증 실패, COMMON4001"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "401", description = "토큰 없음 AUTH401_2, 무효 AUTH401_3, 만료 AUTH401_4"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "403", description = "남의 평점, RATING403_1"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "404", description = "평점 없음, RATING404_1")
    })
    @PatchMapping("/ratings/{ratingId}") // PATCH는 일부만 고칠 때 쓰는 메서드. @PathVariable memberId는 지워서 값의 출처가 토큰 하나뿐
    public ResponseEntity<ApiResponse<RatingResponse>> update(
            @RequestAttribute(AuthInterceptor.MEMBER_ID) Long memberId,
            @PathVariable Long ratingId,
            @Valid @RequestBody UpdateRatingRequest request
    ) {
        RatingResponse response = ratingService.update(memberId, ratingId, request);
        return ResponseEntity.ok(ApiResponse.ok("평점을 수정했습니다.", response));
    }

    @Operation(summary = "평점 삭제", description = "내가 남긴 평점을 삭제합니다. 200과 result null로 응답합니다. 토큰이 필요합니다.")
    @SecurityRequirement(name = SwaggerConfig.BEARER_AUTH)
    @ApiResponses({
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "200", description = "삭제 성공, COMMON200"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "401", description = "토큰 없음 AUTH401_2, 무효 AUTH401_3, 만료 AUTH401_4"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "403", description = "남의 평점, RATING403_1"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "404", description = "평점 없음, RATING404_1")
    })
    @DeleteMapping("/ratings/{ratingId}")
    public ResponseEntity<ApiResponse<Void>> delete(
            @RequestAttribute(AuthInterceptor.MEMBER_ID) Long memberId,
            @PathVariable Long ratingId
    ) {
        ratingService.delete(memberId, ratingId);
        return ResponseEntity.ok(ApiResponse.ok("평점을 삭제했습니다.", null)); // 204는 Body를 못 실어서 200과 공통 응답으로 바꿈. result는 null
    }
}