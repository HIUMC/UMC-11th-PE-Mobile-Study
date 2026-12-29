package com.umc.movie.controller;

import com.umc.movie.dto.ApiResponse;
import com.umc.movie.dto.EmailCheckResponse;
import com.umc.movie.dto.MemberInfoResponse;
import com.umc.movie.dto.MemberResponse;
import com.umc.movie.dto.MemberUpdateRequest;
import com.umc.movie.dto.NicknameCheckResponse;
import com.umc.movie.dto.SignUpRequest;
import com.umc.movie.interceptor.AuthInterceptor;
import com.umc.movie.config.SwaggerConfig;
import com.umc.movie.service.MemberService;
import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.responses.ApiResponses;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

@RestController // 반환한 객체를 JSON으로 바꿔 응답 Body에 담음
@RequiredArgsConstructor
@Tag(name = "회원", description = "회원가입, 중복 확인, 내 정보 API")
@RequestMapping("/members") // 이 클래스의 모든 주소 앞에 /members가 붙음
public class MemberController {

    private final MemberService memberService;

    @Operation(summary = "닉네임 중복 확인", description = "사용할 수 있으면 available이 true입니다. 토큰 없이 호출하는 공개 API입니다.")
    @GetMapping("/nickname/{nickname}") // GET /members/nickname/수현
    public NicknameCheckResponse checkNickname(@PathVariable String nickname) { // 주소의 {nickname} 자리 값을 꺼냄
        return memberService.checkNickname(nickname);
    }

    @Operation(summary = "이메일 중복 확인", description = "사용할 수 있으면 available이 true입니다. 토큰 없이 호출하는 공개 API입니다.")
    @GetMapping("/email/{email}") // GET /members/email/noco@umc.com
    public EmailCheckResponse checkEmail(@PathVariable String email) {
        return memberService.checkEmail(email);
    }

    @Operation(
            summary = "회원가입",
            description = "이메일, 비밀번호, 닉네임으로 회원을 등록합니다. 토큰이 없어도 호출할 수 있는 공개 API입니다."
    )
    @ApiResponses({
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "201", description = "회원가입 성공, COMMON201"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "400", description = "입력 규칙 위반, COMMON4001"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "409", description = "이미 사용 중인 이메일이나 닉네임, COMMON4092")
    })
    @PostMapping // POST /members
    public ResponseEntity<ApiResponse<MemberResponse>> signUp( // ResponseEntity로 감싸야 상태 코드를 201로 바꿀 수 있음
                                                               @Valid @RequestBody SignUpRequest request // @RequestBody는 JSON Body를 DTO로 바꿈. @Valid가 있어야 DTO의 검증 규칙이 실행됨
    ) {
        MemberResponse response = memberService.signUp(request);
        return ResponseEntity.status(201)
                .body(ApiResponse.created("회원가입에 성공했습니다.", response));
    }

    @Operation(summary = "내 정보 조회", description = "토큰의 주인인 회원의 이메일, 닉네임, 가입일을 조회합니다. 토큰이 필요합니다.")
    @SecurityRequirement(name = SwaggerConfig.BEARER_AUTH) // 공개 API와 섞인 컨트롤러라 메서드마다 자물쇠를 붙임
    @ApiResponses({
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "200", description = "조회 성공, COMMON200"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "401", description = "토큰 없음 AUTH401_2, 무효 AUTH401_3, 만료 AUTH401_4"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "404", description = "회원 없음, MEMBER404_1")
    })
    @GetMapping("/me") // GET /members/me. 주소에 누구인지가 없고 토큰이 알려줌
    public ResponseEntity<ApiResponse<MemberInfoResponse>> getMyInfo(
            @RequestAttribute(AuthInterceptor.MEMBER_ID) Long memberId // 인터셉터가 setAttribute로 담아둔 값을 꺼냄
    ) {
        MemberInfoResponse response = memberService.getMyInfo(memberId);
        return ResponseEntity.ok(ApiResponse.ok("회원 정보를 조회했습니다.", response));
    }

    @Operation(summary = "내 정보 수정", description = "토큰의 주인인 회원의 닉네임을 수정합니다. 토큰이 필요합니다.")
    @SecurityRequirement(name = SwaggerConfig.BEARER_AUTH)
    @ApiResponses({
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "200", description = "수정 성공, COMMON200"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "400", description = "닉네임 규칙 위반, COMMON4001"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "401", description = "토큰 없음 AUTH401_2, 무효 AUTH401_3, 만료 AUTH401_4"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "404", description = "회원 없음, MEMBER404_1"),
            @io.swagger.v3.oas.annotations.responses.ApiResponse(responseCode = "409", description = "다른 회원이 쓰는 닉네임, MEMBER409_1")
    })
    @PatchMapping("/me") // PATCH /members/me
    public ResponseEntity<ApiResponse<MemberInfoResponse>> updateMyInfo(
            @RequestAttribute(AuthInterceptor.MEMBER_ID) Long memberId,
            @Valid @RequestBody MemberUpdateRequest request
    ) {
        MemberInfoResponse response = memberService.updateMyInfo(memberId, request);
        return ResponseEntity.ok(ApiResponse.ok("회원 정보를 수정했습니다.", response));
    }
}