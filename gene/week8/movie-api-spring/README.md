# movie-api-spring (7주차 v7)

JWT 기반 인증을 붙인 영화 평점 API 서버입니다. (Spring Boot 4.1.1 / Java 17 / H2 인메모리 DB)

## 실행

```bash
cp .env.example .env   # .env는 .gitignore에 포함되어 있습니다
export $(cat .env | xargs)
./gradlew bootRun
```

`JWT_SECRET`은 32자 이상이어야 하며, `JWT_ACCESS_EXPIRATION`은 초 단위입니다.

## API

| API | Method | URL | 인증 | 성공 |
| --- | --- | --- | --- | --- |
| 회원가입 | POST | /v7/members | - | 201 |
| 로그인 | POST | /v7/auth/login | - | 200 |
| 내 정보 조회 | GET | /v7/members/me | Bearer | 200 |
| 내 정보 수정 | PATCH | /v7/members/me | Bearer | 200 |
| 평점 등록 | POST | /v7/ratings | Bearer | 201 |
| 평점 수정 | PATCH | /v7/ratings/{ratingId} | Bearer | 200 |
| 평점 삭제 | DELETE | /v7/ratings/{ratingId} | Bearer | 200 (result: null) |
| 내 평점 목록 (보조) | GET | /v7/members/me/ratings | Bearer | 200 |

모든 응답은 `{ isSuccess, code, message, result }` 형식입니다.

## 실패 코드

| HTTP | code | 상황 |
| --- | --- | --- |
| 400 | COMMON400 | 입력값 검증 실패, 깨진 JSON, 경로 변수 형식 오류 |
| 401 | AUTH4010 | Authorization 헤더 없음 |
| 401 | AUTH4011 | 이메일 또는 비밀번호 불일치 |
| 401 | AUTH4012 | 토큰 만료 |
| 401 | AUTH4013 | 토큰 위조/형식 오류 |
| 403 | RATING4031 | 다른 사람의 평점 수정/삭제 |
| 404 | MEMBER4041 / RATING4041 | 회원·평점 없음 |
| 409 | MEMBER4091 / MEMBER4092 | 이메일·닉네임 중복 |
| 409 | RATING4091 | 같은 영화에 평점 중복 등록 |
