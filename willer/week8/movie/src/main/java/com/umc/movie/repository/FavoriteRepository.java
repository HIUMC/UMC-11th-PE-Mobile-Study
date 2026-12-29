package com.umc.movie.repository;

import com.umc.movie.entity.Favorite;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface FavoriteRepository extends JpaRepository<Favorite, Long> {
    List<Favorite> findByMember_MemberIdOrderByFavoriteIdDesc(Long memberId); // 내 즐겨찾기만 최신 등록순으로
    Optional<Favorite> findByMember_MemberIdAndMovieId(Long memberId, Long movieId); // 해제할 때 관계 한 행을 꺼냄
    boolean existsByMember_MemberIdAndMovieId(Long memberId, Long movieId); // 이미 즐겨찾기했는지 확인
}
