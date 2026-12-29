package com.umc.movie.config;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityScheme;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

@Configuration
public class SwaggerConfig { // 문서의 표지와 인증 방식을 등록

    public static final String BEARER_AUTH = "bearerAuth"; // 컨트롤러의 @SecurityRequirement(name = ...)와 같은 이름이어야 자물쇠가 연결됨

    @Bean
    public OpenAPI movieOpenAPI() {
        return new OpenAPI()
                .info(new Info()
                        .title("영화 평점 서비스 API")
                        .description("회원, 평점, 즐겨찾기 API 문서입니다.")
                        .version("v1"))
                .components(new Components() // 여기서는 인증 방식이 있다고 선언만 함. 어느 API에 필요한지는 컨트롤러에서 지정
                        .addSecuritySchemes(BEARER_AUTH, new SecurityScheme()
                                .type(SecurityScheme.Type.HTTP) // Authorization 헤더를 쓰는 방식
                                .scheme("bearer") // "Bearer {토큰}" 형태. Authorize 창에는 토큰만 넣으면 됨
                                .bearerFormat("JWT")));
    }
}
