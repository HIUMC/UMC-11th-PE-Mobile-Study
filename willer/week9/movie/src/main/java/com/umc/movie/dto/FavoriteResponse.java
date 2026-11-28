package com.umc.movie.dto;

import com.umc.movie.entity.Favorite;

import java.time.LocalDateTime;

public record FavoriteResponse( // 즐겨찾기 하나의 응답 모양. Member 정보는 뺌
                                Long favoriteId,
                                Long movieId,
                                LocalDateTime createdAt
) {
    public static FavoriteResponse from(Favorite favorite) {
        return new FavoriteResponse(
                favorite.getFavoriteId(),
                favorite.getMovieId(),
                favorite.getCreatedAt()
        );
    }
}
