enum LoadPhase { // 목록 화면이 가질 수 있는 상태 이름표
  idle, // 아직 요청하지 않음
  loading, // 첫 로딩 중. 검색어나 장르가 바뀐 새 조건의 첫 page 포함
  ready, // 보여줄 목록이 있음
  empty, // 요청은 성공했지만 결과가 없음
  error, // 첫 조회 실패
}
// 다음 page를 불러오는 중에는 ready 목록을 지우지 않고 ViewModel의 isLoadingMore로 구분
