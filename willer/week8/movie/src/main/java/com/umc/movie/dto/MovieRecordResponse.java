package com.umc.movie.dto;

public record MovieRecordResponse( // 저장된 평점과 즐겨찾기. addToFavorites가 false면 favorite은 null
                                   RatingResponse rating,
                                   FavoriteResponse favorite
) {}
