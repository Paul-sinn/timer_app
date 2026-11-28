# Hatcho Christmas — coding agent pack v3

4종 × 1·2·3단계(최종진화)의 정적 이미지와 기본모션을 한 번에 전달하는 묶음입니다.
코딩 에이전트는 먼저 AGENT_HANDOFF.md와 animation.json을 읽으세요.

산타 1단계는 모든 자세에서 흰 콧수염 아래에 주황 부리가 보이도록 수정했습니다.

| 파일/폴더 | 용도 |
| --- | --- |
| base_sprites/ | 4종 × 3단계 기본 이미지 12장 |
| red_nose/, santa/, elf/, gift/ | 단계별 투명 PNG 모션, 스프라이트 시트, GIF |
| animation.json | 12개 모션 전체의 경로, 기본 이미지, 단계, 시간, 기준점 |
| AGENT_HANDOFF.md | 적용 방법과 코딩 에이전트에게 전달할 요청 |
| PREVIEW_All_Stages.gif | 4종 × 3단계 전체 모션 미리보기 |
| CONTACT_All_Stages.png | 전체 성장 단계 정지 미리보기 |
| ART_EDIT_PROMPT.md | 이번 콧수염 교정 원화의 제작 지시 |
| SHA256SUMS.txt | 압축에 포함된 파일의 SHA-256 |

PNG: 512×512 RGBA, 투명 배경. 총 48개 모션 프레임과 12개 기본 이미지.
단계별 시트: 2048×512, 왼쪽부터 00·01·02·03.
재생: 00(1100ms) → 01(450ms) → 02(1000ms) → 03(300ms) → 반복.
00과 02는 같은 기본 자세입니다. 고유 자세는 A/B/C 세 개입니다.
GIF의 크림 배경은 검토용이며 앱에는 투명 PNG를 사용합니다.
