package com.umc.movie.entity;

import jakarta.persistence.*;
import lombok.AccessLevel;
import lombok.Builder;
import lombok.Getter;
import lombok.NoArgsConstructor;

@Entity
@Table(name = "favorite", uniqueConstraints = @UniqueConstraint(columnNames = {"member_id", "movie_id"})) // 한 회원이 같은 영화를 한 번만. movie_id만 걸면 서비스 전체에서 한 명만 즐겨찾기할 수 있게 됨
@Getter
@NoArgsConstructor(access = AccessLevel.PROTECTED)
public class Favorite extends BaseTimeEntity { // 영화의 속성이 아니라 회원과 영화의 관계. 생성, 수정 시각은 부모에게 물려받음

    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    @Column(name = "favorite_id")
    private Long favoriteId;

    @ManyToOne(fetch = FetchType.LAZY) // 즐겨찾기의 주인. 토큰에서 꺼낸 회원
    @JoinColumn(name = "member_id", nullable = false)
    private Member member;

    @Column(name = "movie_id", nullable = false) // TMDB 영화 id. 영화 테이블이 없어서 외래 키가 아님
    private Long movieId;

    @Builder
    public Favorite(Member member, Long movieId) {
        this.member = member;
        this.movieId = movieId;
    }
}
