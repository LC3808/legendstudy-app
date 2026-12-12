# Current Status

이 파일은 급식 작업 브랜치의 검수 상태다. 공식 운영/출시·내신 최신 상태는 [origin/main Wiki](https://github.com/LC3808/legendstudy-app/blob/main/wiki/current-status.md)를 따른다. 기존 task snapshot의 과거 APP89 후보/오답 미배포 문구는 이 작업의 출시 판단 근거로 사용하지 않는다. 과거 근거는 Git 이력·기존 release/feature 문서에 보존한다.

**급식 PARTIAL:** [구현·검수·남은 범위](roadmap-monetization-and-in-app-learning.md#meal-community-20261212). APP91 source9d668c2d 기반 독립 branch/worktree. [Muselry 자산 이식·양방향차단](roadmap-monetization-and-in-app-learning.md#muselry-reuse--20261212). Native 피드/작성/수정/댓글/좋아요/MY/신고·차단/관리자, RLS/RPC/private media/탈퇴 cleanup 구현. SQL113/이식6·화면8/급식·탈퇴회귀51/Deno26 PASS, 변경파일 Analyze PASS. Android debug/iOS simulator/격리 Web 검수판 BUILT. 실제 Flutter 개별12스크린샷 확인, 로컬 DB 댓글 저장1 확인.

APP91 양OS1.0.9(91) RELEASED는 Owner12/12 확인(공식 main 기준). 내신 LAB 소비자UI 개선은 별도 worktree에서 진행·보존하며 급식 코드와 병합하지 않았다. 운영 DB/Edge/Store 변경0, feature flag 기본OFF. 다음: 실제기기 카메라/HEIC·권한·네트워크 QA, Owner 승인 후 운영 JWT/Storage/탈퇴·cleanup/관리자 E2E 및 적용. 원격 hosted 검수판·새 댓글/좋아요 push는 미구현. 스토어 UPLOADED/SUBMITTED/APPROVED/RELEASED 아님.

공식 main Wiki 선택 게시와 official checker가 인수인계 완료 조건이며 이 task commit만으로 완료를 주장하지 않는다.

## P0 논술 LAB 운영 장애 — 2026-11-26 22:43 KST Owner 보고

운영 Registry 복구 DONE은 공식 main 및 [기존 복구 기록](finance-auth-renewal-20261117.md)을 따른다. 급식 작업에서 변경 없음.

## Daily Sync status

[자료 closeout](materials-final-closeout-2026-09-27.md) 보존. 급식 작업은 자료 ingestion/Taxonomy를 변경하지 않는다. 현재 운영 상태는 공식 main을 따른다.

<!-- handoff-status -->
```json
{
  "wiki_branch": "main",
  "last_verified": "2026-12-12",
  "release_record": "pdf-white-screen-hotfix-20261117.md",
  "candidate": null,
  "unreleased": [
    "내신A/B/C·소비자UI 격리검수;운영Migration/배포미승인·프리미엄HOLD",
    "급식 커뮤니티 격리 구현·검수판 BUILT; 운영 Migration/배포 승인 대기"
  ],
  "web": {
    "source": "dd71b63fe7c57264c3375e250fdab467dea4186f",
    "deployment": "224662a3-98c7-4e7f-9e42-28706965c6e0",
    "state": "DEPLOYED",
    "evidence": "signup-credit-policy-two-20261125.md"
  },
  "worker": {
    "essay_version": "29f4f6cc-433f-4e8e-8da4-9ca5710f2e71",
    "finance_version": "d14a757e-5b46-448c-8b66-325d181c2a9f",
    "evidence": "project-cross-review-20261125.md"
  },
  "db": "무료오답20261212050511 APPLIED·postflight PASS_SCOPED;38응시/461발생/339고유/3해시불변. 기존배지H·cron·G ON보존",
  "payment": "Toss LIVE 유지,이번 변경0",
  "finance": "11/29 01:00:35 새 인증 전환;active 만료12/6 01:00:35 KST;11/30읽기성공;CF내부로그 NOT_TESTED",
  "development": {
    "app": "codex/internal-lab-phase1-20261212",
    "backend": "codex/material-service-app-20261022",
    "web": "codex/lab-admin-operations-20261114",
    "meal": "codex/meal-community-20261212"
  },
  "work": [
    "내신A/B/C SQL318·Rule98 근거보존·소비자UI개선·APP91보존",
    "APP90 잔여 실기기QA/복원/동일앱업데이트 NOT_TESTED",
    "배지/삭제ACK24h PASS; 신규지급E2E NOT_TESTED",
    "품질 Q15/Owner 집계·E18 별도 보완",
    "급식 SQL60/Flutter6+회귀51/Deno26 PASS; Android debug/iOS simulator/Web BUILT"
  ],
  "blocked": [
    "현재 무료오답 DB/서명빌드 차단0; 실제실기기/외부E2E NOT_TESTED 배포후",
    "과거 Android 삭제 전 로컬 원본 복원 불입증"
  ],
  "approval": [
    "공식 내부테스트 업로드/운영앱 업데이트 설치",
    "q1 실제 복구",
    "부분 재생성/상한 활성화",
    "Q15 DB/Owner 역할 계약",
    "프리미엄 콘텐츠 공개/구독 활성화 별도"
  ],
  "next": [
    "내신소비자UI검수·Hosted연결준비·대학rule증분;전면설계반복없음",
    "배포후 dedicated계정 Auth/탈퇴HTTP/학습·배지queue·오답실사용·성능검증",
    "콘텐츠검증유형만확대/권리·운영공개별도"
  ],
  "release_record_scope": "APP88 historical source baseline for existing checker; latest public release is current_store_release",
  "current_store_release": {
    "version": "1.0.9",
    "build": 91,
    "source": "9d668c2d96519557ddcdd44b52c1f12d69a75b27",
    "platforms": {
      "android": "RELEASED",
      "ios": "RELEASED"
    },
    "owner_confirmed": "2026-12-12",
    "released_on": "2026-12-12",
    "date_basis": "Owner confirmation; exact platform public timestamps not independently verified",
    "evidence": "app-release-89-preparation-20261125.md"
  },
  "candidate_absence_reason": "APP91 RELEASED; 다음 Store 후보 미지정. 내신 격리후보는 출시 후보 아님."
}
```
