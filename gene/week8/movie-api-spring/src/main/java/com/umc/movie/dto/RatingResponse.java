package com.umc.movie.dto;

import com.fasterxml.jackson.annotation.JsonFormat;
import com.umc.movie.domain.Rating;

import java.time.LocalDateTime;

public record RatingResponse(
        Long ratingId,
        Long movieId,
        Integer score,
        String comment,
        @JsonFormat(pattern = "yyyy-MM-dd'T'HH:mm:ss") LocalDateTime createdAt
) {
    public static RatingResponse from(Rating rating) {
        return new RatingResponse(rating.getId(), rating.getMovieId(), rating.getScore(),
                rating.getComment(), rating.getCreatedAt());
    }
}
