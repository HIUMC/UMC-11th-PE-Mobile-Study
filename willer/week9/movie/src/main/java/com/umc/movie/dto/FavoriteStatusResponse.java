package com.umc.movie.dto;

public record FavoriteStatusResponse(boolean isFavorite) {} // 즐겨찾기하지 않았어도 오류가 아니라 false
