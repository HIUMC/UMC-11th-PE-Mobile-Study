package com.umc.movie.auth;

import com.umc.movie.exception.ApiException;
import org.springframework.core.MethodParameter;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.bind.support.WebDataBinderFactory;
import org.springframework.web.context.request.NativeWebRequest;
import org.springframework.web.context.request.RequestAttributes;
import org.springframework.web.method.support.HandlerMethodArgumentResolver;
import org.springframework.web.method.support.ModelAndViewContainer;

@Component
public class LoginMemberIdArgumentResolver implements HandlerMethodArgumentResolver {

    @Override
    public boolean supportsParameter(MethodParameter parameter) {
        return parameter.hasParameterAnnotation(LoginMemberId.class)
                && Long.class.equals(parameter.getParameterType());
    }

    @Override
    public Object resolveArgument(MethodParameter parameter, ModelAndViewContainer mavContainer,
                                  NativeWebRequest webRequest, WebDataBinderFactory binderFactory) {
        Object memberId = webRequest.getAttribute(JwtAuthInterceptor.MEMBER_ID_ATTRIBUTE,
                RequestAttributes.SCOPE_REQUEST);
        if (memberId == null) {
            // 관문(인터셉터) 경로 등록을 빠뜨린 경우를 막는 안전장치
            throw new ApiException(HttpStatus.UNAUTHORIZED, "AUTH4010", "로그인이 필요합니다.");
        }
        return memberId;
    }
}
