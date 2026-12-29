package com.umc.movie.repository;

import com.umc.movie.domain.Rating;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface RatingRepository extends JpaRepository<Rating, Long> {
    boolean existsByMemberIdAndMovieId(Long memberId, Long movieId);
    List<Rating> findAllByMemberIdOrderByCreatedAtDesc(Long memberId);
}
