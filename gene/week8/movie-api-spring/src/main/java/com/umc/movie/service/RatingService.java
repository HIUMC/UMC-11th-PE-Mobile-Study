package com.umc.movie.service;

import com.umc.movie.domain.Member;
import com.umc.movie.domain.Rating;
import com.umc.movie.dto.CreateRatingRequest;
import com.umc.movie.dto.RatingResponse;
import com.umc.movie.dto.UpdateRatingRequest;
import com.umc.movie.exception.ApiException;
import com.umc.movie.repository.RatingRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

@Service
@RequiredArgsConstructor
@Transactional(readOnly = true)
public class RatingService {

    private final RatingRepository ratingRepository;
    private final MemberService memberService;

    public List<RatingResponse> getMyRatings(Long memberId) {
        return ratingRepository.findAllByMemberIdOrderByCreatedAtDesc(memberId).stream()
                .map(RatingResponse::from)
                .toList();
    }

    @Transactional
    public RatingResponse create(Long memberId, CreateRatingRequest request) {
        Member member = memberService.findMember(memberId);
        if (ratingRepository.existsByMemberIdAndMovieId(memberId, request.movieId())) {
            throw new ApiException(HttpStatus.CONFLICT, "RATING4091", "이미 평점을 남긴 영화입니다.");
        }
        Rating rating = new Rating(member, request.movieId(), request.score(), normalize(request.comment()));
        return RatingResponse.from(ratingRepository.saveAndFlush(rating));
    }

    @Transactional
    public RatingResponse update(Long memberId, Long ratingId, UpdateRatingRequest request) {
        Rating rating = findOwnedRating(memberId, ratingId);
        rating.update(request.score(), normalize(request.comment()));
        return RatingResponse.from(rating);
    }

    @Transactional
    public void delete(Long memberId, Long ratingId) {
        ratingRepository.delete(findOwnedRating(memberId, ratingId));
    }

    /** 평점이 존재하는지, 그리고 토큰의 주인 것이 맞는지 확인합니다. */
    private Rating findOwnedRating(Long memberId, Long ratingId) {
        Rating rating = ratingRepository.findById(ratingId)
                .orElseThrow(() -> new ApiException(HttpStatus.NOT_FOUND, "RATING4041", "존재하지 않는 평점입니다."));
        if (!rating.isOwnedBy(memberId)) {
            throw new ApiException(HttpStatus.FORBIDDEN, "RATING4031", "본인의 평점만 수정하거나 삭제할 수 있습니다.");
        }
        return rating;
    }

    private String normalize(String comment) {
        if (comment == null || comment.isBlank()) {
            return null;
        }
        return comment.trim();
    }
}
