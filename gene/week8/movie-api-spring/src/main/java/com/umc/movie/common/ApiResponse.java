package com.umc.movie.common;

import com.fasterxml.jackson.annotation.JsonProperty;
import com.fasterxml.jackson.annotation.JsonPropertyOrder;

/** 성공이든 실패든 isSuccess/code/message/result 네 개로 감싸는 공통 응답 형식 */
@JsonPropertyOrder({"isSuccess", "code", "message", "result"})
public record ApiResponse<T>(
        @JsonProperty("isSuccess") boolean isSuccess,
        String code,
        String message,
        T result
) {
    public static <T> ApiResponse<T> success(String code, String message, T result) {
        return new ApiResponse<>(true, code, message, result);
    }

    public static <T> ApiResponse<T> ok(T result) {
        return success("COMMON200", "요청에 성공했습니다.", result);
    }

    public static <T> ApiResponse<T> created(T result) {
        return success("COMMON201", "생성에 성공했습니다.", result);
    }

    public static <T> ApiResponse<T> failure(String code, String message) {
        return new ApiResponse<>(false, code, message, null);
    }
}
