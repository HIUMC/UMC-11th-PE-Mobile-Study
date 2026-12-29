package com.umc.movie.service;

import com.umc.movie.domain.Member;
import com.umc.movie.dto.MemberResponse;
import com.umc.movie.dto.SignUpRequest;
import com.umc.movie.dto.SignUpResponse;
import com.umc.movie.dto.UpdateMemberRequest;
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
public class MemberService {

    private final MemberRepository memberRepository;
    private final PasswordEncoder passwordEncoder;

    @Transactional
    public SignUpResponse signUp(SignUpRequest request) {
        String email = request.email().trim();
        String nickname = request.nickname().trim();

        if (memberRepository.existsByEmail(email)) {
            throw new ApiException(HttpStatus.CONFLICT, "MEMBER4091", "이미 가입된 이메일입니다.");
        }
        if (memberRepository.existsByNickname(nickname)) {
            throw new ApiException(HttpStatus.CONFLICT, "MEMBER4092", "이미 사용 중인 닉네임입니다.");
        }

        Member member = new Member(email, passwordEncoder.encode(request.password()), nickname);
        return SignUpResponse.from(memberRepository.save(member));
    }

    public MemberResponse getMe(Long memberId) {
        return MemberResponse.from(findMember(memberId));
    }

    @Transactional
    public MemberResponse updateMe(Long memberId, UpdateMemberRequest request) {
        Member member = findMember(memberId);
        String nickname = request.nickname().trim();

        if (!nickname.equals(member.getNickname()) && memberRepository.existsByNickname(nickname)) {
            throw new ApiException(HttpStatus.CONFLICT, "MEMBER4092", "이미 사용 중인 닉네임입니다.");
        }
        member.changeNickname(nickname);
        memberRepository.flush(); // 응답 전에 유니크 제약 위반을 드러냅니다
        return MemberResponse.from(member);
    }

    /** 토큰은 유효하지만 그 사이 회원이 사라진 경우 */
    Member findMember(Long memberId) {
        return memberRepository.findById(memberId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "MEMBER4041", "존재하지 않는 회원입니다."));
    }
}
