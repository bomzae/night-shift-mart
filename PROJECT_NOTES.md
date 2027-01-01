# NIGHT SHIFT MART — 개발 메모

## Prompt 14.18.3 — QA-14182-GRIP-001 동작 중 상품 파지

[동기화 영상과 틱별 비교](artifacts/prompt14_18_3/index.html) · [대표 프레임](artifacts/prompt14_18_3/comparison/peaks.png) · [동작별 원자료](artifacts/prompt14_18_3/qa/comparison.csv) · [장애물·해제](artifacts/prompt14_18_3/qa/obstacles.csv) · [회귀 검사](artifacts/prompt14_18_3/qa/regression.csv)

### 재현과 원인

- develop `ad5674d`에서 별도 gameplay-qa의 audit14182 인덱스, CSV, 최대 오차 캡처, 영상과 재현 코드를 읽기 전용으로 대조했다. 원본으로 재현한 장갑 정점·상품 삼각형 기록의 첫 3,240틱은 독립 QA의 `motion.bin`과 바이트 단위로 일치했다.
- 조준 방향이 빠르게 바뀌면 기존 목표가 몸 반대편으로 이동했고 강체는 속도·가속도 제한을 받으며 원호의 안쪽을 가로질렀다. 상품의 실제 회전도 따로 지연됐다. 두 손은 이미 새 카메라 축에서 접촉면을 고르고 직원의 어깨는 새 방향을 향했다. 먼 손은 팔의 가동 범위를 벗어나고 가까운 손은 상품 안으로 들어갔다. 좌우 반복 시 플레이어와 상품 중심 사이 최소 수평 거리가 0.195m였다.
- 웅크리기에서 풀리는 순간 운반 높이가 바뀌고 점프가 시작됐다. 상품의 수직 속도와 접힌 상체가 따라오는 속도가 달랐다. 급정지와 착지에서도 실제 상품의 관성 때문에 어깨와 상품의 거리가 변했다.

### 적용 범위

- `player_interaction.gd`에서 활성 상품을 회수한 뒤 이동·회전·자세 변화가 생기면 운반 목표와 실제 강체의 회전이 같은 수평 방향을 따라가게 했다. 질량과 반경에 따라 회전 속도를 제한하고, 입력을 짧게 예측한다. 기존 선속도 상한 8m/s 안에서 자유 운반 시 추종 계수 42, 가속도 상한 140m/s²를 적용한다. 자세 전환 중 높이와 깊이도 함께 보간한다. 가만히 들어 올리는 구간, 재진열과 투척 준비에는 기존 추종값을 사용하고 해제 시 되돌린다.
- 현재 회전한 상자와 상품에서 목표까지의 이동 경로, 속도에 따른 제동 거리를 검사한다. 정지한 채 벽을 향해 돌릴 때 도달 가능한 마지막 방향에서 멈춘다. 운반·회수 중 빠르게 매대를 가로지르는 회전(초당 3rad 초과)에는 매대 삽입을 잠시 건너뛴다. 회전이 느려지면 즉시 다시 조준할 수 있다. 매대에서 꺼내며 돌릴 때는 먼저 통로 쪽으로 뺀다.
- `staff_motion.gd`, `staff_hands.gd`에서 두 시점 모두 실제 플레이어→상품 방향을 기준으로 좌우 접촉면을 정한다. 몸통은 운반 방향을 따르고 머리는 시선을 앞서 따라간다. 상대 높이와 여유 거리를 반영해 상체를 편다. 어깨 이동 한계 116mm와 팔 배율 1을 유지했다. 물리 상품과 가시 모델의 변환이 일치하고 강체가 자유롭게 움직이는지 매 틱 검사했다.
- Grab 2.8m, 투척 충격량, 질량, Collider, 피해·가격, 직원·상품 외형, 배치·초기 재고, 호환용 appliance 및 기존 Known TODO는 유지했다.

### 전후 비교

Godot 4.7.2 Main에서 상품 4종에 동일 입력을 재생했다. 60Hz로 일반 90°, 급회전 90°·135°, 좌우 반전, 이동 중 회전, 점프, 웅크린 직후 점프, 이동·점프·급정지와 착지, 상하 조준을 각 90틱 기록했다. 일반 135°는 기존 기록 뒤에 대조군으로 추가했다. 영상은 원래 9동작, 아래 표는 10동작 전체다.

| 상품별 영상 | 최대 분리 mm | 분리 25mm 초과 최장 초 | 최대 관통 mm | 관통 25mm 초과 최장 초 |
| --- | ---: | ---: | ---: | ---: |
| [프라이팬](artifacts/prompt14_18_3/animation/frying_pan.mp4) | 250.479 → 2.005 | 0.2167 → 0 | 37.525 → 0 | 0.0833 → 0 |
| [TV](artifacts/prompt14_18_3/animation/tv.mp4) | 240.173 → 2.004 | 0.3667 → 0 | 112.496 → 0 | 0.5000 → 0 |
| [빵](artifacts/prompt14_18_3/animation/bread.mp4) | 195.002 → 1.984 | 0.1667 → 0 | 103.723 → 1.892 | 0.1833 → 0 |
| [쌀](artifacts/prompt14_18_3/animation/rice_bag.mp4) | 204.566 → 1.985 | 0.1833 → 0 | 127.541 → 0 | 0.8167 → 0 |

- [측정 코드](artifacts/prompt14_18_3/qa/measure.py)는 각 손의 장갑 정점에서 실제 GLB 표면 삼각형까지 최단 거리와 닫힌 메시 안에 든 정점의 최대 깊이를 독립 계산한다. 매 틱 양손 중 더 큰 값을 취한다. 최댓값과 최장 연속 시간은 서로 다른 동작에서 나올 수 있다. 정점 표본으로 모든 면·모서리 교차를 배제할 수는 없다.
- 총 3,600틱에서 25mm 초과 분리 149 → 0틱, 관통 307 → 0틱이다. TV 좌우 반전 분리는 240.173 → 2.003mm, 급정지·착지 관통은 110.958 → 0mm다. 수정 후 남은 최대 관통은 빵 이동 중 회전 29틱 오른손 1.892mm다.
- 좌우 반복 최소 수평 거리는 0.617m로 늘었다. 시선과 운반물 중심의 수평 방위 최대 차이는 일반 회전 9.0° → 3.0°, 빠른 90° 72.9° → 52.8°, 빠른 135° 70.9° → 38.0°, 이동 중 회전 64.5° → 9.8°다. 2.5Hz로 ±90°를 반복하면 161.5° → 110.2°로 줄어도 1인칭 시야를 잠시 벗어난다. 카메라를 강제로 돌리거나 상품을 순간이동시키지 않았다.

### 벽, 매대, 재진열

- [추가 검사](artifacts/prompt14_18_3/qa/limits.gd)에서 벽·좁은 통로·일반 Drop/Throw 중 네 상품 최대 분리와 관통은 각각 3.649mm 이하다. 벽 8틱, 매대 48틱 시점에 놓거나 던지는 16건 모두 소유가 해제됐다. 해제 직전 최대 분리 193.455 → 2.003mm, 관통 115.839 → 0mm다. 해제 후 비행은 손 거리 집계에서 제외했다.
- 실제 매대 시험은 재진열 조준을 유지해 상품이 아직 매대에 있는 상태에서 회전을 시작한다. 회수 중 최대 간격은 프라이팬 924.618 → 940.683mm, TV 713.436 → 680.317mm, 빵 447.848 → 1.973mm, 쌀 958.168 → 966.163mm다. 이 첫 접근도 장애물 표에 포함했다. 양손 25mm 이내에 도달하기까지 각각 17·15·0·17틱이 걸렸다. 이후 다시 25mm를 넘지 않았고 매대 회전 중 장갑 관통은 0mm였다.
- [물리 검사](artifacts/prompt14_18_3/qa/obstructions.txt)에서 원본 회전·장애물·해제 20건, 실제 카트 적재 5건, 매대 근처 4종 회전을 확인했다. 좁은 통로 추가 검사에서 QA와 같은 96% 상자 내부 겹침은 0틱이다. 원래 상자 모서리로도 별도 대조했다. 네 상품은 벽 경계 초과 0mm, 전자레인지 0.094mm, 진공청소기 0.329mm였다. 실제 Collider 크기는 그대로다.
- [안정 파지](artifacts/prompt14_18_3/qa/settled_results.csv) 18종 × 시작 방향 3종 × 7자세 모두 통과했다. 최대 분리 4.5mm, 관통 0mm다. [앞·안쪽 재진열](artifacts/prompt14_18_3/qa/stock.txt) 36/36에서 미리보기와 재고 등록을 확인했다. 수박 앞·안쪽·가장자리 즉시 반환 9/9, 외부 충격 시 비고정 상태로 낙하·재고 이탈 9/9였다.

### 검사 이력과 수동 확인

- [초기 실패와 재검사](artifacts/prompt14_18_3/qa/issues.txt)에서 기존 코드로 새 동작 검사를 실행하면 14개 상품·동작 조합이 실패했다. 초기 보정 후 빵 점프 27.094mm가 남아 상체를 펴는 중간 자세를 수정했다. 좁은 통로에서 프라이팬·쌀·전자레인지가 잠시 벽을 침범해 속도와 제동 거리 검사, 회전 정지 중 추종 보정을 추가했다.
- 정지 파지부터 추종력을 높였던 중간 버전에서 KING RAT의 캔 연속 명중 횟수, 예고 중 접지, 매대 근처 상승 조건 3개가 실패했다. 기존 정지 파지를 보존한 뒤 `prompt14_13_1_ground` 114 PASS, 11개 RESULT 행이 독립 QA와 일치했다. 기존 assertion 변경 없음.
- `tests/run_headless.ps1`로 14.18 관련 87개와 14.18.1의 3개, 신규 `prompt14_18_3_dynamic`을 합쳐 최종 91/91 스크립트, 5,435 PASS다. 새 복사본의 첫 fontdata 로드 오류는 기존 runner의 캐시 재임포트로 해소됐다. 최종 임포트와 검사 로그에 오류·경고가 없었다. [Main smoke](artifacts/prompt14_18_3/qa/smoke.txt) 600틱에서 재고 131개와 배송 6개를 확인했다.
- 촬영 스크립트의 headless 문법 검사 후 실제 창 1회로 같은 틱의 1인칭과 외부 화면을 촬영했다. 원본 QA 화면과 합쳐 1920×1080, 60fps, 상품당 810프레임을 만들고 주요 프레임을 열어 확인했다. 촬영 후 좁은 통로의 정지 제동을 추가 보정했다. 최종 headless와 창 촬영의 3,600틱 메시 기록은 동일했다. 실창 재촬영은 하지 않았다.
- 재검사는 `./tests/run_headless.ps1 -Tests prompt14_18_3_dynamic -Tag grip183` 후 `python -B artifacts/prompt14_18_3/qa/measure.py .godot/headless_grip183/.godot/motion183/motion.bin .godot/grip183 --verify`로 진행한다. [압축 기록](artifacts/prompt14_18_3/qa/motion_traces.zip)에는 전후 동작과 안정 자세가 있으며 안정 기록은 `--settled --verify`로 검사한다.
- 수동 확인은 빠른 좌우 반전 시 시야 복귀, 좁은 벽 앞에서 방향을 반대로 돌릴 때의 무게감, 웅크린 직후 점프와 착지, 낮은 선반에서 꺼내는 도중 급회전과 의도적인 재진열 전환, 투척 타이밍을 우선한다.

## Prompt 14.18.1 — 회전 후 파지와 즉시 재진열

[프라이팬·TV·빵·쌀 비교](artifacts/prompt14_18_1/comparison/before_after.png) · [18종 양손 간격](artifacts/prompt14_18_1/qa/grip_settled_surface.csv) · [전환 전](artifacts/prompt14_18_1/qa/before_transition.csv) · [전환 후](artifacts/prompt14_18_1/qa/after_transition.csv) · [회귀 결과](artifacts/prompt14_18_1/qa/regression.csv)

### QA-1418-GRIP-001

- 기준은 develop `9437d2a`다. gameplay-qa의 audit1418 자료는 읽기 전용으로 참조했다. 원본 코드로 재현한 정면 → +135° → 아래·위 각 0.9rad → 웅크리기 90건은 QA 양손 CSV와 최대 0.001mm 차이다. 정면은 전부 통과했지만 회전 이후 12종에서 25mm를 초과했다.
- 손과 운반 목표는 시선을 따라 돌았으나 상품은 월드 회전 0°에 머물렀다. 프라이팬을 든 웅크리기에서 상대 깊이가 1.270m로 늘고 장갑이 팬의 빈 모서리를 향했다. TV 아래 조준에서도 한 손이 화면에서 137.494mm 떨어졌다. 원래의 팔 가동 범위로 이 목표를 따라갈 수 없었다.
- 자유 운반 중인 비구형 활성 상품의 실제 강체를 수평 시선에 맞춰 제한된 각속도로 돌린다. 다음 회전 자세의 충돌을 검사하며 선반 진입·꺼내기, 장애물, 투척 충전 중에는 이 조향을 적용하지 않는다. 비스듬한 상자의 과대 계산된 깊이와 고각·저각 도달점, 웅크리기 시 거리(−5cm)와 팔 전환을 보정했다. 기존 2.8m 탐색, 투척 계산, 속도·가속 한도, 충돌체를 유지한다.
- 1인칭과 전신이 실제 상품의 자세와 같은 파지 목표를 사용한다. 전신은 현재 상품의 GLB 삼각형을 캐시하고 장갑 정점에서 표면을 찾아 어깨 위치를 기존 116mm 범위 내에서 미세 조정한다. 팔 길이와 상품 변환은 그대로다. 프라이팬 웅크리기 간격은 좌/우 348.965/303.969 → 1.998/1.998mm, TV 아래 조준은 137.494/29.055 → 1.998/2.002mm다.
- QA 다섯 자세의 상품별 최대값(mm)은 프라이팬 367.781 → 2.003, TV 208.193 → 2.002, 빵 129.973 → 1.974, 쌀 110.015 → 1.979, 진공청소기 92.393 → 1.999다. 기울인 물체(31°, −73°, 22°)를 집은 뒤 −135° 회전·이동·점프를 합친 추가 시험까지 총 108건이다. [수정 전 신규 검사](artifacts/prompt14_18_1/qa/grip_baseline.txt)는 38건 실패했고 [수정 후](artifacts/prompt14_18_1/qa/grip_final.txt)는 3초 시점 최대 2.003mm, 마지막 30틱 최대 2.005mm다. 어깨 이동 최대값은 112.244mm다.
- 간격은 외부 장갑별 정점과 실제 인쇄 메시 삼각형 사이의 최단거리다. `prompt14_18_1_grip.gd -- --trace`의 60Hz 샘플을 [별도 계산](artifacts/prompt14_18_1/qa/sweep.py)했다. 중간 수정에서 빵을 아래로 들 때 정점이 약 23mm 들어가 넓은 상자의 저각 여유를 조정했다. [기존](artifacts/prompt14_18_1/qa/before_overlap.csv)과 [최종](artifacts/prompt14_18_1/qa/after_overlap.csv)의 안정 시 내부 장갑 정점 최대 깊이는 8.842 → 0mm다. 정점 검사만으로 면과 모서리 사이의 모든 교차를 배제할 수는 없다.
- 전환 순간은 별도로 평가했다. 18종에서 한 틱에 +135°를 돌린 최대값은 319.650 → 221.698mm(마지막 25mm 초과 26틱), 반대 회전과 이동·점프를 겹치면 345.301 → 222.982mm(47틱)다. 아래·위·웅크리기 전환 최대값은 각 10.811, 12.574, 19.764mm다. 정면 첫 틱의 1,706.205mm는 1.8m에서 처음 집어 오는 구간이며 전후 동일하게 16틱 뒤 기준 안에 들어온다.

### QA-1418-STOCK-001 및 진공청소기

- [수박 재현](artifacts/prompt14_18_1/qa/before_stock.txt)에서 (7, 0, 6) 매대 로컬 (0, 0.955, 0.38)을 조준했다. z 0.325734에서 반지름 0.28m를 더해도 전단 0.7m 안이다. 선속도 0.0307m/s, 각속도 0.0028rad/s로 통과했지만 경유점에서 최종 목표로 전환한 직후 54.3mm가 남았다. 다음 추종 명령은 약 0.65m/s였다. 놓은 직후 바깥쪽으로 0.634m/s가 남아 굴러 떨어졌다(3초 뒤 y 0.270, z 0.844).
- 구형 상품은 현재 속도와 함께 다음 추종 속도도 기존 0.12m/s 이내일 때 배치를 안내한다. 사용자가 이 상태에서 직접 놓으면 작은 잔여 속도와 각속도만 한 차례 없앤다. 대기 타이머, 위치 지정, 고정, 재고 강제 등록은 없다. 첫 유효 틱에 놓은 앞쪽 수박은 z 0.376070에서 3초 뒤 y 0.920621, z 0.376853에 안착했다. 앞쪽·안쪽·가장자리(x 0.96) 각 3회, 9/9 등록 유지 후 별도 외부 충격으로 9/9 이탈했다.
- [진공청소기 경로 추적](artifacts/prompt14_18_1/qa/vac_trace.txt)에서 실제 크기 0.60 × 0.75 × 0.50m, 회전 약 98.31°, 진입 z 1.113 → 안쪽 −0.272였다. 빈 경로에 잡힌 물체는 운반자 본인이었다. `ray.exclude.append()`가 복사본만 바꿔 실제 제외 목록에서 플레이어가 빠졌다. 들고 있는 상품과 현재 운반자의 RID를 한 번에 지정하고 시선·목표·경로 검사에 공유한다. 실제 가림벽으로 차단 → 제거 후 재허용도 확인했다. [최종 반환](artifacts/prompt14_18_1/qa/restock_final.txt)에서 앞 z 0.411, 뒤 −0.349에 등록했다.
- 18종 앞뒤 반환은 [기준 34/36](artifacts/prompt14_18_1/qa/before_full.txt) → [첫 수정 34/36](artifacts/prompt14_18_1/qa/after_full.txt) → 36/36이다. 첫 수정은 수박과 청소기를 고쳤지만 자유 운반에서 바로 세운 우유팩(높이 0.48m)이 자기 선반의 유효 높이 0.47m를 초과했다. 같은 상품 선반에서 직립 높이가 안 맞으면 기존 회전 정렬로 옆으로 눕히고 크기·점유·경로를 다시 검사한다. 새 우유팩 시험의 낙하 준비도 2건 실패했다. 위쪽 충격이 윗판에 막혀 선반에 그대로 남아 시험에서만 수평 충격으로 꺼냈고, 바닥 낙하와 실제 Grab 단언을 유지했다. [안착·장애물 검사](artifacts/prompt14_18_1/qa/stock_run.txt)

### 영상 및 확인 범위

- [프라이팬](artifacts/prompt14_18_1/animation/frying_pan.mp4) · [TV](artifacts/prompt14_18_1/animation/tv.mp4) · [빵](artifacts/prompt14_18_1/animation/bread.mp4) · [쌀](artifacts/prompt14_18_1/animation/rice_bag.mp4) · [수박 즉시 반환과 충격 낙하](artifacts/prompt14_18_1/animation/watermelon.mp4) · [진공청소기 안쪽 반환](artifacts/prompt14_18_1/animation/vacuum.mp4)
- 1인칭과 외부 관찰을 같은 물리 상품으로 촬영했다. [창 실행](artifacts/prompt14_18_1/qa/window.txt) 1회, GTX 1660, 39 PASS, 2560×720 30fps 6편 1,005프레임을 디코딩하고 주요 프레임을 확인했다. 영상은 우유팩 선반 보완 전 촬영했고 해당 영상에 우유팩은 없다. 재진열 시험의 플레이어 이동과 충격은 자동 입력·시험 배치다.
- 영상과 같은 4종의 동작을 headless에서 별도로 재생했다. [전](artifacts/prompt14_18_1/qa/film_motion_before.csv) · [후](artifacts/prompt14_18_1/qa/film_motion.csv). 16틱 동안 135°를 도는 구간은 최대 368.638 → 306.621mm(TV), 웅크리기 해제와 동시에 점프하면 693.646 → 246.807mm(프라이팬)다. 수정 후 구간별 25mm 초과는 최대 15틱과 12틱이다. 물체를 순간이동시키거나 팔을 늘려 이 지연을 숨기지 않았다. 이동·상하 조준·웅크리기 구간에는 4종 모두 기준을 넘지 않았다.

### 최종 검증 및 수동 확인

- [기존 QA 목록](artifacts/prompt14_18_1/qa/manifest.txt) 87종 4,878 PASS + 신규 파지 324, 재진열 78, 동작 39 PASS. 최종 코드로 `tests/run_headless.ps1`을 분할 실행해 중복 없이 **90/90, 5,319 PASS**를 확인했다. 기존 단언은 그대로다. 새 격리본에서 Theme가 번들 fontdata보다 먼저 로드된 최초 import 오류는 runner의 1차 재임포트 후 해소됐다. 최종 검사 로그의 오류·경고·실패는 0건이다. 원본 프로젝트의 import, 촬영 스크립트 check-only, Main 600틱도 정상 종료했다.
- 별도 [반대 방향 추가 측정](artifacts/prompt14_18_1/qa/tilt_yaw_reverse.csv)은 초기 회전 (−41°, 125°, −35°)에서 −135°로 돌고 상하 조준과 웅크리기를 반복했다. 18종 × 5자세 90건, 최대 2.004mm다. 창 실행·추가 측정은 위 90종 합계에서 제외했다.
- 수동으로 TV를 들고 바닥을 볼 때 시야 가림, 높은 조준에서 손과 상품이 화면 아래로 벗어나는 정도, 급회전·웅크리기 직후 점프의 물리 추종 지연, 연속 진열 조작감을 확인한다. 승인 18종 모델, 카탈로그, 재고·배치·경제, 전투·보스·카트 규칙과 기존 Known TODO는 유지했다. 호환용 appliance 배정과 인접 매대 중복은 별도 작업이다.

## Prompt 14.17 — 레트로 가전 3종과 활성 상품 18종 적용

[가전 라인업](artifacts/prompt14_17/blender/appliances.png) · [네 방향](artifacts/prompt14_17/comparison/turnaround.png) · [18종 통합](artifacts/prompt14_17/blender/all_products.png) · [직원·고객과 기본 도형 비교](artifacts/prompt14_17/comparison/before_after.png) · [Main 매대](artifacts/prompt14_17/comparison/shelves.png)

### 적용 범위

기준은 `develop`의 `c95d96f`다. 사용자가 14.16까지의 상품 15종을 승인했다. [실제 목록과 초기 재고](artifacts/prompt14_17/qa/catalog.csv)를 확인한 결과 활성 상품 18종 전부에 시안 C를 적용했다. 신규 상품이나 기능은 없다.

| 상품 | 기존 Box 폭×높이×깊이(m) | 가격 / 질량 | 파지 반경 | 초기 수량 | 삼각형 |
|---|---|---|---:|---:|---:|
| tv | 1.05×0.75×0.25 | $800 / 10kg | 0.67m | 3 | 192 |
| microwave | 0.68×0.50×0.45 | $300 / 7kg | 0.50m | 2 | 356 |
| vacuum_cleaner | 0.60×0.75×0.50 | $250 / 6kg | 0.45m | 4 | 476 |

- **임시 모델 확인**. Main 초기 131개 중 130개가 활성 18종이다. 모두 `Mesh/Package`만 렌더한다. 기존 기본 도형은 파지 계산을 위해 레이어 0, 그림자 끔 상태로 유지한다. 나머지 한 개는 [기존 ApplianceShelf](scenes/mart/mart_graybox.tscn)에 놓이는 호환용 `appliance`로, 활성 ID 목록에서 제외되지만 주황색 기본 도형이 실제로 보인다. 14.16 로그에도 이미 있었다. 종전 재고 10개의 구성은 이번 가전 9개와 호환 1개다.
- 런타임 변경은 [상품 라이브러리](scripts/visuals/product_packages.gd)에 [GLB](assets/products/appliances.glb)를 등록한 한 줄이다. ID·경제·충돌체·무게중심·손 위치·투척·인물·보스 판정·초기 배정·등장 확률을 변경하지 않았다. 인접 매대 중복은 후속 작업으로 남기고 기존 Known TODO를 유지한다.
- [Blender 5.3.1 원본](assets/products/appliances.blend)과 [생성기](assets/products/build_appliances.py), [인쇄 스크립트](assets/products/print_appliances.py), [2048×1024 아틀라스](assets/products/appliances_ink.png)를 추가했다. 동일 ID가 메시를 공유하며 상품마다 표면 하나, 세 상품이 불투명 무광 재질 하나를 쓴다. [무결성 검사](artifacts/prompt14_17/qa/integrity.csv)에서 기존 세 라이브러리의 원본·GLB·PNG 9개가 HEAD와 바이트 단위로 일치했고, 새 GLB와 PNG도 독립 재생성해 일치했다. [형상 검사](artifacts/prompt14_17/qa/geometry.csv)에서 퇴화 삼각형과 뒤집힌 법선 0개, UV 범위 정상이다. 닫힌 면과 양의 부피를 검사했다.

### 조형과 손 접촉

첫 렌더에서 TV 받침대와 청소기 바퀴의 면을 줄이고 청소기 흡입구에 어두운 틈을 냈다. 전자레인지 손잡이를 두 지지점에 띄우고, 공통 파지 자세에 맞춰 유리문의 깊이를 조절했다. 전자레인지 한쪽 장갑과 가시 면의 간격이 약 22.31mm에서 5.00mm, TV는 6mm에서 0mm로 줄었다. [1인칭과 외부](artifacts/prompt14_17/comparison/grips.png) · [측면](artifacts/prompt14_17/comparison/profiles.png) · [접촉 확대](artifacts/prompt14_17/comparison/contacts.png)

- [18종 연속 검사](artifacts/prompt14_17/qa/prompt14_14_products.txt)는 안정화 95틱 후 장갑 꼭짓점과 실제 표시 삼각형 사이 각 손의 최단 거리 중 큰 값을 본다. TV 0mm, 전자레인지 5.00mm, 청소기 11.84mm로 기존 25mm 기준을 유지했다.
- [3종 별도 파지](artifacts/prompt14_17/qa/contacts.gd) 후 장갑과 상품의 양방향 면·모서리 [간격 계산](artifacts/prompt14_17/qa/measure_contact.py)에서는 TV 0/0mm, 전자레인지 0/5.00mm, 청소기 5.34/5.12mm였다. 0은 표면이 닿거나 일부 겹치는 경우다. 전자레인지 다이얼 쪽 장갑 꼭짓점은 약 2mm 들어간다. [간격 기록](artifacts/prompt14_17/qa/surface_gaps.csv)에서 전자레인지 손잡이까지 최소 30mm, 청소기 상단 손잡이까지 최소 262mm다. 공통 파지는 앞면을 두 손으로 받친다. 1인칭 장갑은 화면 투영이므로 실측에서 제외했다.

### Main 촬영과 물리 결과

[촬영 검사](tests/prompt14_17_film.gd)는 Main에 실제 상품과 기존 컨트롤러를 사용한다. 테스트 중 자동 일정·고객 생성·배송을 멈췄다. 크기 비교용 상품과 고객만 정지시켰다. 파지·적재 촬영은 기존 검사 HP 10,000, 전투와 후속 검사는 매번 Main을 새로 열어 직원 HP 100, 보스 HP 300으로 시작했다. 60Hz 두 틱마다 촬영하고 `python tests/encode_products.py --appliances`로 30fps MP4를 만들었다. [8편 총 601프레임](artifacts/prompt14_17/qa/videos.csv)을 디코딩하고 주요 장면을 직접 검토했다.

- [카트](artifacts/prompt14_17/animation/cart.mp4)에서 실물 3개 23kg을 적재하고 약 6.52m 이동 후 모두 선 채로 남았다. [낮은 매대](artifacts/prompt14_17/animation/restock.mp4)에서 전자레인지의 선반 로컬 Z가 추출 시 +1.033m, 반환 시 −0.380m였다. 같은 개체가 원래 매대의 재고로 돌아갔다. 13.7 반복 재진열은 12/12, 앞 4·뒤 8, 잘못된 단 0개였다. [진공청소기 투척](artifacts/prompt14_17/animation/throw.mp4)도 양 시점에서 확인했다.
- [취객 후면 충돌](artifacts/prompt14_17/animation/bump.mp4)은 seed 137에서 접근 방향과 시작 위치를 맞춘 뒤 물리 접촉과 실제 낙하를 관찰했다. [기존 통제 검사](artifacts/prompt14_17/qa/prompt13_7_drunk_measure.txt)도 TV와 전자레인지 매대에서 후면 접촉으로 각각 1개가 떨어졌다. 자연 발생 빈도를 측정한 값은 아니다.
- [도둑 도주](artifacts/prompt14_17/animation/thief.mp4)는 TV를 목표로 지정하고 중앙 통로에서부터 실제 접근·절도·도주·체포를 확인했다. 기존 연출이 도주 시 가시 폭을 0.36m로 줄인다. [동일 TV](artifacts/prompt14_17/godot/thief.png)를 안고 약 4.88m 달렸고 회수 시 원래 크기로 복원됐다. 외부 카메라가 매대 뒤판에 가려지는 첫 3프레임은 인코딩에서 제외했다.
- [피격 비교](artifacts/prompt14_17/comparison/combat.png). 최대 충전 [TV](artifacts/prompt14_17/animation/hit_tv.mp4) 51 피해, [전자레인지](artifacts/prompt14_17/animation/hit_microwave.mp4) 21 피해, [진공청소기](artifacts/prompt14_17/animation/hit_vacuum_cleaner.mp4) 18 피해로 각각 한 번 명중했다. 초기 접지 후 120틱 중 8틱부터 측정한 Actor 최고 Y는 각각 0.826/0.929/0.826mm, 최대 상승 속도 0m/s, 비접지 0/0/1틱이었다. [기존 14.13.1 검사](artifacts/prompt14_17/qa/prompt14_13_1_ground.txt)도 통과했다.

### 대량 진열 성능

[비교 화면](artifacts/prompt14_17/comparison/benchmark.png) · [측정값](artifacts/prompt14_17/qa/performance.csv) · [촬영과 원시 프레임 시간](artifacts/prompt14_17/qa/main_capture.txt)

GTX 1660, Compatibility, 1280×720, VSync 해제. 20×12개를 종류별 80개씩 같은 Main에 고정했다. TV와 전자레인지가 겹치지 않도록 두 조건 모두 간격을 0.92×0.826m로 맞추고 카메라를 물렸다. 14.16과 같은 수량과 절차이며 이번 두 조건 안에서 비교한다. 기존 → 신규 → 신규 → 기존 순으로 각 구간 워밍업 후 100프레임씩 측정했다.

| 조건 | 상품 삼각형 | 가시 / 전체 Draw Calls | 프레임 중앙값 | P95 |
|---|---:|---:|---:|---:|
| 기존 박스 | 2,880 | 541 / 568 | 5.230ms | 5.829ms |
| 새 가전 | 81,920 | 541 / 568 | 5.035ms | 5.762ms |

호출 수는 같고 삼각형은 늘었다. 구간별 중앙값이 기존 5.507·4.373ms, 신규 5.340·4.079ms여서 시간대별 편차가 두 조건 사이의 차이보다 컸다. 속도 개선으로 해석하지 않는다.

### 검사 이력 및 남은 시각 확인

- 첫 검사에서 활성 목록 밖 상품을 모두 오류로 간주해 기존 `appliance`가 실패했다. 기존 검사와 실제 씬을 대조하고 전용 선반·ID·기본 외형·수량까지 확인하도록 고쳤다. 그 외 활성 상품의 기본 도형 노출은 허용하지 않는다. 기존 세 인쇄 재질의 독립성에 가전 재질 비교를 추가했다.
- 원본을 직접 headless로 실행하면 실제 마우스 캡처가 없어 카트 입력이 막혔다. 프로젝트 러너의 가상 캡처와 창 촬영에서 기존 전진 입력으로 모두 통과했다. 첫 도둑 촬영은 선반 바로 앞에서 시작해 중앙 통로를 왕복하느라 600틱을 넘겼다. 기존 경유점에 맞춰 중앙 통로에서 시작하고 실제 접근과 절도 성공, 도주 거리, 회수를 검사했다. AI는 변경하지 않았다.
- 격리 복사본 4개는 첫 임포트의 폰트 캐시 오류를 기존 러너의 1회 재임포트로 해소했다. [관련 회귀 87/87, 4,878 PASS](artifacts/prompt14_17/qa/regression.csv). 상품 746, 보스 접지 114, [신규 통합 검사](artifacts/prompt14_17/qa/prompt14_17_film.txt) 31개를 포함한다. 최종 프로젝트 임포트·구문 검사·[Main 600프레임](artifacts/prompt14_17/qa/main_smoke.txt)·창 촬영 1회 모두 종료 코드 0, 오류와 경고 0건이다.
- 서서 수평으로 든 상태에서 세 상품 모두 조준점 아래에 있다. 밝은 매대에서는 전자레인지 크림색 면이 흰색에 가깝다. TV는 가까운 바닥을 크게 가리며 선반 안쪽 배치 때는 품에서 멀어져 손과 벌어질 수 있다. 처치 판정과 무관한 KING RAT 장바구니와 얼굴에 투척 상품이 일시적으로 겹쳐 보인다. 상품의 원래 박스는 손잡이 구멍과 받침대 사이도 포함한다. 수동으로 급회전·숙이기 시 시야, 재진열 조작감, 밝은 매대에서의 구분과 피격 외형을 확인한다. 기존 Known TODO와 후속 작업을 유지한다.

## Prompt 14.16 — 생활용품·주방용품 4종

[Blender 4종](artifacts/prompt14_16/blender/household.png) · [네 방향](artifacts/prompt14_16/comparison/turnaround.png) · [식용유와 용기 비교](artifacts/prompt14_16/blender/bottles.png) · [15종 통합](artifacts/prompt14_16/blender/all_products.png) · [실제 매장 진열](artifacts/prompt14_16/comparison/shelves.png) · [통로와 인물 크기](artifacts/prompt14_16/comparison/aisles.png)

### 제작과 보존 범위

기준은 `develop`의 `64c2d79`다. [19개 정의와 제작 현황](artifacts/prompt14_16/qa/catalog.csv) 중 활성 18종, 14.14~14.15 승인 11종, 이번 적용 4종, 남은 가전 3종이다. 레거시 `appliance`는 활성 목록에서 계속 제외한다.

| ID | 실제 Box 폭×높이×깊이 (m) | 가격 / 질량 | 초기 수량 | 삼각형 |
|---|---|---|---:|---:|
| detergent | 0.36×0.50×0.30 | $30 / 2.5kg | 6 | 212 |
| shampoo | 0.20×0.35×0.20 | $25 / 1kg | 8 | 168 |
| toilet_paper | 0.65×0.45×0.40 | $22 / 1.8kg | 4 | 240 |
| frying_pan | 0.85×0.12×0.48 | $120 / 3kg | 4 | 220 |

- [Blender 원본](assets/products/household.blend)과 [GLB](assets/products/household.glb)는 [생성기](assets/products/build_household.py)와 [인쇄 스크립트](assets/products/print_household.py)로 만든다. [무결성](artifacts/prompt14_16/qa/integrity.csv)에서 승인 11종의 원본·GLB·PNG가 HEAD와 바이트 단위로 일치했다. 신규 GLB와 아틀라스도 별도 폴더에서 재생성해 일치를 확인했다.
- 실행 코드 변경은 [ProductPackages](scripts/visuals/product_packages.gd)에 새 라이브러리를 등록한 한 줄이다. 가시 메시 한 개와 표면 하나, 동일 ID 메시 공유, 신규 네 상품이 같은 불투명 무광 재질·아틀라스 한 장을 공유한다. 프레임별 처리나 충돌체를 추가하지 않았다. [GLB 검사](artifacts/prompt14_16/qa/geometry.csv)에서 삼각형 840개, 퇴화 삼각형 0개, UV 범위 정상이다. Blender의 닫힌 면, 법선 일관성과 양의 부피 검사를 통과했다. 세 인쇄 영역의 반복 경계에서 양쪽 픽셀도 확인했다.
- 기존 초기 재고 131개 중 신규 22개, 앞서 승인된 99개에 인쇄 외형이 붙는다. 카탈로그, 가격·질량, 충돌체, 파지, 전투, 인물, 진열 규칙, 초기 수량과 매대 배정, 등장 확률은 유지했다. **인접 매대의 같은 상품 반복은 전체 디자인 완료 후 별도 작업**이다. 남은 항목은 `tv`, `microwave`, `vacuum_cleaner`다. 기존 Known TODO를 그대로 유지한다.

### 시각 검토와 재검사

1. 초기 렌더에서 세제의 그림이 어깨에서 꺾였다. 앞면에 맞춰 물방울의 인쇄 범위를 다시 설정하고 손잡이 구멍을 넓혔다. 화장지는 민트색 종이 포장 안을 비워 심지가 막히지 않도록 했다. 셰이더에 투명도를 쓰지 않았다. 프라이팬은 짙은 몸체의 바닥과 내벽을 파고 입구와 주황색 손잡이를 분리해 읽히도록 했다. [최종 팬 확대](artifacts/prompt14_16/blender/skillet.png)
2. 첫 프라이팬은 장갑 꼭짓점과 가장자리가 약 27.6mm 떨어졌다. 손잡이의 진행 방향, 끝 단면과 옆벽 하단을 기존 박스 안에서 조정했다. [15종 자동 검사](artifacts/prompt14_16/qa/products.txt)의 안정화 95틱 뒤 양손 각각에서 장갑 꼭짓점과 인쇄 면 사이 최단 거리 중 큰 값은 세제 3.2mm, 샴푸 3.2mm, 화장지 1.6mm, 팬 23.7mm다. 기존 25mm 기준을 유지한다.
3. [신규 4종만 따로 파지](artifacts/prompt14_16/qa/contacts.gd)한 다음 실제 외부 손 메시와 상품의 [삼각형·모서리 간 최소 거리](artifacts/prompt14_16/qa/measure_contact.py)를 추가로 계산했다. [별도 측정 결과](artifacts/prompt14_16/qa/surface_gaps.csv)에서 팬 손잡이 쪽은 접촉, 받치는 쪽은 약 1.84mm, 세제는 몸통 0~3.39mm와 손잡이 최단 약 99.45mm다. 0은 두 표면이 만나는 경우로 미세한 겹침을 포함한다. 두 검사는 샘플 범위와 대기 자세가 달라 구분한다. 1인칭은 투영된 장갑으로 화면상 접점만 검토했다. [접점 확대](artifacts/prompt14_16/comparison/contact.png) · [양 시점](artifacts/prompt14_16/comparison/grips.png) · [반대편과 측면](artifacts/prompt14_16/comparison/profiles.png)
4. 촬영 스크립트의 피해량 타입 추론 오류를 명시적 float로 고쳤다. 처음에는 다단 매대에서 쓰던 0.85m 조준점으로 낮은 팬 매대의 배치 의도가 계속 유지돼 상품 추출 검사가 실패했다. 1.58m도 개구부 안에 머물렀다. 촬영에서 조준점을 2.26m로 올려 매대 전면의 1.85m 높이를 벗어나게 한 뒤 다시 조준했다. 기존 다단 촬영은 원래 높이를 유지한다. 낮은 매대의 추출 기준은 상품 절반 깊이까지 포함해 0.94m로 강화했고 실제 중심은 약 1.015m까지 나왔다. 이후 같은 실물을 원래 선반 안쪽 약 −0.365m에 반환했다.
5. [프라이팬 장면](scenes/interactables/products/frying_pan.tscn)은 `GrabbableBody` 판매 상품이다. `WeaponBody` 전용 근접 휘두르기나 손잡이 전용 히트박스는 없다. 기존 3kg 박스와 가격·충전 비례의 상품 투척을 유지했다. 가시 팬은 약 0.847×0.111×0.480m다. 깊게 파인 내부와 손잡이 주변 빈 곳에도 기존 Box 판정이 남는다. 세제 손잡이와 화장지 심지 역시 장식 형상이다.


### Main과 성능

- Godot 4.7.2에서 [통합 촬영](tests/prompt14_16_film.gd)을 창 모드 한 번으로 진행했다. [실행 기록](artifacts/prompt14_16/qa/main_capture.txt)의 실패 수는 0이다. 실제 초기 매대, 양 시점 파지와 MP4 4개의 주요 프레임을 열어 확인했다. 겉면이 사라지거나 무늬가 끊어진 곳은 보이지 않았다. 프라이팬 확대용 보조 카메라 한 곳은 매대 뒤판에 가려 제외했다. 매대 정면과 통로, 파지와 위쪽에서 본 팬은 별도 구도에서 확인했다.
- 기존 테스트의 Main에서는 자동 일정·고객 생성·배송을 중지하고 진열과 조작 촬영 중 직원 HP를 10,000으로 둔다. 크기 비교용 상품과 고객만 정지시켰다. [카트](artifacts/prompt14_16/animation/cart.mp4)는 바로 위에서 실물 4개를 순서대로 떨어뜨려 적재 목록과 합계 8.3kg을 확인했다. [낮은 매대 재진열](artifacts/prompt14_16/animation/restock.mp4)과 [일반 투척](artifacts/prompt14_16/animation/throw.mp4)은 1인칭과 같은 틱의 외부 시점이다.
- [프라이팬 실전 투척](artifacts/prompt14_16/animation/pan_hit.mp4)에서는 직원 HP를 기본 100으로 되돌리고 Main에서 KING RAT을 생성해 접근시켰다. 최대 충전 투척 1회로 10.2 피해, HP 300 → 289.8, 관찰 구간 Actor 최고 Y 0.113m로 기존 지상 반응을 유지했다. [주요 프레임](artifacts/prompt14_16/comparison/pan_hit.jpg) · [영상 디코딩 검사](artifacts/prompt14_16/qa/videos.csv) 30fps 총 331프레임
- [240개 비교 화면](artifacts/prompt14_16/comparison/benchmark.png)과 [성능 기록](artifacts/prompt14_16/qa/performance.csv)은 GTX 1660, Compatibility, 1280×720, VSync 해제 조건이다. 기존 20×12 배치에 각 60개를 고정하고 팬 옆에는 세제와 샴푸가 오도록 했다. 동일 Main과 카메라에서 기존 → 신규 → 신규 → 기존 순으로 워밍업 후 구간별 100프레임씩 측정했다.

| 240개 | 상품 삼각형 | 가시 / 전체 Draw Calls | 프레임 중앙값 | P95 |
|---|---:|---:|---:|---:|
| 기존 4종 박스 | 2,880 | 723 / 750 | 5.07ms | 7.03ms |
| 생활·주방용품 | 50,400 | 723 / 750 | 4.71ms | 5.42ms |

신규 삼각형 수는 14.15의 240개 기준인 51,200개 안에 있다. 그림자 등을 포함한 전체 프리미티브는 9,372개에서 147,972개로 증가했다. 구간 중앙값이 기존 5.52·4.51ms, 신규 5.08·3.95ms로 시간대에 따라 함께 내려갔다. 호출 수는 같지만 이 측정에서 일반적인 성능 향상을 결론 내리기 어렵다.

### 회귀 결과와 수동 확인

- 상품 검사의 대상 ID를 11종에서 15종으로 늘렸다. 기존 두 인쇄군 사이의 독립성 검사를 유지하고 신규 재질과 기존 두 재질도 각각 비교한다. 손 간격, 크기, 반복 배치, 물리 인스턴스 검사를 그대로 적용했다.
- 프로젝트 임포트와 촬영 스크립트 사전 구문 검사 통과. `tests/run_headless.ps1`의 격리 복사본 세 곳은 첫 임포트에서 폰트 캐시를 찾지 못했으며 러너의 1회 재임포트로 모두 정상화됐다. [관련 회귀 80/80, 4,651 PASS](artifacts/prompt14_16/qa/regression.csv). 상품·선반·파지·물리·무기·카트·고객·계산·절도·전투 등으로, 상품 682개와 [14.13.1 접지 114개](artifacts/prompt14_16/qa/ground.txt)를 포함한다. 기존 13.7 반복 진열 12/12, 앞 4개·뒤 8개, 잘못된 단 0개. [촬영 사전 검사](artifacts/prompt14_16/qa/dry_run.txt)와 [Main 600프레임](artifacts/prompt14_16/qa/main_smoke.txt) 통과. 최종 임포트, Main 및 창 촬영 로그에 오류·경고 0건.
- 수동 확인 시 세제의 양손 받침과 프라이팬의 손잡이·테두리 접촉을 이동 중에도 본다. 선반 깊이 조준 중 상품은 손이 닿는 거리보다 더 멀리 나갈 수 있다. 밝은 곳에서 샴푸의 연보라색 어깨와 흰 화장지 윗면이 밝게 보이는 정도, 낮은 매대에서 팬을 꺼낼 때 시선을 올렸다가 다시 내려놓는 조작감도 점검한다.

## Prompt 14.15 — 음료·가공식품 6종

[신규 Blender 라인업](artifacts/prompt14_15/blender/pantry.png) · [완성한 11종](artifacts/prompt14_15/blender/all_products.png) · [정면과 45도](artifacts/prompt14_15/comparison/categories.png) · [Main 매대](artifacts/prompt14_15/comparison/shelves.png) · [매장 거리와 인물 크기](artifacts/prompt14_15/comparison/aisles.png) · [양 시점 파지](artifacts/prompt14_15/comparison/grips.png) · [장갑 접점 확대](artifacts/prompt14_15/comparison/contact.png)

### 상품 범위와 적용

`develop`의 `1ba94b8`에서 시작했다. [ProductCatalog](scripts/systems/product_catalog.gd)의 정의 19개 중 활성 ID는 18개다. [상품별 가격·질량·크기 및 제작 현황](artifacts/prompt14_15/qa/catalog.csv)의 분류는 문서용이다. `is_food`는 플레이어의 섭취 가능 여부에 쓰이므로 판매용 음료와 포장 식재료도 실물을 기준으로 포함했다.

| 상품군 | 14.14 승인 유지 | 14.15 Main 적용 | 남은 ID |
|---|---|---|---|
| 음료·유제품 | can, milk | glass_drink, juice | 없음 |
| 가공식품·포장 식재료 | cereal, chips | bread, instant_noodles, cooking_oil, rice_bag | 없음 |
| 신선식품 | watermelon | 없음 | 없음 |
| 생활용품·주방 | 없음 | 없음 | detergent, shampoo, toilet_paper, frying_pan |
| 가전 | 없음 | 없음 | tv, microwave, vacuum_cleaner |
| 기타 | 없음 | 없음 | 활성 상품 없음. appliance는 호환 전용 |

- [신규 인쇄 원본](assets/products/print_pantry.py)과 [Blender 생성기](assets/products/build_pantry.py)가 기존 타일 그리기, 면 검사, 내보내기, 스튜디오를 재사용한다. [편집용 원본](assets/products/pantry.blend)과 [게임용 GLB](assets/products/pantry.glb)에 [별도 인쇄 지도](assets/products/pantry_ink.png)를 내장한다. [무결성 기록](artifacts/prompt14_15/qa/integrity.csv)에서 기존 5종의 .blend, GLB와 아틀라스가 HEAD와 동일하고 별도 폴더에서 두 상품군을 각각 다시 만든 GLB와 PNG도 바이트 단위로 일치했다.
- [ProductPackages](scripts/visuals/product_packages.gd)는 첫 연결 때 두 라이브러리의 Mesh 리소스를 ID로 캐시한다. 같은 상품의 가시 메시와 파지용 도형을 공유하며 6종은 한 개의 불투명 무광 재질과 2048×1024 텍스처를 함께 쓴다. 상품별 단일 표면, 프레임별 추가 처리 없음. Blender의 닫힌 면과 방향, 면적, 부피 검사를 통과했다. [GLB 조사](artifacts/prompt14_15/qa/mesh_report.txt)에서 면적 0인 삼각형은 없었다.
- 기존 재고 131개 중 승인 5종 55개와 새 6종 44개에 인쇄 외형이 붙었다. 신규 상품별 수량은 병음료 3, 주스 8, 빵 7, 즉석면 14, 식용유 8, 쌀 4개다. 다른 32개는 기존 표시를 유지한다. 상품 등록, 가격, 질량, 물리 형상, 파지 계산, 구매·절도·전투·경제, 진열대 배정이나 생성 규칙은 건드리지 않았다.

### 수정 및 재검사 이력

- 첫 렌더에서 폭이 넓은 포장의 그림이 늘어져 토스트와 이삭의 종횡비를 수정하고 즉석면 윗면 달걀과 옆면의 면발을 분리했다. 주스·식용유·쌀 타일의 좌우 색차 검사 및 식용유 UV 행 수 검사가 초안에서 실패했다. 그림의 반복 위치와 행 수를 고친 뒤 다시 내보냈다. 통합 렌더는 수박 꼭지가 잘려 비교 카메라의 여백을 늘렸다. 최종 정면·45도·옆면·뒷면을 확인했다.
- 첫 측정의 빵 17.6mm, 즉석면 10.9mm, 쌀 16.4mm 간격을 하단 모서리 보강으로 줄였다. 내보내기와 가져오기가 겹쳐 이전 면 수가 찍힌 중간 실행은 제외하고 최종 GLB를 다시 가져왔다. 안정화 95틱 뒤 [장갑 꼭짓점과 인쇄 삼각형의 최단 거리](artifacts/prompt14_15/qa/contact.csv)는 외부 양손에서 각각 5.76mm 이내였다. [실제 장갑 좌표](artifacts/prompt14_15/qa/contacts.gd)를 [Blender로 재구성](artifacts/prompt14_15/qa/review_contact.py)해 접점을 확인했다. 외부 손의 최근접 면 기준 안쪽 겹침은 최대 약 4mm로 기존 `staff_motion.gd`의 접촉 보정과 일치한다. 1인칭 장갑은 카메라 중심의 축소 투영이므로 이 거리 통계에 섞지 않았다. 이 측정은 움직이는 모든 순간의 무관통을 보장하지 않는다.
- 첫 대량 진열은 55,360삼각형이었다. 병목·마개와 가려지는 면을 정리해 외형 1개당 병음료 256, 주스 212, 빵 252, 즉석면 120, 식용유 300, 쌀 140개로 합계 1,280개가 됐다. 동일 수량으로 14.14의 완성 5종 예산 이내인지 신규 촬영 검사에서 검증한다. 기존 14.14의 기본 도형 대비 감소 검사는 원래 5종에 그대로 적용한다.

### 실제 Main 및 성능

- Godot 4.7.2, GTX 1660, OpenGL Compatibility, 1280×720, VSync 끔. 기존 촬영용 Main 환경에서 일정과 무작위 고객·배송을 멈추고 플레이어 HP를 10,000으로 둔 상태다. 기본 게임 설정은 유지했다. [같은 구도](artifacts/prompt14_15/comparison/benchmark.png)에서 신규 6종을 40개씩 20×12로 고정했다. 기본 도형과 개별 Tint를 쓰던 방식과 공유 패키지를 A→B→B→A 순서로 교체했다. 워밍업과 캡처를 제외한 구간별 100프레임을 모아 방식당 200개 실제 프레임 간격의 중앙값과 p95를 구했다. [결과](artifacts/prompt14_15/qa/performance.csv) · [원자료](artifacts/prompt14_15/qa/main_capture.txt)

| 240개 구성 | 상품 삼각형 | 가시 / 전체 Draw Calls | 중앙값 / p95 (ms) |
|---|---:|---:|---:|
| 이번 6종 기존 기본 도형 | 33,120 | 723 / 750 | 5.865 / 7.516 |
| 이번 6종 인쇄 모델 | 51,200 | 723 / 750 | 4.9335 / 7.055 |
| [14.14 당시 완성 5종](artifacts/prompt14_14/qa/performance.csv) | 51,648 | 723 / 750 | 4.047 / 4.753 |

신규 6종은 기존 단순 상자 5종과 원통 1종보다 18,080삼각형 증가했다. 기존 완성 상품 240개 대비 448개 적다. 같은 실행에서 그리기 호출은 늘지 않았다. 프레임 시간은 이 고정 구도에서의 관찰값이며 14.14는 품목과 측정 시점이 달라 직접적인 성능 증감 판단에는 쓰지 않는다.

- [카트 적재](artifacts/prompt14_15/animation/cart.mp4)는 카트 위에서 한 개씩 놓은 6종이 중력으로 안착해 총 10.6kg으로 집계되는 장면이다. [주스 투척](artifacts/prompt14_15/animation/throw.mp4)과 [즉석면 재진열](artifacts/prompt14_15/animation/restock.mp4)은 같은 물리 틱의 1인칭과 외부 카메라다. 원래 진열된 즉석면 실물을 꺼내 같은 중단 안쪽으로 반환했다. 60Hz에서 두 틱마다 캡처해 30fps H.264로 만들었다. [전체 프레임 디코딩](artifacts/prompt14_15/qa/videos.csv)과 주요 프레임 검토를 마쳤다.
- 매대 및 [측면 파지](artifacts/prompt14_15/comparison/profiles.png)에서 각 상품을 구분할 수 있었고 눈에 띄는 인쇄 경계, 사라지는 면이나 큰 관통은 발견하지 못했다. 1인칭 직사광에서 빵·쌀의 밝은 윗면은 Blender보다 하얗게 보인다. 기존 파지 범위 밖인 깊은 재진열 전환에서는 외부 손이 상품을 끝까지 따라가지 않아 한시적으로 간격이 보인다. 안정 운반과 배치 목표는 분리된 기존 정책을 유지했다.

### 검사

- [상품 검사](tests/prompt14_14_products.gd)는 인쇄 적용 대상 5종을 11종으로 확장했다. 같은 재질과 인쇄 지도를 공유하는지 상품군별로 확인하고 두 지도가 분리됐는지도 검사한다. 다른 7종의 기본 도형 검사, 기존 물리 크기 및 장갑 25mm 조건은 유지했다. [기존 촬영](tests/prompt14_14_film.gd)의 상품 목록·매대·결과물 경로 등을 매개변수화해 [새 촬영](tests/prompt14_15_film.gd)에서 재사용했다.
- [회귀 결과](artifacts/prompt14_15/qa/regression.csv)는 `tests/run_headless.ps1`의 14.14 관련 76개와 신규 1개를 합쳐 **77/77 스크립트, 4,448 PASS**다. 초기 A·B·C 그룹 이후 최적화된 GLB로 상품·촬영·파지·KING RAT·재진열·절도·카트·경제·재고 등 10개를 D에서 다시 확인했다. 중복은 마지막 결과만 집계했다. [상품 및 공유 검사](artifacts/prompt14_15/qa/products.txt) 574 PASS, [KING RAT 피격](artifacts/prompt14_15/qa/king_rat_ground.txt) 114 PASS. 선반 반복 반환은 12/12, 앞 4개·뒤 8개, 잘못된 단 0개였다. Checkout, 도구, 전투, Day 마감·시간 이동 검사도 포함한다.
- 격리 복사본의 첫 임포트에서 번들 폰트가 아직 준비되지 않아 기존 runner가 캐시 생성 후 재임포트했다. 최종 프로젝트 임포트, 촬영 스크립트 check-only, [headless 예행](artifacts/prompt14_15/qa/dry_run.txt), [Main 600프레임](artifacts/prompt14_15/qa/main_smoke.txt)과 실제 창 통합 촬영 1회 모두 종료 코드 0, Godot 오류·경고 0건이다. Blender 5.3의 `use_nodes` 폐기 예고는 생성기와 접점 검토 스크립트에서 중복 설정을 제거하고 재확인했다.

### 후속 작업 및 수동 확인

- **인접 매대에 같은 상품이 반복되는 문제**는 전체 상품 디자인을 마친 뒤 별도로 개선한다. 이번에는 초기 재고, 배치, 매대 배정, 등장 확률, 카테고리를 그대로 유지했다. 기존 Known TODO도 유지한다.
- 실제 플레이에서 음료 간 구분, 감자칩과 즉석면의 원거리 식별, 빵과 쌀의 밝은 윗면, 달리기와 급회전 중 장갑 및 재진열 시 시야를 확인한다. 남은 활성 7종은 이번 작업 범위에서 제외했다.

## Prompt 14.14 — 상품 시안 C 적용

[시안과 최종 Blender 렌더](artifacts/prompt14_14/comparison/concept_vs_blender.png) · [정면·45도·측면·후면](artifacts/prompt14_14/comparison/turnaround.png) · [매장 진열과 실제 크기](artifacts/prompt14_14/comparison/store.png) · [Main 양 시점](artifacts/prompt14_14/comparison/grips.png) · [최종 장갑 접점](artifacts/prompt14_14/comparison/contact.png)

### 구현 범위

- develop의 `d6b76bb`에서 시작했다. 기존 18개 활성 ID 중 `can`, `milk`, `cereal`, `chips`, `watermelon`만 교체했다. 상품 정의, 장면의 RigidBody3D와 충돌체, 무게중심, 가격, 질량, 손 위치, AI, 경제, 캐릭터, UI, 전투 로직은 그대로다. 구매 희망 아이콘은 기존 간이 표시를 유지한다.
- [아틀라스 생성](assets/products/print_atlas.py) → [Blender 생성](assets/products/build_products.py) → [편집 원본](assets/products/products.blend)과 [GLB](assets/products/products.glb). 원본과 GLB에 인쇄 지도를 내장했다. Blender 5.3.1에서 닫힌 면, 면 방향의 일관성, 면적, 양의 부피를 확인했다. 5개 메시의 삼각형 수는 위 ID 순서로 428, 96, 88, 136, 328개다. 총 1,076개다.
- `grabbable_body.gd`가 준비될 때 [product_packages.gd](scripts/visuals/product_packages.gd)가 GLB의 메시를 ID로 찾아 붙인다. 최초 한 번 라이브러리를 열어 리소스를 캐시한다. 물체마다 보이는 메시 한 개, 표면 한 개이며 5종이 한 재질과 2048×1024 아틀라스 한 장을 공유한다. 프레임별 갱신은 없다. 기존 `Mesh`의 도형은 정의별로 공유하고 레이어 0, 그림자 끔으로 둔다. 손과 파지 거리가 기존 도형을 읽고, 자식 `Mesh/Package`가 같은 원점과 절도 시 크기 변화를 따른다. 물리 물체를 복제하지 않는다.
- 스튜디오 비교는 각 상품을 세 축에 같은 비율로 확대·축소했다. 실제 물리 크기에서는 시안보다 캔이 낮고 우유팩은 좁고 감자칩은 가로가 넓다. 수박은 기존 지름 56cm를 유지했고 장식 꼭지 끝은 구형 충돌체 위로 약 5.2cm 나온다. 캔 따개와 시리얼 접힘의 상단 차이는 약 2.4mm다. 장식에 별도 충돌은 없다.

### 직접 검토와 수정 이력

1. 초안에서 봉지와 옆 상품이 겹쳤고 작은 칩이 접힘에 잘렸다. 구도와 인쇄 위치를 바꾸고 캔 따개와 수박 꼭지를 키웠다. 뒷면 검사에서 캔 잎과 오렌지의 UV 이음새에 단차가 보여 512px 주기로 다시 감았다. 최종 네 방향과 시안 비교를 직접 확인했다.
2. 첫 GLB 가져오기에서 추출됐던 중복 이미지를 정리하며 이전 UID 오류가 났다. GLB 내장 이미지 사용으로 바꾸고 재임포트했다. 신규 질량 검사에서 0.3과 0.8이 각 0.3000000119와 0.8000000119로 읽혀 실수 비교에 `is_equal_approx`를 사용했다. 촬영 스크립트의 타입 추론 오류도 명시적 bool로 수정했다. 기존 assertion은 변경하지 않았다.
3. Godot 창은 `godot-testing` 지침에 맞춰 check-only와 headless 예행 후 한 번 실행했다. [캔 투척](artifacts/prompt14_14/animation/throw.mp4)과 [시리얼 재진열](artifacts/prompt14_14/animation/restock.mp4)은 같은 틱의 1인칭과 외부 관찰 화면이다. [카트 적재](artifacts/prompt14_14/animation/cart.mp4)는 실제 카트 위에서 순차적으로 놓은 5종이 중력으로 안착하는 장면이다. 60Hz에서 두 틱마다 저장해 [인코더](tests/encode_products.py)로 30fps H.264를 만들었다. 48, 113, 101프레임을 디코딩하고 주요 장면을 확인했다. 촬영은 자동 일정·배송·추가 손님을 멈춘 Main에서 진행했다. 테스트 공통 HP 10,000과 비교용으로 고정한 인물·상품은 촬영 조건이다.
4. 촬영 뒤 [실측](artifacts/prompt14_14/qa/glove_distance.txt)에서 감자칩 하단이 장갑에서 55.4/44.3mm 떨어져 있었다. 봉지 아랫모서리의 부피만 키웠다. 95틱 안정 후 외부 양손 각각에서 가장 가까운 장갑 꼭짓점과 실제 상품 삼각형 사이의 무부호 거리는 6.0/2.9mm로 줄었다. 5종 전체 최댓값은 7.6mm 이내다. 이 수치는 전 동작의 관통 부재를 보장하지 않는다. **Main 창 캡처·카트 영상·성능 측정은 이 마지막 봉지 조정 전** 자료다. 면 수, 재질, 손, 충돌체는 동일하다. 최종 GLB는 Main headless에서 재검사했다. [장갑 추출](artifacts/prompt14_14/qa/contacts.gd)과 [접점 렌더](artifacts/prompt14_14/qa/review_contact.py)로 실제 1인칭 및 전신 장갑 좌표를 Blender에 옮겨 최종 접점을 확인했다. 1인칭은 접점이 보이도록 구도를 아래로 옮겼다.

### 성능과 회귀

[동일 배치](artifacts/prompt14_14/comparison/benchmark.png) · [집계](artifacts/prompt14_14/qa/performance.csv) · [원 측정값](artifacts/prompt14_14/qa/main_capture.txt)

GTX 1660, Godot 4.7.2 OpenGL Compatibility, 1280×720, VSync 끔. 같은 Main에서 종류별 48개씩 20×12로 고정했다. 기존 개별 기본 도형·Tint와 신규 공유 메시를 기존 → 신규 → 신규 → 기존 순으로 바꿨다. 준비 프레임과 PNG 저장을 제외하고 구간당 100프레임, 각 방식 200개 실제 프레임 간격을 합산했다.

| 측정 | 기존 | C안 |
|---|---:|---:|
| 상품 삼각형 | 241,344 | 51,648 |
| 뷰포트 표시 호출 / 전체 Draw Calls | 723 / 750 | 723 / 750 |
| 뷰포트 표시 프리미티브 | 241,504 | 51,808 |
| 프레임 시간 중앙값 / p95 | 5.489 / 7.484ms | 4.047 / 4.753ms |

공유로 호출 수가 줄지는 않았다. 원래 원기둥과 구에 쓰던 높은 분할 수를 줄인 효과가 크다. 이 고정 배치의 측정은 실제 혼잡한 영업 전체의 성능을 보장하지 않는다.

- [관련 회귀 76개](artifacts/prompt14_14/qa/regression.csv)에서 4,228 PASS, 최종 실패·오류·경고 0건. `tests/run_headless.ps1`의 marketA~D 결과에서 재검사는 마지막 결과만 셌다. 격리 복사본 첫 임포트의 폰트 캐시 오류는 runner 재임포트 후 해소됐다. 원본 프로젝트 최종 import와 [Main 600프레임](artifacts/prompt14_14/qa/main_smoke.txt) 정상. Blender 5.3에서 6.0의 `use_nodes` 변경 예고가 있다.
- [리소스·파지 검사](artifacts/prompt14_14/qa/packages.txt)에서 시작 재고 131개 중 55개가 적용 대상이었다. [최종 Main 상호작용](artifacts/prompt14_14/qa/final_interactions.txt)과 14.12.1 양손, 13.7 수동 재진열 12/12개(앞 4, 뒤 8, 다른 단 0), 구매·Checkout·절도·손실, 카트 탑승 피해, 14.13.1 KING RAT 접지 114개 검사를 확인했다. 마지막 봉지 조정 후 주요 12개 스크립트를 돌렸다. 관련 범위 검사이며 전체 manifest 전수 실행은 아니다.
- 수동 검토는 실제 매장 조명에서 우유팩 윗면과 감자칩의 색, 손에 닿는 하단 접힘, 회전한 수박 꼭지와 선반의 여유를 우선한다. 기존 Known TODO를 유지한다. 적용 확대는 사용자 확인 뒤에 한다.

## Prompt 14.13.1 — KING RAT 상품 피격 시 접지

[캔 높이 그래프](artifacts/prompt14_13_1/qa/can_trace.svg) · [11개 조건의 전후 수치](artifacts/prompt14_13_1/qa/impact_summary.csv) · [틱별 Actor·Visual·속도·접지·HP·상태](artifacts/prompt14_13_1/qa/trajectory.csv) · [접촉과 실패 기록](artifacts/prompt14_13_1/qa/contact.txt)

### 원인과 변경 범위

- develop의 7a9a141에서 14.13 전투·처치 영상을 확인하고 동일한 Main 통로에서 재현했다. 플레이어 z=20m, 보스 z=14.1m, 카메라 pitch −0.115rad, 최대 충전 캔 투척이다. 33틱에 접지 중인 본체가 캔 옆면에 닿았고 Godot이 캔의 속도를 이동 발판 속도로 기록했다. 34틱에 캔의 선속도 Y는 −2.921m/s, X축 각속도는 21.245rad/s였다. 직전 보스 원점에서 계산한 캔의 점속도 `v + ω × r` 중 Y가 +12.111m/s로, 실제 보스가 물려받은 상승 속도와 일치했다. Actor와 Visual 모두 y=7.585m까지 올랐다.
- 투척 충격량 Y는 −0.997, 수평 recoil의 Y는 0이다. 보스에 점프 명령은 없으며 공중에서는 기존 중력 9.8m/s²가 작용한다. 발판 이탈 속도만 끄는 실험에서는 첫 틱에 약 20cm 이동했고, 발판 추적만 끄면 캡슐의 경사진 접촉면에서 충돌 분리로 약 4.2cm 들렸다. 직전 slide 목록만 검사하는 시도도 연속 투척에서 발판 접촉을 놓쳤다.
- [KingRat의 이동 처리](scripts/combat/king_rat.gd)만 변경했다. 접지 중 기존 접촉 영역에 상품이 있을 때 해당 레이어를 그 이동 단계의 발판 추적에서 제외하고 복원한다. 물리 충돌 마스크와 상품·카트의 힘 전달은 유지한다. 같은 레이어를 쓰는 물체가 상품과 동시에 닿으면 그 틱의 발판 추적 제외도 함께 적용된다. 옆면 접촉으로 기존 0.2m 스냅 범위 안에서 들려 접지를 잃은 경우만 법선에 따라 수평 여유 공간을 물리 이동으로 확보하고 실제 바닥에 스냅한다. 막힌 공간을 강제로 통과시키지 않는다. 좌표 고정, 중력·반동 변경, 모델·리그 보정은 없다.

### 동일한 Main 조건의 비교

- [신규 검사](tests/prompt14_13_1_ground.gd)는 60Hz에서 실제 Grab과 투척, 배트 스윙을 사용한다. 시작 위치와 상품 공급을 통제하고 자동 일정·자동 손님을 분리했다. 보스 이동과 상품 중력은 활성 상태다. 상승 폭은 접지 기준 틱 대비 최대 Y 차이, 미접지는 `is_on_floor() == false`인 누적 시간이다. CSV에서 물리 속성 `velocity.y`와 충돌 해소를 포함한 최종 좌표 차분 `ΔY/Δt`를 나눴다.

| 조건 | 상승 폭 m (전 → 후) | 최대 상향 velocity.y m/s | 미접지 초 | 피해와 상태 |
|---|---:|---:|---:|---|
| 캔 | 7.585 → 0.0010 | 12.111 → 0 | 2.483 → 0 | 3.3, 예고 후 돌진 |
| 캔 3회 | 7.585 → 0.0010 | 12.111 → 0 | 2.483 → 0.017 | 첫 발 후 공중으로 벗어나 1회 명중 → 3회 모두 명중, 총 9.9 |
| 수박 | 0.1110 → 0.0004 | 0 → 0 | 0.333 → 0 | 6, 반동 후 추적 |
| TV | 0.00012 → 0.00001 | 0 → 0 | 0 → 0 | 51, 비틀거림 |
| 전자레인지 | 0.1117 → 0.0001 | 0 → 0 | 0.150 → 0 | 21, 반동 후 추적 |
| 예고 초반 캔 | 7.458 → 0.0009 | 12.008 → 0 | 2.467 → 0 | 3.3, 같은 공격 번호로 재개 |
| 돌진 중 캔 | 0.0005 → 0.0006 | 0 → 0 | 0 → 0 | 3.3, 실행 중인 돌진 1회 중단 |
| 벽 앞 캔 | 0.0210 → 0.0203 | 0 → 0 | 0 → 0 | 3.3, 예고 후 돌진 |
| 매대 뒤판에 밀착한 캔 | 0.2731 → 0.2733 | 0 → 0 | 0.067 → 0.283 | 3.3, 실제 캔 위를 밟고 내려옴 |
| 배트 | 0.00001 → 0.00001 | 0 → 0 | 0 → 0 | 22, 수평 반동 |
| 마지막 캔 | 7.585 → 0.0010 | 12.111 → 0 | 1.517 → 0 | 잔여 HP 2에 3.3, 바닥에서 처치·제거 1회 |

- 좁은 틈에서 캔을 실제로 밟는 동작은 보존했다. 매대 밀착 시 최대 높이는 캔 높이 이내이며 캔의 상향 접촉 법선과 이후 착지를 확인한다. 수정 후에는 캔에서 내려올 때 접지가 더 늦게 돌아왔다. 연속 피격의 미접지 1틱은 y=0.21mm, 수직 속도 0이었다. [추가 각도 검사](artifacts/prompt14_13_1/qa/angle_scan.csv)에서는 상품 4종 각각 15개 각도를 더 시험했고 60회 모두 명중, 양의 수직 속도 상속은 없었다. 낮은 캔 투척에서 물체에 올라타 Y가 최대 0.378m까지 변했다. [해당 각도 재검사](artifacts/prompt14_13_1/qa/underfoot.txt)에서는 캔이 아래쪽을 받친 채 최대 0.310m가 됐다. 정상 낙하와 장애물 지지는 구별한다.

### 검사와 촬영

- 신규 검사 개발 중 연속 투척의 두 번째 Grab 타이밍, 매대 위치, 돌진 시작 전 투척, 임시 변수의 범위를 수정했다. 매대에서 캔을 밟은 높이까지 전부 공중 발사로 계산하던 초기 검사를 실제 캔 지지 확인, 마지막 지지점 대비 상승, 수직 속도, 바닥 복귀 검사로 구분했다. 이전 버전의 assertion은 변경하지 않았다. 동일한 최종 물리 검사에서 수정 전 16개 판정이 실패했고 수정 후 114개 모두 통과했다. 추가 각도 검사는 첫 실행 프레임 한도로 빠진 전자레인지 한 조건을 별도 실행으로 채웠다.
- Godot 4.7.2와 `tests/run_headless.ps1`을 사용했다. 초기 격리 복사본에서 폰트를 가져오기 전에 Theme가 로드된 오류는 runner의 캐시 생성 후 재임포트에서 해소됐다. 두 격리본의 보스 소스와 실제 프로젝트를 대조했다. [관련 회귀와 신규 검사 71개](artifacts/prompt14_13_1/qa/regression.csv), 3,112 PASS, 실패·오류·경고 0. 프로젝트 전체 전수 검사는 아니다. 원본 프로젝트 import와 [Main 360프레임 smoke](artifacts/prompt14_13_1/qa/smoke.txt)도 정상 종료했다.
- [전투와 카트](artifacts/prompt14_13_1/qa/combat.txt)에서 HP 300, 추적 4.8m/s, 예고 39틱, 방해 없는 돌진 48틱·6m, 피해 30, 지상 회피 피해 0을 확인했다. 기본 HP 100인 플레이어의 카트 탑승·웅크림·이동에서도 각각 30 피해였다. HP 10,000인 기존 장기 fixture는 90초간 예고와 돌진 각 20회, 피해 600이었다. 14.13 기록과 일치한다.
- 촬영 스크립트의 headless 검사와 예행 실행 후 실제 Main 창을 한 번 실행했다. [촬영 로그](artifacts/prompt14_13_1/qa/capture.txt)에서 42 PASS다. 1280×720 두 시점을 30fps로 동기화해 [캔](artifacts/prompt14_13_1/animation/king_rat_can.mp4), [TV](artifacts/prompt14_13_1/animation/king_rat_tv.mp4), [연속 투척](artifacts/prompt14_13_1/animation/king_rat_series.mp4), [처치](artifacts/prompt14_13_1/animation/king_rat_finish.mp4)의 피격 전후와 마지막 제거 장면을 확인했다. 처치 조건만 이전과 같이 298 선행 피해 후 실제 캔으로 마무리했다.
- 수동 확인은 낮게 던진 캔이 발밑으로 굴러가는 상황과 매대 뒤판에 밀착한 상황의 접지감에 집중한다. 기존 Known TODO는 유지한다.

## Prompt 14.13 — KING RAT 모델과 전투 애니메이션

[승인 시안과 Idle](artifacts/prompt14_13/comparison/idle_comparison.png) · [돌진 예고](artifacts/prompt14_13/comparison/telegraph_comparison.png) · [얼굴](artifacts/prompt14_13/comparison/face_comparison.png) · [여러 각도](artifacts/prompt14_13/comparison/turnaround.jpg) · [실제 매장](artifacts/prompt14_13/godot/scale.png) · [영상 주요 프레임](artifacts/prompt14_13/animation/keyframes.jpg) · [벽 보정 전후](artifacts/prompt14_13/comparison/wall_pose.jpg)

### 구성과 재현

- 기준은 develop의 b7471d9다. 사용자 제공 시안의 앉은 자세와 낮춘 자세를 한 개의 동물형 리그로 만들었다. 캐릭터 제작에는 로컬 Blender 5.3.1과 내장 Python을 사용했다. 프로젝트 루트에서 Blender에 `-b -t 10 --python-exit-code 1 -P assets/characters/king_rat/build_king_rat.py`를 전달한다. `-- export_only`는 원본과 GLB만, `-- render_only`는 렌더만 생성한다. 기본 실행 시 스튜디오 촬영을 먼저 하고 조명과 카메라를 제거한 뒤 NLA와 GLB를 내보낸다. `python tests/compare_king_rat.py`로 원본 비교와 오버레이를 갱신한다.
- [원본](assets/characters/king_rat/king_rat.blend), [메시 생성](assets/characters/king_rat/build_king_rat.py), [클립 생성](assets/characters/king_rat/king_rat_motion.py), [게임 모델](assets/characters/king_rat/king_rat.glb). 저장한 원본을 다시 열어 바구니와 피벗의 좌표 일치, 여섯 NLA 트랙과 촬영 오브젝트 제거를 확인했다. GLB는 메시 32개, 재질 11개, 표면 39개, 내보낸 정점 10,758개, 삼각형 6,008개, 루트 외 피벗 32개다. 외부 텍스처나 새 물리 노드는 없다. Blender의 use_nodes는 6.0에서 제거 예정이라는 경고가 있다.
- `scripts/combat/king_rat.gd`의 임시 시각 파츠와 전체 회전 처치 연출을 교체했다. 기존 Visual 아래 [전용 컨트롤러](scripts/visuals/king_rat_motion.gd)가 실제 이동량과 남은 시간을 읽어 Idle, Walk, Telegraph, Charge, Recovery, Defeat를 수동으로 샘플링한다. 네 발의 접지 위상을 나누고 정지 시 보행을 멈춘다. 짧은 정지에서는 0.15초 동안 네 발 자세를 유지한다. 피격과 접촉은 별도 클립 재시작 없이 원래 자세 위에 겹친다. 공격 번호마다 최초 충돌 한 번만 반응한다. 기존 예고색을 바구니에 적용하고 피격 플래시 중에도 눈·볼이 보이도록 했다. 제거는 기존 1.5초를 따른다.
- Actor의 AI, 수치, 물리 구조, 경제·이벤트 처리, 다른 캐릭터와 플레이어 파지 코드는 건드리지 않았다. HP 300, 본체 반경 0.65m와 높이 1.3m, 상품 접촉 영역 반경 0.85m, 캐릭터 접촉 영역 반경 1m가 유지된다. 시각 외곽은 꼬리 제외 Idle 높이 1.768m, 폭 1.404m다. 머리를 내리면 시각 높이는 Walk 1.334m, Telegraph 1.184m 정도다. 돌진 샘플의 앞쪽 끝은 원점에서 약 1.25m다. 몸체보다 앞으로 나오는 볼, 귀, 바구니, 꼬리 모양이 판정을 대신하지 않는다.

### 검증과 실패 이력

- Godot 4.7.2의 [최종 관련 검사 34개](artifacts/prompt14_13/qa/regression.csv)에서 1,077 PASS, 실패·오류·경고 0. 프로젝트의 run_headless.ps1로 격리 복사와 입력 모의를 수행했다. 반복 검사에서는 같은 runner의 파일 갱신과 실행 부분을 재사용했다. 최종 GLB와 두 런타임 스크립트는 검사 복사본과 대조했다. 전체 프로젝트 전수 검사는 이번 집계에 포함하지 않는다. 실제 프로젝트 재임포트와 Main 360프레임 headless smoke도 오류·경고 없이 종료했다.
- [교체 전후 동일 조건](artifacts/prompt14_13/qa/14_13_parity.txt)에서 추적 4.8m/s, 예고 39틱, 방해 없는 돌진 48틱·6m, 일반 피격 30, 지상 회피 피해 0이었다. 기본 HP 100의 카트 탑승·웅크림·이동에서 각각 30 피해, 카트 접촉 돌진은 42틱이었다. [90초 관찰](artifacts/prompt14_13/qa/13_4_cart.txt)은 기존 장시간 fixture의 HP 10,000을 사용했다. 예고와 돌진 각 20회, 피해 600, 최장 위협 공백 3.85초였다. 두 버전의 측정 로그는 일치한다. 13_4_boundaries의 벽 차폐, 두 번째 카트, 이동 카트도 통과했다. 11_smoke, 12_7_phase, 12_9_rat도 전후 PASS 목록이 같다.
- 초기 렌더에서 볼이 입꼬리를 가리고 손잡이가 귀와 교차했다. 주둥이와 볼 단면을 깎고 귀 뿌리와 손잡이 경로를 바꿨다. 사족 자세에서 목덜미가 바구니에 묻혀 몸통 단면과 목 연결부를 조정했다. 6클립 × 11시점에서 Blender BVH로 바구니·손잡이와 귀·눈썹·등·목, 수염과 반대편 볼·주둥이의 교차를 확인했다. 초기 임포트의 UV 없는 재질 탄젠트 오류는 두 import 설정에서 불필요한 탄젠트 생성을 끄고 재검사했다. 초기 렌더와 저장본의 바구니 위치 차이도 촬영 순서 수정 후 원본 재개방과 실제 Main에서 확인했다.
- [접지·동작 검사](artifacts/prompt14_13/qa/motion.txt)의 첫 검사에서 다리의 비균등 스케일과 회전이 한 노드에서 결합되어 돌진 최저점이 약 -0.218m였다. 피벗을 분리하고 배와 턱 높이, 발 지지 구간을 바꿨다. 클립마다 61시점에서 꼬리를 제외한 최저점은 수치 오차 내 0이다. 직진 접지 구간의 연속 샘플 간 전후 오차는 Walk 0.008mm 미만, Charge 0.67mm 미만이다. 실제 방향 전환 중 미끄러짐에 대한 보증값은 아니다. 바구니 높이를 조정한 후 고정 높이 대신 초기 장착 좌표와의 편차 0.01mm 미만을 검사한다. 12_2_smoke의 구형 7개 플래시 검사도 실제 전체 32개 메시 수와 전체 목록 일치로 바꾸고 원래 오버레이 복원 검사를 유지했다.
- [실제 Main 창 실행](artifacts/prompt14_13/qa/main_capture.txt)은 촬영 스크립트 검사와 headless 예행 실행 후 1회였다. 실제 Main에서 자동 이벤트와 자동 손님만 분리하고 시작 위치, 캔, 카트와 입력을 통제했다. 먹는 동안 정지 204틱, 추격 보행 230틱, 실제 예고와 충돌·회복, 벽 회피, 탑승 피해, 실제 투척 명중과 제거를 확인했다. 크기·성능 샷에서만 인물을 고정했다. 처치 영상은 receive_damage(298)로 체력을 2까지 미리 깎은 뒤 실제 캔으로 마무리했다. [투척 재현](artifacts/prompt14_13/qa/flight.txt)에서 보스가 y≈7.58m까지 튀었다. 교체 전후 별도 실행에서 위치·HP 로그가 일치했다. 1인칭 영상 후반에는 보스가 시야 위로 벗어난다. 이 조건은 지상 회피의 근거에서 제외했다.
- 촬영에서 정면 벽 충돌 시 코가 최대 0.615m 벽 안으로 들어갔다. 머리·앞발을 거두고 옆구리와 꼬리를 조정했다. 첫 보정 후 남은 배의 30mm, 20mm 교차도 수정했다. [정점 검사](artifacts/prompt14_13/qa/wall.txt)에서 같은 벽 앞 z=35.225m에 멈추며 변형된 꼬리를 포함한 67프레임의 최소 간격은 23.8mm다. `-- contact`로 저장한 Godot 로컬 변환을 Blender에서 다시 렌더했다. 창 영상은 이 마지막 보정 전이다. 보정 후 두 번째 창은 실행하지 않았다.
- GTX 1660, OpenGL 호환 모드, 1280×720, 주 화면과 외부 뷰포트, 시점·인원 고정 후 조건당 60프레임을 측정했다. 기존 시각 파츠 7개와 교체 모델의 표시만 바꿨다. 손님 1명은 평균 드로콜 713→775, 프레임 중앙값 5.87→5.23ms, 손님 9명은 1500.75→1562, 5.51→5.46ms였다. 고정 장면의 짧은 관찰값이라 프레임 향상이나 실제 전투 CPU 부하를 뜻하지 않는다.
- 기존 Known TODO를 유지한다. 실제 플레이에서 벽·매대 모서리와 이동 카트의 사선 접촉, 짧은 꺾임에서 발과 꼬리, 매장 직사광 아래 볼·복부 명암, 지상에서의 처치 동작을 확인한다. 전투 수치와 매장 조명은 변경하지 않았다.

## Prompt 14.12.1 — 직원 외형 조합과 운반 거리

[변경 전후](artifacts/prompt14_12_1/before_after.png) · [직원 옷장](artifacts/prompt14_12_1/preview.png) · [12종](artifacts/prompt14_12_1/wardrobe.png) · [파지 비교](artifacts/prompt14_12_1/contact_sheet.png) · [동기화 영상](artifacts/prompt14_12_1/carry_sync.mp4) · [재진열과 투척](artifacts/prompt14_12_1/restock_throw.mp4)

**외형과 저장**

- 14.12의 네 체형 프리셋을 기반으로 직원용 헤어, 착모용 헤어, 머리 장식, 얼굴, 장갑, 작업화와 앞치마를 Blender 파츠로 구성했다. 명찰과 글자를 없애고 무문자 심볼 하나와 넓은 강조색으로 정리했다. 카탈로그 ID와 사용법은 [아트 방향](ART_DIRECTION.md)에 기록했다.
- 독립 씬 `res://scenes/characters/staff_preview.tscn`에서 저장하면 `user://staff_v1.json`에 ID만 남긴다. Staff의 staff_style 기본값 -1은 로컬 선택을 읽고, 유효하지 않거나 미저장인 경우 1번 오렌지를 사용한다. 명시적 0~3은 해당 프리셋을 사용한다. 미리보기에서 바꾼 임시 외형은 저장 전까지 게임에 반영되지 않는다. 헤어와 머리 장식 30쌍, ID 복원과 잘못된 값 거부를 검사했다. 격리 사본에서 저장 경로만 테스트 파일로 바꾸고 버튼을 작동시켜 새 Main에서 3번 체형, 포니테일과 파란 강조색 등 8개 ID의 일치를 확인했다. 실제 사용자 설정은 건드리지 않았다.

**거리와 두 시점**

- 기존 1인칭과 외부 영상을 같은 시각에서 대조했다. 투영된 손은 물체와 겹쳐 보여도 전신의 팔 길이는 1.7m 고정 목표에 도달하지 않았다. 새 목표는 2.8m 탐색 거리와 별개다. 현재 방향으로 투영한 상품 깊이, 높이와 시선, 운반 속도를 사용한다. 무기는 자루, 도구는 몸체와 손잡이, 카트는 기존 Handle을 기준으로 잡는다. NPC 운반 거리는 기존 값을 유지한다.
- 같은 물리 인스턴스를 기존 속도·가속 한도에서 이동시킨다. 충전하면 실제 물체가 가까운 발사선까지 따라오며 투척 방향과 힘은 그대로다. 매대에서는 조준한 층과 깊이, 물체의 실제 이동 경로를 별도로 검사한다. 상단과 중단에서 꺼낼 때는 판을 벗어나기 전에 운반 높이로 내려가지 않도록 했다. 바닥 근처 상자는 실제 방향의 충돌 상자를 사용해 구형 여유 공간이 바닥에 먼저 막히는 문제를 해결했다. 놓은 상자는 실제 수평 반경을 기준으로 플레이어와 분리되면 충돌 예외를 해제한다.
- 장갑은 어깨와 손목을 회전시키고 제한된 범위에서 어깨 위치를 보정한다. 장갑이나 상품의 크기를 늘리거나 줄이지 않는다. 두 시점은 실제 물체의 공통 파지점을 사용한다. 화면 아래로 잘리던 큰 상품의 손 위치를 올리고 들고 있는 소화기의 잔량 글자만 줄였다. 물리 충돌체, 이동 수치, FOV, 공격 판정, 투척력과 기존 NPC는 그대로다.

**실패와 재검사**

- 초기 카트 거리 단축으로 가속과 Cart Bomb이 실패했다. 기존 제어 거리 2.1m를 복원하고 시각 자세만 조정했다. 망치가 KING RAT의 시야를 가리고 물리 무기가 카메라 가까이 지나던 문제는 자루 옆 위치와 휘두를 때의 여유 거리로 해결했다. 매대 회수, 박스 Drop 뒤 플레이어 충돌 복원, 회전한 시리얼의 양손 폭, TV·소화기 겹침도 초기 실패를 확인한 뒤 수정했다. 달릴 때 추가로 발생한 한 프레임 지연을 보정했다. 웅크린 전자레인지의 초기 11.7cm 겹침은 거리만 늘리자 13.3cm로 악화되어 실제 상자 경로를 검사하도록 수정했다. 미리보기 테스트의 노드 타입 추론 오류도 명시적 타입으로 수정했다.
- `prompt1_smoke`와 이를 상속하는 탭 투척 검사는 물체 출발점이 가까워져 같은 표적까지 더 멀리 날아야 했다. 플레이어 시작 z를 -0.5에서 -1.42로 옮겨 기존 약 2.8m 비행 거리에서 실제 접촉, 피해와 반동을 다시 검사했다. 같은 발 위치에서는 짧은 투척의 도달 지점이 달라진다. `prompt6_2_smoke`는 장애물 제거 뒤 물품은 팔 거리로, 인물은 기존 거리로 복귀하는지 검사한다. `prompt13_5_crouch`는 내려놓은 물체 바로 위에 플레이어가 생성되지 않도록 마지막 기상 지점만 z 24에서 25로 옮겼다. `prompt14_12_staff`는 고정 운반 거리 대신 유지해야 하는 2.8m 탐색 거리를 검증한다.

**결과와 한계**

- [실측표](artifacts/prompt14_12_1/grip_mm.csv)는 획득 95틱 후 양쪽 전신 장갑 정점을 같은 물리 물체의 로컬 좌표로 변환해 외피 또는 손잡이에 대한 최소 부호 거리를 구한 값이다. 양수는 간격, 음수는 안쪽 겹침이다. 캔은 왼손 1,114mm·오른손 1,013mm에서 각각 약 -4mm로 바뀌었다. 변경 후 9종을 각각 16틱 관찰한 결과 상품과 도구에서 최대 겹침은 배트 약 16.5mm, 카트는 약 38.6mm였다. 손잡이를 감싸는 장갑 외피 수치이며 손가락 단위 접촉을 보장하지 않는다. 달리기, 상하 조준과 웅크리기 표본에서도 별도 검사했다. 회전 시리얼을 웅크려 들 때 약 2.9mm의 틈, 이동 중 카트에서 최대 약 44.3mm의 겹침이 남았다. 점프 중 방향을 바꾼 뒤 재접촉도 확인했다.
- [선별 회귀 51개](artifacts/prompt14_12_1/regression.csv)에서 2,054 PASS, 실패·오류·경고 0건. 플레이어, 무기, 전투, 상품, 매대, 도구, 카트, 인물 운반과 기존 고객 애니메이션을 포함한다. 실제 Starter Stock 12개를 앞 4개, 뒤 8개로 재진열했고 다른 층 배치 0개, 최대 위치 오차 4.32cm였다. Godot 4.7.2 가져오기와 별도 Main 600프레임도 오류·경고 0건이었다.
- Blender 5.3에서 정면·45도·측면·후면과 고객 비교를 렌더했다. Godot은 GTX 1660 OpenGL Compatibility 창 한 개에서 미리보기와 Main 두 시점을 반복 촬영했다. 60Hz에서 3틱마다 같은 프레임을 읽어 [인코더](tests/encode_staff_fitting.py)로 20fps 영상 두 개를 만들었다. 촬영 후 추가한 웅크린 상자와 대걸레 보정은 최종 headless 회귀에 포함했다. 급회전, 스윙과 깊은 매대 삽입 중에는 손과 물체가 일시적으로 떨어질 수 있다. 실제 조작 시 큰 상품의 시야, 카트에 기댄 자세, 빠른 투척 감각은 수동 확인이 필요하다. 기존 Known TODO와 승인 캐릭터를 유지한다.

## Prompt 14.12 — Main 플레이어와 직원 유니폼

[직원 4종](artifacts/prompt14_12/front.png) · [고객과 직원](artifacts/prompt14_12/comparison.png) · [1인칭 작업](artifacts/prompt14_12/first_person.mp4) · [외부 이동과 넘어짐](artifacts/prompt14_12/movement.mp4) · [외부 작업](artifacts/prompt14_12/handling.mp4)

- Blender 5.3의 직원 원본과 생성 스크립트, UV 로고와 명찰, 파츠 GLB를 assets/characters/staff에 두었다. 기본값은 Orange다. Staff 노드의 staff_style을 인스턴스가 준비되기 전에 정하면 체형, 헤어, 피부색, 얼굴 장식, 앞치마와 소매 강조색이 함께 결정된다. 사용자 선택 화면이나 직원 NPC는 추가하지 않았다.
- Player의 기존 캡슐 그림자 메시를 숨기고 공통 고객 전신과 카메라용 손을 분리했다. 전신 리그는 머리, 어깨, 골반, 발목 피벗과 Idle·Walk·Blink를 재사용한다. 달리기 입력을 추가하지 않고 실제 수평 속도 2.35~4.75m/s 구간에서 달리는 동작으로 전환한다. 점프와 착지는 바닥 접촉을 사용하고, 낙상·기상·다운 중에는 보행과 작업 자세가 중단된다. PlayerController, 카메라 변환, 이동 수치, 충돌체와 판정은 그대로다.
- Interaction은 투척이 성립할 때 thrown 신호를 내보낸다. 잡기와 놓기는 실제 소유 상태, 배트는 기존 motion_pose, 카트는 Handle, 소화기는 분사 상태, 대걸레는 헤드 속도를 읽는다. 화면용 손은 현재 상품 메시의 로컬 경계와 카메라 방향으로 계산한 점을 따라간다. 구·원기둥·상자별 표면과 무기 자루, 도구 손잡이를 구분한다. 양손에 물리 바디를 붙이지 않았다.
- 실제 상품은 기존대로 최대 목표 거리 1.7m를 향한다. 옆에서 보면 짧은 팔보다 상품과 무기가 앞쪽에 있고, 카트도 양손이 항상 바에 붙지는 않는다. 외부 관찰 영상에 이 간격을 그대로 남겼다. 화면용 손은 조준선 위의 투영 위치로 맞췄다. 긴 배트를 끝에서 바라보면 길이가 짧아 보인다.

### 검증 방법과 결과

- Godot 4.7.2, Main 시작 재고 131개, 60Hz 고정 스텝에서 tests/prompt14_12_staff.gd로 검사했다. 재현을 위해 자동 일정과 추가 손님·배송을 멈췄다. 통로 출발점과 상품 배치를 통제하고 이동·점프·웅크리기·분사는 액션 입력으로, 물체 소유와 투척·스윙·카트는 기존 상호작용 메서드로 실행했다. 낙상은 try_start를 호출했다. 다운·부활 구간만 1인 플레이 실패 판정과 격리했고 촬영용 체력 상한은 기존 fixture의 10,000이다. 실제 게임의 체력은 변경하지 않았다.
- 매장 GPU 촬영은 GTX 1660, OpenGL Compatibility, 1280×720에서 한 프로세스를 사용했다. 1인칭은 Main 화면 그대로, 외부 시점은 같은 월드를 공유하는 SubViewport로 기록했다. 소매 조명과 자세를 조정하면서 같은 프로세스에서 재촬영했다. 첫 재촬영은 스크립트 캐시가 남아 파일을 다시 읽어 최종 촬영했다. tests/encode_staff.py와 imageio-ffmpeg로 3프레임마다 저장한 PNG를 20fps H.264로 만들었다. 1인칭과 외부 작업 영상은 각각 244프레임, 외부 이동은 156프레임이다. 각 영상을 디코딩해 주요 자세와 UI 가림을 확인했다.
- 정지 키는 약 1.650m, 웅크린 자세의 상단은 0.830m다. 평지에서 웅크리기와 넘어짐·기상 중 최저 정점은 플레이어 원점 위 약 1.94mm였다. 5m/s 직진 중 왼발 지지 31표본에서 몸체가 2.583m 이동하는 동안 신발 중심의 누적 수평 이동은 0.148m(약 5.7%)였다. 급회전·경사면까지 보장하는 값은 아니다.
- 캔, 회전한 시리얼, 수박, 배트, 카트, 소화기, 대걸레 7종의 안정된 파지 프레임에서 양손의 목표점이 화면에 투영한 손 경계 사각형 안에 들어왔다. 이때 손 경계에서 카메라까지 최소 깊이는 약 0.226m로 near 0.05m보다 크다. 캔과 수박은 목표점 사이가 각각 약 0.265m와 0.514m였다. 손가락별 접촉이나 모든 각도의 교차를 검사한 값은 아니다.
- [관련 검사 41개](artifacts/prompt14_12/regression.csv)가 1,486 PASS, 실패·오류·경고 0건으로 끝났다. 신규 직원 검사 54건을 포함한다. Player, 상품, 재진열, 무기, 카트, 도구, 전투, 체력과 기존 고객 동작을 포함한 선별 회귀다. 최종 프로젝트 import와 별도 Main 600프레임에서 오류·경고가 없었다. GPU 최종 촬영에서는 53건을 통과했고 촬영 뒤 손 영역 검사 1건을 추가했다. 이후 손 크기 복원과 공통 재질 분리, 웅크린 대각선 보폭 제한은 최종 headless 검사에 포함했다.

### 실패와 조정

- Blender 조립 초안의 삭제된 오브젝트 참조를 정리하고 로고 옆에 흰 선이 보이던 UV 여백을 보정했다. 첫 이동 검사에서 Main의 출발 방향 때문에 벽을 향해 달려 표본이 부족했고 일어서기와 부활 검사가 연쇄 실패했다. 통로를 향하도록 출발 방향을 정하고 캡슐 높이는 실수 오차를 허용해 같은 1.8m와 대조했다.
- 초기 웅크리기 자세에서 손이 바닥 아래 약 19cm까지 내려갔다. 팔을 벌리고 머리를 들도록 바꿔 바닥 정점 검사를 추가했다. 첫 GPU 화면의 양손이 정면 배트를 가려 파지 간격과 크기를 조절했고, 직접광에 밝게 날아가던 손은 카메라 전용 명암으로 수정했다. 갱신 중 격리본에 새 셰이더를 빠뜨려 preload가 실패했다. 파일을 포함한 뒤 다시 통과했고, 최종 회귀는 새 격리본으로 실행했다. 첫 폰트 캐시 생성 뒤 기존 러너가 import를 재시도했다.
- 수동 확인 시 빠른 시선 전환, 벽과 선반 가까이에서 큰 물건 잡기, 배트 궤적과 카트 손잡이, 대걸레를 들고 아래를 볼 때의 시야, 외부 파지 거리와 방향 전환 시 발 미끄러짐을 확인한다. 기존 Knockdown 바닥 보정과 캐릭터 간 겹침 등 Known TODO는 유지한다. 승인된 NPC와 상품, 매장, 경제 규칙은 변경하지 않았다.

## Prompt 14.11 — 가족 구분 표식 제거와 도둑·관광객 외형

- 부모와 미아에 만들던 ●·◆ Label3D와 참조를 없앴다. 위치 슬롯과 family_id, 부모 참조, 의상 열, 거리·가시선, 감정·전달·재회 피드백은 유지했다. [두 가족](artifacts/prompt14_11/families.png)을 한 화면에 배치해 확인했다. 다른 부모 앞으로 옮긴 아이는 거부되고, 두 쌍 모두 짝을 찾은 뒤 [성공 2건](artifacts/prompt14_11/reunited.png)만 집계됐다.
- 도둑은 별도의 CustomerAppearance 선택기로 일반 외형 9종을 고른다. 입장 시 해당 일반 고객과 메시, 변환, 재질을 대조했다. 동일한 상품 아이콘 생성 함수를 사용하며 구매 예약을 만들지 않는다. 탐색 중 목표를 다시 고르면 아이콘도 갱신한다. 실제 절도 성공으로 상태가 바뀌는 프레임에만 표정·보폭·포옹 자세와 기존 알림이 전환된다. [전후 비교](artifacts/prompt14_11/thief.png) · [6.6초 GIF](artifacts/prompt14_11/pursuit.gif)
- 기존 구현은 원본을 삭제하고 도주 중 축소 아이콘을 표시한 후 체포 시 새 상품을 생성했다. 이제 동일한 GrabbableBody를 BodyMotion 아래로 옮겨 보관한다. 물리와 잡기 그룹을 잠시 비활성화하고 재고·화재 판정에서도 제외한다. 큰 물건은 도주 중 표시 메시만 가장 긴 변이 0.36m가 되도록 균일 축소한다. 반환 지점을 확보한 후 같은 ID의 상품을 Products로 돌려보내며 표시 배율과 물리 참여를 복원한다. 탈출 손실, 마감 정산, 실제 회수 및 실패 복구 규칙은 유지한다.
- 관광객은 버스에서 6종을 순환한다. 기존 구매·동선 난수를 소모하지 않는다. [Blender 정면](artifacts/prompt14_11/front.png) · [45도](artifacts/prompt14_11/quarter.png) · [Main 버스 입장](artifacts/prompt14_11/arrive365.png) · [일행](artifacts/prompt14_11/group1.png) · [쇼핑](artifacts/prompt14_11/shop5.png) · [계산](artifacts/prompt14_11/checkout.png). 정지 중 두리번거리기와 이동 중 짧은 시선 반응은 매장 탐색 상태에만 더한다. 신규 충돌체나 대기 시간은 없다.

### 검사와 관찰

- Godot 4.7.2의 실제 Main과 시작 재고를 사용했다. 촬영 검사에서 자동 일정, 추가 손님과 배송을 멈췄다. 9종 외형 대조와 강제 넘어짐 검사는 실제 추격과 별도다. 추격은 granola 외형과 seed 137로 입장부터 식용유 절도, 도주까지 직접 진행시켰다. 체포 시 플레이어를 범위 안에 놓고 capture를 호출했다. 실제 잡기 입력과 회수품 재투척은 prompt9_smoke로 확인했다. GIF는 매 3번째 물리 프레임을 20fps로 저장하고 긴 통로 이동 일부를 생략했다. 재생성에는 tests/prompt14_11_visitors.gd의 GPU 실행과 tests/encode_visitors.py를 사용한다.
- 버스 기본값 10명은 그대로 두고 검사에서만 12명으로 지정했다. 6종이 각각 두 명씩 동시 출현했다. 12명 모두 매대에 접근했고 대기열 2명 시점에 기존 Scan·Pay로 1건 $11 결제를 확인했다. 전원 완납 시험은 아니다. GTX 1660, OpenGL Compatibility, 960×600, MSAA 4×의 동일한 Main 장면에서 12명 동시 활성 시 60프레임 평균 796.95회 가시 드로 콜과 경과 시간 9.88ms/프레임을 관찰했다. 60Hz 고정 스텝, VSync 해제, PNG 저장 제외 조건이다. 화면 밖 개체가 있을 수 있고 일반 플레이 FPS 보장값이 아니다.
- 직선 단일 지지 구간에서 도둑 왼발의 누적 수평 변위는 18표본 2.81mm(몸체 1.14m), 첫 관광객은 52표본 11.32mm(몸체 1.94m)였다. 도주 중 발바닥 최저점은 약 2.5mm였다. 측정한 구간과 정면·45도 렌더에서 지속적인 미끄러짐이나 큰 소품 관통은 보이지 않았다. 모자 아래와 손 주변의 가림, 밀집한 승객의 기존 시각적 겹침, 모든 체형과 상품 조합의 접촉은 수동 확인이 필요하다.
- [관련 회귀 32종](artifacts/prompt14_11/regression.csv)에서 중복 실행을 제외하고 1,310 PASS, 실패·오류·경고 0건이다. 신규 prompt14_11_visitors 40건을 포함한다. 기존 prompt6 및 14_10은 도형 일치 대신 표식 부재와 실제 의상·ID 매칭을, prompt14_visual과 13_7_thief는 회색 캡슐 대신 공통 리그와 익명성을, prompt9는 삭제·새 ID 대신 도주 중 배타적 소유와 동일 ID 복원을 검사한다. 기존 매칭 거부, 회수·탈출 손실, 고객, Checkout, 운반, Cart, 넘어짐, 화재, 일정과 마감 검사도 실행했다. 최종 프로젝트 import, GPU 검사 40건과 Main 600프레임에서 오류·경고가 없었다.

### 실패와 재검사

Blender 라인업 초안에서 계층 탐색 속성을 바로잡고 중복 조명을 제거했다. 인쇄 위치와 선캡 크기도 수정한 뒤 다시 렌더했다. 직접 headless로 돌린 prompt13_7_thief는 마우스 캡처가 없어 디버그 입력이 무시되고 빈 배열 접근 오류가 났다. 프로젝트 격리 러너의 가상 입력으로 재검사했다. 격리본 첫 import에서 폰트 캐시를 생성한 후 러너의 재수입이 통과했다. 첫 GPU 기록은 가족의 등과 계산대 뒤 벽이 보였다. 도주 시 지지발·공중발 높이와 동공도 보완하고 카메라 방향을 바꿔 재촬영했다. 이 때문에 godot-testing의 창 1회 기준을 넘어 숨김 창 GPU 실행은 총 2회였다.

수동 확인 시 두 가족의 과일과 머리색만으로 짝을 찾는 난이도, T 입장 후 절도 전후의 인상과 체포, B 버스 하차 시 소품 가독성을 본다. 기존 Known TODO와 승인된 캐릭터 원본, AI·충돌체·이동 속도·일정·경제 수치는 유지한다.

## Prompt 14.10 — 미아와 부모

- Blender 5.3.1에서 부모와 아이의 편집 원본 및 GLB를 제작했다. [정면](artifacts/prompt14_10/front.png) · [45도](artifacts/prompt14_10/quarter.png). 초안에서 곱슬 앞머리가 눈썹을 가려 가족 전용 장착 높이를 조정했다. 편집 원본에서 기쁜 표정 하위 메시까지 숨긴 뒤 재생성한 두 GLB는 이전과 해시가 동일했다.
- LostFamilyManager는 첫 외형을 별도 난수로 고르고 이후 사용 중인 열을 건너뛴다. 생성 시 동일한 열을 양쪽에 전달한다. 기존 family_id, 부모 참조, 표식, 동시 2쌍 제한, 전달 거리와 가시선 검사, 집계 및 퇴장 처리를 유지했다. [두 가족 동시 표시](artifacts/prompt14_10/pairs.png)는 슬롯 재사용 후 비교를 위해 위치만 나란히 배치한 장면이다.
- 부모의 기존 출구 조향을 유지하고 시각 모델은 실제 변위를 따른다. 아이는 접지 상태의 추종 속도로 보행을 재생한다. 한 주기 거리는 아이 0.449m, 부모 0.84m다. 두리번거리기와 깜빡임을 분리했다. 실제 재회 시 0.76초간 서로를 보며 웃고 팔을 들며 기존 대기 0.8초에 시간을 추가하지 않는다. 운반·카트 지지·넘어짐 중 미아의 보행을 멈춘다. 미아의 Mesh가 Node3D로 바뀌어 예전 캡슐의 시각 하강 곡선을 미아에만 유지했다. 충돌체와 이동 수치는 그대로다.
- [발견](artifacts/prompt14_10/found.gif) · [운반](artifacts/prompt14_10/carry.gif) · [재회](artifacts/prompt14_10/reunion.gif) · [퇴장](artifacts/prompt14_10/exit.gif). Main에서 Starter Stock을 사용하고 자동 이벤트·추가 고객·배송을 정지한 뒤 촬영했다. 플레이어 위치와 카메라를 통제했고, 운반과 부모 앞 전달은 별도 장면이다. 실제 잡기와 자발적 Drop을 사용했다. 퇴장 GIF는 출구로 걷는 초반부이고 검사는 두 NPC가 사라질 때까지 진행했다. 60Hz의 매 세 번째 프레임을 tests/encode_family.py로 20fps GIF로 저장했다.
- 신규 prompt14_10_family 23건을 포함해 관련 headless 13종 575 PASS. prompt6/6_1/6_2/7_1 smoke, 13_4_family, 13_6_event_leases, 13_9_catchup/time, 14_6_resources, 14_7_animation, 14_8_appearance, 14_9_1_motion을 실행했다. 격리 사본 첫 import에서 폰트 캐시가 없어 기존 러너가 재수입한 후 정상 통과했다. 최종 프로젝트 import, 창 1회 GPU 촬영 검사 및 Main 600프레임에서 Godot 오류·경고 0건. Blender 라인업 렌더는 두 이미지 저장 후 종료 시 미해제 메모리 1블록(0.000023MB)을 보고했다. 모델 생성 및 GLB 내보내기는 정상 종료했다.
- 정면과 45도 렌더 및 실제 GIF 프레임에서 실루엣과 표정 전환을 확인했다. Main의 강한 조명에서 밝은 얼굴의 눈물 대비가 낮아지고 가까운 촬영에서는 상단 감정 기호 일부가 화면 밖에 걸린다. 실제 플레이 거리에서의 식별성, 카트 가장자리와 넘어짐 중의 겹침은 수동 확인이 필요하다. 기존 Known TODO와 일반 고객 9종, 취객 원본을 유지했다.

## Prompt 14.9.1 — 취객의 걸음과 표정

14.9의 일반 고객 9종과 취객의 헤어·체형·의상은 승인 상태로 보존했다. 취객 생성기는 기존 리그에서 얼굴 파츠와 Walk·Idle·Blink를 다시 만들고 같은 편집 원본과 GLB로 내보낸다. 표정에는 높이가 다른 윗눈꺼풀, 눈 밑 음영, 미세한 시선 이동, 코와 볼의 홍조, 힘이 풀린 입을 적용했다. [정면](artifacts/prompt14_9_1/compare_front.jpg) · [45도](artifacts/prompt14_9_1/compare_three_quarter.jpg) · [얼굴 확대](artifacts/prompt14_9_1/compare_face.jpg)

### 원인과 조정

- 기존 양발은 반 주기 차이로 교대했지만, 몸통의 큰 기울기가 빠른 보행 주기에 고정돼 있었다. 경로에서도 주파수가 바뀔 때 누적 시간 전체에 새 주파수를 곱해 방향이 갑자기 바뀔 수 있었다. 게임에서 취객 외형은 0.9배이고 보폭 계산은 원본 크기를 사용했다.
- 기준 속도를 1.80에서 1.44m/s로 낮췄다. 흔들림의 위상을 연속으로 누적하고 편향을 서서히 바꾸며 진행 속도에 작은 변화를 준다. 흔들림을 크게 준 시제품은 두 시드 합계 낙하 39개, 매대 통과선을 4cm 당긴 시제품은 41개였다. 최종본은 기존 통과선과 충격 계산식을 사용한다. 실제 속도에 따라 개별 충돌의 결과는 달라진다.
- Walk 6걸음의 원본 이동 거리는 2.788m, 게임 기준 약 2.509m다. 실변위에 재생 속도를 맞추고 실제 경로의 편차에 맞춰 몸통과 머리의 자세를 보완한다. 정지 시 4초 Idle을 재생하며 Blink는 약 0.36~0.47초 동안 재생한다. 매대 반동과 운반·카트 지지·넘어짐이 보행보다 우선한다.

### 같은 조건의 비교

기본 Main과 Starter Stock에서 자동 이벤트·일반 고객 추가 생성·추가 배송을 멈추고 취객 한 명이 스스로 경로를 선택했다. 시드별 300초, 60Hz로 관찰했다. 접촉 구간은 매대에 닿은 연속 프레임을 한 번으로 센다. 통과 위치는 전면 영역에 들어간 서로 다른 매대 좌표 수다. 낙하 수는 종료 시 높이 0.5m 미만인 상품 수다. [원자료](artifacts/prompt14_9_1/observations.csv)

| 버전 | 시드 | 이동 거리 | 전면 통과 위치 | 접촉 구간 | 최대 접촉 | 후면 충격 | 낙하 |
|---|---:|---:|---:|---:|---:|---:|---:|
| 14.9 | 137 | 433.48m | 15 | 48 | 0.517초 | 2 | 33 |
| 14.9.1 | 137 | 357.62m | 15 | 33 | 0.517초 | 6 | 33 |
| 14.9 | 237 | 433.32m | 15 | 44 | 0.533초 | 4 | 42 |
| 14.9.1 | 237 | 353.64m | 21 | 38 | 0.500초 | 8 | 31 |

두 시드 합계 이동 거리 약 18%, 접촉 구간 약 23%, 낙하 약 15% 감소. 같은 매대를 다시 통과하거나 여러 콜라이더가 닿을 수 있어 위치 수와 접촉 수는 다르다. 낮은 매대 후면 충격을 받은 상품 중 앞쪽 바닥까지 나온 수는 6개에서 17개로 늘었다. 지정 배치에서는 TV와 전자레인지가 각각 한 개 떨어졌다. 다단 매대의 깊은 칸에 있던 캔은 밀렸고, 별도로 실제 진열 판정을 받은 앞줄 캔은 충돌 후 바닥으로 떨어졌다.

### 검사와 재검사

- 첫 렌더의 왼쪽 눈꺼풀과 동공 앞뒤 순서가 어긋나 내보낸 뒤 저장된 Blender 원본을 다시 열고 같은 카메라로 렌더했다. 새 비교 이미지와 실제 Main의 GIF를 여러 시점에서 확인했다. 통로 촬영은 진입 방향과 위치를 통제하고 세 카메라로 동시에 촬영했다. TV 매대 후면 촬영은 충돌과 이탈을 실제 물리로 진행했다. [정면](artifacts/prompt14_9_1/front.gif) · [측면](artifacts/prompt14_9_1/side.gif) · [후면](artifacts/prompt14_9_1/rear.gif) · [대기](artifacts/prompt14_9_1/idle.gif) · [눈 깜빡임](artifacts/prompt14_9_1/blink.gif) · [충돌과 회복](artifacts/prompt14_9_1/bump.gif)
- 초기 계측에서 매 프레임 초기화되는 시각 자식의 위치와 고정된 눈꺼풀 메시의 로컬 좌표를 읽었다. 이동 기준을 상위 피벗으로, 눈꺼풀 계측을 BlinkLine으로 바꾸고 눈을 뜬 상태에서 측정을 시작했다. 첫 수정본은 오른발 접지 밀림이 1.57cm로 기준 1.5cm를 넘었다. 발이 들리는 초반과 착지 직전 가속을 다듬은 뒤 직선 120Hz 표본의 최대 발목 밀림이 기존 좌우 약 4.56cm에서 좌 0.34cm, 우 0.51cm가 됐다. 두 발의 최대 들림은 각각 약 5.0cm였다. 방향 전환과 충돌 중의 미끄러짐은 이 수치에 포함하지 않는다.
- 관련 headless 검사 17종의 최종 개별 결과 합계 666 PASS. 격리 러너 16종 635 PASS에 추가 물리 비교 28건과 신규 검사에 보강한 다단 앞줄 3건을 합산했다. 일반 고객 구매·결제·퇴장과 외형, 취객 경로·모서리 탈출·반동, 운반·카트 퇴장, Spill·Knockdown·복귀, 동시 이벤트·마감, 경제를 확인했다. 격리 복사본의 최초 폰트 캐시 오류는 기존 러너가 재수입해 해소했다. 최종 프로젝트 import, GPU 관찰, Main 600프레임의 오류·경고는 0건이었다.
- 플레이어 시점에서 양발의 리듬과 취한 표정이 읽히는 거리, 두 시드 외의 낙하 체감은 수동 확인 대상으로 남긴다. 기존 Known TODO를 유지한다.

## Prompt 14.8 — 일반 고객 외형 다양화

14.7 커밋 `8fbaffe`에 있는 승인 모델과 Walk·Idle·Blink를 바탕으로 Main에 일반 고객 프리셋 9종을 적용했다. 기존 `normal_customer.blend`, 생성기, GLB를 보존했다. 승인 GLB의 SHA-256은 `BDBECC2BBF3DA9E8DB020F557C86C67B992EBC48122CF2DD28AAAD874921BE2D`다.

- **제작.** Blender 5.3.1에서 새 헤어 5종과 눈썹·주근깨·콧수염, 안경·모자·백팩을 제작했다. `customer_parts.blend`와 `create_customer_parts.py`가 편집 원본이다. 내보낸 라이브러리 전체는 메시 11개, 삼각형 2,362개, 표면 15개, 불투명 재질 8개다. 6개 새 셔츠 인쇄면은 `textures/wardrobe_prints.png`에 모았다. 프리셋별 구체적인 조합과 교체 피벗은 [아트 제작 기준](ART_DIRECTION.md)에 있다.
- **생성.** 일반 고객을 만들 때 외형 전용 난수 생성기가 9종을 섞어 한 번씩 선택한다. 외형은 그 고객이 퇴장할 때까지 유지한다. 생성 옵션 `appearance_preset`과 `appearance_seed`로 각각 지정·재현할 수 있다. 몸통과 옷깃의 앞뒤 두께를 함께 조정하고 바지는 같은 폭 변화를 작게 따라간다. 기본 메시 기준의 상의 폭은 마름·기본·통통 순으로 약 0.459·0.546·0.612m다. 손끝 폭은 9종 모두 0.937m다.
- **리소스.** 9종을 두 명씩 동시에 인스턴스화했을 때 보이는 메시 리소스 49개, 활성 재질 82개, 인쇄 텍스처 2개였다. 같은 프리셋끼리 대응하는 메시 321쌍·재질 슬롯 338쌍의 RID가 모두 같았다. 파츠 라이브러리에는 별도 이동 리그·클립·충돌체가 없다.
- **착용 검토와 수정.** Blender 조합 렌더를 보고 숏컷의 이마선, 긴 머리의 뒷면 접힘과 끝선, 모자의 높이를 정리했다. 초기 백팩을 보행시켜 보니 하부 어깨끈이 손의 궤도를 가로질렀다. 끈을 몸통 옆으로 돌린 시제품에서도 양손 교차가 34/34자세에 나타났다. 최종본은 끈을 높이 0.88m의 겨드랑이에서 등으로 돌린다. 손·소매 끝과 백팩 전체의 삼각형 교차는 34자세 모두 0건이었다. 어깨의 끈은 원래 소매와 맞닿는다. 새 회귀 검사에서도 백팩을 쓰는 두 고객을 각각 66틱 걷게 해 양손과의 교차가 0건임을 확인했다.
- **실제 물리 경계.** 프리셋마다 Main 고객을 생성해 보이는 메시의 정점을 측정했다. 넘어지는 도중 최저점은 고객 원점 기준 −0.273m, 누운 자세는 −0.140m로 9종 모두 승인형과 같았다. 같은 통로에서 승인형 두 명과 통통형·기본형 혼합 한 쌍을 각각 마주 걷게 했다. 두 경우 모두 최소 중심 간격 0.312m, 볼 메시가 중간 지점에서 겹친 시간은 60Hz 기준 9프레임이었다.
- **기존 검사의 적용 범위.** 14.6의 승인 모델 리소스·충돌 여유 검사와 14.7의 종이 쇼핑백 흔들림 검사는 해당 고객을 `approved`로 고정했다. 기존 assertion을 유지하고 실제 Main의 자동 선택·시드·새 파츠·공통 모션은 `prompt14_8_appearance.gd`에서 별도로 검증한다. 14.7 촬영 경로도 재사용해 묶은 머리와 안경을 착용한 고객이 캔을 집고 결제 후 몸을 돌려 나가는 과정을 관찰했다.

**렌더와 성능.** [정면](artifacts/prompt14_8/lineup_front.png)·[45도](artifacts/prompt14_8/lineup_three_quarter.png)·[측면](artifacts/prompt14_8/lineup_side.png)·[후면](artifacts/prompt14_8/lineup_rear.png)에서 9종 전신을 같은 크기로 비교했다. 밝은 피부와 크림색 옷깃의 경계를 살리기 위해 스튜디오 조도를 낮췄다. [매장 영상](artifacts/prompt14_8/customer_motion.gif)은 실제 Main 연속 프레임 227장, 20fps, 11.35초다. 안경테 안에서 눈을 감았다 다시 뜨는 모습과 실제 캔 $5 결제를 확인했다. 결제 후 첫 2.4초 동안 출구 쪽으로 5.28m 이동했고, 이 구간 끝의 모델 정면과 이동 방향 내적은 1.000이었다.

GTX 1660, Godot 4.7.2 Compatibility/OpenGL, 1280×720에서 매장을 같은 물리 상태로 고정했다. 같은 위치의 고객 시각 모델 9개를 같은 속도로 재생해 원본·혼합·혼합·원본 순으로 측정했다. 조건별 144프레임이며 프레임 시간은 화면 렌더 사이의 실시간 간격이다. 측정 구간에서는 PNG나 GIF를 인코딩하지 않았다.

| 장면 전체 | 중앙 Draw Calls | 중앙 렌더 삼각형 등 프리미티브 | 프레임 시간 중앙값 | 95백분위 |
|---|---:|---:|---:|---:|
| 승인 외형 9명 | 809 | 41,396 | 2.371ms | 4.062ms |
| 서로 다른 외형 9명 | 765 | 40,672 | 2.469ms | 3.565ms |

이 장면에서 draw call이 44회 줄고 프레임 시간 중앙값은 0.098ms 증가했다. 전체 Day의 AI·물리 부하나 다른 GPU의 성능은 이 측정에 포함되지 않는다.

**검증 이력.** 촬영 예행에서 SubViewport의 독립 World3D를 명시해야 했고, 첫 창에서는 OS 포커스가 풀려 SCAN/PAY가 실패했다. 최종 촬영은 별도 비표시 데스크톱에서 실제 GPU 렌더와 프로젝트의 가상 마우스 캡처를 결합했다. 테스트 입력만 격리하고 진열 상품·계산대·결제와 퇴장은 실제 Main 경로를 사용했다. 관련 headless **13개 스크립트, 555 PASS**(기존 11개 377, 새 외형 154, 새 라인업·동작 24), 최종 GPU 촬영 **77 PASS**였고 최종 검사에서 오류·경고는 0건이었다. 별도 Main headless 2,700프레임도 오류·경고 없이 종료했다. 비교 로그는 `.godot/p148_variety_results.csv`, `.godot/p148_complete_appearance.log`, `.godot/p148_filming_results.csv`, `.godot/p148_variety_private_gpu.log`에서 볼 수 있다.

기존 교차 시 시각 겹침과 Knockdown 바닥 관통은 남는다. 종이 쇼핑백과 오른손이 보행 중 잠깐 만나는 승인본의 동작은 같은 토트를 쓰는 에스프레소에도 나타난다. 매장 거리에서 단색 두 고객의 구분과 혼잡한 계산대에서의 외형 가독성은 사용자 플레이로 확인할 항목이다. 기존 Known TODO를 유지한다.

## Prompt 14.7 — 일반 고객 리그와 기본 동작

작업 기준은 사용자 승인 모델을 Main에 적용한 `61aa8f2`다. 원본 메시 38개와 공통 UV, 0.64×1.65m 물리 캡슐을 기준으로 삼았다. 이번 작업에서는 일반 고객의 시각 계층을 다룬다.

수정 전 Main에서 실제 캔 예약·구매와 계산대 SCAN/PAY로 $5를 결제한 뒤 고객이 출구에 닿을 때까지 추적했다. 걷는 433프레임 중 376프레임에서 몸이 이동 반대편을 향했고, 연속 최장은 297프레임(4.95초)이었다. `basic_customer.gd`는 퇴장 경유점을 따라 몸을 이동시켰지만, `look_at`을 `STORE` 분기에서만 호출했다. 첫 퇴장 구간의 전방·이동 방향 내적은 −0.979였다. 원본 기록은 `.godot/p147_exit_before.log`에 있다.

제작 체크포인트:

1. 기존 메시를 자세 제어용 피벗 아래로 옮겨 저장했다. 원본 `normal_customer.blend`, 생성기 `create_normal_customer.py`, 리그와 동작을 만드는 `customer_motion.py`가 편집 기준이다.
2. Walk(1초)와 Idle(2초)을 Blender NLA 트랙과 게임 GLB로 내보냈다. 걷기에서 신발 지지 구간과 반대편 팔, 머리와 가방 움직임을 키로 작성했다.
3. 눈 전용 Blink(5프레임, 30fps)를 별도 클립으로 내보냈다. 첫 리그 산출물과 승인본을 비교해 메시 38개, 삼각형 2,048개, 인덱스·UV·재질·인쇄 이미지의 보존을 확인했다.
4. `normal_customer_motion.gd`가 수평 실이동 거리로 재생률을 계산한다. 보행 진입은 0.15m/s, 정지는 0.08m/s, 두 클립의 혼합 시간 설정은 0.14초다. 정지 시 마지막 방향을 유지하고, 진열대에서 물건을 보는 기존 방향은 유지한다. 결제 후에는 이동 방향까지 남은 각도를 초당 최대 540°로 좁힌다.
5. Godot 4.7.2가 GLB의 다른 클립에 있는 피벗의 기본 변환을 Blink에도 추가해 두 플레이어가 같은 다리를 쓸 수 있었다. GLB에 연결한 `import_customer_motion.gd`가 임포트 때 실제 눈 피벗을 분리한다. Walk와 Idle은 각 39개 트랙, Blink는 6개 트랙을 사용한다. Knockdown은 기본 자세를 복원한 뒤 두 플레이어를 멈춘다. 눈을 감은 채 걷는 시점에 시작한 넘어짐에서도 원래 자세와의 파츠 위치 오차는 최대 0.00000015m였다.

**제작 검증.** Blender 5.3.1에서 저장본을 다시 열어 애니메이션 피벗 15개, 기본 Idle, 패킹된 참조 이미지와 의상 아틀라스를 확인했다. 최종 GLB와 승인본의 파츠별 정점 위치 차이는 최대 0.000000022m, 기본 자세 외곽은 폭 0.9371 × 높이 1.6481 × 깊이 0.4999m다. 인덱스·UV·재질 17종과 패키지 인쇄 이미지가 일치했다. GLB를 120Hz로 샘플링한 직선 보행에서 지지하는 발의 최대 미끄러짐은 양쪽 모두 0.30mm였고, 드는 발의 바닥 여유는 6.3~6.4cm였다.

| 실제 Main 관찰 | 결과 |
|---|---|
| 캔 $5 결제 후 퇴장 | 같은 동선의 이동 433프레임에서 정면 정렬(내적 ≥0.95)이 0→403프레임, 반대로 향한 최장 구간(내적 <−0.5)이 4.95→0.10초였다. 회전 중 한 물리 프레임의 최대 변화는 9°였다. 계산대에서 출구까지 실제 이동해 퇴장했다. |
| 보행 속도와 장애물 | 1.1 및 2.2m/s에서 좌우 발 한 주기당 실제 이동 거리 중앙값은 모두 0.843m였다. 벽에 막힌 22프레임 동안 실제 위치 변화는 0.004m 이내, 발의 앞뒤 움직임은 0m였다. 벽을 치운 뒤 Walk를 재개했다. |
| 대기와 눈 | 진열대 앞과 계산대에서 Idle로 전환했다. 계산대에서 셔츠 높이 변화는 약 4.4mm였다. 고객마다 첫 눈 깜박임은 0.8~4.5초, 이후는 2.4~5.2초 간격이다. 두 고객이 서로 다른 때에 눈을 감았고, 같은 보행 위상에서 눈만 감은 고객도 발·손·가방 자세가 대조군과 일치했다. |
| 넘어짐·물리 | 낙하 도중 시각 외곽의 최저점 −0.272m, 누운 자세 −0.140m로 14.6과 같았다. 일반 고객은 기존대로 플레이어가 들거나 카트 화물로 등록할 수 없으며, 통제된 카트 위 서기와 카트 옆 상품 적재가 통과했다. |

**렌더 확인.** 실제 Main 창에서 이동 중인 한 고객의 구매·대기·결제·퇴장을 이어서 촬영했다. 정면·측면 걸음에서 팔다리가 번갈아 나가고, 눈이 닫힌 순간에도 얼굴 위에 가는 선이 남는다. 2.4초간 5.28m 퇴장한 시점에 전방과 실이동 방향의 내적은 +1.000이었다. [연속 영상](artifacts/prompt14_7/customer_motion.gif)은 20fps, 227프레임, 11.35초이며 같은 폴더에 1280×720 주요 자세 7장이 있다.

**검사 이력.** 변경 전에는 발·가방·상체가 정적이어서 새 동작 검사가 실패했다. 원본 headless에서 계산대 입력도 실패해 기존 격리 러너의 가상 캡처 상태로 실제 예약·SCAN·PAY와 이동을 검사했다. 빈 격리 폴더의 첫 임포트에서는 기존 한글 글꼴 캐시가 필요했고 후속 임포트가 깨끗하게 끝났다. 최종적으로 회전 코드를 로컬 Y축에 적용한 뒤 보행 중 눈 레이어, 결제 후 회전과 스케일, 넘어짐 여유, Main 촬영 경로를 headless에서 재확인했다.

**최종 결과.** 관련 headless 12개 스크립트에서 **392 PASS, 실패·오류·경고 0건**이었다. 신규 `prompt14_7_animation` 28개와 `prompt14_7_motion_observation` 15개, 기존 10개 스크립트의 검사 349개다. 기존 범위는 14.6 리소스·매장·충돌 여유, 14.5 Preview, 14 Visual, 13.11 경제, 10·7.1·5.2·4 smoke다. 재실행한 스크립트는 마지막 결과만 합산했다. 별도 실제 창 촬영은 **28 PASS**, Main 단독 1,200프레임은 종료 코드 0, 오류·경고 0건이었다. 격리 검사 로그는 `.godot/p147_customer_final_results.csv`, `.godot/p147_turn_final_results.csv`, 창과 Main 로그는 `.godot/p147_motion_window.log`, `.godot/p147_main_final.log`에 있다.

**남은 수동 확인.** 실제 플레이 거리와 속도에서 걸음의 빠르기, 머리·가방의 흔들림과 계산대 호흡의 강도를 확인한다. 기존 고객 교차 시 짧은 시각 겹침, Knockdown 바닥 관통 및 이전 Known TODO는 후속 항목이다.

## Prompt 14.6 — 승인된 일반 고객의 Main 적용

사용자가 14.5 Blender 모델을 최종 승인했다. 일반 고객을 생성하면 `basic_customer.tscn`의 `visual_scene`으로 `scenes/characters/normal_customer_visual.tscn`을 인스턴스화한다. 이 씬이 승인된 GLB를 직접 참조한다. GLB, 편집용 Blender 원본, 생성 스크립트, 의상 아틀라스는 승인본 그대로다. GLB SHA-256은 `488f9ee93dbf402dabeec0e32ca70be62e3812afffeceeda9b42dda3921c46c9`이다.

- GLB를 Y축으로 180° 돌려 고객의 이동 정면인 −Z와 맞췄다. 기존 넘어짐 피벗은 높이 0.825m이고, 그 아래 GLB의 로컬 Y는 −0.825m다. 단위 스케일에서 발바닥은 고객 원점 위 0.002m, 머리 꼭대기는 1.650m다. 걷기·진열대 보기·넘어짐 동작은 같은 피벗을 움직인다.
- 외형은 폭×높이×깊이 **0.937×1.648×0.500m**다. 고객 캡슐은 지름 0.64m, 높이 1.65m, 이동 속도는 2.2m/s다. 표정 기호는 기존 높이 2.40m, 구매 아이콘은 1.87m, 습득 체크는 2.10m에서 보인다. 종이 쇼핑백은 의상의 일부이고 구매 내역은 기존 체크 표시와 장바구니 데이터에 기록된다.
- 관광객과 별도 특수 고객 씬은 종전 외형을 사용한다. 과거 procedural 모델도 별도 씬으로 보관했다. `prompt14_visual`의 Main 검사는 승인 GLB를 식별하고, 기존의 닫힌 면·법선·재질 검사는 원래 procedural 씬을 대상으로 계속 실행한다.

### 매장 관찰과 물리 경계

| 상황 | 실측 및 판정 |
|---|---|
| 이동·구매·결제 대기 | Main Starter Stock에서 예약된 실제 캔 앞까지 이동해 집은 뒤, 같은 고객이 계산대에 도착했다. 매대 앞에서 48틱 동안 모든 외형 정점을 투영해 측정한 데크 전면과의 최소 간격은 0.175m였다. 구매 아이콘·체크·상태 기호가 머리 위에 표시됐다. FIFO, 스캔, 결제, 부분 결제는 별도 회귀에서 검증했다. |
| 통로 교차 | 중앙 통로에서 두 고객을 (−0.08, 0.01, 18), (0.08, 0.01, 22)에 스폰하고 서로 반대 방향의 경유점을 주었다. 기존 이동과 사람 간 거리 조절로 둘 다 통과했다. 최소 중심 간격은 0.312m였다. 두 볼 메시 내부에 같은 검사점이 들어간 시간이 9물리틱(60Hz에서 0.15초)이었다. 손끝은 평소에도 캡슐 양쪽을 약 0.15m 넘는다. |
| Grab·카트 | 일반 고객은 기존 `CharacterBody3D`다. 플레이어의 레이가 고객 캡슐을 맞혀도 Grab 대상이 되지 않았다. 실제 운반 검사는 고객 옆에서 캔을 들어 카트에 놓고 적재 목록과 무게를 확인하는 경로를 사용했다. 별도의 크기 검사에서 일반 고객을 빈 카트 중앙 위에 통제 배치했다. 중력에 의해 카트 바닥을 밟았고, 서 있는 외형과 양쪽 난간 안쪽 사이에 0.312m·0.311m가 남았다. 적재 목록은 0개였다. 취객·미아의 Carry 및 카트 운반 회귀도 실행했다. |
| 넘어짐 및 회복 | 보행 중 실제 Spill에서 넘어지고 다시 일어나 같은 구매를 이어갔다. 평지에서 기존 포즈의 80° 기울기와 0.45m 하강을 적용하면 누운 자세에서 오른 밑창이 약 0.140m, 오른손이 0.126m 바닥 아래에 위치한다. 전환 중 전체 정점의 일시적 최저점은 −0.272m다. 회복 후 원래 피벗과 접지 높이가 복구된다. |

교차 겹침은 사람 사이의 기존 soft separation과 넓은 외형이 만나는 조건에서 발생한다. 물리 동작을 유지하며 개선하려면 교차 순간의 팔·어깨 시각 포즈를 검토할 수 있다. 넘어짐은 기존 **NPC Knockdown Mesh / Collider mismatch**의 재현 사례다. 후속 포즈 작업에서는 넘어짐 각도별 손·신발 지지점을 바닥에 맞추는 시각 보정이 검토 대상이다. 기존 Known TODO는 유지한다.

### 에셋 재사용 및 검사

두 고객의 파츠 노드는 독립적이고, 대응하는 메시 38개·재질 17종·셔츠와 가방의 인쇄 텍스처 1개는 같은 Godot 리소스를 참조한다. 원본 GLB는 40개 표면, 삼각형 2,048개이며 추가 충돌체가 없다. 한 고객이 넘어지는 동안 다른 고객의 시각 피벗은 그대로였다.

- `tests/run_headless.ps1`의 관련 묶음은 **14개 스크립트 / 507 PASS**였다. 구매·Checkout, 경제, 관광객, Grab, Carry, Cart, Spill·Knockdown, 상품 물리, 14.3~14.5 미리보기와 새 공유 리소스 검사를 포함한다. 결과는 `.godot/p146_deploy_results.csv`에 있다.
- 기존·신규 시각 검사는 `prompt14_visual` 37 PASS, `prompt14_6_clearance_observation` 10 PASS다. Main 단독 1,200프레임에서 초기 진열 131개와 첫 배송 6개를 확인했다. 두 검사와 Main 최종 로그에 오류·경고는 없었다. 각각 `.godot/p146_legacy_gate_final.log`, `.godot/p146_clearance_cart.log`, `.godot/p146_main_1200.log`다.
- 첫 직접 실행에서 관광객 메타데이터가 Variant여서 지역 변수의 bool 타입 추론이 실패했다. bool을 명시해 재검증했다. 독립 테스트 복사본에서는 테마 폰트 캐시가 준비되기 전 첫 임포트가 실패했고, 캐시 생성 후 재임포트에서 오류·경고가 0건이었다.
- Main 매장 관찰 `prompt14_6_store_observation`의 최종 headless 결과는 14 PASS였다. 위 결과와 합쳐 **관련 headless 17개 스크립트, 568 PASS**다. 작업본 자체의 Godot editor import도 오류·경고 없이 끝났다.

### 매장 렌더와 성능

`artifacts/prompt14_6/godot/`에서 1280×720 캡처 9장을 확인할 수 있다. 이동(`store_walk`), 진열대 접근(`shelf_approach`), 계산 대기(`checkout_wait`), 고객 3명(`multiple_customers`), 일반 고객을 조준한 Grab 시도(`normal_customer_grab_attempt`), 실제 상품 운반과 적재(`carrying_product`, `cart_loaded`), Spill 넘어짐과 회복(`spill_knockdown`, `spill_recovery`)이다. 스크린샷은 HUD 캔버스를 숨긴 Main 관찰 카메라에서 찍었다. 실제 쇼핑 상태 기호와 구매 표시는 고객에 붙은 월드 표시라 그대로 보인다.

GTX 1660 / OpenGL Compatibility에서 같은 입구 구도와 월드·AI 상태를 고정하고, 보이는 일반 고객 외형만 1명에서 3명으로 늘렸다. 조건별 12프레임 예열 뒤 90프레임의 렌더 완료 간격을 측정했다.

| 보이는 모델 | 프레임 간격 중앙값 | 95백분위 | 장면 전체 드로 콜 |
|---|---:|---:|---:|
| 1명 | 1.592ms | 2.685ms | 117 |
| 3명 | 1.745ms | 2.436ms | 277 |

리소스는 공유하지만 인스턴스별로 파츠와 그림자를 그리는 비용은 증가한다. 이는 고정 구도 단기 관찰이며 실제 영업 중 프레임 시간은 카메라·물리·고객 수에 따라 달라진다.

첫 headless 매장 관찰에서는 화물 타입이 지정된 목록에 일반 고객을 직접 조회해 검사 코드의 타입 오류가 발생했다. 이후 화물의 수와 실제 캔의 동일성을 확인했다. 첫 창 실행에서는 렌더 콜백 직후 카트 초기 배치가 물리 서버에 반영되지 않아 적재 검사 2개가 실패했고 해당 이미지 두 장은 단색이었다. 검사에서 카트의 초기 자세와 렌더 후 복귀 시점을 물리 프레임에 맞췄다. 비표시 GPU SubViewport에서 실제 Grab·Drop·적재량 1kg을 재현하고 두 장을 다시 촬영했다(15 PASS). 9장 모두 직접 열어 확인했다. 재현 기록은 `.godot/p146_store_window.log`, 최종 headless·GPU 로그는 `.godot/p146_store_final.log`, `.godot/p146_store_offscreen.log`다.

## Prompt 14.5 — Direction B 윤곽 재구성

2026-12-12. 일반 고객 한 명의 Blender 검토용 모델을 수정했다. 정면에 가까운 원본 이미지의 윤곽과 바닥을 기준으로 비례를 정하고, 보이지 않는 앞뒤 두께는 측면 렌더를 확인하며 설계했다. 게임 적용은 디자인 승인 전 단계다.

### 기준 이미지와 측정

원본에서 배경과 그림자를 제외한 캐릭터 영역을 추출해 Blender에 실물 높이의 참조 이미지로 배치하고 원본 파일에 패킹했다. 원본의 좌표 (720, 998)를 발 사이 바닥 근처 원점으로 잡고 851px를 1.65m로 환산했다. 비교용 카메라는 얼굴에 거의 정면인 장초점 원근 카메라(124mm, 약 6.6m 거리)이며, 상체만 12° 돌려 옆면이 보인다. 14.4에는 보존된 정면 렌더를 사용했다.

원본·14.4는 외곽선을 따라 마스크를 만들고 14.5는 배경 없는 렌더의 알파를 사용했다. 높이 620px, 같은 접지선과 양발 틈을 기준으로 가로세로 비율을 보존해 정렬했다. 아래 값은 각 높이에서 측정한 화면 전체 폭을 화면 속 전신 높이로 나눈 값이다.

| 측정 위치 | 원본 B | 14.4 | 14.5 |
|---|---:|---:|---:|
| 최대 폭 | 56.8% | 45.0% | 55.3% |
| 머리카락 (바닥에서 88%) | 42.1% | 32.3% | 42.3% |
| 양쪽 귀 (74%) | 45.2% | 37.4% | 44.8% |
| 어깨 (60%) | 37.3% | 24.5% | 38.2% |
| 소매 (44%) | 53.9% | 43.7% | 51.3% |
| 바지 (19%) | 34.8% | 25.3% | 33.4% |
| 양쪽 신발 (8%) | 43.9% | 31.8% | 45.5% |

원본과 모델 외곽의 교집합 면적을 합집합 면적으로 나눈 값은 0.752에서 0.909로 올랐다. 시안보다 소매는 약간 좁고 신발은 넓다. 가방이 정면을 더 향해서 왼쪽 아래 접힘과 측면 두께가 시안보다 덜 보인다. 단일 이미지라 뒤통수·옆얼굴·신발 깊이는 이번 검토안의 해석이다.

### 조형과 재검토 이력

- 볼과 턱을 크게 깎은 얕은 얼굴에 거의 정팔각형인 눈과 작은 동공, 납작한 열린 입을 배치했다. 앞머리의 비스듬한 절곡면이 얼굴 좌우로 뻗고, 정수리 한쪽에는 별도의 짧은 다발이 나온다. 초안 45도에서 보였던 오른쪽 옆머리 단면과 후면의 덧판 경계를 다시 조형해 목덜미까지 면이 이어진다.
- 넓은 상의 앞면에 청록색과 한쪽 잎이 달린 오렌지, 크림 사선, 바코드를 인쇄했다. 가방 그림까지 한 장의 UV 아틀라스에 넣었다. 첫 렌더에서 일부만 보였던 옷깃은 어깨 경사를 따라 접었고, 후면에서 등판에 묻힌 머스터드색 스트랩은 옷 표면 밖으로 이어지도록 고쳤다.
- 소매·소맷단·주먹을 같은 사선 위에 놓고, 바지와 각진 접힌 밑단을 양옆으로 벌렸다. 신발은 넓은 앞코에서 발등으로 올라가는 쐐기형이다. 종이 쇼핑백은 폭 0.250m, 두께 0.047m로 옆주름을 접었다.
- 기존 0.76m는 14.4 **시각 외곽** 검사 상한이었다. 실제 고객 캡슐은 지름 0.64m, 높이 1.65m다. 14.5에서는 실제 크기대로 벌어진 손이 캡슐을 벗어나며, 몸통과 발의 위치가 물리적 거리 판단 기준이다. 벽·손잡이 근처의 소매 겹침은 게임 적용 승인 시 사람이 확인할 부분이다. 14.3/14.4 검사는 각 보존 GLB를 대상으로 기존 폭 기준을 계속 사용하고, 현재 GLB에는 실정점 폭/키와 부위별 비례를 검사한다.

### 재생성과 검토 자료

Blender 5.3.1에서 `blender --background --factory-startup --python assets/characters/normal_customer/create_normal_customer.py`로 동일 원본, GLB 및 7개 렌더를 생성한다. `customer_outfit.py`가 의상과 UV를 담당한다. Blender 원본은 의상 인쇄와 참조 이미지를 패킹하고 게임 GLB는 캐릭터만 선택해 내보낸다. `compare_direction_b.py`를 Python(Pillow, NumPy)으로 실행하면 비교 이미지와 수치표가 다시 생성된다.

- `artifacts/prompt14_5/comparison/` — 동일 높이 비교 이미지, 실루엣 오버레이, 높이별 폭 CSV.
- `artifacts/prompt14_5/blender/` — 시안 시점, 정면, 측면, 후면, 45도, 전신, 얼굴 확대.
- `artifacts/prompt14_5/godot/` — 게임 엔진 미리보기 및 실제 매장에 임시 배치한 크기 캡처.

14.4 문서는 UTF-8로 읽어도 한글 대신 ASCII 물음표가 파일에 저장되어 있었다. 14.3 이하 본문은 보존하고 손상된 두 문단 묶음만 당시 보고와 검사 수치로 다시 기록했다.

### 검증 결과

- Blender 원본을 다시 열어 참조 이미지(482×850)와 의상 아틀라스(1152×768)의 패킹을 확인했다. 38개 메시 모두 열린 변이나 비다양체 변이 없고 부호 있는 체적은 양수였다.
- Godot 4.7.2에서 실제 정점의 전체 폭×높이×깊이는 0.937×1.648×0.500m다. 손끝까지의 폭과 캡슐 지름 차이는 약 0.30m다. 모델에 추가 충돌체가 없고 UV 인쇄 재질이 두 표면에서 보인다. 최종 정면·45도·측면·후면과 1280×720 실제 매장 임시 배치를 직접 확인했다.
- 관련 headless 회귀는 9개 스크립트, 287개 검사 통과다. 14.5 미리보기 23개, 보존된 14.4/14.3 미리보기 10/9개, 기존 고객·물리·경제·시각 검사 245개다. 창 검사는 28개 통과했고 Main 600프레임에서 최초 배송까지 오류·경고가 없었다. 로그는 `.godot/p145_customer_results.csv`, `.godot/p145_window_final.log`, `.godot/p145_main_final.log`에 있다.
- 첫 임포트 스캔에서는 이전 자동 추출 파일의 UID를 찾지 못했고, 독립 테스트 복사본에서는 폰트 캐시 생성 후 재스캔이 필요했다. 검토용 CSV와 캡처 폴더는 `.gdignore`로 표시했다. 편집용 Blender 원본의 packed image를 중복 추출하지 않도록 설정하는 과정에서 Windows가 이미지 이름의 `|`를 캐시 파일명으로 쓸 수 없어 직접 임포트가 실패했다. 이미지 이름을 수정하고 해당 소스의 캐시를 재생성해 `.blend`와 GLB 모두 임포트 오류·경고 0을 확인했다. 재생성 전후 GLB에서 이미지 이름 외의 장면 데이터와 바이너리(정점·UV·이미지)가 동일함을 검사하고 최종 GLB로 23개 검사를 다시 통과했다.

실제 게임 고객은 기존 모델을 사용한다. 매장 캡처는 크기·색·실루엣 검토용이다. 이 모델의 이동·넘어짐 애니메이션과 다른 캐릭터로의 확장은 승인 이후 범위다. 기존 Known TODO를 유지한다.

## Prompt 14.4 — Blender 일반 고객 비례 수정

2026-12-11. 일반 고객의 14.3 Blender 원본을 수정해 검토용 GLB로 내보냈다. 몸통을 넓히고 팔다리를 짧게 만들었으며, 나뉘어 보이던 앞머리와 윗머리를 닫힌 메시 하나로 연결했다. 눈동자를 줄이고 작은 열린 입을 만들었다. 넓은 어깨끈과 분리 가능한 가방, 오렌지·잎·크림색 사선·바코드 인쇄를 적용했다.

첫 검사에서 폭 0.909m가 당시 미리보기의 시각 폭 상한 0.76m를 넘었다. 루트 X 스케일을 0.74로 조정한 뒤 Godot에서 높이 1.663m, 폭 0.747m를 측정했다. 최종 시각 모델은 메시 45개로 구성되며 고객의 실제 캡슐과 독립적이었다. 14.3 백업을 임포트하는 과정에서 누락된 상대 경로의 텍스처를 복원했다.

관련 headless 회귀 7개 스크립트에서 254개 검사를 통과했다. Godot 창에서 구조 검사 9개와 캡처 저장 검사 5개를 통과했다. 실제 매장 캡처는 검토용 GLB를 Main에 임시 배치해 촬영했다. 같은 높이 비교에서 헤어가 모자처럼 보이고 상체와 팔다리의 가로 실루엣은 시안보다 좁게 남았다. Blender, Godot, 비교 캡처는 `artifacts/prompt14_4/`에 보관한다. 기존 Known TODO는 유지했다.

## Prompt 14.3 — Blender 기반 Direction B 일반 고객 에셋

## Prompt 14.9 — 의상 인쇄 배치와 취객

- 일반 고객의 우유 원형 라벨, 시리얼 그릇과 OAT, 칩과 CRISP, 배와 GROVE를 배경 패턴과 분리했다. 열린 앞판은 실제 잉크의 경계 상자를 가운데 맞추고 인쇄 크기를 각각 90%, 95%, 96%, 106%로 조정한다. 숄더백은 오프셋 아틀라스를 선택한다. 백팩은 가슴 중앙을 비워 둔 기존 끈 구조를 이용한다. 승인 시트러스 GLB의 SHA-256은 14.8과 같다.
- `assets/characters/drunk_customer/create_drunk_customer.py`는 승인 Blender 원본을 열어 취객 전용 편집 원본과 GLB를 만든다. 메시 41개, 삼각형 2,208개다. 몸통은 가로 13%, 앞뒤 9%를 더하고, 크랜베리색 볼링 셔츠에 기포 세 개를 인쇄했다. 올라간 머리 다발과 비뚤어진 옷깃, 양 볼의 홍조가 정면과 측면의 식별점이다. 취객 캡슐 중심 아래 0.75m에 발을 두고 시각 모델을 0.9배로 배치했다.
- 공통 리그 위에 Walk 1초, Idle 3초, Blink 약 0.17초, ShelfBump 약 0.33초를 저장했다. 실제 수평 변위로 몸을 돌리고 Walk 재생 속도를 조절한다. 기존 매대 접촉 에피소드에서 충격이 확인될 때 반응을 한 번 시작한다. 기존 짧은 이탈과 보행 물리는 애니메이션이 끝나기 전에도 계속된다. 운반·카트 지지·넘어짐·화재 반응 중에는 전용 보행을 중지한다.
- **수정 및 재검사.** 첫 Godot 시제품에서 셔츠 인쇄가 옆면보다 지나치게 어두웠다. sRGB PNG를 패킹해 원본과 임포트된 기본색 RGB(132, 60, 86)의 일치를 확인했다. 처음 카트 검사에서 겹친 위치에 놓은 배우의 지지가 불안정했고, 카트 위의 배우를 그대로 바닥 검사에 쓰면 카트 지지가 남았다. 빈 카트 바닥 바로 위로 실제 낙하시키고, 바닥 검사는 별도 취객으로 분리했다. 일정 높이로 외형을 들어 올린 초기 버전은 쓰러진 손발이 바닥에서 약 21cm 떴다. 최종본은 중립 자세의 파츠별 경계 모서리를 기존 기울기에 투영해 바닥 아래로 내려갈 때만 취객 외형을 보정한다. 최종 GPU 검사에서 최저 정점은 바닥 위 약 3.1cm였다. 정지 검사에서 물리 속도가 남아 있던 현상은 실변위 기준 전환으로 수정했다.
- **검증.** 관련 headless 검사 9종의 최종 개별 결과는 346 PASS다. 신규 14.9 관찰 15, 일반 고객 외형 154, 기존 보행 28, 충돌 우선순위 7, 충격 방향·모서리 31, 매대별 충격 11, 취객 운반·판매 33, 미끄러짐·회복 57, 동시 이벤트·마감 10. Starter Stock 통제 배치에서 TV와 전자레인지의 후면 접촉은 각각 약 0.42초였고 상품 한 개씩 물리적으로 떨어졌다. 실제 접촉 한 번에서 ShelfBump 재생 한 번과 Walk 복귀를 확인했다. 정지 몸통 좌우 회전은 약 ±5.6°, 눈 깜빡임 중 루트 위치 변화는 0m였다. 새 격리 테스트 복사본의 첫 import에서 폰트 캐시가 없어 기존 러너가 재수입했고 후속 검사는 통과했다. 프로젝트 최종 import, Main 600프레임과 GPU 관찰 로그에서 오류·경고가 없었다.
- **시각 자료.** [의상 정면 비교](artifacts/prompt14_9/outfit_comparison.jpg), [일반 고객과 취객](artifacts/prompt14_9/customer_comparison.jpg), [Blender 4방향](artifacts/prompt14_9/blender), [매장 보행·충돌 GIF](artifacts/prompt14_9/shelf_bump.gif), [운반](artifacts/prompt14_9/carry.png), [카트](artifacts/prompt14_9/cart.png), [넘어짐](artifacts/prompt14_9/knockdown.png). GPU 촬영은 실제 Main의 시작 위치와 진입 방향을 통제했으며 물리 접촉과 상품 움직임은 엔진이 처리했다. 장시간 플레이에서의 식별 거리와 휘청임 강도는 수동 확인 대상으로 남긴다. 공통 Knockdown과 과적 카트의 기존 Known TODO는 계속 추적한다.

2026-12-09. 사용자가 제공한 Direction B 콘셉트(Image #1)를 우선 기준으로 Blender에서 일반 고객 모델을 새로 제작했다. Prompt 14.1~14.2 Godot 메시 모델은 비교 참고만 했고 새 모델 제작에 재사용하지 않았다. Main의 기존 고객 모델과 gameplay 파일은 교체·수정하지 않았으며, 실제 매장 캡처는 Preview GLB를 테스트 중에만 Main에 임시 삽입해 찍었다.

### 제작물 및 구조

- Blender 5.3.1 및 `bpy` background 실행 확인. Godot 4.7.2 stable에서 GLB와 `.blend` import 확인. Blender 실행 경로는 `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`, Godot 경로는 `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`.
- Blender 생성 스크립트: `assets/characters/normal_customer/create_normal_customer.py`.
- 수정 가능한 원본: `assets/characters/normal_customer/normal_customer.blend`.
- Godot 전달 모델: `assets/characters/normal_customer/normal_customer.glb`.
- 의상 인쇄 텍스처: `assets/characters/normal_customer/textures/shirt_package_print.png` (UV 기반이며 Blender 원본에 pack, GLB에 embed).
- 독립 Godot Preview: `scenes/previews/normal_customer_blender_preview.tscn`. 캐릭터 root와 의미별 이름을 가진 mesh 파츠로 구성. 외형 mesh 53개, collider 0개. Skeleton/정식 animation은 포함하지 않는다. 스튜디오 바닥·조명·카메라는 `.blend`의 `STUDIO_ONLY` 컬렉션이며 GLB에서는 제외했다.
- Godot에서 측정한 전체 바운드: 높이 1.639m, 폭 0.681m, 깊이 0.564m. 기존 Customer 1.65m capsule과 맞는 시각 크기이며 물리 capsule은 건드리지 않았다.
- 유료 도구/에셋/API를 쓰지 않았고 Blender 내장 Python API와 Godot만 사용했다.

### 디자인 및 반복 수정

- 레퍼런스의 넓고 각진 머리, 갈색 상단·측면·후면 헤어 덩어리와 앞머리, 큰 다각형 눈, 작은 코와 입, 두께 있는 청록색 몸통, 크림색 사선 및 오렌지 그래픽, 짧은 팔다리, 두꺼운 신발을 별도 시각 파츠와 UV 인쇄로 구성했다. 가방과 어깨끈은 교체 대상으로 분리했다.
- 첫 렌더 검토에서 머리색이 밝고 바코드가 가방 뒤에 가려졌으며, 초기 Godot 가로 폭이 기존 capsule보다 넓었다. 헤어·신발·바지 색을 조정하고 인쇄 위치, 가방끈 연결 및 폭을 보정해 다시 렌더·export했다.
- 재질은 불투명 무광 위주다. 메시를 양면 렌더로 덮지 않고 표면이 실제로 닫힌 파츠로 제작했다. 최종 렌더에서 뒤·옆·45도 면 누락, 내부 투명, 텍스처 소실은 보이지 않았다.
- 레퍼런스와의 남은 차이: 출력은 게임용 로우폴리 blockout으로, 콘셉트의 넓은 면·형태 언어를 따르지만 얼굴 조형과 머리카락 덩어리가 단순화되어 있고 접힌 옷의 세부, 재질의 페인터리한 면 변화, 섬세한 소매·신발 디자인은 원화만큼 풍부하지 않다. 가방이 몸 앞에 더 도드라지고 세로로 보이며, 매장 원거리에서는 그래픽보다 실루엣과 색상만 구분된다. 디자인 승인 후 조형 피드백을 반영할 수 있다.

### 검증

- `tests/prompt14_3_preview.gd`: GLB 로드, mesh 수, collider 부재, 높이·폭, UV 텍스처 확인 **8 PASS**.
- 기존 고객/물리 회귀: `prompt14_visual` 37, `prompt5_smoke` 33, `prompt5_1_smoke` 36, `prompt5_2_smoke` 57, `prompt10_smoke` 58, `prompt13_11_economy` 24. 총 **245 PASS**.
- 합계 **253 PASS / 7 scripts**, exit 0, test runner 기준 ERROR/WARNING/FAIL 0. 결과 `.godot/p143_final_results.csv`, 실행별 `.godot/p143_final_<script>.log`.
- Godot 창 Preview smoke는 1280×720 캡처 4장 생성. Main 매장 내 임시 GLB 외형 캡처 1장 생성. 두 창 실행 모두 출력 이미지의 방향·재질·실루엣을 직접 확인했으며, 매장 캡처는 정상 gameplay Customer 교체가 아니라 위치·조명·가독성 비교용이다.
- Blender 렌더: `artifacts/prompt14_3/blender/`. Godot 캡처: `artifacts/prompt14_3/godot/`.
- Blender 출력 저장 시 첫 스크립트 실행에서 재질 정리 순서가 실패했고 수정 후 성공했다. 최초 Godot Blender import는 EditorSettings의 Blender 경로 미설정과 texture 상대 경로 불일치를 확인해 사용자 제공 경로와 asset texture 경로를 맞춘 뒤 재검사했다. 최초 Preview 폭도 넓어 수정했다. 해당 문제는 최종 검사에서 재발하지 않았다.

### 승인 및 남은 확인

모델은 독립 Preview 상태로만 제공하며 Main Customer에 적용하지 않았다. 사용자는 캐릭터 단독 캡처에서 얼굴·헤어·의상 및 가방 비례를 검토하고 승인 여부를 결정하면 된다. 정식 애니메이션이 없는 정적 모델이므로 실제 이동, 쇼핑 대기, 혼잡 겹침, 넘어짐/Carry 장면의 외관은 이후 적용 전에 사용자 수동 확인이 필요하다. Gameplay와 기존 Known TODO는 변경하지 않았다.

Git: 변경 파일은 uncommitted이며 commit/amend/reset/push하지 않았다.

## Prompt 14.2 — Character Mesh Correction & Visual Refinement

2026-12-08. Direction B 유지. 일반 Customer 시각 메시만 수정했으며 gameplay code, capsule, 이동속도, AI, Carry/Cart/Knockdown은 변경하지 않았다. 다른 NPC·상품·마트 장면은 수정하지 않음. Git commit/amend/reset/push 없음.

### 원인 및 수정

- Prompt 14.1의 chamfer box 생성기는 각 축의 면과 코너 조각은 만들었지만, 면과 면 사이를 잇는 열두 개의 긴 bevel strip을 닫지 않았다. 면 outline도 해당 shell 조각과 일치하지 않아 일부 각도에서 backface culling 아래 내부/head가 비쳐 보였다. 이는 투명 재질 문제가 아니었다.
- 모델을 여섯 inset 직사각 면 + 열두 bevel quad + 여덟 코너 삼각형으로 구성된 닫힌 solid로 재작성했다. 각 삼각형 vertex winding은 해당 outward normal에 맞춰 정렬한다. 양면 렌더링을 켜거나 Alpha를 바꾸지 않았다.
- 재검사 이력: 첫 모서리 보완 시도는 면 경계와 bevel quad의 좌표가 일치하지 않아 7개 대표 메시의 closed-edge 검사에서 실패했다. 각 면을 inset rectangle로 바꾸고 quad endpoint와 8개 corner triangle 좌표를 맞춰 해결했다. 이후 확대 장식처럼 작은 메시에서 면적 기준이 과도해 실패한 것을 확인해 threshold를 작은 삼각형 크기에 맞게 조정했다. zero-area 검사와 outward normal/winding 검사는 유지했고 전 파츠 검사가 통과했다.
- 파츠별 형상은 여전히 시각 전용 chamfered ArrayMesh다. 겹쳐지는 작은 장식과 얼굴 파츠는 표면에서 분리해 z-fighting 가능성을 낮췄다. 재질은 opaque/rough다. 겹친 파츠가 만드는 shadow acne를 줄이기 위해 몸통/얼굴/팔다리 장식의 cast shadow를 끄고, 신발·밑창은 바닥 그림자를 유지한다.
- 헤어는 단일 각진 볼륨으로 머리 위/옆/뒤를 덮게 해 여러 겹 헤어 블록의 접합선을 줄였다. 얼굴 파츠 크기와 깊이도 조정했다. 상체의 패키지색 사선과 작은 주황 마크, 큰 눈과 각진 신발은 유지했다.

### 시각 비교 및 검증

- 사용자 제공 Prompt 14.1 캡처에서는 머리/헤어 접합부와 일부 몸통/팔다리에서 안쪽 면이 보이고, 각도에 따라 어두운 깨짐과 장식 겹침이 나타났다. 수정본은 각 시각 메시의 edge가 모두 두 면에 공유되는지, 모든 triangle 면적이 유효하고 outward normal 방향인지 테스트한다.
- `prompt14_visual`은 37 assertions PASS. 9개 핵심 파츠별 manifold/winding 검사와 전 파츠 집계 검사, opaque 재질, 기존 collider/speed/Knockdown, Tourist graybox 유지 검사 포함.
- 최종 Customer 회귀: `prompt14_visual` 37, `prompt5_smoke` 33, `prompt5_1_smoke` 36, `prompt5_2_smoke` 57, `prompt10_smoke` 58, `prompt13_11_economy` 24. 총 **245 assertions PASS / 6 scripts**, exit 0. 개별 로그 `.godot/p142_final_<script>.log`, 요약 `.godot/p142_final_results.csv`.
- 실제 Main window 렌더는 `.godot/p142_visual_window_hairfix.log`; 37 assertions PASS, 0 SCRIPT ERROR/ERROR/WARNING. 정면·45도·측면·후면·매장 내·얼굴 확대·몸통/팔다리 확대를 `artifacts/prompt14_2/`에 1280×720으로 저장했다. 실제 이미지도 직접 확인했다.
- 동일 캡처 전후 비교에서 큰 빈 면/내부가 비쳐 보이던 현상은 닫힌 mesh와 개선된 접합으로 제거됐다. 방향 B의 low-poly 외형은 근사했으며, 기준 이미지의 정교한 표정 조형·의상·가방/소품을 완전히 재현한 최종 아트는 아니다. 45도 측면에서 눈이 여전히 약간 돌출된 장난감 blockout 인상이고, 모델 비율/스타일 취향 및 실제 걷기·쇼핑·넘어짐 중 시각 품질은 사용자 수동 확인이 남는다.

### 현재 산출물과 범위
- Hair Crown, Swept Fringe, 좌우 Temple Hair를 추가해 정수리뿐 아니라 이마와 관자놀이까지 짙은 갈색 각진 실루엣을 연결했다. 머리 파츠도 모두 닫힌 ArrayMesh이며 별도 Collider는 없다.

- `scripts/visuals/customer_toy_visual.gd`: 닫힌 chamfered box topology, face normal/winding, hair/face/clothing 파츠 위치와 재질을 수정.
- `tests/prompt14_visual.gd`: 모든 메시의 닫힌 표면/outward winding 검사와 확대 캡처 추가.
- 캡처는 `artifacts/prompt14_2/`에 분리. 모델 적용은 Normal Customer만 유지하며, 기존 Prompt 14.1의 다른 NPC·상품·환경 및 gameplay 시스템은 변경하지 않았다.
- Skeleton3D, 정식 걷기/쇼핑/넘어짐 Animation, 변형 가능한 헤어/의상 파츠 rig, 최종 아트 광택은 미구현.

## Prompt 14.1 — Direction B 각진 캐릭터 정체성

2026-12-08. 사용자가 제공한 Image #1을 전달받아 정면 얼굴, 측면 실루엣, 의상 패키지 그래픽 등 디자인 기준을 확인했다. ART_DIRECTION.md의 기존 Direction A는 이 선택으로 대체한다. 기존 Prompt 14의 공통 파츠 구조를 유지하며 일반 고객 한 종류만 갱신한다. Commit/amend/reset/push 없음.

### 디자인 적용

- 기존 구형 모델은 구체/캡슐 메시의 둥근 몸과 얼굴이었다. Direction B에서는 동일한 이름 기반 파츠 구조를 유지하고, 각 파츠 메시를 SurfaceTool로 생성한 깎인 모서리 ArrayMesh 박스로 교체했다. 머리/귀/헤어/눈/코/입, 패키지형 상체, 기하학적 가슴 띠와 색 블록, 짧은 팔·다리, 굵은 커프스와 두꺼운 밑창 신발로 구성한다.
- 머리는 모서리를 깎은 넓은 육면체, 눈 흰자와 동공은 다각형 박스, 헤어는 넓은 각진 덩어리와 측면 파츠로 구성한다. 얼굴은 local -Z. 무광 재질과 면 분할을 적용했다. 밝은 주황색 다이아몬드형 패키지 마크와 작은 잎, 짧은 사선 띠를 사용하고 불필요하게 튀는 큰 장식 사각형과 얼굴 장식 그림자는 줄였다. 강제 바코드·로고·글자는 넣지 않았다.
- body/skin/hair/clothes/shoe/sole/accent material 색상과 `body_scale`이 export 입력으로 열려 있다. 명명된 메시 파트 및 `customer_visual_part` 그룹은 헤어·얼굴·의상 교체와 미래 rig 적용 지점이다. 자주 쓰는 동일 규격 Beveled box Mesh는 런타임 cache에서 공유한다.
- 외부 asset/tool은 사용하지 않았고 Godot built-in SurfaceTool로 procedural mesh를 생성한다. 신규 외부 라이선스는 없다. 구매와 매장 내 signage는 기존 영어 world text를 그대로 둔다.
- 일반 Customer만 유지 적용 대상이다. 기존 tourist meta 분기와 special NPC 기본 graybox 경로는 유지한다. 기존 CapsuleShape3D 0.32×1.65m, 이동 속도2.2m/s, AI/Interaction/Knockdown root pivot은 변경하지 않는다. 시각 mesh에는 physics collider를 추가하지 않는다.

### 비교 캡처와 검증

- 이전 Prompt 14 방향 A 캡처는 `artifacts/prompt14/`에 보존한다. 새 방향은 `artifacts/prompt14_1/`에 정면/45도/측면/후면/매장 내 캡처를 저장한다. 두 세트는 같은 실제 Main 매장, 1280×720 Compatibility renderer를 사용한다.
- `prompt14_visual`에는 방향 B custom ArrayMesh, head/eye/shoe 형상, 파츠 재사용, 기존 collider·속도, Knockdown pose/pivot, tourist 외형 분리를 확인하는 검사가 포함된다. 최종 16 assertion PASS.
- 최종 회귀 묶음은 `prompt14_visual` 16, `prompt5_smoke` 33, `prompt5_1_smoke` 36, `prompt5_2_smoke` 57, `prompt10_smoke` 58, `prompt13_11_economy` 24로 총 **224 assertions PASS / 6 scripts**, exit 0, 오류·경고 0이다. 개별 로그는 `.godot/p141_ship_<script>.log`, 요약은 `.godot/p141_ship_results.csv`다.
- 마지막 실제 Main 창 렌더 검사는 `.godot/p141_visual_window_final.log`에서 16 assertion PASS, 오류·경고 0이다. 1280×720 정면/45도/측면/후면/매장 캡처는 `artifacts/prompt14_1/`에 저장했다. 기본 고객 생성과 실제 매장 배경을 사용했으며 이 테스트는 실시간 쇼핑/충돌의 손맛까지 판정하지 않는다.

### 비교와 남은 범위

- Prompt 14 모델은 둥근 SphereMesh/CapsuleMesh로 구성되어 콘셉트의 큰 모서리·평면적 얼굴·패키지형 의상 인상을 담지 못했다. 14.1은 silhouette와 재료 면을 angular box로 구체화했다. 생성형 레퍼런스 이미지를 3D로 복제하지 않고, 독립적인 mesh 구조로 재해석했다. Reference의 가방/소품, 미세한 다면 조형, 실제 의상 주름과 표정은 아직 구현하지 않았고, 현재 구현은 단순한 procedural low-poly blockout이다.
- 이번 범위는 Normal Customer 한 종류다. 다른 NPC/상품/환경 모델, Skeleton3D, 정식 walk/shop/fall animation, hair/body/outfit variation instance는 아직 적용하지 않았다. 기존 Known TODO는 유지한다.
- 비교 결과물: 이전 둥근 A안은 `artifacts/prompt14/`에 보존하고, 현재 각진 B안은 `artifacts/prompt14_1/`에 정면·45도·측면·후면·실매장 캡처로 저장했다. 두 버전 모두 같은 실제 Main 매장 배경과 1280×720 렌더 조건을 사용한다.

## Prompt 14 — Character Art Foundation

2026-12-07. ART_DIRECTION.md의 A안(둥근 로우폴리 장난감 스타일)을 일반 고객 한 종류에만 적용했다. Git commit/amend/reset/push 없음. Godot 4.7.2 경로는 `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`.

### 모델 제작 및 연결

- 새 재사용 모델: `scenes/characters/customer_toy_visual.tscn`, `scripts/visuals/customer_toy_visual.gd`. Godot 기본 SphereMesh/CapsuleMesh를 런타임 생성하여 얼굴·머리·몸통·팔·손·다리·신발을 독립된 named mesh로 구성했다. 큰 머리와 손, 둥근 비례, 저채도 청록 상의/남색 하의와 주황 포인트를 사용한다. 얼굴 방향은 기존 NPC 규약인 local -Z다.
- 별도 다운로드·유료 콘텐츠·외부 도구를 사용하지 않아 외부 라이선스를 가져오지 않았다. 소재 색상과 uniform body scale은 모델 씬 export 속성으로 변경 가능하다. 이름과 `customer_visual_part` 그룹으로 향후 리깅/메시 교체 지점을 제공한다.
- `basic_customer.tscn`에만 `use_toy_visual=true`. 런타임 Tourist 메타가 있는 인스턴스는 회색 캡슐을 유지한다. 해당 export의 기본값은 false라 Drunk, Thief, Lost Family 등 별도 씬/스크립트의 시각 표현은 그대로다.
- 시각 전용 메시에는 Collider가 없다. 실제 gameplay capsule은 반지름 0.32m, 높이 1.65m이며 move_speed 2.2m/s다. 모두 기존 값과 같다. 새 모델은 높이 1.65m 이내로 압축 정렬하고 legacy 캡슐 중심(y=0.825m)에 피벗을 맞춰 기존 KnockdownState의 전체 기울임/복귀를 재사용한다. 구매 아이콘, 기분 표시, 타겟 방향 표시는 기존 시스템이다(새 모델에서는 얼굴을 가리는 facing mark만 숨김).
- 캡처는 실제 Main + 1280×720 Compatibility renderer에서 생성했다. 파일: `artifacts/prompt14/customer_front.png`, `customer_side.png`, `customer_rear.png`, `customer_store.png`. 별도 preview 배경이 아닌 기존 마트 바닥/선반/조명 안에서 찍었다.

### 검증 결과

- Godot headless import: 정상. 신규 모델/씬의 script/import error와 warning 없음.
- `prompt14_visual`: **14 assertions PASS** (일반 고객 적용, tourist 회색 외형 보존, mesh 파트 구조, collider 없음, 기존 body capsule/속도, Knockdown 기울임/복구 피벗).
- 기존 Customer 회귀 묶음: `prompt5_smoke` 33, `prompt5_1_smoke` 36, `prompt5_2_smoke` 57, `prompt10_smoke` 58, `prompt13_11_economy` 24 assertions PASS. 신규 검사 포함 **총 222 assertions PASS / 6 scripts, exit 0, error 0**. 로그는 `.godot/p140_customer_regression_*.log`, 요약은 `.godot/p140_customer_regression_results.csv`.
- 실제 창 렌더 캡처에서 정면 얼굴/의상, 측면·후면 실루엣, 매장 aisle 내 크기·조명을 확인했다. 정면에서 이전 회색 캡슐이 얼굴을 가리던 현상을 발견해 toy visual 인스턴스에 한해 기존 facing marker를 숨기고 다시 캡처했다. 화면 결과는 `.godot/prompt14_visual_window_verified.log`에 남겼다.
- 테스트 영상/캡처는 실제 조작을 통한 장시간 수동 손맛 확인을 대체하지 않는다. Customer 쇼핑/선반 방문/계산·품절/경제 흐름은 기존 회귀 테스트로 확인했고, 매장 내 실시간 이동/혼잡/넘어짐의 사람 관찰은 아래 수동 확인 대상으로 남긴다.

### Known Issues

기존 Known TODO는 유지한다: NPC Knockdown Mesh/Collider mismatch(외형 적용에 따른 capsule/mesh 차이도 게임플레이 기준은 기존 capsule), Cart Contact Repeated Damage, Monster/Character visual overlap, Extreme Cart overload, Simple waypoint limitations, KING RAT contact feedback, Broom balance, Checkout PAY usability, 20분 Day pacing, Delivery Auto Sort/logistics, Drunk 최종 animation/audio.

Prompt 14에서 추가로 남는 제한: 모델은 제작 기초용 primitive mesh assembly이며 실제 Skeleton3D/걷기·쇼핑 애니메이션·개별 머리/체형 variation은 아직 없다. 가끔 화면에서 구매 아이콘/기분 표시가 머리 위에 겹쳐 보일 수 있고 이는 기존 Customer HUD 배치다. 본 수동 테스트 완료 후 silhouette 및 overlay 체감을 다시 확인한다.

## Prompt 13.11 — 최종 QA 경제 수정 / 장기 Day fixture 정비

2026-12-05. 현재 작업은 전부 uncommitted이며 commit/amend/reset/push 없음. Godot 4.7.2 경로: `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`.

### QA-FINAL-ECONOMY-001

- 원인: 다음 구매 target이 일시적으로 Shelf에서 빠졌을 때 `out_of_stock()`가 이미 든 basket을 일반 unpaid departure와 동일하게 처리해 `record_unpaid_basket()`에 연결했다. 매대 재고 이탈/일시 품절이 Player의 경제 손실로 변환됐다.
- 수정: `CustomerManager.repair_missing_goods()`가 실제 Shelf stock과 reservation을 재검사하고, 동일 종류의 다른 live stock이 있으면 새 target으로 재예약한다. 대체 상품이 없으면 미집은 target과 shopping point/claim만 해제한다. 이미 집은 실제 상품과 basket은 유지하고 남은 쇼핑을 포기해 Checkout으로 이동한다. Basket이 비면 기존 정상 퇴장/실망 처리만 한다.
- 실제 patience timeout의 `finish(customer, false)`와 도둑의 실제 탈출 손실 집계는 그대로 두었다. 품절, AI recovery abort는 unpaid loss가 아니다. 반환 상품을 새로 만들거나 상품을 복제하지 않는다.
- QA 재현: 캔 $5를 실제 Pickup하고 수박을 다음 target으로 예약한 뒤 수박을 진열 영역 밖으로 이동했다. 같은 종류의 대체 stock이 있는 경우 재예약됐고, 대체 stock이 없을 때는 수박을 포기하고 기존 Customer STORE→Checkout 흐름으로 캔 basket만 이동해 $5 매출, $0 unpaid loss로 결제했다. 실제 can item은 한 번만 제거됐고 수박은 복제되지 않았다. 별도 patience escape 검사는 실제 $5 unpaid loss를 계속 기록했다.
- `prompt12_9_economy`의 옛 기대값은 동일 종류 live stock으로 재예약 또는 basket 손실 없는 보존으로 갱신했다. `prompt5_2_smoke`도 이전 품절→unpaid 계약 대신 basket 보존/손실 없음 및 반복 처리 중복 없음으로 정비했다.

### QA-FINAL-UI-001 / Result Banner

- 정상적인 1,200초 Main Day에서 J 시간 조작 없이 06:00 Result까지 관찰했다. Result 화면 전환 때 Event banner는 비어 있고 panel은 숨겨져 있어 정상 시간 진행 중 UI 가림은 재현되지 않았다. 따라서 J 전용 예외나 runtime UI 변경은 하지 않았다.
- Debug Known TODO: 관리자 테스트에서 J를 연속 입력해 마감할 때 발생한 배너/마감 UI 상태를 별도 확인한다. 이 이슈는 normal Day 결함으로 재분류하지 않았다.

### Thief alert 조사

- Thief 입장 신호와 실제 상품 Pickup/`stolen_item`, `event_started` 및 EventBanner current/pending/display, Result 시간을 분리해 관찰하도록 `prompt13_7_day_a_observation`을 보강했다. 성공적인 실제 pickup은 이 실행에서 입장 02:00, 알림/물리 상품 소지 02:13~02:15, 배너 enqueue 및 화면 표시로 확인됐다. 13.7 Flow B full Day에서도 실제 pickup/알림 표시가 재검증됐다.
- 한 full-Day Flow A 실행에서는 Thief 입장 이후 02:17에 pickup 알림 없이 퇴장 처리되어 두 “정확히 한 theft alert” assertion이 실패했다. 해당 실행은 theft 발생이 확인되지 않았으므로 표시 누락과 구분한다. `ThiefCustomer.steal()`은 실제 유효 target의 물리 상품 Pickup 뒤에만 `DayManager.notify_event()`를 호출한다. 후속 재실행에서 입장 시 live target(예: chips/cooking_oil), 내부 이동, 실제 pickup 및 배너 표시를 각각 로그로 확인했다. 미발생 실행에서 당시 target-state trace가 없어 target 소진과 route abort 중 어느 경로였는지는 확정하지 않는다.
- Full-Day 검사는 실제 theft가 발생한 경우 정확히 한 notification, physical stolen actor, banner 표시를 확인한다. pickup이 없으면 도둑 입장/빈손 퇴장, stolen count 0, 가짜 notification 없음만 확인한다. 별도 `prompt13_7_thief` 성공 fixture는 실제 theft 후 banner enqueue/display/seen을 검증한다. 기존 banner 구현이나 Thief 동작을 임의 변경하지 않았다.

### 이전 7 assertion 실패와 fixture 정비

- `prompt13_5_event_reproduce` (2): timeline을 끄고 private `_intro_step`/직접 spawn으로 상태를 주입하는 구형 재현이 13.10 독립 scheduler 정책과 맞지 않았다. 기본 23:00/00:30/02:00/04:00 schedule을 실제 `_tick_timeline()` 및 실제 reunion으로 실행하도록 변경했다. 5 assertion PASS.
- `prompt13_5_late_drunk_observation` (1), `prompt13_6_day_b_observation` (1), `prompt13_6_day_d_observation` (1): Result 전환 후 runtime actor cleanup이 실행된 다음에도 unresolved Drunk actor/tracking이 있어야 한다고 기대했다. 판정을 05:00 ACTIVE 상태에서 actor와 성공 counter를 직접 확인하도록 이동하고, 마감 cleanup 이후 재확인하지 않도록 바꿨다. 각각 7/8/9 assertion PASS.
- `prompt13_7_day_b_observation` (2): theft event 발생, notification queue/display, Result 시점을 분리하지 않은 검증의 원인이 불명확했다. 13.7 full Day Flow B는 새 추적으로 입장 02:00, 실제 pickup/배너 02:15, normal Result 06:00 및 배너 cleanup을 확인했다(14 assertion PASS). Full Day Flow A의 한 비성공 theft는 별도로 no-pickup/no-false-banner로 분류했다. 성공 경로는 독립 fixture에서도 검증한다.
- 전체 실행에서 추가 발견된 `prompt10_smoke` assertion은 empty-stock tourist가 10 physics frame 동안 이미 정상 OOS 처리되어 request가 비워진 뒤에도 원래 요청이 남아 있어야 한다고 기대했다. 검사 시점을 비현실적으로 늦게 둔 문제이므로 일반 BasicCustomer 생성 및 불가능한 빈 stock 요청의 정상 OOS 정리를 확인하도록 수정했다(58 PASS). `prompt5_2_smoke`의 오래된 unpaid-on-stockout 기대도 위 경제 정책에 맞게 바꾸고 재검증했다(57 PASS). Gameplay 동작/검사 강도를 삭제하지 않았다.
- 장기 full-Day 검사들은 기본 `shift_duration_seconds=1200`, `Engine.time_scale=1`을 유지했다. Runner 프레임 상한이 `day_observation` 및 `slow_family_observation`을 놓쳐 조기 종료한 fixture는 `*_observation` 전체에 90,000-frame cap을 적용했다. 완료 마커가 없는 exit 0도 실패로 취급한다.

### 전체 최종 검증

- 기본 manifest 132개 + `prompt13_11_economy` 신규 fixture 1개 = **133/133 script PASS**, **5,449 PASS assertions**, 0 nonzero exits, 0 script errors/warnings, 0 incomplete fixtures. 분할 실행 로그를 script 이름으로 합산했으며 실패 행은 성공 재검사로 대체했다. 결과 집계: `.godot/pqa_final_manifest_merged.csv`.
- 신규 QA 재현: `prompt13_11_economy` 24 PASS; `prompt12_9_economy` 23 PASS; `prompt5_2_smoke` 57 PASS; `prompt13_5_event_reproduce` 5 PASS; 장기 13.5 late Drunk 7 PASS; 13.6 Flow B 8 PASS / Flow D 9 PASS; 13.7 Flow B 14 PASS; 13.7 성공 theft banner 8 PASS; 13.7 Flow A trace 11 PASS.
- Main headless smoke (`--quit-after 600`): exit 0, Auto Stock 131, no `SCRIPT ERROR`, `ERROR`, or `WARNING` in `.godot/pqa_prompt13_11_main_smoke.log`.
- 작업 중 실패/재검사 이력은 숨기지 않았다: full manifest 1차는 Prompt 10 빈 stock assertion에서 멈췄고 해당 stale expectation을 수정했다. 다음 run은 `prompt13_5_day_observation` 이름이 runner 장기 pattern에서 빠져 조기 종료하여 모든 `_observation` fixture 상한을 늘렸다. 이어 `slow_family_observation`도 같은 이유로 발견되어 동일 pattern으로 고쳤다. 13.7 Flow A에서 실제 pickup 없는 결과가 발생해 alert assertion을 성공/비성공 경로로 분리했다. Prompt 5.2 옛 손실 기대를 갱신한 뒤 남은 manifest를 성공 완료했다.
- 수동 확인 필요: 캔+수박 대체 재고/부분 Checkout, 실제 patience timeout, J 연속 시간 조작 마감 UI, 실제 사용자 시점에서 Thief target 유효/소진된 상황의 동선. 정상 Main Result banner 가림은 재현되지 않음.

### Known TODO

기존 Known TODO를 유지한다: NPC Knockdown Mesh/Collider mismatch; Cart Contact Repeated Damage; Monster/Character visual overlap; extreme Cart overload; simple waypoint limits; KING RAT contact sound/screen polish; Broom balance manual verification; Checkout PAY usability; full 20-minute Day pacing; Delivery Auto Sort/logistics assistance; Drunk final animation/audio polish. 추가 Debug TODO: J 연속 입력으로 강제 마감할 때 Result/Event banner 시각 상태 확인. Thief가 full-day 내부 경로에서 target을 잃거나 접근 복구에 실패하는 구체 원인은 미확정이며 이번 작업에서 추측 수정하지 않았다.

---

## Prompt 13.10 — 동시 Event 진행 / UI 폰트

2026-12-03. 기준 HEAD `4bb039a` (Prompt 13.9 사용자 수동 커밋). 작업 중 commit/amend/reset/push 없음. 사용자 결정에 따라 J로 06:00까지 건너뛰어도 영업 종료는 보류하지 않는다. ART_DIRECTION.md A안(둥근 로우폴리 장난감 스타일) 선택을 확정 상태로 반영했다. 관련 Skill: gameplay-development, bug-fix, godot-testing.

### Day 1 일정과 마감

- 이전 스케줄은 공통 이벤트 slot, 미해결 actor 상태, 최소 12초 간격 및 배너 busy 상태가 다음 자동 이벤트 시점을 미루거나 06:00 종료를 지연시킬 수 있었다. 이는 Player가 해결할 때까지 사건을 순차 대기시키는 정책이었다.
- 13.10에서 Day 1의 `23:00 Drunk → 00:30 Lost Child → 02:00 Thief 입장 → 04:00 KING RAT` 예정 시각을 서로 독립적으로 평가한다. 이미 등장했거나 해결된 항목은 건너뛰고, 각 항목 자체의 spawn 조건만 확인한다. 한 이벤트의 미해결 상태와 알림 재생이 다른 이벤트 생성에 영향을 주지 않는다. 75 game-minute exclusive lease와 공통 이벤트 간격/slot 차단을 제거했다.
- J는 한 시간 증가 직후 그 시간까지 due된 미발생 항목을 순서대로 즉시 검사한다. 한 항목의 실제 spawn 실패는 해당 항목의 0.1 game-hour 재시도만 갖는다. 성공한 actor의 state와 하루 등장 횟수는 `[ ` 되감기 후에도 유지되므로 중복 생성되지 않는다. 되감기는 World·HP·상품·경제 또는 기록된 spawn 시각을 되돌리지 않는다.
- 실제 Thief spawn은 door collision 검사를 유지한다. 문 중심을 움직이는 PhysicsBody가 점유하면 같은 Entrance의 옆 빈 지점을 검사해 진입하고, StaticBody/월드 폐색 또는 대체 위치까지 막힌 경우에만 기존 재시도를 한다. 입장 시 `thief_entered`, 실제 상품을 집어 든 시점에만 THIEF 배너가 발생한다.
- `ENDING`은 06:00 즉시 시작하고, 미해결·미생성 사건을 기다리지 않는다. 배너 pending queue를 종료 시 지우지 않아 이미 생성된 안내가 덮어써지지 않고 차례로 노출된다. 2초 정리 후 Result, 이후 다음 날은 기존 입력으로 시작한다. Day2 자유 일정과 각 Event manager의 spawn 제한·성공/손실 집계·retry는 유지한다.

### 동시 Event / 시간 검증

- `prompt13_1_events`: 기존 Drunk 미해결 상태에서 Family, Thief 입장, Boss가 예정 시각별 생성되는지, 배너가 순서대로 queue되는지, Thief 정체 알림이 상품 절도까지 보류되는지, 되감기 후 중복 없는지, 06:00 종료/Result/Day2를 검증했다.
- `prompt13_9_catchup`, `prompt13_9_time`, `prompt13_9_time_reproduce`: Main 1,200초 Day에서 실제 J InputEvent, 연속 시간 건너뛰기, 되감기/재진행, 경제·HP·상품 유지, 한 번/일 생성 플래그, 마감, Result 및 Day2를 확인했다. 테스트는 플레이어를 일반 영업 위치에 두어 Entrance가 실제로 개방된 상황을 사용한다.
- 별도 검증에서 처음에는 Starter Main fixture의 Player가 출입구를 점유하여 Thief의 기존 collision gate가 `entrance_blocked`를 반환했고, 연속 J 동안 같은 위치를 반복 검사했다. 이 상태는 regression으로 기록했다. 움직이는 물리 actor가 출입구를 점유할 때 같은 문 좌우 대체 위치를 탐색하도록 보완했다. StaticBody로 문 전체를 막은 재시도 검사는 `prompt13_9_retry`에서 유지한다.
- `prompt13_4_events`, `prompt13_4_slots`, `prompt13_5_scheduler`, `prompt13_6_event_leases`, `prompt13_8_food_time`: 이전 lease/12초 spacing assertion은 더 이상 설계 계약이 아니므로 “unresolved actor가 다른 예정 이벤트를 막지 않음, 실제 완료는 여전히 실제 gameplay에서만 기록됨”으로 대체했다. 단순히 assertion을 삭제하지 않고 독립 생성/actor lifecycle을 대체 검증한다.
- 기본 1,200초 mapping은 유지했다. 06:00 시점에 미해결·미생성 이벤트가 있어도 즉시 종료한다. 미생성 항목의 실제 spawn 조건이 만족되지 않으면 그 항목만 실패 기록/재시도하며 마감은 보류하지 않는다.

### 번들 폰트 및 UI

- Global Theme `resources/ui/korean_theme.tres`: 기본 HUD/body Pretendard Medium, 강조/요약 Pretendard SemiBold, label bold Pretendard Bold, 주요 Button Cafe24 Ssurround를 설정했다. Event / Result / Checkout 제목도 Cafe24 Ssurround, Event 설명·HUD·ContextPrompt는 Pretendard 계열을 직접 사용한다. OS 설치 폰트 의존성 없음.
- 필요한 정적 OTF 3종과 Cafe24 TTF만 `assets/fonts/`에 포함했다. Cafe24 공식 배포본의 `Cafe24-License-Ssurround.pdf`, Pretendard v1.3.9의 OFL 1.1 텍스트도 함께 둔다. 출처/적용 폰트는 `assets/fonts/README.md` 참조.
- 상품 이름/패키지, 매장 카테고리/사인 및 세계 내부 그래픽은 영어 유지. 선택된 A안은 아트 방향 문서에 반영했으며, 캐릭터·상품 모델 교체나 제작은 진행하지 않았다.
- `prompt13_9_ui`가 Pretendard/Cafe24 리소스 경로, 한글 글리프, 한국어 경제/Event/Context/Result UI의 Rect·줄 너비·높이 및 1280×720/1920×1080 overlap을 검사한다. 두 해상도 HUD/Result 창 smoke도 각각 캡처해 가독성을 확인했다.
- 새 폰트가 추가된 isolated test copy의 첫 import는 Theme가 생성 전 `.godot/imported/*.fontdata`를 먼저 요청하는 Godot 초기 scan 순서 문제를 드러냈다. `tests/run_headless.ps1`은 이 특정 첫 scan 오류에 한해 import를 한 번 재시도하고, 두 번째 import는 warning/error 없이 끝나야 통과한다. script compile 및 지속 오류는 재시도로 숨기지 않는다.

### 알려진 상태와 수동 확인

- 최종 targeted regression: 35개 테스트 스크립트, 1,322 assertions PASS, 최종 실행에서 Main/test 오류·경고 0. 그룹별: Prompt 12 전투·경제 핵심 11개/285 assertions, Prompt 13 gameplay 13.x 회귀 623 assertions, 동시 Event·catch-up·retry·시간·UI·폰트 검증 414 assertions. 개별 결과는 `.godot/p1310_gameplay_reg_results.csv`, `.godot/p1310_shift_final2_results.csv`와 `.godot/p1310_*` 로그에 있다.
- Main headless smoke 600 frames PASS (`.godot/p1310_main_smoke.log`): Starter Stock 131개, 첫 Delivery 도착, 오류/경고 없음. Window smoke는 1회 실행했고 1280×720 및 1920×1080 HUD/Result 캡처를 검사했다 (`.godot/p139_hud_1280.png`, `.godot/p139_hud_1920.png`, `.godot/p139_result_1280.png`, `.godot/p139_result_1920.png`). Cafe24 제목과 Pretendard 한글/숫자가 읽히며 화면 크기별 잘림이나 주요 패널 겹침을 발견하지 못했다.
- 재검사 이력: 첫 isolated font import에서 Godot의 fontdata 생성/Theme scan 순서로 한 차례 import 실패가 발생해 runner의 제한된 재시도를 적용했고 이후 clean import 통과. 코드 정리 중 `removed` 변수 compile 오류를 복구한 뒤 clean import 및 Main smoke 통과. 이전 순차 Event 정책을 가정하던 scheduler/shift assertion은 새 독립 예정 시각 정책에 맞춰 unresolved actor 비차단, 실제 lifecycle 보존, 즉시 catch-up을 검증하도록 대체했다. `prompt13_1_shift`는 stale `clear_specials()` helper 의존을 제거하고 실제 겹치는 Event 흐름으로 바꾼 뒤 통과했다. 전체 legacy runner는 첫 7개 스크립트(prompt0, 10.x, 11.x) 통과 후 수동 중단했으므로, 이번 변경본의 전체 manifest 재실행은 완료하지 않았다. Prompt 13.9에서 기록된 전체 기준선 132 scripts / 5,441 assertions PASS는 역사적 기준선으로만 보존한다.
- `git diff --check`는 통과했다. 출력된 것은 Windows checkout의 LF→CRLF 변환 안내뿐이며 whitespace 오류는 없다. 작업 파일은 미커밋 상태다.
- 사용자 수동 확인: J를 빠르게 눌러 23:00/00:30/02:00/04:00을 건너뛰어도 미해결 사건이 누적되고, 안내 배너가 순서대로 표시되는지 확인한다. Thief 입장·실제 절도 알림 차이, 06:00 즉시 Result/Day2, 한글 제목/숫자 가독성을 실제 창에서 확인한다.
- 기존 Known TODO는 유지한다: NPC Knockdown collider, Cart 반복 접촉 피해, Monster/Character 겹침, Cart overload, waypoint 한계, KING RAT contact feedback, Broom 수동 밸런스, Checkout PAY usability, 20분 Day pacing, Delivery 자동 분류/진열, Drunk 최종 animation/audio.

## Prompt 13.9 — Debug Event Catch-up / Korean UI / Art Direction

2026-12-03. 기준 HEAD `f05fcdc` (`chore: update the wording in the README`), Prompt 13.8 이후 사용자 수동 commit 반영. 시작 시 사용자 변경은 `project.godot`의 기존 `debug_rewind_hour` InputEventKey 직렬화 형식이며 그대로 보존했다. Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. AGENTS.md 및 bug-fix/gameplay-development/godot-testing Skill 적용. Commit/amend/reset/push 없음.

### 시간 이동 시 이벤트 누락 — 실제 재현과 원인

- 기존 J는 ACTIVE의 `shift_elapsed_seconds`를 1 game hour 더하고 06:00으로 clamp했다. `[`는 1시간 빼고 22:00으로 clamp하며 기존 lease 나이와 World/경제 상태를 보존했다.
- 원인은 입력 누락이 아니라 `_tick_introduction()`의 **04:00 이후 Boss 우선 분기**였다. 미발생 Drunk/Family/Thief를 `SKIPPED_LATE_WINDOW`로 소비하고, 05:30 이후는 새 시도 자체를 중단했다. 최소 12 real seconds 간격이 남아 있는 상태에서 J를 연속 누르면 Family/Thief 순서를 실행하기 전에 이 분기로 넘어갔다. 기존 spawn 실패 retry 또한 시계의 절대 hour에 묶여 있었다.
- 실제 Main Starter Stock 131개, 기본1200초, 실제 J InputEvent로 수정 전 재현했다. 23:00 Drunk → 짧은 대기 → J 5회 → 04:05: **events=[drunk,boss]**, family/thief 모두 `SKIPPED_LATE_WINDOW`. 로그 `.godot/headless_p139_before_fast/.godot/baseline_fast_complete.log`의 2개 실패 assertion과 상태 trace를 보존했다. 처음부터 간격을 기다린 별도 재현에서는 Family까지 시작했으나 Thief가 생략됐다(`p139_before`).
- 수정 후 같은 빠른 입력/배치/대기에서 **events=[drunk,family]**, Thief/Boss는 ELIGIBLE로 대기한다. Boss가 앞선 소개를 덮어쓰지 않는다. 비교 로그 `p139_final_targeted_prompt13_9_time_reproduce.log`.

### 최종 시간 / 스케줄 정책

- `J` +1시간, `[` −1시간 유지. 일차/상품/HP/경제/해결 기록/생성 횟수는 되돌리지 않는다. Result/Ending에서 시간 키로 영업을 재활성화하지 않는다.
- Day1은 이미 통과한 예정 시각을 `_intro_due_hour`에 기억하고 **취객 → 미아 → 도둑 입장 → KING RAT** 순서로 미발생 항목을 처리한다. 되돌리기 후에도 이미 열린 등장 기회는 사라지지 않는다. 13.8 기록의 “미시작 이벤트는 되돌린 시각만 따른다”는 설명은 이 정책으로 대체한다.
- 실제 생성 성공일 때만 cursor/quota를 소비한다. 실제 spawn validity, 기존 종류 제한, 첫 안내, 12 real seconds 최소 간격을 유지한다. 도둑은 **입장에 scheduler 등록**, 절도 성공에 알림이며 절도 시 유예를 다시 시작하지 않는다.
- Drunk/Family/Thief는 각각 등장 후 **75 game minutes** 독점 유예. 시간 앞으로 이동은 game time 경과에 반영되고, 뒤로 이동은 이미 경과한 lease 나이를 보존한다. released slot은 재차 blocker가 되지 않는다. 자동 성공/재회/삭제/보상 없음. 이후 실제 해결 가능.
- 사용자 선택: **디버그 종료 보류**. J를 사용한 Day1이 06:00에 도달했을 때 미발생 소개가 있으면 ACTIVE를 유지하고 시계는06:00에 고정한다. 별도 scheduler 초과 시간이 정상 delta로 흘러 새로 등장한 NPC도 온전한 유예를 받는다. Clock에 `디버그 · 남은 이벤트 진행 중` 표시. Boss 소개까지 완료하고 기존 12초 간격/배너가 끝나면 평소2초 ENDING → Result. 정상 시간만 진행한 Day, 실패 종료, 명시적 `end_day()`는 이 보류를 사용하지 않는다. Day2는 기존 자유 일정 유지, catch-up/초과 시간/예정 시각 기억 초기화.
- 되돌리기는 retry 기준 hour도 함께 옮겨 남은 재시도 간격을 보존한다. 06:00에서 spawn 실패해도 scheduler 시간이 계속 흘러 재시도한다. spawn이 계속 실제로 불가능하거나 이벤트가 개발 설정으로 비활성화된 경우에는 가짜 성공 대신 보류를 유지한다.

### 시간 조작 검증

- `prompt13_9_time`: J/되돌리기, 자정·22:00 경계, due 기억, 실제 lease 나이, 최소 간격, 경제/HP/상품 유지, 재등장 금지, Result 입력 무효, Day2 reset.
- `prompt13_9_catchup`: 실제 J 8회, 기본1200초/Engine.time_scale=1, 취객과 미아 모두 미해결 유지. Clock06:00에서 Family의75분=187.5 real seconds를 실제 physics frame으로 기다린 뒤 Thief 입장, 실제 절도/도주 lifecycle, Boss, Result,Day2. 완료 함수/강제 NPC 제거/가짜 성공 없음. fixture는 자동 일반 고객/배송만 분리하고 Player HP10000으로 조기 전멸을 방지했다.
- `prompt13_9_retry`: 실제 StaticBody로 출입구를 막아06:00 도둑 spawn 실패 → blocker 제거 → 기존6 game minutes 재시도 대기 → 실제 입장. 빈 재고에서는 절도 손실 없이 도주 종료, Boss/Result 정상.
- 기존 기본 Day 관찰9개(13.5×3,13.6 A~D,13.7 A/B)는 별도로 정상 시간 흐름을 검사한다. 기본1200초를 바꾸지 않으며 Player의 사건 해결 여부가 다른 fixture를 그대로 재사용한다.

### 한글화 범위와 세계 디자인 경계

- Result: 총매출, 고객 구매 상품/고객 수, 총손실, 미결제/도난/화재/KING RAT/파손/음식 소비 금액·수량, 순수익, 이벤트 해결/응대, 마감 회수, 다음 날. **집계 key·금액 계산·baseline·손실 발생 시점은 변경하지 않았다.**
- Economy HUD/금액 delta, 일차·시계 안내/실패 안내, 이벤트 제목·행동 설명, 계산대/배송 안내, 주문·무기 내구도·파손, 체력/생존, 개발용 상태 통계를 한국어로 표시한다.
- Context: `[E] 스캔/계산/상자 열기/먹여서 돕기`, `[LMB] 들기/배치/휘두르기/붙잡기`, `[F] 먹기/분사`, `[RMB] 던지기`. 동작 callable와 input action은 그대로다. 제품 조준 정보와 들고 있는 무기 이름만 `UiText`의 작은 표시용 매핑을 사용한다.
- **영어 유지**: NIGHT SHIFT MART, KING RAT, 매장 EXIT/SCAN/PAY/DELIVERY 사인, 선반 카테고리, 실제 상품 라벨/패키지·브랜드·무기 상자 인쇄. 데이터 `display_name`/내부 enum/stat/로그/식별자는 유지한다. 무기 배송 상태처럼 동적으로 안내하는 문구와 카트 적재량 정보는 한국어이며 고정 디자인 이름은 유지한다. 기존 별도 메뉴를 새로 만들지 않았다.
- `resources/ui/korean_theme.tres`: SystemFont `Malgun Gothic` → `Noto Sans CJK KR` → `Apple SD Gothic Neo` 및 시스템 fallback. 현 PC의 한글 glyph 지원/실제 렌더 확인. 상용 폰트 파일을 복사·배포하지 않았다. 다른 OS 배포 시 해당 시스템 폰트 유무는 별도 패키징 검수 대상이다.
- 1280×720/1920×1080의 배너7종, Context,Clock/Economy/Delivery/HP, Result의 글리프·문자열 폭/높이·영역 분리를 자동 검사. 기존 상호작용·배송·무기 테스트는 영어 **표시 기대값만** 한국어로 갱신했고 실제 입력/집계 assertions는 유지했다.
- 창 **1회** `visual13_9.gd`, 두 해상도의 HUD/Result 렌더 직접 확인: `.godot/p139_hud_1280.png`, `p139_hud_1920.png`, `p139_result_1280.png`, `p139_result_1920.png`. 실제 UI 글리프/잘림/주요 HUD간 겹침 없음. 세계 사인은 기존 크기·영어를 유지하므로 시선에 따라 투명한 HUD 뒤에 보일 수 있다. OS focus/mouse는 판정하지 않았다. 시각 fixture는 큐와 경제 값을 통제했으며 실제 결제/손실은 별도 회귀에서 검사한다.

### 아트 방향

`ART_DIRECTION.md`에 후보3개(둥근 로우폴리 장난감 / 비닐 피규어·클레이 / 종이 디오라마), 장단점, 추천 A, 캐릭터 역할별 실루엣/공통 리그, 활성18+legacy1 상품의 실제 size/kg/shape와 포장 제안, 승인 후 단계별 제작 계획을 기록했다. 도둑은 절도 전 일반 고객과 **같은 외형 풀**을 사용한다. 모든 세계 디자인 글자는 영어. 기존 Collider/질량/선반 접근성을 기준으로 검수한다. **문서 제안만 수행, 모델/텍스처/애니메이션 교체 없음.**

### 실패·수정·재검사 이력

1. 수정 전 빠른 J 재현에서 Family/Thief 생략2개 assertion 실패. 기존 경로에서 늦은 Boss 우선/생략 분기 확인 후 순서 보존으로 수정, 동일조건 통과.
2. 새 재현 fixture를 빠른 J 조건으로 바꾸면서 사후 관찰도20frames로 줄어 최소12초 간격이 끝나기 전에 Family를 요구했다. 이 검사는 실패를 보존하고, **수정 전/후 모두** 사후800frames로 관찰해 비교했다. 간격 assertion은 삭제하지 않았다. catch-up fixture의 초 단위 기록도 실제 physics-frame 시각으로 정밀화하고12초 간격을 frame tolerance로 확인한다.
3. 기존13.1 이벤트 검사가04:00 직후 Boss가 미발생 Thief를 건너뛰기를 기대했다. 새 요구와 충돌하므로 **먼저 Thief가 생성되고 Boss가 아직없음**을 추가 검증한 뒤 이전 Boss 안내/한번 생성 검사를 그대로 수행한다. closing/Day2/물리 assertions 약화 없음.
4. 긴 회귀는 완료 결과를 유지하고 순차 runner의 대기 부모만 중단했다. 이미 실행 중인 Godot 검사는 끝까지 실행하고 종료 코드/로그를 회수했다. 나머지는 `p139_long_0/1/2` 독립 복사본에 분산했다. Day duration/time scale/검사 내용은 변경하지 않았다. 프로세스 ID 변경을 감지한 첫 분리 시도는 아무 프로세스도 종료하지 않고 재확인했다.

### 최종 검증 기록

**132개 고유 headless script / 5,441 PASS / 최종 실패·오류·경고 0.** Prompt 13.8의 127개 manifest 전체를 재검사했다. 그중 기존 `prompt13_1_events`에는 미발생 Thief 순서 검사 1개를 설계 정책에 맞춰 추가했고, 기존 동작 검사는 유지했다. 신규5개 script는 시간 경계 13, 실제 06:00 catch-up/미해결 lifecycle 11, 막힌 출입구 재시도 5, UI/한글 280, 수동 J 재현 회귀2 PASS다. 모든 최종 test 종료코드0, 완료 표식 존재, FAIL/SCRIPT ERROR/ERROR/WARNING 없음. 최종 CSV `.godot/p139_verified_results.csv`; 실행별 상세 CSV/log는 `.godot/p139_*results.csv`와 대응 `.log`.

| 검사 | 결과 |
|---|---|
| Prompt 0~13.8 전체 회귀 | 127개 고유 script. 기존 성공 이력과 비교해 누락 없음. 수정된13.1 scheduler 검사 포함. |
| 통상 회귀 | `p139_regression_results.csv`: 111 entries (fixture 성격 historic 이름의 반복 test 포함) / 4,663 PASS. |
| 기본 Day / Drunk / 이벤트 관찰 | 16개 추가 기존 검사 PASS: 13.5 4개, 13.6 6개, 13.7 6개. 실제1200초 Day fixture, Seed 관찰 모두 포함. |
| Catch-up / retry / 시간 되돌리기 | 신규3개 script: 29 PASS. 빠른 J 8회 중 미아·취객 미해결, 정상75분 lease, 도둑 지연 재시도, 보스, Result, Day2 포함. |
| UI·한글·결과 / 역사적 동작 재현 | 신규 UI280 + J 순서 재현2 PASS. UI 검사에는 영문 상품 패키지와 선반 간판 유지도 포함. 기존 입력·화폐·결과·상호작용 regression도 위 full suite에 포함. |
| post-localization focused rerun | KING RAT phase/held, 기존 checkout/delivery, economy HUD, Result와 시간 fixture 재검사 PASS. 같은 revision 기준 기존 tests 추가실행12개. |
| Import / Main / rendering | Godot4.7.2 import 성공. 실제 Main이 포함된 단일 window smoke 1회, HUD/배너/Result를 1280×720 및1920×1080 렌더. 캡처와 headless 영역/글리프 검사 오류·잘림·주요 overlap 없음. |
| 초기에 실패 후 재검사 | 수정 전 실제 J 재현은 의도된 2 assertion 실패. fixture 관찰 길이를 실제12초 간격과 맞춘 뒤 수정 전 동일 실패/수정 후 PASS. 초기 p139_ui 재현 기록도 13.9 전용 최종 재현으로 다시 검사 PASS. 줄어든 assertion/삭제된 행동검사 없음. |
| Git | HEAD `f05fcdc`, staged 변경 없음, commit/amend/reset/push 없음. 시작 전 존재한 project.godot 사용자 rewind InputMap 직렬화 변경을 그대로 보존. `git diff --check` whitespace error 없음(Windows CRLF 안내만). |

### 수동 확인 / Known TODO

사용자 확인: J 연속 입력으로04:00/06:00을 넘긴 뒤 미아·도둑이 순서대로 나오는지, 두 이벤트 미해결+`[`/J 왕복, 06:00 보류 안내 후Result, 한국어 계산/배송/음식/무기 안내의 자연스러움, 두 해상도 실제 플레이의 가독성. 아트 후보는 사용자 승인 후에만 제작 단계로 넘어간다. 자동 PASS만으로 사용자 체감 또는 Foundation Readiness를 확정하지 않는다.

기존11개 유지: NPC Knockdown Mesh/Collider mismatch; Cart Contact Repeated Damage; Monster/Character visual overlap; Extreme Cart overload; Simple waypoint limitations; KING RAT final contact sound/screen polish; Broom balance manual verification; Checkout PAY usability; Full20-minute Day pacing; Delivery Auto Sort/logistics assistance; Drunk final animation/audio polish. 새 Event/Boss/Weapon/경제/저장/아트 에셋은 추가하지 않았다.

## Prompt 13.8 — Drunk Contact / Detailed Result / Debug Rewind / Full-HP Food

2026-11-29. 기준 HEAD `af01464` (`fix: prompt 13.7 improve drunk customer impact`), 시작 작업 트리 clean. Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. 네 요청 범위 구현 및 자동 검증 완료, 모든 변경 uncommitted. Git commit/amend/reset/push 없음. 관련 bug-fix/gameplay-development/godot-testing Skill 적용. 사용자 수동 체감과 Foundation Readiness는 자동 PASS만으로 확정하지 않는다.

### Drunk 원인과 수정

- 다단 선반의 `_contact()`는 실제 Shelf contact normal을 버리고 `_disturb_product()`의 **Drunk → 상품 중심** 방향을 사용했다. CanShelf 정면 재현에서 local Z 이동은 -0.198/-0.201/-0.198m로 선반 안쪽이었다. 수정 후 같은 초기 조건에서 +0.284/+0.290/+0.494m로 충돌한 전면 쪽으로 움직였다. 실제 상품 직접 충돌은 기존 밀기 방향을 유지하고, 고정 선반 충격만 접촉점/법선으로 계산한다.
- 다단 선반 충격량 2.5와 기존 파손 속도 조건을 유지한다. 단일 낮은 선반 전면/측면은 기존 local reaction, **후면은 13.7의 local +Z 전면 방향 강화**를 유지한다. TV 후면 시험은 수정 전후 모두 전면 +1.924m/바닥 낙하. TV/Microwave/회전된 low shelf의 실제 후면 낙하 회귀를 유지한다. 상품 질량·마찰·위치·선반 geometry를 변경하지 않는다.
- 정면/후면/측면/모서리의 실제 접촉점과 normal, shelf front, impulse 배열을 `prompt13_8_drunk_probe`에서 비교한다. 다단 rear는 upper tier의 Back collider가 먼저 닿을 수 있어 같은 rack 위치의 실제 tier를 추적한다. 멀리 떨어진 상품이나 닿지 않은 선반에 임의 충격을 적용하지 않는다.
- 선반별 접촉 episode를 latch한다. body/panel 재진입 또는 1초 일반 cooldown 만료만으로 다시 충격을 주지 않는다. 실제 선반에서 **0.75초 이상 떨어지고 원래 충돌 위치에서 0.6m 이상 이동**해야 다음 접촉을 허용한다. 삭제된 선반은 weak reference로 정리한다.
- 기존 watchdog은 target 문자열 변경, `reset_wander_route()`, bump 중 `required=false`에서 측정 시간이 초기화됐다. 실제 위치가 고정돼도 방향/목표를 반복 변경하면 장기 정체를 놓칠 수 있었다. Drunk에만 **실제 horizontal displacement 0.4m / 5초** 측정을 추가했다. 이 측정은 target/route/bump 변경과 무관하다. Carry/Cart/Knockdown/Fire reaction/외부 push/공중 상태는 제외한다.
- 짧은 회피 실패 후 기존 aisle 좌표와 swept .30m probe로 접근 가능한 가까운 waypoint를 찾고, 없으면 16방향의 1.3m 열린 구간을 검사한다. 선택한 이탈 방향을 1~4.5초 일반 velocity steering으로 유지한다. 목표/방향만 바꿔 반복하지 않는다. 열린 방향이 없으면 통과·순간이동 없이 이후 측정에서 다시 시도한다. 기존 .35초 bump/.6초 짧은 이탈/1.3초 cooldown/5초 shelf avoidance 및 ProductRecovery 유지.

### 재현과 비교의 범위

- 통제된 Main L-corner에 실제 StaticBody를 두고 route/target reset을 반복하는 조건: 수정 전 15초 이동 **0.065m**, 복구 없음. 수정 후 약5초에 실제 열린 aisle `(0, y, 15)` 선택, 15초 이동 **8.941m**, 최대 frame 이동 **0.0273m**, 플레이어 개입·position 보정 없음. Carry/Cart/Knockdown 우선권도 검사했다.
- 이는 watchdog 초기화 결함을 고립한 **반복 decision 통제 재현**이다. 사용자가 플레이한 정확한 매대/모서리 좌표는 주어지지 않았으며, 기존 Can/TV 모서리 자연 이동 및 수정 전 seed137/237 각300초에서는 영구 정체가 재현되지 않았다. 사용자 수동 모서리 사례까지 해결됐다고 단정하지 않는다.
- 실제 Main Starter Stock, 자연 경로 각300초 비교(상품 이동 >0.3m, 낙하 y<0.5m):

| Seed | 단계 | Shelf contacts | 평균/최대 접촉초 | 이동/낙하 상품 | 최대 local 정체초 |
|---|---|---:|---|---|---:|
| 137 | 수정 전 | 45 | 0.388 / 0.450 | 28 / 18 | 1 |
| 137 | 수정 후 | 60 | 0.383 / 0.517 | 46 / 33 | 1 |
| 237 | 수정 전 | 50 | 0.383 / 0.917 | 15 / 12 | 0 |
| 237 | 수정 후 | 67 | 0.394 / 0.533 | 57 / 42 | 0 |

수정 후 양 seed 모두 MAIN/WEST_FRONT/WEST_REAR 3개 store zone 방문, 약433m 이동, 실제 rear 충격 유지. 방향 수정으로 상품이 통로로 더 많이 나오면서 자연 경로도 달라졌다. 낙하 수 보장/강제 파괴 없음, 해당 관찰의 파손 금액은 0. 낙하 증가가 적절한 체감인지는 수동 확인 대상이다. 이번 두 자연 실행에서 TV/Microwave 낙하가 반드시 발생한 것은 아니며, heavy rear 낙하는 실제 Starter Stock 통제 충돌로 별도 확인했다.

### Day Result 경제 상세

- Economy HUD의 기존 `LOSS_KEYS`(unpaid/stolen/fire/boss/broken/food)와 `EconomyHud.total_losses()`를 Result에서도 사용한다. Total Sales, Customer purchases 상품 수/결제 고객 수, Total Losses, 여섯 원인별 금액·상품 수, Net Earnings, 기존 Event/Service 및 무벌점 closing returns를 표시한다. 새로운 보상/운영비/영구 잔액 없음.
- 수량은 **기존 금액 확정 지점**에서만 증가: Checkout 결제 basket, unpaid basket 기록, Thief 실제 탈출, Fire 실제 소각, Rat 실제 섭취, Drunk 실제 파손 signal, Player 실제 음식 소비. 기존 queue-free/meta/resolved/basket-clear 중복 방지 규칙 재사용. 단순 낙하와 Day 종료 반납은 손실이 아니다.
- Day 시작 누적 baseline을 금액·수량 모두 저장한다. Result는 current−baseline으로 확정되고 다음 Day에는 새 baseline으로 0부터 표시한다. $0.25 단위의 실제 상품 가격도 보존하며 Result는 소수점 두 자리로 표시한다.
- 1280×720에서 제목/경제/이벤트 세 영역이 분리된 중앙960px layout. 1920×1080은 기존 viewport stretch 사용. 창 실행 **1회** 안에서 두 해상도 렌더를 저장하고 직접 확인했다: `.godot/p138_result_1280.png`, `.godot/p138_result_1920.png`. OS focus/mouse를 pass 조건으로 사용하지 않았다.

### Debug 시간 및 음식

- Input Map/DayManager/Git history 조사에서 기존 기능은 `J` +1시간뿐이며 rewind 구현은 없었다. 신규 **`[` −1 game hour** (`debug_rewind_hour`). ACTIVE에서만 처리하고 22:00으로 clamp, 자정 경계와 Clock 즉시 갱신. Result/Ending에서는 무효.
- 실제 World, HP, 상품, 경제, intro cursor, spawn quota, 최소 real spacing은 되돌리지 않는다. 기존 event lease의 기준 hour를 같은 양만큼 이동하여 **이미 경과한 75분 유예 나이**를 보존한다. 이미 released된 slot은 다시 block하지 않는다. 아직 시작되지 않은 이벤트의 시각 조건은 되돌린 Clock을 따른다.
- Full HP 섭취 실패 원인은 `can_use_food()`의 HP 부족 조건과 `heal()` false를 소비 실패로 사용한 두 guard였다. Self food는 HP와 무관하게 허용하고, heal 자체의 max clamp/Downed 거부는 유지한다. `[F] EAT`, legacy G, 실제 상품 제거 및 실제 가격 Food Consumed를 한 번만 집계한다. E teammate revive 및 비식용 제한 유지.

### 실패 및 재검사 이력

1. 수정 전 `p138_before` 정면 impulse 방향 assertion 실패, 통제 corner baseline 2개 실패 보존. 수정 후 같은 조건 통과.
2. 신규 Result 검사에서 수량 증가문 중복 삽입 발견(매출액은 정상). 중복 증가 제거 후 실제 Checkout 수량/Day delta 재검사 통과.
3. 신규 ledger fixture에서 입구에 남은 테스트 Customer가 Drunk spawn을 막아 null 발생. 이전 검사가 끝난 Customer를 정리하고 실제 spawn 성공을 확인한 뒤 진행하도록 수정. FireManager를 untyped로 호출하며 `Array[RID]` 전달이 실패한 fixture도 실제 타입 지정으로 수정. 실패 로그 보존, assertion 삭제 없음.
4. 다단 rear impulse 검사에서 base tier 이름만 찾던 fixture가 실제 먼저 충돌한 upper tier를 누락. 동일 rack 위치의 실제 Shelf를 추적하도록 수정하고 실제 contact/방향 assertions 유지.
5. 기존 11.1/11.2/13.1의 ‘Full HP 음식 보존’ 검사는 새 명시 정책과 충돌하므로 **Full HP 실제 소비/최대HP/비식용 보존** 검사로 변경했다. 별도 신규 검사에서 F/G, 실제가격, 수량, 동일frame 재소비 금지, Result 반영을 검증한다.
6. 긴 회귀의 순차 실행에서 완료된 3개 Day 결과는 유지하고, 미완료 13.6 Flow B 실행만 중단한 뒤 별도 복사본 b/c/d로 분산해 처음부터 재검사했다. 중단된 로그를 성공 집계하지 않았다. 독립 실행별 상태·로그를 분리했으며 Day duration/physics delta/assertion은 변경하지 않았다.

### 최종 검증 기록

**127개 headless script / 5,129 PASS / 최종 실패·오류·경고 0.** 이전 `p137_verified_results.csv`의 121개 script를 하나도 빠짐없이 재검사했고, 신규 6개/114 PASS를 더했다. 종료 코드 0뿐 아니라 completed marker, FAIL/SCRIPT ERROR/ERROR/WARNING 부재를 함께 검사했다. 최종 manifest: `.godot/p138_verified_results.csv`.

| 검사 | 결과 |
|---|---|
| 일반 회귀 batch | `p138_regression_results.csv`: 108 scripts / 4,616 PASS |
| 기존 장시간/관찰 추가 회귀 | `p138_long`, `p138_long_b/c/d`: 이전 16개 추가 script 전부 PASS |
| 신규 모서리 / 충격 방향 / 접촉 episode | 5 / 31 / 6 PASS |
| 신규 Full HP 음식 + Debug 시간 / Result / 실제 손실 기록 | 34 / 29 / 9 PASS |
| 실제 기본 Day | 13.5 3개 + 13.6 A~D + 13.7 A/B = **9개**, 모두 Result/Day2 정상 |
| Drunk 자연 이동 | seed136/236 각180초 + seed137/237 각300초, 장기 local 정체 없음 |
| 원본 import / Main | import 성공, 원본 Main headless600 frames 오류·경고 0 |
| 창 검증 | `visual13_8.gd` 사전 check-only 성공 → 창 **1회**, 두 해상도 실제 render 확인, 오류·경고 0 |
| Git | HEAD `af01464` 유지, staged 변경 없음, 모든 수정 uncommitted, `git diff --check` 정상 |

실행은 기존 `tests/run_headless.ps1`의 격리 복사본/가상 mouse capture 방식을 사용했다. 긴 Day만 runner를 메모리에서 읽어 `--quit-after 24000`을 `75000`으로 확장했으며 **기본 1,200초 Day와 Engine.time_scale=1은 그대로**다. 신규 명시 실행 목록: `prompt13_8_corner`, `prompt13_8_drunk_probe`, `prompt13_8_impact_episode`, `prompt13_8_food_time`, `prompt13_8_result`, `prompt13_8_ledger`. 최초 실패 로그는 `p138_before`, `p138_corner_before`, `p138_economy`, `p138_ledger`, `p138_more`에 보존했고, 최종 성공은 manifest의 각 log 경로로 확인한다. 마지막 `p138_key`는 실제 Input event dispatch로 `[`를 다시 검증한 결과다.

기본 `shift_duration_seconds=1200`, `Engine.time_scale=1`, fixed physics60, 실제 Main 자동 scheduler:

| Flow | Drunk | Lost Child | Thief 입장 / 실제 절도 알림 | KING RAT | Result |
|---|---|---|---|---|---|
| A: 둘 다 해결 | 23:00, 실제 Exit 운반 | 00:30, 실제 Drop 재회 | 02:06 / 02:20 | 04:00 | 06:00 → Day2 |
| B: 둘 다 미해결 | 23:00, World 유지 | 00:30, 미재회 유지 | 02:00 / 02:14 | 04:00 | 06:00 → Day2 |

A의 Thief 첫 spawn은 실제 spawn 조건으로 실패한 뒤 기존 retry가 성공했다. schedule 소비/가짜 알림 없이 재시도하고 절도 후에만 알렸다. B는 완료 함수/Debug event spawn/강제 actor 제거를 사용하지 않았다. Player HP만10000으로 두어 전원 Downed로 테스트가 조기 종료되지 않게 했다. A는 carry한 NPC를 실제 Exit/부모 근처에 통제 배치한 뒤 기존 Drop/trigger 경로로 해결했다. 두 Flow 모두 시간 skip/단축 duration 없이 수행했다.

### 수동 확인 / Known TODO

수동: 사용자가 보았던 실제 모서리에서 개입 없이 탈출하는지, 정면·후면·측면 상품 반응, 1단 rear heavy 낙하 체감, Result 금액/수량, `J`/`[` 자정 왕복 및 이벤트 중복 없음, HP100 음식 F, 기존 Shelf depth/Thief/Cart 전투.

기존 11개 TODO 유지: NPC Knockdown Mesh/Collider mismatch; Cart Contact Repeated Damage; Monster/Character visual overlap; Extreme Cart overload; Simple waypoint limitations; KING RAT final contact sound/screen polish; Broom balance manual verification; Checkout PAY usability; Full 20-minute Day pacing; Delivery Auto Sort/logistics assistance; Drunk final animation/audio polish. 새로운 기능은 구현하지 않았다.

## Prompt 13.7 — Drunk Rear Impact / Thief Browsing / Shelf Depth

2026-11-27. 기준 HEAD `fffee3e` (`fix: prompt 13.6 balancing drunk customer`), 시작 작업 트리 clean. Project `C:\Users\user\orca\workspaces\ProjectA\develop`, Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. 세 요청 범위만 수정. Crouch, DayManager의 공통 75분 lease, KING RAT 전투 코드는 변경하지 않았다. Git commit/amend/reset/push 없음. 구현 및 자동 검증 완료. 사용자 조작감/수동 A~H 확인은 별도이며 Foundation Readiness를 자동 PASS만으로 확정하지 않는다.

### Drunk: 실제 geometry와 이전 반응의 한계

- TVShelf `(14,0,15.6)`, MicrowaveShelf `(14,0,9.3)`는 yaw -90°, ZoneSection0_6 TV는 `(21,0,24)` yaw 180°. 모두 **선반 local +Z가 전면**이다. 단일 deck의 상면 y0.65, z±0.7, Back 중심 z-0.7/두께0.12. 상품은 starter에서 local z≈0에 놓인다. TV mass10/size(1.05,.75,.25), Microwave mass7/size(.68,.5,.45). 질량/마찰/geometry는 변경하지 않았다.
- 13.6 route는 항상 local z+1.1의 전면을 지나갔다. 후면에 통제 배치해도 contact point→상품 **중심** 1.25m 검사에서 starter heavy 상품이 제외될 수 있었다. old impulse는 collider outward normal을 사용하므로 후면에서는 원하는 전면과 반대이고, 최대3.125는 mass7/10에 약했다.
- `single_low_deck()`로 상부 tier가 없는 실제 구조만 분류한다. 45% 후보 선택 기회에 후면 z-1.13, x±1.85 통과를 검토한다. 기존 aisle planner의 swept sphere(.30m)와 실제 World/Cart/**Product** 장애물을 검사해 열린 rear만 선택한다. 재고/가격/상품명을 route 선정에 사용하지 않는다. 최근5개 rack 및5초 avoidance 유지.
- 실제 후면 contact(local z<-.6, normal·front<-.7, 실제 movement intent·front>.1)에서만 강화한다. 접촉점에서 상품 collision shape의 가까운 점까지1.2m 이내 상품만 대상으로 한다. 방향은 `(shelf.front + UP*.16).normalized()`, 세기는 `min(12*sqrt(mass),4.8*mass)*speed_ratio`. TV≈37.947, Microwave≈31.749, can4.8; 질량당 초기 가속은 heavy가 더 작다. 위치 변경/삭제/강제 낙하/파괴 없음. 전면 기존3.125 상한과 다단 반응은 유지.
- .35초 지속접촉, .6초 이탈,1.3초 cooldown,5초 같은 shelf 회피 및 Carry/Cart/Knockdown 우선권 유지. `last_shelf_impact`는 실제 적용 impulse 배열/상품ID/질량/방향/rear 여부를 기록한다.

### Drunk 비교 결과

실제 Main starter131개, Debug I 없이 동일 위치/방향/seed137/접근속도1.8m/s, 각6초. `p137_before`와 `p137_natural` 로그. 아래 낙하는 보장된 scripted 결과가 아닌 실제 물리 관찰이다.

| 실제 rack / 접근 | 전 이동/낙하 | 후 이동/낙하 | 후 최대 접촉 | 후 상품 이동 / 최고속도 |
|---|---:|---:|---:|---|
| TV 전면 | 0/0 | 0/0 | .400s | .002m / .196m/s |
| TV 후면 | 0/0 | 1/1 | .417s | 2.030m / 4.468m/s |
| Microwave 전면 | 0/0 | 0/0 | .400s | .011m / .353m/s |
| Microwave 후면 | 0/0 | 1/1 | .417s | 2.659m / 4.500m/s |
| yaw180° TV 후면 | 0/0 | 1/1 | .417s | 2.029m / 4.468m/s |
| 다단 Can 전면 | 3/0 | 3/0 | .400s | 최고2.489m/s (기존과 동일) |
| 다단 Can 후면 | 0/0 | 0/0 | .417s | 최고.052m/s (기존과 동일) |

통제 비교의 접촉은 각 한 구간이므로 평균=최대. 실제 starter heavy rack에는 각1개가 있었다. 별도 기존 13.6 can3개 fixture의 rear에서는3개 낙하가 실제 발생한다. 모든 충돌에서 낙하 수를 보장하지 않는다.

자율 Main 경로는 seed137/237 각각 **300초** 관찰했다. 처음 spawn 이후 route/target/position을 강제하지 않았다.

| seed | store zones | 이동거리 | shelf passes / body contacts | 평균/최대 접촉 | rear route / impact | 이동/낙하 | 최장 정체 |
|---|---:|---:|---:|---:|---:|---:|---:|
|137|4|442.43m|17 /45|.388/.450s|10 /2|28 /18|1s|
|237|5|439.85m|22 /50|.383/.917s|6 /8|15 /12|0s|

실제 후면 충격을 받은 상품ID를 추적했으며 seed137에서 watermelon/rice_bag, seed237에서 frying_pan/watermelon/cooking_oil/detergent/**Microwave**가 선반 local +Z 바깥 바닥으로 떨어졌다. TV 낙하는 통제 시험에서 확인했고 두 자율 seed에서 TV 낙하까지 확인한 것은 아니다. Broken value는 두 실행 모두0.0.

### Thief: 입장과 절도 공개 분리

- 이전에는 spawn에서 `notify_event(thief)`를 호출하고 즉시 상품 shopping point로 향했다. 이제 manager의 `thief_entered`는 입장만 알리며, ENTRY(기존 입구→main aisle z27)→BROWSING(실제 내부 cross aisle z21, 좌/우 x8~12)→기존 APPROACH/STEAL→ESCAPING 순서다. 정상 Customer의 `StoreRoutes.via_main`/보행 속도/회피를 사용한다. 일반 고객과 같은 색/`:)` 표정이며 절도 전 loot/강조 marker는 없다.
- 안쪽 진열 재고(z≤21, 출구에서12m 초과)가 있으면 기존 weighted target 선택을 그 후보에 적용한다. 없으면 실제 남은 재고를 선택하고 내부 탐색 후 접근한다. 대상 상실 재선택 최대2회, point 없음/재고 없음/최종 movement recovery 실패는 기존 empty exit. 가짜 pickup/banner/loss 없음.
- 첫 실험의 임의 내부 z12~18 이동은 일부 seed에서 매대를 가로질러 막혔다. 실제 열린 cross aisle z21로 수정했다. 단순 대기시간을 추가하지 않았다.
- 실제 snapshot 및 물리 상품 제거 성공 후 ESCAPING 전환 시에만 기존 THIEF banner: **“상품을 훔쳐 달아나고 있습니다. 붙잡아 회수하세요.”**. escape/capture/return/상품ID/실제 outside loss/중복 방지 유지. Scheduler lease는 actor 입장부터 시작하며 theft에서 재설정하지 않는다.

동일 Main starter seed별 비교. 알림 전에는 손실0. 이전 알림은 전부 입장0초였다.

|seed|절도 전 거리 전→후|입장→절도 전→후|후 절도/알림 시각|후 절도 위치|후 도주 거리/시간|
|---|---|---|---|---|---|
|137|55.45→72.39m|26.22→34.13s|34.13/34.12s|(23.26,0,10.66)|57.48m/23.20s|
|237|20.49→79.90m|17.73→37.55s|37.55/37.53s|(24.07,0,4.67)|62.69m/23.20s|
|337|38.89→50.83m|18.60→24.28s|24.28/24.27s|(-12.39,0,15.60)|36.61m/17.17s|

이전 절도 위치(x,z)는 seed137=(23.26,10.66),237=(-11.79,28.65),337=(-5.79,4.66)였다. 이후137은 같은 안쪽 매대,237/337은 위 표의 다른 실제 재고로 이동했다. 이전 도주 거리/시간은137=57.48m/23.20s,237=22.95m/14.15s,337=40.96m/17.17s였다.

동일 tick의 성공 signal과 다음 physics 관측 때문에 시각 차이≤1tick. 137/237은 MAIN/EAST_FRONT/EAST_REAR,337은 MAIN/WEST_REAR 방문. 절도 위치는 실제 재고/seed에 따라 다르다. 소량 재고, 실패 후 empty exit, debug entry, 실제 capture/return/escape는 별도 신규+Prompt9 회귀로 검사한다.

### Shelf: 깊이 선택 / 물리 운반

- 이전 `placement_point()`의 z는 매번 `front - bounds.end.z - .035`로 고정됐다. MouseLook이 바뀌어도 앞쪽 경계만 선택되었다. 조준 tier 우선 선택은13.6대로 유지한다.
- opening ray로 tier를 정한 뒤 ray와 **upright 상품의 정착 중심 높이 평면** 교점에서 x/z를 얻는다. 실제 형상에 맞춰 back inner face(-.64)~front(.2 recessed/.7 lower) 안으로 clamp한다. 점유 fallback은 같은 깊이의 좌우 후보만 검사하며 다른 tier로 보내지 않는다. 별도 MouseWheel/키 없음.
- 최종 shape overlap뿐 아니라 opening→rear 전체 shape sweep을 검사한다. 앞 상품이 뒤 공간을 막으면 거부한다. 현재 몸체에서 목표까지 직선이 막혔지만 opening 경로가 열리면 먼저 opening으로 기존 carry motor가 이동하고 들어간다. 기존 실제 sweep/spring/속도 제한 그대로이며 transform snap/상품 관통 없음.
- 바닥에서 회수한 기울어진 상품은 실제 angular velocity로 upright 정렬한다. 최종 위치 .06m 이내, 속도/회전속도 각각 .12 이하이며 경로가 열렸을 때만 PLACE를 표시한다. 표시 전에도 일반 Drop은 가능하다. 기존 들고 있는 실제 상품/조준점/Context Prompt를 재사용한다.
- 처음에는 기울어진 상품의 현재 높이로 aim 평면을 만들었으나 회전에 따라 깊이가 바뀌었다. Upright 형상 기준으로 고정했다. 단순 endpoint 검사 대신 corridor와 opening 경유를 추가했고, 물리 안정 전 안내로 발생하던 drop 후 rolling도 확인 후 수정했다. 실제 front 상품 행 검사에서 정렬 후보를 경로 검사보다 먼저 반환하던 순서도 수정해, 유효한 endpoint/corridor가 있을 때만 정렬한다. Upright가 크기상 불가능하면 기존 유효한 sideways 형상은 보존한다.

### 실제 반복 재진열

Main starter의 Cereal3 / Instant Noodles3 / Can3 / Chips(box)3에 실제 impulse를 주어 바닥에 떨어뜨린 뒤, 카메라 ray+Grab/Place InputEvent로12개 반환. Player 위치/시선은 fixture가 제어하고 운반 중 위치는 연속 이동, 상품은 위치를 직접 바꾸지 않는다. Can 하단은 Crouch, 나머지는 standing. Debug I 없음.

- 최종12/12 재고 반환, 앞4/뒤8, wrong tier0, preview 목표와 물리 정착 위치 최대 차이 **.04212m**. 신규50assert PASS (`p137_final_targeted_prompt13_7_stocking.log`).
- 별도 depth fixture8assert: 같은 opening의 front/rear ray 선택, tier 고정, 앞쪽 solid row 및 실제 Can 상품 행으로 뒤 빈 공간 접근 차단/거부, blocker 제거 후 복구, query가 상품 위치를 바꾸지 않음. 기존13.5 shelf18/13.6 shelf34에서 Starter/I 비교·반복 반환·oversize·점유·wrong stock을 유지한다. Crouch20 및 도구/무기/throw 회귀는 별도.

### Event 진행 / 검증 이력

- 13.6 사용자가 확인한 공통 lease를 재작성하지 않았다. Drunk/Family/Thief 각각75 game minutes. Thief 입장02:00, 실제 절도는 이후, Boss04:00 조건 그대로.
- 기존 scheduler 검사는 THIEF banner를 spawn timestamp로 쓰고 있었다. 입장 관측을 `thief_entered`로 바꾸고 기존 순서/간격/배우 생존 assertion은 유지했다. 새 검사는 실제 theft 성공 시 banner, 실패 시 무알림, lease 비갱신을 추가했다. Prompt9의 contact-only fixture는 명시적으로 approach 단계로 진입하며 정상 전체 입장/실제 theft 검사는 별도로 유지한다. 늘어난 실제 동선에 맞춰 wait_theft 한도를1400→3600frames로 조정했고 실제 pickup/상품ID/경제/회수 assertion은 유지했다.
- 실패 이력 보존: `p137_before` 기존 thief immediate-banner3FAIL은 의도한 재현. 초기 StockShelf Transform3D 타입 추론 오류로 일부 검사 무효, callback 괄호 누락으로 일부 Day/lease script parse 실패. 수정 후 재검사했다. 최초 Day 관측 hook이 부모 fixture의 임시 Main에 연결돼 실제 Day banner를 놓쳤으므로 새 테스트 자체의 Main에 직접 연결했다. 구버전 Day B 실행은 중단하고 최종 A/B를 독립 실행한다.
- Stocking 최초33PASS/13FAIL: 기울어진 상품의 aim/depth/rolling 및 fixture의 낮은 중단 시점, floor Grab 가림. 물리 정렬·속도 기반 PLACE, 안정된 aim 평면과 올바른 시점/가시 ray로 수정. 다음46PASS/4FAIL은 멀리 떨어진 상품을 든 Player를 한 번에 옮겨 기존 break-distance가 발동한 fixture 문제였다. 실제 carry 거리 제한을 바꾸지 않고 operator를 연속 이동하여 최종50PASS.
- 기존13.2 장애물 검사의 마지막15초 좌표 assertion이 실패했다. 실제 로그는5초 x-1.90 /10초 x-5.03으로 기존 탈출 경계를 통과하고15초에는 새 통로를 따라 x-.32,z22.85로 돌아온 정상 이동이었다. 단일 마지막 좌표 대신 **같은 경계를 bump 후 실제로 통과했는지 + 총5m 초과 이동**을 확인하도록 수정(17PASS 재검사). 전면만 허용하던 route assertion도 실제 single-low-deck의 열린 rear를 허용하되 full capsule geometry 검사는 유지했다.
- Drunk rear radius1.05 첫 실험은 Microwave에 닿지 않아 실패했고 실제 shape/contact 측정 후1.2로 조정했다. 13.6 비교 검사의 모든 방향3.125 상한은 새 rear policy와 충돌했다. 전면 상한은 그대로 검사하고 rear는 질량별 상한+전면 방향 assertion으로 대체한다.

### 최종 실행 집계 / Day timeline

기본 **shift_duration_seconds=1200 / Engine.time_scale=1 / fixed60Hz**. 실제 Main Customers/Delivery/Starter Stock 활성. Runner의 종료 안전 한도만75000frames로 확장했다. 독립 복사본/로그 `p137_day_a_final`, `p137_day_b_final`.

|Flow|Drunk 등장/해결|Family 등장/재회|Thief 입장|실제 절도/알림|KING RAT|Result/Day2|
|---|---|---|---|---|---|---|
|A 모두 해결|23:00 /23:12|00:30 /00:42|02:00|02:14 (입장36.55s 후)|04:00|06:00 /22:00|
|B 모두 미해결|23:00 /미해결|00:30 /미해결|02:00|02:14 (입장35.50s 후)|04:00|06:00 /22:00|

A는 등장30초 후 실제 Carry→Exit Drop, Family Carry→부모 근처 Drop/reunion 경로를 자동화했다(위치 배치 허용 fixture). B는 완료 함수/강제삭제/debug spawn 없이 둘 다 미해결 유지. Drunk lease00:15,Family01:45에 scheduler 차단만 해제. 각 actual theft1회와 유효 loot, Day2 reset 포함 A8/B11assert PASS. Thief 탐색을 물리적으로 멈춘13.6 flowG도 lease75분 후 Boss 진행을 유지한다.

원본 import/200초 Main headless 오류·경고0. 창 실행은 **1회**만 사용했다. `visual13_7.gd`를 먼저 headless check-only 검증하고1280×720에서 실제 carry body/Context와 실제 pickup 후 THIEF banner를 렌더했다. Rear z-.4에서 PLACE, 점유된 front 접근에서는 PLACE가 나오지 않음을 확인했다. Banner와 Context rect는 분리. `.godot/p137_visual_rear.png`, `p137_visual_theft.png`. OS mouse/focus 조건은 assertion에 사용하지 않았다. World 선반 표지가 화면 HUD 위에 투영될 수 있는 기존 graybox 시각 한계는 그대로이며 HUD 레이아웃을 재설계하지 않았다.

최종 **121개 headless 스크립트 /4,982 PASS /실패·SCRIPT ERROR·ERROR·WARNING 0 /정상 완료121개**. 기존 Prompt0~13.6 **110개/4,657PASS**, 신규13.7 **11개/325PASS**. 기존 `p136_verified_results.csv`의110개와 대조해 누락0. 중복 없는 최종 `.godot/p137_verified_results.csv` 참조. 창 smoke는 별도1회/1PASS, 원본 import 및 최종 Main200초도 exit0/오류·경고0. HEAD는 `fffee3e` 그대로, 모든 변경 uncommitted.

- 일반 회귀 `p137_regression`:103개. 그 중13.2 마지막좌표 검사1FAIL은 위 원인 분석 후 `p137_drunk_regression`17PASS로 대체 집계했다. 실패 로그는 보존한다.
- 긴 기존 회귀 `p137_extended135`4개(기본Day3+slow-family재현), `p137_extended136`6개(기본Day A~D+Drunk180초2seed) 전부 통과.
- 새 기본Day `p137_day_a_final`8PASS / `p137_day_b_final`11PASS. 새300초 Drunk2seed 및 통제heavy rear `p137_natural`(기존13.6 비교의 실패 행은 이후 일반 회귀28PASS로 교체).
- 최종 shape/실제 front product obstruction/12개 bulk/기존tier는 `p137_final_shape`에서 재검사. Thief entry/실제theft/lease/empty/sparse/fallback는 `p137_final_targeted`, `p137_fallback` 및 전체 Prompt9 62PASS. 일반 회귀 이후의 변경은 blocked alignment 순서와 sideways fit 보존이며 영향받는 shape/shelf를 재검사했다.
- 기존4,660 대비4,657인 이유: 관찰 중 실제 bump마다3assert를 실행하는13.3 observe14→11,13.6 natural71→65/71→74의 경로 차이와 rear방향 assertion3개 추가(25→28). assertion 삭제가 아니다. 고정 검사 계약은 유지하거나 새 정책에 맞는 대체 검증을 위에 명시했다.
- 실행 재현: `tests/run_headless.ps1`를 ScriptBlock으로 호출하여 `-Tests`/`-Tag` 사용. 기본1200초 관찰은 메모리의 `--quit-after` 안전 한도만24000→75000으로 확장. 실제 Day/scheduler/time_scale은 변경하지 않는다. 모든 실행의 복사본과 로그 분리.

### 수동 확인 / Known TODO

자동 검사로 사용자 조작감을 확정하지 않는다. A TV/Microwave rear 충돌, B 다단 chaos/짧은 bump, C anonymous entry, D 실제 theft 알림, E capture/return, F 앞뒤 조준, G 대량 재진열, H 두 event 미해결 Day를 사용자 수동 확인 후 targeted gameplay-qa 대상에 포함한다.

기존11개 유지: NPC Knockdown mesh/collider mismatch; Cart contact repeated damage; Monster/Character visual overlap; Extreme Cart overload; Simple waypoint limitations; KING RAT final contact sound/screen polish; Broom balance manual verification; Checkout PAY usability; Full20-minute pacing; Delivery Auto Sort/logistics assistance(Future만); Drunk final animation/audio polish. 새 Event/Boss/Weapon/Progression/자동진열/Save는 구현하지 않았다.

후속 Codex/Astra 작업은 루트 AGENTS.md → 이 문서 → 관련 Skill 순으로 읽고 현재 단계와 범위를 확인한다.

## Prompt 13.6 — Shelf Tier Targeting / Drunk Impact / Unresolved Event Progression

2026-11-25. 기준 HEAD `5777887` (`feat: prompt 13.5 add crouching`). Project `C:\Users\user\orca\workspaces\ProjectA\develop`, Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. 요청한 세 문제만 수정했다. Crouch/Combat/물리 상품의 기존 동작을 다시 작성하지 않았다. 시작 시 `project.godot`의 Crouch InputEventKey 직렬화 변경이 이미 있었으며 사용자 변경으로 보존했다. Git commit/amend/reset/push 없음. README 조작 변경 없음.

### Shelf 재현: 실제 Starter Stock vs I
- I를 누르기 전 Main Day 1의 실제 starter 상품 131개에서 시작했다. 시리얼은 `Shelves/ZoneSection0_3_cereal`(tier_height 0.55m), 같은 rack의 Bread 하단과 Chips 상단 사이에 있다. Instant Noodles middle도 별도 검사했다.
- **확인한 원인:** Bread 하단의 `tier_clearance=1.2m`가 위에 있는 실제 deck을 고려하지 않아, 하단의 조준 영역이 중단 영역과 겹쳤다. 기존 selector는 fit/occupancy를 통과한 후보 중 ray-front 거리가 짧은 후보를 선택했다. 하단 front z=0.7, 중단 z=0.2이므로 2단을 조준해도 앞에 있는 1단이 승리했다. 실제 실패 거리 lower=1.00975m, middle=1.51463m; 반환 위치는 local y=0.892m의 하단이었다.
- Starter와 I는 같은 AutoStock.top_up factory, ProductDefinition/scene/basis를 쓴다. 실제 starter 시리얼의 scale=(1,1,1), rotation≈(0,-PI,0), freeze=false, sleeping=true, 별도 stocking metadata/exception 없음. **상품 자체의 다른 숨은 상태는 발견하지 못했다.** 차이는 starter 42%와 I full fill의 점유 분포였다. 처음 I 비교는 다른 x 위치에서 성공했으나, 동일 Player x=0.3125/동일 ray로 고정한 재검사에서는 I 상품도 원하는 지점이 막혀 실패했다. I가 언제나 성공한다는 결론은 내리지 않는다.
- 수정 전 `p136_before_shelf`:20PASS/2FAIL, 동일 ray 비교 `p136_same_ray`:14PASS/8FAIL. 실제 Starter Stock cereal wrong-tier 문제를 확인했다. 기존 13.5 Instant Noodles fixture는 하단 Can clearance=0.5m인 구조여서 이 겹침을 잡지 못했다.

### Tier targeting 수정 / 물리 보존
- `opening_clearance()`가 같은 rack의 다음 deck까지 높이에서 실제 deck 두께0.14m를 제외한다. `aim_region()`으로 **상품 적합성/점유와 독립적으로 조준 tier를 먼저 확정**한다. 그 tier가 막혀도 다른 tier로 fallback하지 않는다.
- 선택한 tier 안에서 조준 x에 가까운 위치부터 좌우0.35m 간격의 후보를 검사한다. 실제 shape/basis, opening/depth/width, reach, World LOS, capacity, endpoint collision을 모두 유지한다. 후보가 없으면 PLACE 불가이고 기존 free Drop은 가능하다. 정렬/이동은 기존 angular velocity와 carry spring/current-body shape sweep으로 진행하며 위치를 순간 설정하지 않는다.
- actual starter cereal 반환 local(0.3125,1.425,0.065), noodles(0.3125,1.315,0.04). I full stock에서는 점유를 피해 같은 middle의 x=0.6625로 반환. 동일 상품 반복3회, 동일종류 신규 상품, crouched/standing, 전체 opening 차단 시 wrong-tier 금지 확인.
- `prompt13_6_shelf`:34PASS. 기존 `prompt13_5_shelf`의 단일 occupied-point assertion만 새 요구에 맞게 변경했다: 전체 tier 거부 대신 **동일 tier의 충돌 없는 대체 위치 또는 거부**를 검사한다. 단순 약화가 아니라 새13.6의 전체 opening 차단/다른 tier 금지 검사로 보완했다. 그 외 기존 assertion은 유지했다. `p136_tiers_first`의 이전 assertion 실패 로그 보존, 수정 후18PASS.

### Drunk impact root cause / 수정
- 1단 shelf도 실제 collision은 인식됐다. 낮고 깊은 deck이 Drunk capsule과 상품의 직접 접촉을 가리고, 기존 Shelf contact jolt는 Drunk에서 상품 쪽으로(대개 선반 안쪽/Back 쪽) impulse2.5를 전달했다. 여러 방향의 실제 접촉 normal/point/speed를 기록하여 확인했다. 단순히 모든 상품의 힘을 키우지 않았다.
- **실제 단일 low deck collision에만** contact point 반경1.25m 내 그 shelf StockZone의 실제 상품을 대상으로 outward normal0.75 + lateral tangent0.65 + vertical0.12 방향으로 impulse를 준다. 속도 비례, 배율 상한1.25, 최대3.125, 작은 torque lever0.025m. 같은 위치에 상단 deck이 있으면 기존 multi-tier 반응 그대로. 실제 contact가 없거나 incoming speed<0.45이면 새로운 jolt 없음. held/sold/broken 상품 제외, mass 기반 response 유지.
- 기존 `.35s` 지속 충돌 감지 / `.6s` tangent escape / `1.3s` cooldown / `5s` 같은 shelf 회피, ProductRecovery/watchdog, Carry/Cart/Spill은 변경하지 않았다. position 변경/상품 삭제/강제 파괴/낙하 개수 보장 없음.

### Drunk 비교 관찰
실제 rack 3종 × seed136/236/336의 전면 좌우·후면 진입, 각6초. 동일 상품3개, 실제 settle/physics, 접촉 전 속도 약1.8m/s. 아래 이동은 >0.15m, 낙하는 y<0.5m이며 강제 성공 기준이 아닌 측정값이다.

| 구조/조건 | 접촉 횟수 전→후 | 평균/최대 접촉 초 전→후 | 이동 전→후 | 낙하 전→후 | peak 상품 속도 전→후 |
| --- | --- | --- | --- | --- | --- |
| 다단 Can /136 | 1→1 | 0.433/0.433 동일 | 2→2 | 0→0 | 2.500→2.500 |
| 다단 Can /236 | 1→1 | 0.433/0.433 동일 | 3→3 | 0→0 | 2.515→2.515 |
| 다단 Can /336 | 2→2 | 0.425/0.433 동일 | 0→0 | 0→0 | 0.047→0.047 |
| low Can /136 | 2→2 | 0.317/0.433 동일 | 2→1 | 0→0 | 2.501→2.819 |
| low Can /236 | 1→1 | 0.433/0.433 동일 | 3→2 | 0→0 | 2.478→3.108 |
| low Can /336 | 1→1 | 0.433/0.433 동일 | 3→3 | 0→2 | 2.494→3.298 |
| low TV 10kg /136 | 2→2 | 0.317/0.433 동일 | 0→0 | 0→0 | 0.130→0.200 |

- Recessed middle에만 상품을 놓은 비교는 하단 deck에 몸이 부딪혀 상단 상품 이동0/낙하0으로 전후 동일했다. 충돌하지 않은 위층을 임의로 흔들지 않았다. low 전면의 움직인 개수가 줄기도 한다: 넓은 기존 반경 대신 실제 접촉 근처만 흔들기 때문이다. 모든 충돌에서 낙하가 늘었다고 주장하지 않는다.
- **Starter Stock 실제 자유 이동180초 ×2 seed**:

| seed | 방문 zone | shelf contacts | 평균/최대 접촉 초 | 이동 전→후 | 낙하 전→후 | 파괴 전→후 | 이동거리 / shelf passes |
| --- | --- | --- | --- | --- | --- | --- | --- |
|136|4|25→25|0.395/0.433 동일|6→7|3→4|0→0|263.40m /16|
|236|5|39→39|0.413/0.533 동일|12→17|5→7|0→0|262.42m /19|

- 합계 이동18→24, 낙하8→11. 장기 shelf rubbing 재도입 없이 접촉 방향에 따른 물리적 혼란 가능성이 증가했다. 로그 `p136_before_directions`, `p136_drunk_final`, `p136_before_long`.
- 처음 direction-only impulse2.5 조정은 controlled fall 증가가 없었다. 이를 숨기지 않고 low 전용1.25 상한을 검증했다. 신규180초 fixture의 기존30초용 “마지막 위치가 중앙 밖”/“모든 wall bump는 shelf avoidance 생성” 조건은 각각 **전체 zone 방문 이력**/실제 collider가Shelf일 때만회피 검증으로 수정했다. 외벽 접촉과 중앙 재방문은 정체가 아니다. 원본13.3 assertion은 바꾸지 않았다. 실패 로그 보존 후 두 seed71PASS씩 확인.

### Event 실패 정확 재현 / 13.5 누락
- 수정 전 **새 Main 기본1200초, Engine.time_scale=1, fixed60Hz**, Starter Stock/Customers/Delivery 활성. Debug spawn·completion 없이 Drunk와 Lost Child 모두 미해결로 뒀다. Drunk23:00→lease00:15→LostChild00:30까지 진행했으나02:00/04:00에도 `exclusive=1`, owner=`family:1`, blocked=`exclusive_event`, child.reunited=false. Thief/Boss 시간 조건은 충족했지만 spawn attempt가 없었다.06:00까지 두 후속 Event 없음. `p136_before_day`5PASS/1FAIL로 **사용자 조건을 실제 재현했다**.
- 13.5 A/B/C는 모두 Lost Child를 재회시켰다. 재회 이후 느린 퇴장과 **재회 자체를 하지 않는 상태**는 다르다. 기존 Drunk 전용 유예와 재회 예외만으로는 미해결 Family가 영구 독점했다.

### Common Event Blocking Policy
- Day1 Drunk/LostChild/Thief를 같은 weak-reference lease 경로로 관리한다. 각각 **75 game minutes(기본 Day187.5 real/simulation seconds)**의 독점 해결 기회. 해결되거나 배우가 실제 exit/free되면 차단 종료. 미해결로 만료하면 scheduler blocking만1회 해제한다.
- World state는 그대로: 취객/미아/부모/도둑이 자동 삭제·성공·재회·체포되지 않는다. removed/found/caught/reward/loss를 lease가 변경하지 않는다. 늦은 실제 Exit/Drop/reunion은 원래 lifecycle을 실행한다. `_drunk_slots`는 기존 테스트/관찰 호환을 위한 동일 record의 view이며 별도 blocker가 아니다.
- 기존23:00/00:30/02:00/04:00 일정, 최소12real-second spacing, banner gate, spawn validity, 종류별/일별 제한, 성공 시에만 cursor/quota 소비,6game-minute spawn retry 유지. unresolved World는 누적될 수 있으나 새 독점 소개는 순서대로 진행한다. Day2의 기존 자유 timeline은 유지하며 Day전환 때 lease/flags/actors를 정리한다.
- diagnostics는 World count와 exclusive count, lease kind/age/resolved/released/blocks, spawn attempts, next/eligibility/blocked reason을 구분한다. 장기 미해결 Thief도 같은 유예로 Boss를 막지 않는다. 기존 늦은 window 우선순위/명시적 SKIPPED_LATE_WINDOW는 변경하지 않았다.

### 기본1200초 Full Day A~D
모든 실행은 Main 실제 scheduler/physics delta1200초, time_scale1,60Hz. Headless fixed-FPS는 wall-clock 실행을 빠르게 할 뿐 Day duration이나 시간 변환을 바꾸지 않는다. Player HP만10000으로 올려 failure 종료를 방지했다. 해결 조건은 출현30초 후 carried actor를 실제 Exit/부모 근처로 통제 배치하고 기존 Drop/Area/reunion을 실행했다. 미해결 조건은 해당 완료 경로를 호출하지 않았다. 자연 Thief 행동/퇴장은 유지했다. 사람의 전체 시점·조작 재현은 아니다.

| Flow | Drunk spawn | 해결/slot | Lost Child spawn | 해결/slot | Thief | KING RAT | Result / Day2 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| A 둘 다 해결 |23:00|Exit23:12|00:30|Reunion00:42|02:00|04:00|06:00 /22:00|
| B Drunk 미해결 |23:00|lease00:15,removed0|00:30|Reunion00:42|02:00|04:00|06:00 /22:00|
| C Family 미해결 |23:00|Exit23:12|00:30|lease01:45,found0|02:00|04:00|06:00 /22:00|
| D 둘 다 미해결 |23:00|lease00:15,removed0|00:30|lease01:45,found0|02:00|04:00|06:00 /22:00|

- A6/B8/C7/D9PASS, errors0 (`p136_day_ab`, `p136_day_cd`). 미해결 배우가05:00에도 실제로 존재하며 가짜 완료0임을 검사했다. 최종 low-shelf impulse까지 반영한 `p136_final_days` 재실행도 동일 시각/30PASS/오류0으로 완료했다.
- 추가 E/F/G는 허용된120초 controlledDay. E 실제Cart support로 취객 주차+미아 미해결→Thief/Boss→실제 늦은 Exit/reunion 각각1회. F 재회 후 parent physics 정지로 퇴장 지연→후속 진행. G 실제 자동Thief의 이동만 정지시켜 미해결 유지→lease1회만료→Boss. 각각 자동4종1회, spacing>=12초, Result/Day2 cleanup 검사. 별도75분 경계 검사도 추가했다. `p136_expanded`27PASS에서 경계3검사를 추가한 최종본은 전체 회귀에 포함.

- E/F/G 모두 자동 spawn 시각23:00/00:30/02:00/04:00, Result06:00. G의 미해결 Thief lease는03:15에 반환됐다. 최종 p136_regression_prompt13_6_event_leases.log30PASS. E의 늦은 실제 Exit/reunion은 각각1회 집계됐고 parked Cart support도 실제로 확인했다.

### 최종 자동 검사 / 실패 이력
- 최종 **110개 스크립트 / 4,660 PASS / 실패·엔진 오류·경고0 / 정상 완료110개**. Prompt0~13.5 기존101개4,399PASS + 신규9개261PASS. `.godot/p136_verified_results.csv`에 중복 없이 집계했다. 원본 import 및 Main200초 headless도 exit0/오류·경고0. window 실행0회, OS mouse/focus 판정 없음.
- 일반 회귀 `p136_regression_results.csv`:100개4,469PASS. 긴 추가 검사 `p136_extended_results.csv`:기존13.5 기본Day3개/slow-family재현1개 + 신규180초Drunk2개, 총6개161PASS. 최종 기본1200초 A~D `p136_final_days_results.csv`:4개30PASS. 각 실행은 `.godot/headless_<tag>`와 독립 로그를 사용했다. 기본 Day duration/time_scale 변경 없음.
- Shelf 신규34, Drunk 비교25, Drunk180초71+71, 공통lease/E~G30, Day A/B/C/D6+8+7+9PASS. 이전 Shelf/stock/wrong-stock/size/occupancy, Crouch/clearance/low recovery, Drunk bump/Carry/Cart/Spill, Family collision/reunion, Thief, KING RAT Cart/phase/held weapon, Checkout/Economy/Result/Day2 회귀 통과.
- 원본 테스트 runner/기존 검사 목록은 유지했다. 정책 충돌로 변경한 기존 assertion은 위에 설명한13.5 occupied-point1개이며, 대체검증까지 통과했다. 수정 전 실제 실패와 신규 fixture 조건 오류를 모두 위에 기록했고 삭제하지 않았다. `.godot/p136_*` 로그 보존. 실제 기본 Main에서 고객결제를 수행하지 않아 생긴 `UNPAID LOSS`는 기존 patience 정책의 정상 결과로, 엔진 오류나 새 recovery 경제 손실이 아니다.
- 재현/실행 예: `tests/run_headless.ps1` 내용을 ScriptBlock으로 호출해 `-Tag p136_regression` 실행. 기본1200초 검사는 runner의 프로세스 안전 한도 `--quit-after 24000`만 메모리에서75000으로 확장하고 `-Tests`에 위 Day 스크립트를 명시했다. 이는 scheduler/Day 시간 배율 변경이 아니다. 모든 실패·비교 로그는 보존했으며 자동 PASS만으로 사용자 수동 체감 해결을 확정하지 않는다.

### Manual A~H / Known TODO / Readiness
수동 확인은 별도: A I사용전 starter cereal2단 반환, B I상품비교, C recessed 여러각도, D lowDrunk물리체감, E multiDrunk과도반응없음, F 두Event미해결기본Day, G 늦은완료/중복없음, H Crouch하단회수. 자동화는 실제 물리/입력경로와 상태를 검증했지만 사용자 조작체감을 대신하지 않는다.

기존11TODO유지: NPC Knockdown Mesh/Collider mismatch; Cart Contact Repeated Damage; Monster/Character visual overlap; Extreme Cart overload; Simple waypoint limitations; KING RAT final contact sound/screen polish; Broom balance manual verification; Checkout PAY usability; Full20-minute Day pacing; Delivery Auto Sort/logistics assistance; Drunk final animation/audio polish. 기존 Future shelf leaning/휘청 animation과 Delivery QoL은 기록만 유지하며 구현하지 않았다. 이번 세 항목을 TODO로 넘겨 완료 처리하지 않는다.

사용자 수동 확인 뒤 Shelf tier targeting / Drunk low-shelf impact / 두 Event 모두 미해결 Day flow를 targeted gameplay-qa로 감사할 준비 상태인지 최종 검사와 함께 보고한다. 자동 PASS만으로 Foundation Readiness를 READY로 확정하지 않는다.

## Prompt 13.5 — Shelf Accessibility / Crouch / Day Event Progression

2026-11-24. 기준 develop HEAD `c575216` (`fix: prompt 13.4 cart combat exploit`), 시작 working tree clean. Project `C:\Users\user\orca\workspaces\ProjectA\develop`, Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. 요청된 세 항목 구현·자동/회귀 검사 완료. Git commit/amend/reset/push 없음. 자동 검사 최종 집계는 아래에 기록하며 수동 A~G와 targeted audit는 별도다.

### Recessed shelf 재현 / 수정
- 실제 `Shelves/InstantNoodlesShelf`: tier_height=0.55m, 선언 clearance=0.35m. 기존에는 별도 placement/snap이 없고 카메라 앞1.7m 운반 목표 + 보수적인 carry_radius0.18m sphere sweep을 사용했다. 지름0.36m 구형 여유가 좁은 입구를 막았다. 상품 크기0.30×0.18×0.25m는 실제로 들어갈 수 있다.
- 수정 전 실제 물리 회수/반환 검사: shelf-local camera(-0.9375,1.61,1.6), product(-0.9375,1.3365,0.3650), desired z=-0.0598, safe z=0.3650, hold_obstructed=true. 같은 tier 반환 FAIL (`p135_before_prompt13_5_shelf.log`).
- 각 StockShelf가 실제 front plane(하단 z0.7 / recessed upper z0.2)과 tier의 높이 영역을 제공한다. 개구부 ray +2.8m reach + World LOS로 tier를 선택하고, 실제 상품 collision shape를 shelf 좌표계의 bounds로 변환해 내부 위치를 계산한다. 용량, 크기, endpoint occupancy를 검사한다. 기존 current-body→target shape sweep과 carry spring으로 이동한다. 위치/basis 순간 대입, collider 예외, inventory 자동 증가 없음.
- 바닥 회수 후 기울어진 상품은 실제 bounds가 늘어나 다음 deck 아래에 걸릴 수 있다. 현재 자세가 안 맞아도 upright 자세가 실제 공간/크기 검사에 통과하는 경우에만 우선 기존 위치에서 angular velocity(최대3rad/s)로 자세를 바로잡는다. 그 뒤 실제 자세가 들어갈 때 carry로 이동한다. 큰 상품/점유 위치는 여전히 거부하고 기울어진 상태로 억지 삽입하지 않는다.
- 실제로 들어갈 때 `[LMB] PLACE`를 기존 Context Prompt에 표시한다. Drop/LMB 후 실제 settle 판정으로 재고가 된다. wrong stock은 물리 배치 가능하되 해당 shelf 재고로 계산하지 않는다. 기존 상/중/하단, oversized appliance, 점유, capacity 검사 포함.
- 최종 실제 반환 위치 예: local(-0.9375,1.3150,0.0400), hold_obstructed=false. 바닥 회수→자세 복구→같은 Instant Noodles middle tier 진열도 통과했다. 연속 frame 변위를 검사해 position snap을 배제했다.

### Crouch / low reach
- **Left Ctrl hold**. standing camera1.6m/capsule1.8m → crouch camera0.58m/capsule0.85m. 반지름0.35m 유지, 발 위치 유지. 이동 속도5m/s의65%=3.25m/s. Body mesh도 capsule에 맞춰 축소한다. prone/slide/새 movement framework 없음.
- Ctrl release 때 실제 standing capsule query로 위 공간을 검사한다. World/Cart/상품/캐릭터가 막으면 계속 crouched; 공간 확보 뒤 자동 stand. 바닥 허용오차를 제외하고 실제 collision mask를 사용한다. 들고 있는 본인 물체/기존 collision exceptions는 기존 정책대로 제외한다.
- Knockdown이 camera/움직임을 우선 소유한다. 회복 뒤 Ctrl/clearance를 재평가하며 다음 Day에서 stance도 초기화한다.
- 실제 선반 하단 product: standing ray는 deck에 막힘, crouch ray는 Grab 성공, 물리 carry로 외부 회수, stand 후 재진열 성공. 실제 cart 바닥 아래도 약2.65m 조준 거리에서 시야/Grab/물리 회수 성공. 회수 과정의 collider는 제거하지 않았다.
- Crouch 상태 Food/Feed/소화기/Swing/Throw/Cart/Mop 검사 포함. 낮은 카메라에서 Checkout top button이 Counter에 가려지는 것을 확인해, Crouch+operator area에서 SCAN/PAY 바로 아래의 전면 구역만 같은 interaction으로 사용하게 했다. 벽 뒤/반대편/원거리 상호작용 허용 없음. 기존 결제/가격/cooldown/가용성 정책 유지.
- README는 Controls에 `Left Ctrl (Hold) — Crouch` 한 줄만 추가했다.

### Lost Child 이후 progression — 증거와 한계
- **수동 보고를 자동 PASS로 반박하지 않았다.** 수정 전에도 기본1200초 Main(Starter Stock/Customers/Delivery 활성, Engine.time_scale=1,60Hz) 한 실행에서는 Drunk23:00→Family00:30→Thief02:00→Boss04:00→Result06:00이 정상 발생했다. 따라서 사용자 플레이 전체를 정확히 동일하게 재현했다고 주장하지 않는다 (`p135_day_before`).
- 반면 실제 carried-child Drop→reunion 후 parent 이동만 막은 controlled slow-exit fixture에서는 기존 `introduction_event_count()`가 reunited LostChild까지 active entity로 세어 Thief/Boss를 차단했다 (`p135_before_prompt13_5_event_reproduce.log`). **확인된 원인은 gameplay goal completion과 physical family lifetime의 결합**이다. 특정 사용자 세션에서 가족이 실제 어느 장애물에 걸렸는지까지 확정한 것은 아니다.
- 이전13.4 테스트는120초 단축 Day/빈 재고/자동 Customer off에서 생성 직후 reunion 후 자연 퇴장했다. 정상 실제 시간/재고/고객 혼잡과 느린 physical exit를 검증하지 못했다. 그 결과의02:13은 고정 spawn 시각이 아니라 당시 gate 해제 시각이었다. 실제 Thief eligibility는02:00이다.
- 재회 성공(`child.reunited`)은 introduction 독점 count에서 제외한다. 가족 NPC/충돌 예외/exit/성공 count는 기존 lifecycle을 그대로 진행한다. 미해결 가족은 계속 독점한다. Drunk75 game-minute lease는 그대로이고 만료 취객이 다시 blocker로 돌아오지 않는다.
- `intro_states`는 NOT_STARTED/ELIGIBLE/ACTIVE/RESOLVED/FAILED_TO_SPAWN을 구분한다. 실패 시 cursor/quota를 소비하지 않고 기존6game-minute retry를 유지한다. 기존04:00 boss 우선 창에서 미시작 사건을 넘기는 경우에는 SKIPPED_LATE_WINDOW로 명시한다. 실제 미해결 사건/spacing/banner gate를 무조건 무시하지 않는다.
- `introduction_status()`로 clock, 상태, owner, blocked reason, next, last end, minimum spacing, 실패 이유, world/exclusive counts, Thief/Boss eligibility를 조회 가능하다. Thief entrance collision와 Boss spawn gate 원인도 manager가 제공한다. 매 frame 로그는 없고 실제 상태 전환만 기록한다. Day2에서 상태/WeakRef/lease를 초기화한다.
- 실제 entrance collider로 Thief spawn failure→원인 제거→retry 성공, slow reunited family 유지→Thief 자연 퇴장→Boss spawn을 검사했다. 기존12real-second minimum spacing, 1개 소개 이벤트 정책, Debug 입력, Day2 자유 timeline 유지.

### 기본1200초 Day 세 흐름 (수정 후)

모두 Main 실제 Starter Stock/Customer/Delivery/physics 활성, shift_duration=1200, Engine.time_scale=1,60Hz fixed FPS. 시간을 직접 대입/skip하거나 scheduler flag를 완료 처리하지 않는다. 테스트 실행 속도는 렌더링을 생략해 wall-clock20분보다 빠르지만 scheduler delta는 실제1200초다. Player HP만10000으로 올려 생존시키고, 운반 완료는 carried actor를 실제 Exit/부모 위치로 옮긴 뒤 기존 Drop/Area/reunion을 실행한다. 사람의 이동/시점 조작 전체를 자동 재현한 것은 아니다. Thief는 자연 행동/escape로 진행한다.

| Flow | Drunk | Drunk 해결/lease | Family | Reunion/slot 반환 | Thief | Thief exit | KING RAT | Result / Day2 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| A 정상 해결 | 23:00 | Exit23:12 | 00:30 | 00:42 | 02:00 | 02:13 | 04:00 | 06:00 /22:00 |
| B Drunk 미해결 | 23:00 | lease00:15,removed0 | 00:30 | 00:42 | 02:00 | 02:15 | 04:00 | 06:00 /22:00 |
| C Family slow exit | 23:00 | Exit23:12 | 00:30 | 00:42,parent 이동 정지 | 02:00 | 02:18 | 04:00 | 06:00 /22:00 |

- `p135_day_after_results.csv`, `p135_day_variants_results.csv`: 세 실행16PASS/오류0. C는 reunion 뒤 parent physics를 명시적으로 막아 최악의 physical exit 지연을 분리한다. B는 실제 취객이 world에 남고 lease만 한 번 반환되며 fake removed/success 없음.
- 정상 full shift에서도 Player가 Checkout을 수행하지 않으므로 patience unpaid loss 로그가 생긴다. 이는 scheduler 테스트 실패/엔진 오류가 아니며 경제 정책을 변경하지 않았다.

### 검사 이력 / 최종 집계
- 초기 StockShelf relative/day diagnostic next 타입 추론 parse 오류를 명시 타입으로 수정. `p135_shelf_first`/`p135_fix_first`의 cascade 오류와 timeout은 PASS가 아니다.
- 초기 slow-family fixture는 방금 생성한 아직 활성 Thief를 해결하지 않고 Boss를 요구하여 실패했다. 실제 empty-stock thief의 exit route를30초 기다린 뒤 다음 단계로 진행하도록 fixture를 수정했다. 활성 사건을 bypass하도록 gameplay gate를 약화하지 않았다.
- 낮은 cart ray 첫 조건2.1m에서는 cart floor가 실제 LOS를 막았다.2.65m에서 낮은 시야로 접근/추출을 검증했다. Crouch Checkout은 실제 Counter 가림 문제를 전면 interaction으로 수정했다. Mop fixture의 typed Array 오류는 AccidentManager 정적 타입으로 수정했다. floor product 기울어짐으로 인한 restock 실패는 물리 자세 복구로 해결했다. 모든 초기 실패 로그는 `.godot/p135_*`에 보존한다.
- 최종 **101개 실행 / 4,399 PASS / 실패·엔진 오류·경고0 / 정상 완료101개**. 기존 Prompt0~13.4의92개4,296PASS + 신규9개103PASS. 전체 `p135_regression_results.csv`의96개와 자세 복구 최종 변경의 영향11개 재검사 `p135_final_affected_results.csv`, 기본 Day3개 결과를 합쳐 중복 없이 최신 성공 검사를 선택한 `.godot/p135_verified_results.csv` 참조. 전체 첫 실행에는 수정 전 새 crouch restock 실패1개가 포함되었으며 삭제하지 않고 최종20PASS로 대체 집계했다. 기존 assertion/테스트 목록/runner는 변경하지 않았다.
- 원본 import/check-only 통과. 원본 Main200초 headless exit0 / SCRIPT ERROR·ERROR·WARNING0 (`p135_main_final.log`). window-mode는 `visual13_5.gd` 사전검사 후 한 번 실행(exit0);1280×720 low shelf camera / recessed opening과 Context/Clock/Economy의 실제 렌더링 확인. 이 visual fixture의 Context 문구는 layout 확인용으로 지정했으며 기능 성공은 별도 실제 ray/input/physics headless 검사로 판정했다. OS mouse/focus를 성공 기준으로 사용하지 않았다.

### 수동 A~G / Known TODO
수동 확인 필요: A Instant Noodles2층 꺼냄→반환, B 일반/상/중/하단·큰 상품/점유 공간 거부, C 선반/Cart 아래 상품 Crouch 회수, D 낮은 천장 아래 Ctrl release→외부 stand, E Crouch Grab/Throw/Tool/Weapon/Checkout, F 기본 Day에서 Drunk/Family 해결 후 Thief/Boss, G 종료 event banner/active 상태. 자동 검사는 실제 체감과 사용자의 특정 재현 상태를 완전히 대체하지 않는다.

기존11개 유지: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Monster/Character visual overlap, Extreme Cart overload, Simple waypoint limitations, KING RAT final contact sound/screen polish, Broom balance manual verification, Checkout PAY usability, Full20-minute pacing, Delivery Auto Sort/logistics assistance, Drunk final animation/audio polish. Shelf Accessibility/Crouch는 구현/검사 대상으로 처리했으며 미래 TODO로 넘기지 않았다. 새 Event/Weapon/Boss/Progression/prone/auto stocking/최종 연출은 구현하지 않았다.

수동 확인이 정상이라면 gameplay-qa에서 Shelf accessibility / Crouch recovery / Event progression을 targeted audit하여 Foundation Readiness를 다시 판단한다.

## Prompt 13.4 — Cart Combat / Event Progression / Family Collision Safety

2026-11-23. 기준 HEAD `85b2420` (develop), 시작 working tree clean. 요청된 세 QA 문제만 수정. Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`, Project `C:\Users\user\orca\workspaces\ProjectA\develop`. Git commit/amend/reset/push 없음. 구현·자동/회귀 검사 완료. 수동 A~G와 targeted re-audit 대기.

### QA-M133-COMBAT-001 — 재현 / 원인 / 수정
- 실제 Main의 Cart `(0,0.02,20)`, Rat `(0,0.01,14)`, Player cart deck. Player 실제 physics/gravity 활성, 입력 없음, 90초 관찰을 위해 HP만10000으로 높였다. 수정 전30/60/90초 모두 Rat `(0.3253,0.00043,15.0445)`, 수평거리4.966m, Telegraph0/Charge0/피해0. PURSUIT/REPOSITION 각각66회 진입, 비활동 재평가59회, 최대 무위협90초. `.godot/p134_before_prompt13_4_cart.log`.
- Target 자체는 유효했고 거리도 이미 horizontal이었다. `clear_combat_lane()`이 Player에서0.8m 앞까지 radius0.63 boss sweep의 통과를 요구했다. Cart 내부 Player는 그 끝점이 Cart 벽과 겹쳐 계속 lane=false. 기존 고정 aisle planner는 도달 불가능한 내부 목표 대신 z15 주변을 고르고, lateral/repath가 같은 판단을 반복했다. 이동량 watchdog은 왕복을 정상 진행으로 봤고,1.5초 inactivity도 동일한 불가능 조건만 재검사했다.
- 카트 위 Player를 판별할 때 cart-local 발 위치와 실제 아래 방향 support ray를 함께 검사한다. 실제로 지지하는 Cart만 **공격 계획 검사**에서 제외해 돌진 대상으로 허용한다. World/다른 Cart는 그대로 swept obstruction이며, 일반 이동 경로에서는 해당 Cart도 계속 장애물이다. 물리 mask/pair exception/move_and_slide는 변경하지 않았다. 공중에 떠 있거나 카트 뒤 바닥의 Player는 rider로 취급하지 않는다.
- 첫 수정은20회 Charge를 만들었지만 카트 벽이 보스 몸을 막아 탑승자 피해가 여전히0이었다(`p134_first`). 따라서 실제 Charge slide collision이 Cart를 때린 순간에만, 그 Cart가 발을 지지하고 LOS가 열린 Player에게 기존 `_charge_hit`을 전달한다. 기존30HP/Knockdown/Push/attack-instance당1회 중복 방지를 재사용한다. 일반 Contact 범위·10HP·cooldown 확대 없음. 카트 근처에 있다는 이유로 피해를 주지 않으며 새로운 공격 종류는 없다.
- Cart 이동은 기존60×delta collision impulse만 사용한다. 위치 대입/순간이동/Cart 충돌 해제/강제 displacement 없음. 기존1.5초 combat inactivity 재평가에서는 hold/lane뿐 아니라 path cache/detour도 비워 현재 목표로 다시 판단한다. cooldown/reaction/Telegraph는 기존 제외 규칙 유지.

| 수정 후 관찰 | Telegraph | Charge | 누적 HP 피해 | 최대 무위협 구간 | Cart 변위 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 30초 | 7 | 7 | 210 | 3.85초 | 1.05m |
| 60초 | 14 | 14 | 420 | 3.85초 | 2.10m |
| 90초 | 20 | 20 | 600 | 3.85초 | 3.00m |

- 상태 순환은 TELEGRAPH→CHARGE→CHARGE_RECOVERY→HOLD, 각20회. 최대 무위협3.85초는 정상 charge cooldown 대기를 포함한다. 경로 재평가 강제복구0회. 실제 지지 중 피해, 연속 위치 변화, 이동 Cart, World wall/두 번째 Cart 차단, 바닥 Player behind-cart와 공중 Player 제외 검사 포함. 위 수치는 고정60FPS fixture 결과이며 임의 적재/전복/geometry 조합 전체를 보장하지 않는다.
- APPROACH 피격 intent 유지, TELEGRAPH 동일 instance/timer, CHARGE 피격 interrupt, Held Weapon shield 방지, close1.243m/contact/hold-ground 규칙은 수정하지 않았다.

### QA-M133-EVENT-001 — 스케줄링과 실제 해결 분리
- 이전 `_tick_introduction()`은 `active_event_count()>0`이면 무조건 종료했다. Drunk entity가 남아 있으면 늦은 Boss 분기까지 진입할 수 없었다. 수정 전120초 단축 Day 실제 진행:23:00 Drunk만 등장,06:00 Result까지 Family/Thief/Boss 없음. `.godot/p134_before_lifecycle_prompt13_4_events.log`.
- Day1 Drunk exclusive lease는 등장 후 **게임 시간75분** (`drunk_exclusive_hours=1.25`). 기본20분 shift에서 실제187.5초. Debug 생성도 같은 유예 시간을 가진다. 그동안 기존 단일 소개 정책을 유지한다.
- 만료 뒤 Drunk는 world/event count에는 남고 introduction scheduler의 독점 count에서만 빠진다. Physics/Carry/Cart/Spill/Exit 그대로. removed/success/경제 보상 증가 없음. 기존12초 real minimum spacing, banner gap, 다른 활성 사건 제한은 유지한다. Day2 기존 자유 timeline은 그대로이며 다음 Day에서 lease/counter를 초기화한다.
- 최초 문구: **`취객을 직접 들거나 카트로 출구까지 옮기세요.`** 기존3초 첫 안내/반복 제목만 정책 재사용.
- 일반 방치와 Cart에 실제로 지지시켜 주차한 조건을 각각120초 Day로 실행했다. 둘 다 Drunk23:00→slot release00:15→Family00:30→Thief02:13→Boss04:00→06:00 종료/실제122초 Result. removed0 유지. Family는 생성 후 실제 reunion을 성공시키고 자연 퇴장시키며, Thief는 기존 동작으로 진행했다. **모든 후속 사건까지 일부러 미해결로 둔 시험은 아니다.** 미해결 Drunk만의 차단 효과를 분리했다.
- 만료 전 독점 유지, 만료 후 살아 있는 actor, 한 번만 release, 실제 늦은 Exit 후 removed1, Day2 lease 초기화 검사 포함. 새 사건을 몰아서 생성하거나 취객을 자동 성공/삭제하지 않는다.

### QA-M133-AI-001 — 물리 RID 수명주기
- 첫 reunion 후 한 Customer 생성만으로는 오류가 없었다. 재회 중 Customer spawn→먼저 free→새 spawn을 반복하자 기존 `_ignore_pair().get_collision_exceptions()`에서 `Parameter "body" is null`30회 재현. `.godot/p134_before_lifecycle_prompt13_4_family.log`.
- 원인은 신규 Customer의 존재 자체가 아니라 **먼저 삭제된 Customer의 RID가 생존 Family의 예외 목록에 잔류**한 것. weakref 목록은 있었지만 family가 퇴장할 때만 정리했고 Customer의 먼저 퇴장은 처리하지 않았다.
- 각 참여 body의 `tree_exiting`에서 RID가 살아 있을 때 양방향 예외를 제거한다. node validity/inside-tree/ready/queued-for-deletion 검사 추가. 신규 Customer는 ready 신호에서 적용하여 `add_child` 반환 전 및 첫 movement tick의 기존 양방향 제외를 유지한다. ready callback은 weakref로 전달하고 실행 시 생존/삭제 예약 상태를 다시 확인한다. 다른 시스템이 이미 설치한 예외는 소유하지 않는 기존 정책을 유지한다.
- 최초 다음-frame defer 구현은 기존 Prompt6.1의 즉시 양방향 검사1개를 깨뜨렸다. assertion을 약화하지 않고 ready 신호 시점으로 수정했다. 반복3가족/18Customer 생성·삭제, 실제 reunion/퇴장, 모든 tracked reference 유효, 엔진 exception 조회에 stale/null 없음, 최종 empty 확인. 추가로 가족 한 명의 외부 queue_free와 동시 Customer 생성도 검사했다. 해제된 객체를 typed 변수/인자로 변환하기 전에 validity를 확인하여 남은 가족과 pair를 안전하게 정리한다.

### 검사 / 문서 / 수동 확인
- 신규5개: `prompt13_4_cart`, `prompt13_4_boundaries`, `prompt13_4_events`, `prompt13_4_family`, `prompt13_4_slots`. 기존 `run_headless.ps1`의 OS 독립 test copy/실제 물리·입력 방식을 유지했다. runner나 기존 assertion 변경 없음.
- 초기 실행 인자의 중복 `.gd`, 존재하지 않는 `prompt12_7_smoke` 이름을 실제 phase/sources/held/lifecycle로 바로잡았다. 신규 cart 계측의 inferred `last_hp` parse error는 float 타입 명시로 수정. 이 실행을 PASS로 집계하지 않는다. `p134_before*`, `p134_first*`, `p134_second*`, `p134_expanded*`, `p134_family_final*` 실패 로그 보존.
- 최종 **92개 실행 / 4,296 PASS / 실패·엔진 오류·경고0 / 정상 완료92개**. 기존 Prompt0~13.3의87개와 신규5개(171 PASS). 전체 `p134_all_results.csv` 실행 후 Family 최종 변경의 영향4개를 `p134_lifecycle_final_results.csv`로 재검사했다. 중복 없이 최종 로그를 선택한 `.godot/p134_verified_results.csv` 참조. 최초 전체 실행의6.1 timing 실패1개는 원본 로그에 보존하며 최종35 PASS로 복구했다. 기존 assertion/테스트 목록을 삭제하거나 완화하지 않았다.
- 원본 import/check-only exit0, 최종 Main200초 headless exit0 / SCRIPT ERROR·ERROR·WARNING0 (`p134_import.log`, `p134_visual_parse.log`, `p134_main_final.log`). 창 smoke도 exit0/오류·경고0 (`p134_visual.log`). 창 smoke는 `visual13_4.gd` 사전 parse 확인 뒤 **한 번** 실행했다. 1280×720/1920×1080 실제 screenshot에서 취객 Goal 문구·Clock/Economy·Context Throw 분리 확인. OS mouse/focus는 판정에 사용하지 않았다. 실제 UI smoke와 사람이 조작한 수동 테스트를 구분한다.
- README는 미해결 취객 유예 및 Cart 탑승자도 돌진 충격을 받는 플레이 규칙만 갱신했다. 새 Event/Weapon/Boss/Progression, res:// 경로 및 project.godot 변경 없음. 최종 git diff --check 통과, HEAD85b2420 유지, 수정6파일+신규검사/시각fixture6파일(각uid 포함) 모두 uncommitted/unstaged.
- 수동 A~G는 사용자 확인 필요: A Cart 내부 정지 전투, B Cart 주변 물리 전투, C 취객 방치, D Cart 주차, E 늦은 Exit 해결, F 안내 이해, G Family 재회 중 Customer spawn. 자동 검사로 손맛/최종 Foundation Readiness를 확정하지 않는다.

### 남은 Known TODO / 다음 판단
기존11개 유지: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Monster/Character visual overlap, Extreme Cart overload, Simple waypoint limitations, KING RAT contact sound/screen polish, Broom balance manual verification, Checkout PAY usability, Full20-minute pacing, Delivery Auto Sort/logistics assistance, Drunk final animation/audio polish. 이번 수정은 카트 탑승 목표와 물리 lifecycle/Day1 독점 슬롯을 좁게 개선했으며 Full Navigation/영구 경제/자동 물류/최종 연출을 구현하지 않았다.
수동 확인이 정상이라면 gameplay-qa에서 세 P1/P3 문제를 targeted re-audit하고 Foundation Readiness를 다시 판단한다.

## Prompt 13.3 — Drunk Collision / KING RAT Guidance

2026-11-22. 구현 및 headless 자동 검사 완료. 최종 창 렌더링 확인은 아래 이유로 미완료. 시작 시 이전 사용자 요청의 Godot 경로 변경 두 문서가 modified 상태였으며 보존했다. 현재 Project `C:\Users\user\orca\workspaces\ProjectA\develop`, Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. res:// 및 project.godot 변경 없음.

### 원인 / 충돌 반응
- 13.2 경로는 Shelf 접촉 때 상품 충격만 처리하고 목표/waypoint를 계속 유지했다. 2초 heading variation과5초 progress watchdog 사이에서 같은 Shelf 방향으로 입력이 반복됐다. 실제 Main starter131개/seed132/30초 수정 전: 접촉4구간 평균0.7625초/최대1.0167초, 선반 body_entered6회, 상품9개 이동·9개 낙하. 보고된 수 초 접촉 전부를 재현했다고 주장하지 않으며 동일 seed에서 약1초 비빔과 동일 목표 유지 trace를 확인했다. `.godot/p133_before.log`에 direction/normal/target distance/wobble/waypoint/recovery 기록.
- 실제 PhysicsDirectBodyState의 StaticBody3D 측면 접촉만 검사한다. 바닥 normal은 제외, Product와Cart는 기존 전용 복구 유지. 충돌면으로 입력하고 이탈 진행이 없는0.35초 지속 접촉 시 route를 포기한다. 한 frame 접촉은 정상 허용한다.
- normal outward0.8 + incoming의 tangent0.6, 기존 swept path가 막힌 경우 반대 tangent, 둘 다 막히면 normal. 0.6초 동안 최대1.5m/s steering만 사용(약0.9m). teleport/position correction/몇m 후퇴 없음. 방향 고정과1.3초 cooldown으로 빠른 좌우 교체 방지. 접촉 Shelf는5초 재선택 제외, 이후 기존 recent5racks/zone 정책으로 새 목표 선택.
- 짧은 이탈 동안 generic watchdog 측정을 잠시 중지한다. 0.6초 이탈이0.15m 미만이면 short bump를6초 쉬게 하여 기존5초 watchdog이 개입할 시간을 준다. Carry 즉시 bump 취소, Cart cargo/Spill Knockdown/Fire 우선. 기존 product collision callback 및 mass/impulse/break 조건은 변경하지 않았다. 새 직접 상품 낙하·파괴 로직 없음.

### 관찰 / 안내
- 수정 후 동일30초: MAIN/EAST_FRONT2구역, 선반 앞3곳, shelf body_entered6회/접촉4구간, 평균0.4042초/최대0.4333초,44.62m 이동, 상품1개0.3m 이상 이동/낙하0, 국소 정체0초. bump3회/target 변경8회/watchdog0회. 상품 피해를 보장하지 않으며 짧은 접촉으로 chaos 양은 줄었다. 실제 처리 필요성은 수동A~C 확인 대상.
- 최초 KING RAT: `KING RAT / 상품을 집어 던져 쥐를 공격하세요.` 기존3초 비정지 EventBanner와 session seen 사용. Debug R도 최초 encounter로 취급. 두 번째 및Day2는 제목만. 새 저장/튜토리얼 상태/중복UI 없음.
- Held Product에 기존 context mouse action `[RMB] THROW` 추가. Food의F Eat/E Feed 우선순위와 최대2줄 유지. Weapon Swing/Tool Spray/실제Throw 입력 유지. 배너와 HUD rect는1280×720/1920×1080에서 검사한다.

### 테스트 방식 / 이력
- 사용자 지시에 따라 자동 검사는 headless, 최종 창 smoke만1회. 별도 `.godot/headless_<tag>` copy에서 `Input.mouse_mode`를 test-only static 상태로 치환, OS focus 호출/스크린샷만 제외한다. 합성 MouseMotion은 viewport 로컬 좌표로 push_input하여 dummy OS window의20배 좌표 scaling을 피한다. Input.parse_input_event/물리/이동/피해/경제/기존 assertions는 그대로. 원본 gameplay 입력 코드는 변경하지 않는다. `tests/run_headless.ps1`로 재현 가능하며 시각 렌더링은 별도 보고한다.
- 신규 안내 fixture의 잘못된 Debug action을 실제 `spawn_king_rat`로 수정했다. 이어서 기존0.5초 inter-banner gap을 기다리지 않은 repeat assertion을 대기 후 검사하도록 수정. 초기 로그 보존(`p133_new_*`, `p133_corrected_*`).
- 이전13.2 실제 벽 검사는5초 watchdog만 기대했으나 새0.35초 bump가 먼저 탈출했다. 짧은 복구 또는watchdog을 허용하고 실제 벽 우회 displacement 검증은 유지했다. generic watchdog 개별검사는 유지. Food prompt 검사는 새Throw 줄을 포함해 정확히 검사한다.
- 최종 **87개 실행 / 4,125 PASS / 실패·엔진오류·경고0 / 정상 완료 확인**. 기존Prompt0~13.2 회귀와 신규3개 및 추가11.8 관찰 포함. 신규는 observation14/priority7/guidance20=41 PASS. `.godot/p133_all_results.csv`에 중복 없는 최종 선택 로그 기록.
- 첫 전체 실행에서 Prompt5 강한 파손2항목 실패: 새 bump 조기 return 때문에 `_incoming_speed`가 이전 저속으로 남는 실제 회귀였다. 속도 측정을 모든 반응 분기보다 앞으로 이동하여 실제 강한 충돌/1회500달러/중복 방지 복구. Prompt7.3 작은 시선1항목 실패는 headless 가상 OS 창의 좌표 scaling 문제였다. 테스트 MouseMotion을 viewport 로컬좌표로 전달하도록 모의 입력기만 수정했다. 원본 시점 코드는 변경 없음. 최초 `p133_suite_prompt5_smoke.log`, `p133_suite_prompt7_3_smoke.log` 보존.
- 영향받는12개 스크립트 최종 재검사 전부 통과(`p133_final_results.csv`). 기존 종료 표식 없는32개 스크립트에는 테스트 복사본의 명시적 quit 직전 완료 표식만 추가해 재확인했다(`p133_completion_results.csv`). timeout 종료를 정상 완료로 집계하지 않는다.
- 실제 Can/TV 충돌 최대 수평속도3.134/0.683m/s로 질량 차이 유지. 기존 Carry/Cart Exit, Spill Knockdown, ProductRecovery, generic watchdog, Day1/Day2, 이벤트, Boss phase/contact/stuck, 무기 회귀 통과.
- 원본 프로젝트 Import exit0, Main headless fixed60FPS 12,000frame=200초 exit0 / SCRIPT ERROR·ERROR·WARNING0. 로그 `.godot/p133_final_import.log`, `.godot/p133_main.log`.
- **최종 창 smoke 1회는 시각 fixture `visual13_3.gd`의 main 변수 타입 추론 Parse Error로 실행 초기에 중단(exit1)**. Node 타입 명시 후 `--headless --check-only --script res://tests/visual13_3.gd` exit0/오류0 확인. 사용자 창1회 제한을 지켜 재실행하지 않았다. 따라서 이번 실제 screenshot/시각 렌더링 PASS는 주장하지 않는다. `.godot/p133_visual.log`, `.godot/p133_visual_parse.log`. 자동1280×720/1920×1080 Control rect/문구 배치 검사는 통과했으며 실제 렌더링은 수동F~H와 함께 확인해야 한다.
- Main 자체 오류와 시각 fixture 최초 오류를 구분한다. 수정된 시각 검증 파일은 다음 사용자가 필요할 때 실행 가능하며, 이번 작업에서 추가 창은 열지 않았다. Git diff --check 통과, gameplay의 res:// 및 project.godot 변경 없음, 모든 변경 uncommitted/unstaged, commit/amend/reset/push 없음.

### Known / Future
기존11개 TODO 유지: NPC Knockdown mesh/collider, Cart repeated damage, Monster/Character overlap, extreme cart overload, simple waypoint, KING RAT sound/screen polish, Broom balance, Checkout PAY, full20-minute pacing, Delivery Auto Sort/logistics assistance, Drunk animation/audio. 자동 정렬/teleport는 구현하지 않는다.
Future Drunk Animation: 실제 character animation 적용 시 선반에 기대기 → 잠깐 엎어지기 → 휘청거리며 다시 이동 검토. 이번 Graybox는 짧은 충돌+방향 변경만 사용.
수동A~H: Shelf 짧은 충돌/여러매대/상품chaos/Spill/Cart Exit/최초Boss안내/HeldThrow/재등장compact. 사람 손맛 검사는 미실시. 정상이라면13.x pacing·Result UX 또는gameplay-qa Day1감사 준비.

## Prompt 13.2 — Drunk Character Identity / Economy HUD

2026-11-19 구현. Prompt13.1 커밋 기준 clean working tree에서 시작했다. Drunk 이동/진열대 접촉 경로와 경제 정보 표시만 변경했다. 새 Event/Boss/Weapon/Drunk combat·HP/영구 경제/배송 자동화는 추가하지 않았다. 자동 검사와 Main 검증을 완료했으며, 사람의 A~H 손맛 검사는 별도 필요하다.

### Drunk 원인 / 수정 전 재현

- 기존 Drunk는 대형 Store의 aisle/zone을 사용하지 않고 **2초마다 x=-7~7, z=2~10의 임의 목적지**를 새로 선택했다. Entrance에서 해당 범위로 들어간 뒤 목적지가 계속 바뀌어 중앙 통로에 머물렀다. 작은 매장 시절의 범위가 대형 매장의 분산 진열대와 맞지 않았다.
- speed1.8m/s, acceleration14, 방향 교체2초, heading wobble0.45rad, 시각 mesh roll0.12rad. World/Product/Cart는 실제 layer1 collision을 유지했다. ProductRecovery는 바닥 상품만 처리하며 선반 위 상품을 피하는 로직이 원인은 아니었다. 기존 shelf/product collision callback은 살아 있었으나 접촉 기회가 부족했다.
- Main 기본 starter131개, 자동 customer/delivery/timeline 비활성, K와 동일 실제 spawn, RNG seed132,30초 관찰: **47.15m 이동 / 선반 앞 통과0 / 상품 직접 접촉0 / 이동·낙하0 / 국소 정체0초**. 이동량만으로는 이벤트의 역할을 확인할 수 없었다. `.godot/p132_before.log`.

### Wander / zone / shelf-adjacent policy

- 기존 `RatAisleRoute`의 고정 Store aisle intersections와 world/cart sweep을 재사용했다. owner 타입만 PhysicsBody3D로 허용하여 Drunk RigidBody에도 사용하며 Boss의 기본0.63 probe/경로 규칙은 그대로다. NavMesh/새 전역 navigation 도입 없음.
- 재고/가격/상품 id는 목적지 선택에 사용하지 않는다. Shelf definitions 중 중복 upper tier를 제외한 rack의 **local x±1.85, z+1.1** 전면 통로를 후보로 사용한다. 가까운 끝점까지 aisle route → 반대 끝점까지 매대를 스쳐 지나간다. 목적지는 선반 내부가 아니며 실제 full capsule의 유효 위치 검사도 수행했다.
- 거리 + 작은 random 편차로 가까운 rack을 선택하고 최근5개 rack 재선택을 피한다. 같은 Store 구역에서2개 연속 선택 시 해당 구역에24m 탐색 비용을 더해 다른 구역을 선호한다. 구역은 중앙 통로/동서 wing와 기존 z21 cross aisle의 앞뒤를 기준으로 나누며 Product를 추적하지 않는다.
- 도착 tolerance0.35m로 모서리를 일찍 잘라먹지 않도록 했다. 자유 이동 speed/acceleration 그대로. heading wobble0.58rad, 매2초 frequency1.8~2.4와 bias±0.12rad 변화. 시각 roll과 wet wobble multiplier1.8, slip 최소속도1.2 유지.
- 실제 World 접촉에서 경로 probe가 몸과 같은0.32이면 얕은 penetration을 출발 불가능으로 판단했다. Drunk probe만0.30으로 실제 몸보다2cm 안쪽에 두어 접촉에서 이탈 가능하게 했다. 실제 capsule0.32와 collision mask는 변경하지 않는다. World/Cart 통과나 teleport 없음.

### Recovery / physics / Delivery

- 기존 CartRecovery / ProductRecovery / human separation / Carry / cart passive cargo / Spill·Knockdown·Fire reaction 유지.
- 상위 `NPCProgressWatchdog`은 Drunk route traversal에서5초 window / 최소0.4m progress. 일반 Customer3초보다 느슨하다. carry/cart support/knockdown/fire/airborne/external push 및 명시적 wander_speed=0 대기는 제외. 같은 목표의 첫 두 실패는 경로 재계산, 세 번째는 해당 aisle 목적지를 포기하고 다른 rack을 선택한다. 경로 재계산이 비면 즉시 재선택한다. 실제 recovery 때만 로그.
- body_entered에 연결된 기존 `_contact → _disturb_product` 경로 유지: 실제 상품 접촉 또는 실제 Shelf 접촉으로2m 이내 실제 상품에2.5 impulse. 기존 mass 기반 응답과 높은 incoming speed2.7 이상의 break/value 처리 그대로. timer/route 도착/stock 감소를 이용한 강제 상품 낙하/삭제는 추가하지 않았다.
- 기존 직접 충돌 회귀3개는 명시적 heading을 주는 fixture에서 `reset_wander_route()` 후 `_direction_wait`를 고정하도록 조정했다. route가 heading을 덮지 않게 할 뿐 원래 physical contact/receipt/progress assertion은 유지한다.

### 30초 관찰 / 신규 검사

Main starter131개, seed132, 동일 관찰에서 최종:

| 항목 | 수정 전 | 수정 후 |
| --- | --- | --- |
| 실제 이동 | 47.15m | 42.92m |
| 실제 Store 구역 | 중앙 통로 | MAIN → WEST_FRONT → WEST_REAR,3개 |
| 서로 다른 rack 전면 통과 | 0 | 3 |
| Shelf 물리 접촉 | 미계측 | 6 |
| 몸–상품 직접 접촉 | 0 | 0 |
| 0.3m 이상 이동 상품 | 0 | 9 |
| 바닥 낙하 상품 | 0 | 9 |
| 파괴 금액 | $0 | $0 |
| 최대1초 단위 국소 정체 | 0초 | 1초 |

이번 관찰의 상품 변화는 직접 몸–상품 충돌이 아니라 **물리적 Shelf 접촉에 연결된 기존 충격 처리**에서 발생했다. 최소 파괴/낙하 수를 PASS 조건으로 강제하지 않는다. 다른 물리 배치/seed에서는 결과가 달라질 수 있다. 로그 `.godot/p132_final_prompt13_2_observe.log`.

- 동일 부드러운 실제 충돌의 최대 수평 속도: Can3.134m/s / TV0.683m/s. 두 상품 모두 강제 파괴 없음. 일반 무게 차이 유지.
- 실제 벽으로 이동 경로를 막으면1회 recovery 후15초 시점에 x6.12m까지 우회. 초기5초에는 벽까지 이동한 정상 progress가 포함되므로 다음5초 window에서 정체를 판별한다. `.godot/p132_final_prompt13_2_drunk.log`.
- 초기 물리 비교 fixture는 접촉 전에8frame 관찰을 종료하여 양쪽 속도0으로 실패했다. 바닥에 놓은 상품에 실제 접근하고60frame 최대 수평 속도를 측정하도록 수정. `.godot/p132_new_prompt13_2_drunk.log` 보존.
- 벽 fixture는10초 직전에 두 번째5초 window가 아직 끝나지 않아 감지 검사가 먼저 실패했다.15초 trace로 실제 재계산 시점과 빈 route를 확인한 후 위의 probe 수정. `.godot/p132_world_recovery.log`, `.godot/p132_world_diagnostic.log` 보존.

### Economy HUD / 기존 경제 의미

- DayManager에 작은 read-only `EconomyHud`를 연결한다. `_stats()`와 Day baseline의 차이를 사용하여 **당일 SALES / LOSSES**만 상시 표시한다. 영구 잔고/지출 시스템 아님.
- LOSSES = unpaid + stolen + fire + boss product + broken product + food consumed value. 기존 Result net의6개 차감 항목과 정확히 같다. Result 계산식/상세 항목은 변경하지 않았다.
- Clock 우측 상단 y12~60 유지. SALES y64~86, LOSSES y87~109, delta y110~132, right24px. Sale 연녹색/Loss 연붉은색과 shadow. Event stats는 y170부터26px 간격, Weapon order 안내는 y414~464로 이동. Held Weapon HUD는 기존 하단 유지.
- Checkout의 기존 별도 Sales/Unpaid 금액 줄은 상태 표시로 변경했다. Fire/Thief/Drunk/Boss/Player HUD의 중복 손실·Food 금액은 제거하지만 해당 raw manager stats와 Result 내역은 유지한다. HP/Alive, 사건 처리 인원/횟수는 유지한다.
- 금액 증가 발생 시1.6초 delta. 단일 손실은 `-$45 STOLEN`, 복합 손실은 `-$33 LOSSES`, 같은 frame의 Sale/Loss는 한 줄로 병합. 새로운 변화가 이전 표시를 교체하여 무한 queue를 만들지 않는다. day baseline 전환에는 가짜 delta가 나오지 않는다. RESULT에서는 gameplay money HUD 숨김.
- 1280×720 및1920×1080 Control rect 검증과 실제 screenshot `.godot/p132_hud.png` 확인. Clock/Economy/Event banner/Checkout/Weapon order를 동시에 표시해 분리 확인. 기존 Event stats 전체 배열 검사는 회귀로 유지한다.

### 최종 검증 결과

- Prompt0~13.2 최종 **83 scripts / 4,083 PASS / 실패0**, 신규3개는 Drunk17 / 관찰3 / HUD71 PASS. 전체 선택 로그 목록: `.godot/p132_all_results.csv`.
- 기존80개 회귀는3,992 PASS. 이전3,993 대비1개 차이는 수정/삭제가 아니라 기존12.8 stress의 조건부 late-stall 검사 대상이 이번 실행에서0명이었기 때문이다. 30/60/90초 정체 검사와105초 관찰은 정상 완료했다.
- 첫 전체 실행에서 `prompt8_1_smoke`의 이전 Fire HUD 문구 위치 검사1개 실패. 실제 연소/정확한$5 손실은 통과했다. 중복 금액 표시를 제거한 요구에 맞춰 새 Economy Summary의 정확한$5와 `-$5 FIRE` 표시/visibility를 검사하도록 이관했다. 재검사62 PASS. 첫 로그 `.godot/p132_suite_prompt8_1_smoke.log` 보존.
- 의도적 wander_speed=0 대기 제외 후 신규Drunk17, 기존Prompt5 33, Prompt6 40 PASS 재확인. `.godot/p132_verified_results.csv`.
- Import 종료0, 오류0 (`.godot/p132_final_import.log`). Main headless fixed60FPS 12,000frames=200초 및 window600frames=10초, 두 실행 exit0 / SCRIPT ERROR·ERROR·WARNING 0. `.godot/p132_main_headless.log`, `.godot/p132_main_window.log`, `.godot/p132_main_results.csv`. 200초는 첫 Day1 자동Drunk 이후 활동까지 포함한다. 무조작 Main의 기존 patience unpaid loss는 실제 미결제 퇴장 회계이며 오류가 아니다.
- Customer/Tourist/Thief/Family/Cart/Spill/Fire/Delivery/Day/Context/Weapon/KING RAT phase·근거리·stuck 검사 유지. project.godot 변경 없음. git diff --check 통과. 모든 변경은 unstaged/uncommitted, commit/amend/reset/push 없음.

### Known Issues / 다음 수동 확인

기존 NPC Knockdown mesh/collider mismatch, Cart contact repeated damage, Monster/Character visual overlap, extreme Cart overload, simple waypoint 한계, KING RAT final contact sound/screen polish, Broom 실제 내구도 밸런스, Checkout PAY usability, full20-minute Day pacing 유지. Drunk 최종 animation/audio polish 추가. Delivery Area Auto Sort/Teleport/logistics assistance는 **Future TODO만 유지하며 구현하지 않음**.

사람의 A~H 확인 필요: starter상태 K후20~30초 관찰 → 매대 접촉/실제 상품 변화 → 대응할 이유의 체감 → Carry/Cart Exit → 우측 상단 경제 정보 → 실제 결제 delta → 도난/화재 delta → Checkout/Event/Clock/Economy/Weapon 동시 가독성. 정상이라면 gameplay-qa Auditor로 Day1과 Event identity 감사 후13.3 또는 다음 Progression 검토.

## Prompt 13.1 — Day 1 Onboarding / Starter Stock / Contextual Interaction

2026-11-19 구현·자동 회귀 완료. Prompt 13 완료 상태에서 시작했으며 초기 Git working tree는 clean이었다. 새 Event/Boss/Weapon, 자동 배송 분류, 저장/경제 확장은 추가하지 않았다. 전체80개 스크립트 / 3,993 PASS / 최종 선택 실행 실패·오류·경고0. 사람의 A~I 수동 체감 검사는 별도 필요하다.

### 시작 재고

- `MartGraybox.initial_fill_ratio = 0.4`. 기존 AutoStock의 안전 슬롯/물리 shape 검사/중복 방지 경로를 그대로 재사용하며 Shelf별 `round(capacity * ratio)`(양수이면 최소1개)까지 채운다. 상품별 시작 목록을 하드코딩하지 않는다.
- 현재 구성에서 **131 / 318개 = 41.2%**. x 기준 좌측67 / 중앙34 / 우측30개. Bread/Milk/Watermelon 및 light/medium/heavy 상품 모두 존재한다. 각 tier 재고와 131개 실제 RigidBody 안정성을 검사했다.
- 새 게임 Day1의 PRE_DAY에서 슬롯 등록 → 부분 진열 → real1초 물리 안정화 → 22:00 ACTIVE. Customer/Delivery/Event는 준비 중 시작하지 않는다. 첫 배송을 기다리지 않아도 기존 상품으로 쇼핑/도구/전투 상호작용을 경험할 수 있다.
- Day2+는 기존 Shelf persistence 유지. 시작 재고를 다시 채우지 않는다. `I`는 여전히 부족한 전체 재고를318까지 보충한다. 장시간 소비 이후 04:00 재고를 보장하는 별도 Rat 상품/무료 보충은 없다.
- 기존 빈 매장 기반 회귀 fixture는 `Main.starter_stock_enabled=false`로 초기 조건을 명시한다. production 기본값은 true이며 신규 stock/shift 검사는 실제 기본값을 사용한다.

### Day 1 이벤트 정책

| 최초 가능 시간 | 자동 사건 |
| --- | --- |
| 22:00~23:00 | Customer / Delivery 업무, 자동 special 없음 |
| 23:00 이후 | Drunk 1회 |
| 00:30 이후 | Lost Child 1회 |
| 02:00 이후 | Thief 1회 |
| 04:00~05:30 | KING RAT 최대1회, 놓친 소개보다 우선 |
| 05:30~06:00 | 기존 사건 마무리, 새 자동 사건 없음 |

- Day1 자동 special은 동시에1개만. 기존 active special/화재/버스/Boss가 남아 있으면 새 소개를 기다린다. 성공한 소개 간 real12초 cooldown, 배너/배너 간격 종료도 기다린다. spawn 실패 시 game0.1시간 뒤 재시도한다. J 시간 건너뛰기로 소개가 동시에 쏟아지지 않는다.
- 이전 사건을 해결하지 않으면 후속 소개와 Boss가 연기되거나 해당 Day에서 생략될 수 있다. 강제 제거/카메라 회전/튜토리얼 정지는 없다. Day2+는 Prompt13 자유 timeline/활성 수 제한을 유지한다.
- 수동 K/L/O/P/T/B/R은 자동 소개 제한을 우회하여 기존 생성 기능을 유지한다. 이미 생성된 실제 사건은 자동 timeline의 active count에 반영된다. 자동 Boss와 수동 R의 하루 quota/동시1마리 정책 유지.

### 이벤트 알림

각 기존 Manager의 실제 생성 성공 지점에서 `DayManager.event_started(type)`을 발생시킨다. fire/spill은 위험 NPC 생성 시점이 아니라 실제 hazard 생성 시점에 알린다. 실패한 spawn은 알리지 않는다.

| 제목 | 첫 발생 설명 |
| --- | --- |
| DRUNK CUSTOMER | 물건을 쓰러뜨리지 않도록 확인하세요. |
| LOST CHILD | 부모를 찾아 아이를 데려다 주세요. |
| SPILL | 대걸레를 움직여 바닥의 물기를 닦으세요. |
| FIRE | 소화기를 찾아 불을 끄세요. |
| THIEF | 상품을 훔쳐 달아나기 전에 붙잡으세요. |
| TOURIST BUS | 많은 손님이 한꺼번에 들어옵니다. |
| KING RAT | 상품을 먹는 거대한 쥐가 나타났습니다. |

- 첫 소개2.8초, 이미 본 사건은 제목만2초, Boss는 금색 제목3초. 동시에 온 서로 다른 종류는 queue, 동일 현재/대기 종류는 합쳐 spam을 막는다. 배너 사이0.5초 간격. session `seen`은 다음 Day에도 유지하지만 저장하지 않는다.
- 1280×720 상단 중앙 x410~870 / y88~160. Checkout 좌측, Event stats 우측, Clock/Boss HP 위쪽과 분리. ENDING에서 대기 알림 제거. 배너는 simulation/time scale을 바꾸지 않는다.

### Contextual input / UI

- 작은 `InteractionContext` resolver가 현재 조준 대상/held object를 조회하여 표시와 E/F 실행 Callable을 함께 결정한다. 새 입력 framework/PlayerController 분기 사슬은 만들지 않는다. Checkout 기존 검증/결제, WeaponCrate.open_crate, PlayerHealth.use_food, 실제 Sweep/throw는 재사용한다.
- 기본 입력8그룹: WASD / Space / E / LMB / RMB / F / Q / Esc. E=SCAN/PAY/OPEN CRATE/FEED, F=SPRAY/자기 EAT, LMB=GRAB/SWING, RMB=기존 차지 투척. Q는 무기 swing과 충돌하지 않도록 Drop 유지.
- 음식+쓰러진 팀원 조준 E=FEED, F는 팀원을 보고 있어도 자기 회복이다. 기존 거리/LOS/소유권/팀/downed 검증을 `can_use_food`로 공유한다. HP full이면 EAT 안내와 소비 모두 없음. G는 예전 consume/feed 우선 정책 호환만 유지하고 기본 HUD 안내에서 제거했다. project.godot/InputMap 변경 없음.
- Crosshair 아래 상품명/가격/무게/회복량, 그 아래 가능한 핵심 동작 최대2개. 우선순위 E → F → LMB. 무기 HUD는 이름/내구도만 유지하며 상시 키 목록은 제거했다. 대상 변경/삭제/빈 시선/Day 전환/Downed 시 안내를 갱신 또는 숨긴다. RMB/Q는 학습한 공통 조작으로 매번 나열하지 않는다.
- Debug I/U/R/N/B/T/K/L/O/P/H/J 유지. README Gameplay와 Debug/Prototype 구분. G는 호환 설명으로만 남긴다.

### 검사 및 재검사 이력

- 초기 Main에서 resolver의 Variant 기반 `:=` 타입 추론 parser error 발생 → Customers를 명시적 Node로 선언 → 재실행 정상. `.godot/p131_initial_main.log`, `.godot/p131_main_retry.log` 보존.
- 신규 event fixture가 Family actor를 직접 queue_free하면서 pair 참조를 남겨 invalid freed instance 오류 발생. 실제 Day cleanup과 동일하게 exception/pairs를 먼저 정리하도록 fixture 수정. production Family 동작 변경 없음. 최초 `.godot/p131_new_prompt13_1_events.log`와 재검사 `.godot/p131_retry_prompt13_1_events.log` 보존.
- `prompt13_fast_shift`는 기존 자유 timeline 계약을 Day2에서 검사하도록 변경(다음 날3). 새 `prompt13_1_shift`는 기본 starter가 켜진 실제 Day1을60초로 실행한다. 소개 NPC는4초 후 fixture가 해결 상태로 정리하여 자동 gate/cooldown/order를 검사한다. 자동으로 모든 사건이 해결된다는 gameplay 보장은 아니다.
- 60초 Day1:22:00 시작 → 00:00 Drunk → 02:00 Family까지 → 04:01 Thief/Boss까지 소개 → 06:00 Result → Day2 22:00. Customer/Delivery 진행, 자동 event overlap 없음, Boss1회. failure/Result/cleanup은 기존 Prompt13 검사 유지.
- 신규 stock198 / events28 / context27 / shift6 = 259 PASS. 기존 Prompt0~13의76개 스크립트 / 3,734 PASS, 기존 assertion 수 전부 동일. 합계80개 스크립트 / 3,993 PASS, 최종 exit 전부0, SCRIPT ERROR/ERROR/FAIL/WARNING0. 선택 결과 `.godot/p131_all_results.csv`, 기존 회귀 `.godot/p131_results.csv`. 최초 실패 로그는 위와 같이 별도로 보존했다.
- 새 PC Project `C:\Users\JHS\orca\night-shift-mart`, Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. Import(`--headless --editor --import --quit`) 정상. 입력 검사는 실제 창에서 `--path . --fixed-fps 60 --script res://tests/<script>.gd --quit-after 24000` 순차 실행.
- Main `--headless --fixed-fps 60 --quit-after 7200`(120 simulated seconds) 및 실제 창 `--fixed-fps 60 --quit-after 600`(10 simulated seconds) exit0 / errors·warnings0. 로그 `.godot/p131_main_headless.log`, `.godot/p131_main_window.log`. 무조작 Main에서 발생한 patience unpaid loss는 실제 미결제 퇴장 회계이며 오류가 아니다.
- `git diff --check` 정상. project.godot 변경 없음. Commit/amend/reset/push/stage 수행 없음; 모든 변경 uncommitted.
- `.godot/p131_context.png`: 실제1280×720 Lost Child 설명 + held Bread 정보 + F EAT 화면을 확인. Korean glyph 정상, 배너/상품 정보/reticle prompt 간 겹침 없음. Control rect 검사도 병행한다. 사람의 첫5분 인지성/입력 기억 부담/20분 pacing은 미검증.

### Future QoL / Progression — 구현하지 않음

상품 종류/매장이 늘수록 배송 상품별 진열 위치를 찾는 비용이 커질 수 있다. Delivery Area Auto Sort, 상품별 staging zone, correct aisle Auto Teleport, Auto Stock assistance, Worker/logistics upgrade를 향후 progression 후보로 기록한다. 이번 Day1은 직접 배송/진열 유지.

### Known Issues / 수동 검사

기존 NPC Knockdown mesh/collider mismatch, Cart contact repeated damage, Monster/Character visual overlap, extreme Cart overload, simple waypoint 한계, KING RAT final contact sound/screen polish, Broom 실제 내구도 밸런스, Checkout PAY usability 유지. Full20-minute Day pacing/재고 잔량 및 Future Delivery logistics assistance는 후속 검토.

수동 A~I: I 없이 첫5분 재고/업무 → 첫 사건 인지 → 순서/겹침 → 상품 조준 → SCAN/PAY → 소화기F → FoodF/동료E → WeaponLMB → README 없이 핵심 입력 기억. 정상이라면13.2에서 Result UX/Day pacing 또는 Round progression 확장을 검토한다.

## Prompt 13 — Round / Day Progression Foundation

2026-11-15 구현·자동 회귀 완료. Prompt12.10 커밋의 clean working tree에서 시작했다. 기존 업무·이벤트·전투를 DayManager에 연결하며 새 공격/무기/Boss/경제 지출/저장/멀티플레이는 추가하지 않는다. 전체76개 스크립트 / 3,734 PASS / 최종 선택 실행 실패·오류·경고0. 사람의 A~H 수동 손맛 검사는 미수행이다.

### DayManager / 상태 / 시간

- `scripts/systems/day_manager.gd`를 Mart 초기화 마지막에 생성한다. geometry/definitions/managers를 재생성하지 않는다. 상태는 `PRE_DAY → ACTIVE → ENDING → RESULT → RESETTING → ACTIVE`. 초기 PRE_DAY는 준비가 완료되면 바로 Day1을 시작한다.
- `shift_elapsed_seconds / shift_duration_seconds * 8`로 영업 경과 시간을 계산하고, 22:00에 더해 분 단위 24시간 modulo로 표시한다. 기본1,200real seconds = 8game hours, real150초 = game1시간, real2.5초 = game1분. Mart의 Inspector `shift_duration_seconds`로 조절할 수 있다. 신규 자동 검사는30초 영업을 사용한다.
- Day/time은 우측 상단 x=-300~-24, y=12~60,16px 두 줄로 배치한다. 기존 무기 배송 안내(y65), Event stats(y120~), Boss bar와 겹치지 않는다. 시작2초 `SHIFT START`,05:00 이후 `SHIFT ENDS SOON`을 작게 표시한다.
- `J` physical key는 영업 중 game1시간을 더한다. 기존 InputMap 키와 충돌 없음, project.godot 수정 없음. 기존 I/U/R/N/B/T/K/L/O/P/H는 ACTIVE에서 유지한다. Result는 E/Enter만 다음 날 전환에 사용하고 다른 게임 입력은 소비한다.

### 기존 시스템 연결 / Timeline

| 시간 | 자동 동작 |
| --- | --- |
| 22:00~00:00 | 기존 Customer/Delivery 영업. 자동 사건/Boss 없음 |
| 00:00~02:00 | Drunk/Family/Accident 후보를 순환; game1시간 간격 |
| 02:00~04:00 | Thief/Dangerous/Tourist Bus/Accident 후보를 순환; game0.75시간 간격 |
| 04:00~05:30 | 동일 사건 정책 + KING RAT 자동 생성 기회 |
| 05:30~06:00 | 새 자동 사건/Boss 없음, 기존 업무 마무리 |

- 복잡한 랜덤 Director가 아닌 기존 spawn 함수 호출이다. 현재 활성 special NPC/버스/화재를 세어2개 이상이면 새 자동 사건을 건너뛴다. 다른 조건으로 생성이 실패해도 다음 간격까지 기다린다. Boss는 별도 한 마리 정책을 유지한다. 안전 spawn 위치가 없으면 game0.1시간 후 재시도하며05:30에 종료한다.
- 매일 자동 Boss 최대1회. 수동 R로 이미 Boss가 존재한 날에는 자동 추가 생성도 하지 않는다. 수동 디버그 R 자체는 ACTIVE에서 그대로 쓸 수 있으며 기존 동시1마리 제한을 유지한다.
- `DayManager.allows_activity()`는 Day가 있는 Mart에서 ACTIVE만 허용한다. 독립 Prototype/TestRoom처럼 DayManager가 없는 씬은 기존 동작을 유지한다. Customer/Delivery 자동 타이머와 각 이벤트/무기 주문의 생성 진입점을 차단한다. 기존 normal spawn 간격/Delivery120초 interval/전투 수치는 변경하지 않는다.

### 정상 종료 / 실패 / 일별 집계

- 06:00은 normal ENDING, ACTIVE 중 All Players Downed는 즉시 failed ENDING이다. TeamLife는 생존자 판정과 signal만 맡고, 기존2초 뒤 direct reset은 제거했다. 종료 사유는 첫 전환에서 확정되며 normal grace 중 나중에 쓰러져도 실패로 덮어쓰지 않는다.
- ENDING에서 신규 활동 중단, live Delivery는 기존 `depart()`로 pallet 미하역 회계를 확정한다. 기존 actor는 real2초 grace 동안 유지된다. 이후 장바구니 정산/예약 해제 → actor/hazard cleanup → 실제 queued deletion을 기다린 뒤 RESULT로 간다. Day number는 Result 확인 전에는 증가하지 않는다.
- Day 시작에 기존 누적 통계 baseline, 종료에 current-baseline을 저장한다. sales/unpaid/stolen/fire/boss/broken/food, paid customer signal 기반 인원, tourist served/caught thief/found child/extinguished fire/defeated boss를 집계한다. 누적 Manager 통계는 삭제하지 않는다.
- `net = sales - unpaid - stolen - fire - boss - broken - food`. 영구 소지금이 아닌 Prototype 성과 표시다. Food 소비는 회복에 사용한 상품가치로 별도 표시하면서 net에서 차감한다.
- 남은 Customer basket/Thief loot는 종료 회수 count/value로 **중립 회계** 처리한다. 자동 판매·미결제 벌점·가짜 체포·재입고는 하지 않는다. 기존 실제 결제/절도/미결제 퇴장 손실은 그대로 남는다. 회수 상품을 물리적으로 새로 생성하지 않으므로 중복 상품도 없다. Result의 `Closing returns`는 실물 재입고를 뜻하지 않는다.
- Result는1280×720 fullscreen 어두운 panel, Complete/Failed 및 `ALL WORKERS DOWN`, 일별 매출/손실/net/사건/회수를 표시한다. E/Enter 확인 전 Player process를 비활성화하고 입력을 차단한다. 다음 날에는 이전 process mode를 복원한다. World 전체 time_scale/pause를 변경하지 않는다.

### Next Day / Persistence

| 대상 | 정책 |
| --- | --- |
| Day1 stock | 기존 Scene initial state 그대로. 기본 auto_stock=false, 기존 첫 배송5초. DayManager는 Auto Stock하지 않음 |
| Shelf Product | 종료 시 실제 shelf.has_stock인 객체만 유지. 실제 판매/소비/파손/화재 소실은 복원하지 않음 |
| Floor / temporary Product | 종료 시 미진열 상품 정리. live truck의 미하역 상품은 먼저 기존 returned accounting |
| Basket / stolen snapshot | 종료 회수 중립 회계 후 제거; 돈/새 Product 생성 없음 |
| Cart | 동일 객체 유지, 처음 기록한 위치/회전으로 복귀; cargo/launch/velocity/history 초기화 |
| Weapon / Tool | 동일 객체 및 처음 기록한 위치로 복귀. 내구도/소화기 잔량은 보존. held collision exception, swing/throw/camera state 정리. 파손되어 삭제된 무기는 재생성하지 않음 |
| Unopened weapon crate | 고정된 기존 배송 지점에 그대로 유지; 새 crate 자동 생성 없음 |
| Player | HP full, downed false, 시작 transform/정상 자세 복귀; bump/fire/slip/camera/interaction requests 정리 |
| Runtime NPC / Boss / Fire / Spill | Result 전 모두 정리; 예약/queue/family pair/bus state/heat/panic dictionary도 정리 |
| Store / Manager / definitions | 유지. 누적 stats도 유지, 다음 날 baseline만 새로 저장 |

### 신규 검사 / 초기 실패 및 수정

- `prompt13_day_smoke.gd`: 시계/자정/단계, 실제 Stock→Customer Pickup→SCAN→PAY 매출 delta, normal end/배송정산/cleanup, shelf vs floor, cart/weapon persistence, Result 입력/실패/다음 날, HUD rect 검증.
- `prompt13_fast_shift.gd`: 실제 Main과30초 elapsed를 끝까지 실행. Customer/Delivery/기존 자동 Event/Boss/06:00/Result/Next Day, 수동 R과 자동 하루1회 충돌 방지, J시간 이동을 검사한다. fixture는 AutoStock, normal spawn2~3초/patience90초, Player motor 정지/HP10,000을 사용해 짧은 정상 종료 관찰을 확보한다. 이는 production Day 시작 재입고나 기본 밸런스가 아니다. 일반 HP100의 실패·생존은 다른 신규/기존 검사로 검증한다.
- `prompt13_closing_policy.gd`: 실제 Rice Bag Pickup 후 종료, grace 유지, 중립회수 단일 정산, unpicked stock/예약, 종료 중 spawn 차단, Result입력, normal end 사유 고정, 이벤트 cap/마무리 구간.
- 첫 Main 실행에서 Variant 기반 `interaction :=` 타입 추론 parse error가 확인되어 명시적 Node 타입으로 수정했다. `p13_initial_main.log` 실패와 `p13_initial_main_retry.log` 성공 로그를 모두 보존한다. Import 성공만으로 Main 검사를 대체하지 않는다.
- 첫 신규 검사에서18px 시계의 실제 최소 높이가 무기 주문 안내와 겹쳤다.16px로 줄이고 deterministic rect test로 재검증했다. `p13_day_first.log` 실패를 보존한다.
- 첫11.1 회귀에서 Day 시작의 `reset_for_day()`→`finish_recovery()`가 IMMUNE 자세를 남겨 초기 Charge Knockdown이 실패했다. 완전한 새 영업 시작에는 UPRIGHT/elapsed0으로 정리하여 수정했다. `p13_new_prompt11_1_smoke.log` 실패, `p13_retry_prompt11_1_smoke.log`59 PASS 성공.
- 기존11.1의2초 뒤 direct reset 기대를 요청된 Result 확인 정책으로 변경했다. All Downed signal1회, feed/revive 거부, HP/자세/위치 복구 및 Charge 피해/Knockdown 검사는 유지하고 Result를 건너뛰지 않는 assertion을 추가했다.
- 공용 `prompt4_smoke.setup_mart()`는 개별 시스템 회귀에서 자동 시간표만 비활성화한다. Main 기본은 활성화이며 신규 full-shift 검사는 명시적으로 활성화한다. 기존 자동 Customer/Delivery를 fixture에서 끄던 것과 같은 시스템 격리 정책이다.

### 최종 검증 결과

- 기존 Prompt0~12.10:73개 / 3,662 PASS. 직전3,660보다2개 많은 것은11.1의 Result 대기/확인 검사가 추가됐기 때문이다. 그 외 기존 스크립트의 PASS 수는 직전 manifest와 같다. 기존 검사를 삭제하거나 약화하지 않았다.
- 신규 Prompt13:3개 / 72 PASS(Day45, Fast Shift10, Closing Policy17). 전체76개 / 3,734 PASS / 모든 종료코드0 / FAIL·SCRIPT ERROR·ERROR·WARNING0. 실제 창에서 순차 실행했다. 전체 manifest `.godot/p13_results.csv`, 실행 로그 `.godot/p13_suite_<script>.log`.
- 명령: `--path . --fixed-fps 60 --script res://tests/<name>.gd --quit-after 24000 --log-file <log>`. Import 로그 `.godot/p13_suite_import.log` 오류·경고0. Main headless7,200frames(고정60FPS,120초 simulation) 및 실제 창600frames(10초) 모두 exit0/오류·경고0: `.godot/p13_main_headless.log`, `.godot/p13_main_window.log`.
- 실제 Checkout에서 기존 누적 sales$50 뒤 Can$5 결제 → 일별 sales$5, 별도 loss delta$3 → net$2를 확인했다. Rice Bag$45를 가진 미결제 basket은 종료 회수1개/$45로 한 번만 기록되고 sales/unpaid 모두0, unpicked shelf stock 유지 및 원본 Product 중복 없음.
- Failed Day2는 HP0 후06:00 이전 ENDING→RESULT에서 멈췄으며 Enter 뒤 Day3/HP100으로 복귀했다. 기존2초 direct reset은 발생하지 않았다. Result의 E는 같은 입력으로 SCAN/PAY를 실행하지 않는다.
- Result1280×720 렌더를 `.godot/p13_result.png`로 확인했다. Clock/무기 주문/통계 rect 비중첩 자동 검사도 통과했다.

| 30초 Shift 관찰(real sec, 약) | Clock | 활성 Customer | 자동 Event 누적 | 자동 Boss 누적 |
| --- | --- | ---: | ---: | ---: |
| 0 | 22:00 | 0 | 0 | 0 |
| 7.5 | 00:00 | 3 | 0 | 0 |
| 15 | 02:00 | 5 | 2 | 0 |
| 22.5 | 04:00 | 15 | 2 | 1 |
| 30 | 06:00 / ENDING | 15 | 2 | 1 |

real2초 grace 뒤 Customer/Boss/Delivery 정리와 Result, 확인 후 Day2/22:00을 검증했다. 별도 수동 R Boss 생성 후 제거→04:00에서도 auto Boss가 추가되지 않아 하루 quota가 유지됐다. 기본20분 Shift의 사람이 직접 업무를 처리하는 pacing 검증을 대신하지 않는다.

- 기존12.9의105초 stress: 최종 active Customer12, stuck0, recovery9, queue9/checkout가능. Rat Telegraph/Charge21/21, 최대 이동 상태 local stop1.133초, path abort1회/path_loss0/unpaid0. 누적 이동량만 보지 않고 국소 정체와 경제 부작용을 함께 검증했다.
- 12.7 Phase/Charge interrupt/Held Weapon,12.4 Contact/Hold Ground,12.9 경제·Cart/Thief recovery,12.10 exact1.243m 및 거리 sweep/Cart0·1·2대 모두 PASS. Customer/Delivery/Fire/Spill/Drunk/Family/Tourist/Weapon 회귀도 PASS.
- 최종 Git25개 파일 unstaged/uncommitted: DayManager(+uid), 기존 Manager 연결/입력 정리, 신규 검사3개(+uid), 기존 fixture/실패 검사2개, PROJECT_NOTES/README. `git diff --check` 통과, staged0, project.godot diff0. Commit/amend/reset/push 없음.

### 수동 검사 / Known Issues

수동 A~H: F5 Day1/22:00, 자정 rollover, J 시간 이동과 사건,04:00 이후Boss,06:00 정상 종료, Result 숫자/입력, Day2 리셋, H/Charge로 전원Down→Failed Result. 자동 PASS로 실제20분 pacing·손맛·Result UX를 확정하지 않는다.

기존 `Day Reset Prototype` TODO는 DayManager로 대체했다. 유지: NPC Knockdown Mesh/Collider mismatch; Cart Contact Repeated Damage; Monster/Character visual overlap; Extreme Cart overload; Simple waypoint limits; KING RAT sound/screen final polish; Broom balance manual verification; Checkout PAY usability manual verification.

현재 Day 한계: 영구 경제/저장/업그레이드/다일 난이도 변화 없음. 이벤트 선택은 단순 순환/active cap이며 전체20분 pacing은 수동 검증 필요. 종료 회수는 중립 회계이고 실제 stock 반환 시스템이 아니다. 동적 도구/무기는 최초 생성 위치로 돌아가며 극단적인 물체 적재의 완전한 물리 안정성을 보장하지 않는다.

Project `C:\Users\JHS\orca\night-shift-mart`; Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. Commit/amend/reset/push 없음. 수동 확인 후13.x에서 Day Flow/Event Pacing/Result UX를 보정하고 gameplay-qa Auditor의 전체 Shift 감사 준비 상태를 판단한다.

## Prompt 12.10 — KING RAT Close-Range Combat Gap Fix

2026-11-14 구현·자동 검증 완료. Prompt12.9 clean working tree에서 시작. QA-COMBAT-002 근거리 판단과 combat inactivity만 수정한다. Contact/Charge 피해·무기 수치·Customer·HUD·Delivery·경제·Round/Day 변경 없음. 최종 자동 검증:73개 스크립트 / 3,660 PASS / 0 FAIL / 최종 선택 실행 오류·경고0. 사람의 A~E 수동 검사는 미수행. commit/amend/reset/push 없음.

### 수정 전 재현 / Root Cause

- 실제 Main의 Player motor만 정지하고 Rat physics/AI는 정상 실행, 열린 중앙 통로에서 정면 거리1.24/1.28/1.32/1.35/1.24347496m를 각각10초 검사했다. cooldown0, 공격 경로true. `.godot/p1210_before.log`.
- 1.24/1.28/1.32/1.24347496m는 Contact0, Telegraph0, Charge0, HOLD10초였다. 1.35m는 첫 공격1회 후 더 가까워지면서 다시5.48초 ready HOLD에 빠졌다.
- 접촉은 `body_contact_sample().w <= 0.03`: 정면 body radius1.2m + gap0.03m = 약1.23m. 반면 `CombatDecision.choose(... body_contact_radius+0.15 ...)`는 cooldown ready보다 먼저1.35m 미만을 무조건 HOLD 처리했다. 이0.12m 간격과 공격 후 더 가까워진 경우가 영구 안전지대였다.
- 12.9 이동 watchdog은 의도적 HOLD를 제외하므로 이 문제를 잡지 못했다. 기존 전투 관찰 검사도1.35m 이상에서만 HOLD 무진행을 집계했다. 신규 검사는 거리 하한 없이 cooldown-ready HOLD를 측정한다.

### Distance / HOLD / Inactivity 정책

| 판단 | 값 / 조건 |
| --- | --- |
| 일반 Contact | 기존 몸/꼬리 shell + CONTACT_ALLOWED_GAP0.03m; 정면 약1.23m, 피해10/1초 cooldown/수평 push/입력 감쇠/camera/no knockdown 유지 |
| Close Attack | 별도1.35m HOLD band 제거. TELEGRAPH_MIN_DISTANCE0m로 접촉과 공격 가능 범위가 겹침 |
| Attack Range | 기존7m, valid Target/LOS/path/cooldown ready 필요 |
| Telegraph | 기존0.65초 유지. Charge 방향 확정에 필요한 유효 방향/장애물 재검증도 유지 |
| Brief Hold | 기존 post-hit0.2초. cooldown 대기는 최대0.2초 beat마다 재평가, cooldown ready는 남은 beat를 건너뜀 |
| Inactivity | 전투 범위 내 Aggro Target, 공격/피격/회복/spacing/cooldown 대기 없음, Contact event 없음이1.5초 지속되면 감지 |

HOLD 총시간은 정상 cooldown 때문에 누적될 수 있다. 제한하는 것은 판단 사이의 beat와 **준비 완료 후 행동 없는 HOLD**이며 정상4.5초 Charge cadence를 단축하지 않는다. ready인데 가깝다는 이유만으로 HOLD하지 않는다. Contact 범위는 넓히지 않으며 tail의 기존 실제 body sample도 유지한다.

Inactivity는 이동 watchdog과 별개다. 감지 시 한 번만 state/distance/cooldown/lane을 기록하고 cached lane과 hold beat를 무효화하여 기존 `combat_move()`를 재평가한다. Target/Aggro 유지, 장애물은 기존 route/lateral recovery 사용, 큰 후퇴/teleport 없음. Telegraph/Charge/피격/Charge Recovery/의도적 cooldown/contact event는 제외한다. 내부 관측값 `combat_inactive_time`, `combat_inactivity_recovery_count`를 제공한다.

### 신규 검사 / 실패 이력

- `prompt12_10_gap.gd`: Main에서0.8/1/1.2/1.23/1.24/1.25/1.28/1.30/1.32/1.35/1.5/2/2.5/3m 각각10초 + exact1.24347496m30초. 위치를 매 frame 강제로 복원하지 않으므로 실제 Charge 후 더 가까워진 상태도 포함한다. Contact/HOLD/Telegraph/Charge/Approach/최대 ready inactive를 기록한다.
- `prompt12_10_policy.gd`: 실제 Contact1.229m 피해/1.231m 무피해, cooldown/spam/no knockdown, 정상 cooldown 이후0.65초 예고, retreat 없음, old HOLD 주입 후 독립 watchdog 복구, phase/reaction/neutral 제외. 기존 attack range는7m이므로5m는 Telegraph,9m는 Approach로 검증한다.
- `prompt12_10_cart.gd`: close gap에서 Cart0/1/2대 실제 Main 비교, 공격/Target 유지 및 collision exception 없음.
- 첫 policy 검사에서 physics를 멈춘 fixture가 awareness 갱신까지 생략하여 lane=false였고 watchdog 결과가 정상적으로 PURSUIT가 되어 Telegraph 기대가 실패했다. `update_awareness(0)`로 실제 눈앞 Target 인지 조건을 설정한 뒤26 PASS/exit0으로 재검사했다. production의 시야 조건을 우회/완화하지 않았다. 실패 로그 `p1210_new_prompt12_10_policy.log`, 재검사 `p1210_suite_prompt12_10_policy.log` 보존.

- 기존11.6 extra의 피격0.5초 뒤 HOLD 기대는12.7 Approach 재개 이후에도 close-distance HOLD가 유지되는 버그에 의존했다. 피격 중 Charge 금지 검사는 유지하고, 이후 한 번의 Telegraph와0.3초 이상 남은 예고를 요구하도록 계약을 명확히 했다. 기존11.8 관찰의1.35m HOLD 감시 하한도 제거하여 모든 거리에서 실패를 잡도록 강화했다. 수정 후11 PASS/exit0으로 재검사했다(`p1210_retry_prompt11_6_extra_smoke.log`).

### Distance Sweep / Cart 결과

| 시작 거리(m) | 관찰(s) | Contact | HOLD 누적(s) | Telegraph / Charge | Approach(s) | ready inactive 최대(s) |
| --- | --- | --- | --- | --- | --- | --- |
| 0.8 | 10 | 1 | 6.33 | 3 / 3 | 0.00 | 0.00 |
| 1.0 | 10 | 1 | 6.33 | 3 / 3 | 0.00 | 0.00 |
| 1.2 | 10 | 1 | 6.43 | 3 / 1 | 0.00 | 0.00 |
| 1.23 | 10 | 1 | 6.33 | 3 / 3 | 0.00 | 0.00 |
| 1.24 | 10 | 0 | 6.33 | 3 / 3 | 0.00 | 0.00 |
| 1.25 | 10 | 0 | 6.33 | 3 / 3 | 0.00 | 0.00 |
| 1.28 | 10 | 0 | 6.33 | 3 / 3 | 0.00 | 0.00 |
| 1.3 | 10 | 0 | 6.33 | 3 / 3 | 0.00 | 0.00 |
| 1.32 | 10 | 0 | 6.33 | 3 / 3 | 0.00 | 0.00 |
| 1.35 | 10 | 0 | 6.33 | 3 / 3 | 0.00 | 0.00 |
| 1.5 | 10 | 0 | 6.32 | 3 / 3 | 0.00 | 0.00 |
| 2.0 | 10 | 0 | 6.25 | 3 / 3 | 0.00 | 0.00 |
| 2.5 | 10 | 0 | 6.18 | 3 / 3 | 0.00 | 0.00 |
| 3.0 | 10 | 0 | 6.12 | 3 / 3 | 0.00 | 0.00 |
| 1.24347496 | 30 | 0 | 20.55 | 7 / 7 | 0.00 | 0.00 |

정면1.229m에서 실제10HP,1.231m에서는 무피해를 별도로 확인했다. Sweep1.2m에서는 고정된 Player 중심과 Charge 후 Rat이 거의 겹쳐 유효 방향 재검증으로 후속 Telegraph 일부가 실행되지 않았다. Contact와 새 준비는 계속되었고 ready HOLD 정체는0초였다. 이 fixture는 Player motor가 정지되어 실제 플레이의 접촉 밀침·Knockdown 이동은 기존 Contact/Combat 회귀에서 별도 검증한다.

Cart0/1/2대 모두10초 Telegraph3/Charge3, Target 유지 및 solid collision PASS. 근처 Cart를 collision exception으로 우회하지 않는다. exact1.24347496m30초는 Telegraph7/Charge7, ready inactive0초.

### 최종 자동 검증 / Git

- 기존 Prompt0~12.9:70개 / 3,576 PASS. 직전3,575보다1개 많은 것은 기존12.8 stress의 late_stalls 후보가 이번 실행에서1명 관측되어105초까지 진행/유한 fallback을 검증했기 때문이다(`LATE128 observed=1`). 검사 삭제나 약화 없음.
- 신규12.10:3개 / 84 PASS(Gap46, Policy26, Cart12). 총73개 / 3,660 PASS / 최종 선택 실행 모두 exit0 / 오류·경고·실패0. `.godot/p1210_results.csv`에 실행별 로그/종료/PASS/error 집계를 기록했다.
- Policy 최종 재검사에서는 cooldown을0으로 만들어 Telegraph/Recoil 등의 제외가 cooldown guard 때문이 아님을 독립 검증했다. `p1210_final_policy.log`26 PASS/exit0. 수정 전 QA 재현 실패와 초기 fixture/기존 기대값 실패 로그는 지우지 않고 최종 성공 로그와 구분했다.
- 기존12.7 Approach/Telegraph/Charge, Held Weapon,12.4 Contact/Hold Ground,12.9 Cart/봉쇄 recovery/경제/Thief, Customer/Tourist/Family/Fire/Spill/무기/배송/Checkout 회귀 통과. 실제 NPC 코드나 공격 수치는 변경하지 않았다.
- 12.9의105초 복합 stress도11 PASS. Rat Telegraph/Charge23/23, 이동 상태 최대 local stop0.417초, path abort1회와 직접 path_loss0. 전체 unpaid_loss는$8이었으며 path abort가 처음 발생하기 전에 기록되어 복구 손실과 구분했다. 이 값은 기존 경제 회귀의 의미를 바꾸지 않는다.
- 최종 Import exit0, Main headless7,200frames 및 창600frames exit0, 각 로그 오류·경고0. 로그: `p1210_final_import.log`, `p1210_main_headless.log`, `p1210_main_window.log`. 입력 검사는 실제 창에서 순차 실행했다.
- Project: `C:\Users\JHS\orca\night-shift-mart`. Godot: `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. 테스트 명령은 기존과 동일한 `--path . --fixed-fps 60 --script res://tests/<name>.gd --quit-after 24000 --log-file <log>`이다.
- production 수정은 `king_rat.gd` 한 파일이다. 기존 검사2개를 보정/강화하고 신규 검사3개(+uid), README/본 문서를 갱신했다. 총11개 파일 uncommitted/unstaged. `project.godot` 변경 없음, `git diff --check` 통과, commit/amend/reset/push 없음.

### 수동 / Known TODO

수동 A~E는 미수행:1.2~1.4m 정면 유지, 접촉 경계 천천히 통과, cooldown 대기 후 재공격, Bat/Hammer 압박, Cart 주변 근거리 전투. 자동 PASS는 최종 손맛의 수동 판정이 아니다.

기존 TODO 유지: NPC Knockdown Mesh/Collider mismatch; Cart Contact Repeated Damage; Day Reset Prototype; Monster/Character visual overlap; Extreme Cart overload; Simple waypoint limitations; KING RAT contact sound/screen polish; Broom balance manual verification; Checkout PAY usability manual verification.
수동 확인 후 gameplay-qa Re-QA에서 QA-COMBAT-002 해결 및 새 P1/P2 blocking issue가 없음을 확인한 다음 Combat/Customer Foundation 고정과 Round/Day Progression 준비 여부를 판단한다.

## Prompt 12.9 — NPC Recovery Economy / KING RAT Pursuit Recovery

2026-11-12~13 구현·자동 검증 완료. Prompt12.8 커밋의 clean working tree에서 시작했다. 요청된 경제 부작용·Rat 국소 정체와 실제 재현된 Thief fallback만 수정한다. Checkout/Delivery HUD, Broom, 공격/무기 수치, Round/Day는 변경하지 않는다. 최종 자동 집계:70개 스크립트 / 3,575 PASS / 0 FAIL / 선택 실행 모두 exit0 / 오류·경고0. 사람의 A~E 수동 검사는 미수행. commit/amend/reset/push 없음.

### QA-GAME_FLOW-001 / Basket 정책

- 수정 전 실제 상품 Pickup→`recover_progress(6)` 실행에서 Basket $5가 즉시 비워지고 unpaid_loss=$5가 됐다(`p129_before_ready.log`). Level6 및18초 point 대기 만료가 `out_of_stock()`→`record_unpaid_basket()`을 재사용한 것이 원인이다. 재고는 유효한데 경로 실패를 실제 재고 소실과 동일 취급했다.
- `CustomerManager.abort_shopping_path()`로 경로 실패를 분리했다. 현재 상품·point 예약과 unpicked references만 해제한다. 선반 위 실제 상품은 유지한다. Basket이 있으면 purchase_types/price를 실제 picked snapshots로 줄이고 남은 쇼핑을 취소하여 Checkout 경로로 보낸다. 이미 소비한 Physical Product를 재생성하지 않는다.
- Basket이 없으면 기존 짧은 Disappointed→Exit를 이용하되 unpaid_loss는 발생하지 않는다. Checkout 경로 자체도 최종 실패하면 Basket snapshot을 neutral recovery count/value로 정리한다. 이것은 매출·미결제 손실·실제 선반 재입고가 아닌 별도 복구 회계이며 상품을 중복 생성하지 않는다.
- `npc_recovery_abort_count`, `npc_recovery_returned_count/value`, `npc_recovery_unpaid_loss`, NPC별 `recovery_abort_reason`을 기록한다. 같은 NPC의 쇼핑 포기 후 Checkout 실패까지 유한한 두 목적만 처리하고 resolved 이후 중복 호출은 무시한다.
- 실제 품절/소실은 기존 out_of_stock 경로를 유지하고, 실제 patience timeout/미결제 퇴장은 기존 loss를 유지한다. 모든 unpaid_loss를 막는 방식이 아니다.
- 실제 Rice Bag $45 Pickup 후 recovery→이동→SCAN/PAY로 SALES+$45 / unpaid0, 실제 timeout의 unpaid$45, 실제 상품 소실의 기존 손실, 빈 Basket abort, 예약 해제, snapshot 단일 정산을 신규 검사한다.

### QA-AI-001 / 실제 원인과 Cart 비교

- QA 좌표 Rat(-0.060,0.001,20.664), Player(0.740,0.01,22.874), Cart(2,0.01,22)로 Main에서 비교했다. 초기 fixture가 기존 boss_setup의 cooldown1000을 상속한 것은 정상 HOLD였으므로 cooldown0으로 수정해 유효한 공격 비교를 다시 했다.
- Cart0대는 Telegraph로 전환했다. Cart1/2대에서는 sees_player=true, lane=false, pursuit_route=[], PURSUIT가 지속됐다. Player 중심에0.63m Rat 경로 구체를 놓으면 Cart shape들과 겹쳤다. Rat 자신은 Floor 외 slide 충돌이 없는데도 도달 불가능한 target 중심까지의 경로를 요구하고, 가장 가까운 aisle/fallback을 소진한 뒤 같은 경로를 반복했다. 단순2.35m distance band mismatch나 실제 Rat body가 Cart에 끼인 경우로 단정할 수 없었다.
- 기존1m CharacterHitArea가 Player 중심에 도달하기 전에 접촉한다는 계약에 맞게 `clear_combat_lane()`은 최대0.8m 짧은 접촉 도달점까지 sweep한다. LOS 검사와 World/Cart 물리 충돌은 유지한다. Telegraph 재개 시에도 같은 경로 조건을 사용한다. 공격 수치·Charge 실행·방향 lock은 변경하지 않는다.
- 수정 후 Cart0/1/2대 모두10초 이내 실제 Telegraph1회 이상 진입했다. 단순 초기 displacement가 아니라 실제 공격 진입을 assert하도록 재현 검사를 강화했다. Cart collision exception 추가 없음.

### Rat Local Progress Watchdog / Recovery Ladder

- 2초 window, 수평 순변위 또는 target distance 개선0.3m 기준. Aggro의 PURSUIT/REPOSITION 이동에만 적용한다. Telegraph/Committed Attack, Hold, Stagger/Recoil, Charge Recovery, 중립 행동은 제외한다.
- 실제 진행이 있으면 단계 budget을 재설정한다. 진행 없이 매2초마다1) lane/Combat Decision 재평가,2) 상품 포함 기존 aisle route 재계산,3)1m lateral bypass,4)0.6m lateral escape,5) 현재 path만 버리고0.2초 Hold 후 새 Decision을 사용한다. Target/Aggro는 유지한다.
- lateral은 `test_move`가 허용한 방향으로 실제 motor 이동하며 teleport가 아니다. 실제 완전 봉쇄를 통과하지 않으며 필요한 경우 다음 recovery cycle을 계속 시도한다. 공격/피격 Phase 우선순위는 기존12.7을 유지한다.
- 감지 시에만 Rat/Player 위치, 거리, state, route, window, cooldown, lane, body overlap, slide collider, 주변 Cart/Product/World query 결과를 로그로 기록한다.
- 테스트는 내부 타이머뿐 아니라 독립된 실제 위치/거리 감시로 연속 무진행을 측정한다. 기존 total distance가 높아도 장기 국소 정체는 FAIL한다.

### Thief 조사 — 재현 후 수정

- 실제 선반에서 훔친 Thief를 낮지 않은 World cage로 막고35초 관찰했다. Escape attempts6, 출구거리17.85m, resolved=false로 남았다(`p129_first_prompt12_9_thief.log`). `finish_escape()`의0.5m 도착 조건이 마지막 fallback도 거부했고 이미 복구 budget이 소진되어 추가 처리가 없었다.
- 실제 탈출 성공의 거리 조건은 유지했다. Navigation 최종 실패만 `abort_escape()`로 분리했다. 기존 physical loot recovery를 재사용해 검사된 근처 빈 공간으로 반환하고, player capture/stolen value는 증가시키지 않는다. 주변 전부 막혀 physical 반환도 불가능하면 neutral recovery value로 정리한다. 기존 접근 실패는 여전히 빈손으로 떠나며 원격 steal하지 않는다.

### 검사 / Stress

- 신규: `prompt12_9_reproduce.gd`, `prompt12_9_economy.gd`, `prompt12_9_rat.gd`, `prompt12_9_thief.gd`, `prompt12_9_stress.gd`. 문서의 Godot executable로 `--path . --fixed-fps 60 --script res://tests/<name>.gd --quit-after 24000 --log-file <log>` 순차 실행한다.
- 초기 재현 스크립트의 instantiate 타입 추론 오류를 수정했다. 서버 재시작으로 중단된 첫 economy 실행은 완료 결과로 세지 않고 다시 실행했다.
- 첫105초 스트레스(`p129_suite_prompt12_9_stress.log`): 모든 시점 unpaid_loss0, path_recovery_loss0. 105초에 Basket 보유 path abort1회. 실제 shopping 진행12명, queue9/Checkout 활성. 독립 측정 최대 연속 무진행0.05초, Rat recovery0(잘못된 접촉 도달점 문제를 수정해 정상 공격으로 진행),105초 Telegraph21/Charge21. 강제 봉쇄 fixture에서는 별도로2초 감지 및1~5단계 recovery를 검증한다.

| 초 | 고객 활성 / 복구 / Queue | Checkout | Path abort / Loss | Rat state | 최대 local stop | Telegraph / Charge |
| --- | --- | --- | --- | --- | --- | --- |
| 30 | 12 / 2 / 0 | 없음 | 0 / $0 | TELEGRAPH | 0.05s | 7 / 6 |
| 60 | 12 / 4 / 0 | 없음 | 0 / $0 | HOLD | 0.05s | 13 / 13 |
| 90 | 12 / 9 / 9 | 활성 | 0 / $0 | HOLD | 0.05s | 20 / 20 |
| 105 | 12 / 10 / 9 | 활성 | 1 / $0 | HOLD | 0.05s | 21 / 21 |
 Customer의 전체 unpaid_loss와 path abort에 직접 귀속되는 loss를 구분한다. Rat은 state/position/target distance/독립 local stall/recovery/Telegraph/Charge를30·60·90·105초에 기록한다.

### 최종 자동 검증

- 기존 Prompt0~12.8:65개 / 3,507 PASS. 이전 집계3,508과의 차이1개는 기존12.8 stress의 조건부 late_stalls가 이번 실행에서0명이었기 때문이다. 기존 검사 삭제/기준 약화 없음. 신규12.9:5개 / 68 PASS(Reproduce13, Economy22, Rat17, Thief5, Stress11). 합계70개 / 3,575 PASS / 오류·경고·실패0.
- 마지막 Rat 봉쇄 fixture에서 중복 변수명 offset 때문에 발생한 parse error 실행은 무효로 기록하고 wall_offset으로 수정 후17 PASS / exit0으로 재실행했다. production 코드는 이 재검사에서 변경하지 않았다. 실패 로그 `p129_suite_prompt12_9_rat.log`, 최종 `p129_retry_prompt12_9_rat.log`를 구분한다.
- 전체 선택 실행 manifest: `.godot/p129_results.csv`. 기존62개 및12.8 신규3개,12.9 신규5개를 모두 실행했다. 최종 Import exit0, Main headless7,200 physics frames(120초), Main 창600frames 모두 exit0/오류·경고0. 로그: `p129_final_import.log`, `p129_main_headless.log`, `p129_main_window.log`.
- 신규 실제 World 봉쇄 검사는 시야가 통하는0.95m 벽으로 Rat 몸 이동만 막고15초 관찰했다. Recovery 발동/동일 Aggro Target/벽 관통 없음이 통과했다. 실제 Cart0/1/2대 비교와 기존 Cart 경로 우회,12.7 Phase 및 Held Weapon 회귀도 통과했다.
- Project: `C:\Users\JHS\orca\night-shift-mart`. Godot: `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. `project.godot`, Checkout/Delivery UI, Weapon 수치 변경 없음. Git diff --check 통과. 변경은 uncommitted이며 commit/amend/reset/push하지 않았다.

### 수동 / Known TODO

사람의 수동 A~E는 미수행: Basket 고객 recovery→Checkout, 실제 patience 손실, Rat2~3m Cart/Shelf 근처 정체, Cart1대/2대 방해 후 공격·우회 및 phase 반응을 확인한다. 자동 PASS를 최종 손맛 판정으로 쓰지 않는다.

기존 TODO 유지: NPC Knockdown Mesh/Collider mismatch; Cart Contact Repeated Damage; Day Reset Prototype; Monster/Character visual overlap; Extreme Cart overload Chaos; simple waypoint limits with watchdog; KING RAT contact sound/screen polish; Broom balance manual verification; Checkout PAY usability manual verification. 12.8의 미확정 Boss 장거리 이동 관찰도 기존 기록을 보존한다. 수동 확인 후 gameplay-qa Auditor로 두 QA 이슈 해결을 재검증한 뒤 Combat/Customer foundation 고정 및 Round/Day Progression 준비 상태다.

## Prompt 12.8 — NPC Long-Stuck Recovery / HUD / Delivery

2026-11-11 구현·자동 검사 완료. Prompt12.7 커밋의 clean working tree에서 시작했다. 구현 범위는 NPC 장기 정체, Checkout HUD 중첩, 배송 종료/다음 배송 피드백 세 가지다. Broom/Weapon/Boss/Combat 수치와 Round/Day 기능은 변경하지 않는다. 65개 스크립트 / 3,508 PASS / 0 FAIL / 최종 선택 실행 오류·경고0. 사람의 A~G 수동 검사는 미수행이며, 별도 Boss 이동량 이상 관찰은 아래에 남긴다. commit/amend/reset/push 없음.

### QA 재현과 실제 원인

- 기존 `tests/prompt11_5_chaos_smoke.gd`의 Main 경로를 확장해 AutoStock318개, Tourist12명, KING RAT, Cart, Thief, Drunk, Lost Family, Fire, Spill, 바닥 Product8개를 동시에 실행했다. 수정 전 `.godot/p128_before_stress.log`의 Tourist id592168623439는30/60/90초 모두 STORE, purchased=[], 위치(4.279866,0.00019,23.63175), velocity0이었다.
- 남은 route는 (26,21)→(26,4.65)→(23,4.65), 유효한 CookingOilShelf point1과 실제 상품4개 예약을 계속 보유했다. 현재 위치에서 남은 횡단 waypoint로 가는 직선이 앞쪽 진열대 Deck/측면에 충돌했다(법선 -X). 근처 상품은 있었지만 실제 slide collider는 StaticBody Shelf였고, 예외는 KING RAT의 기존 non-blocking pair뿐이었다. 예약 삭제/상품 소실/속도 설정0이 원인이 아니었다.
- Fire/외력으로 경로에서 벗어난 뒤에도 기존 waypoint를 계속 향할 수 있고, CartRecovery/ProductRecovery는 해당 종류 장애물만 다뤄 고정 Shelf 정체를 풀지 못했다. BasicCustomer에는 상위 목표 진행 감시·경로 재계산·유한 실패 처리가 없었다. 단순 waypoint 체계 자체를 교체하지 않고 이 누락을 보완했다.

### Progress Watchdog / 적용 상태

- `NPCProgressWatchdog`:3초 window, 실제 수평 순변위 또는 목표거리 감소0.4m 이상이면 진행으로 인정한다. 이동 명령의 속도가 아니라 실제 위치를 측정한다. 동일 쇼핑 목적(방문 인덱스/계산대 이동) 또는 동일 Exit 종점의 recovery attempts는 최대6회이며 단순 repath로 초기화하지 않는다. 다른 목적을 시작하면 새 budget을 사용한다. NPC별 `recovery_count`, `recovery_attempts`, `last_progress`, `recovery_last_action`, `recovery_target`을 검사할 수 있다.
- BasicCustomer/Tourist의 STORE/EXIT 중 waypoint 이동 및 SHOP point까지 미도착한 이동에 적용. Queue/Checkout, point에 도착한 Shopping Hold, EVENT_WAIT, Disappointed 짧은 대기, Knockdown/Fire Reaction은 제외하거나 측정 window를 중단한다.
- Thief의 실제 waypoint Approach/Escape/Leaving은 같은 motor를 사용한다. Steal/Captured 대기는 제외하며 접근 최종 실패 시 원격 steal하지 않고 `leave_empty()`로 전환한다. LostParent는 재회 대기를 제외하고 Exit 이동만 적용한다.
- Drunk와 LostChild의 CarryableCharacter motor에는 고객의 고정 목표/쇼핑 fallback을 강제 적용하지 않았다. Drunk는 기존2초 방향 재선택과 Cart/Product recovery, Child는 기존 재회 follow/catch-up과 Carry/Knockdown 정책을 유지한다. 관련 실제 이동·탈출·재회 회귀로 검증한다.

### Recovery Ladder / 예약 / 최종 fallback

1. 동일 최종 목적에 대해 현재 위치에서 `StoreRoutes.via_main` 재계산.
2. capsule sweep으로 확인한1.2m 측면 경유점으로 막힌 waypoint를 우회하는 대체 접근. 짧게 옆으로 갔다가 막힌 중앙점에 복귀하지 않으며 목적은 유지.
3. 사라진/종료된 예약 소유자 정리, 현재 고객의 실제 선반 상품 중 소유자가 없는 claim만 복구. 다른 정상 고객 claim은 빼앗지 않는다. 생성 후3초의 소유 관계 설정 유예를 두고 실제 shelf/leave 관계가 사라진 shopping point owner만 정리한다. 자기 point를 잃었다면 새 point를 예약한다.
4. 실제 상품/선반/claim 재검증. 유효 상품이면 경로 재계산, 불가능하면 기존 Out-of-stock 처리. 삭제된 SHOP shelf 참조도 다시 선택하도록 안전하게 처리.
5. capsule sweep과 아래쪽 World support ray가 통과하는 경우에만0.55m 수평 correction. 벽/선반 관통·큰 teleport 없음.
6. 동일 쇼핑 목표를 포기해 기존 Out-of-stock→Disappointed→Exit로 진행하고 claim/point를 정리한다. Exit 자체도 여섯 번 실패한 경우 기존 `finish_exit()`로 수명주기를 마무리한다. 무한 recovery 재시작을 하지 않는다. Thief Approach는 별도 empty leave 정책이다.

점유 point 재시도의 실제 대기 지점 도착 후 누적 대기는18초로 제한한다. 대기 지점까지 정상 이동한 시간은 포함하지 않는다. 기존 점유 실패 경로는 도착 후에도 중앙 aisle 왕복을 다시 만들었으므로, 도착 후에는 그 자리에서 point를 재시도하고 movement watchdog에서 제외한다. 다른 정상 점유자를 강제로 퇴거시키지 않고 해당 쇼핑을 포기한다. 정상 예약과 구매·결제 원자성, 기존 CartRecovery/ProductRecovery의 물리 예외 복구는 유지한다. 복구 로그는 실제 단계 실행 때만 기록하며 frame마다 출력하지 않는다.

### Checkout HUD / Delivery

- 기존 좌측(24,110)의 SCAN/구매 아이콘/PAY 패널은 유지하고 Fire/Customer/Thief/Drunk/Family/Spill/Bus 및 매출 통계를 우측 anchor column으로 이동했다. `HudLayout.stat()`의14px 행, 검정 shadow로 가독성을 확보한다. Bus 통계는2줄 전용 공간이다. HP/Weapon HUD와 Customer 머리 위 구매 아이콘은 유지한다.
- 1280×720 및1920×1080에서 Checkout panel과 모든 통계 사각형, 통계끼리의 사각형, viewport 내부 여부를 deterministic 검사한다. 실제1280×720 캡처 `.godot/p128_checkout.png`, `p128_delivery_left.png`, `p128_delivery_next.png`로 Checkout과 배송 화면도 직접 확인했다. World sign과 세계의 구매 아이콘은 삭제하지 않았다.
- Delivery departure에서 실제 `last_result`의 Unloaded/Left Behind를3초 작은 HUD summary로 표시한다. Returned>0이면 작은 색 강조. 이후 `NEXT DELIVERY mm:ss` 표시. 실제 `_timer`와 기존 arrival-to-arrival `delivery_interval - truck_wait_time` 정책을 사용하며60초 하드코딩 없음. 새 arrival은 summary를 끝내고 기존 active HUD로 전환한다. World sign은 `DELIVERY AWAY`로 중복 countdown을 줄인다.

### 검사 / 실패 이력

신규 스크립트는 `tests/prompt12_8_recovery.gd`, `tests/prompt12_8_ui_delivery.gd`, `tests/prompt12_8_stress.gd`다. 문서의 Godot executable에 `--path . --fixed-fps 60 --script res://tests/<script>.gd --quit-after 24000 --log-file <log>`를 전달해 창을 순차 실행한다. Stress는30/60/90초를 기록하고 마지막 복구를105초까지 확인한다.

- 첫 신규 실행에서 테스트 변수명 중복과 BasicCustomer의 Variant 타입 추론 warning-as-error를 발견해 수정했다. 해당 로그는 `p128_new_*`에 보존했다. UI fixture의 Fire node 경로도 실제 `Fires`로 수정했다. 오류 상태의 해당 테스트 프로세스만 종료하고 수정 후 순차 재실행했다.
- 전체 회귀 첫 실행에서 정상 tier point 예약이 즉시 정리되는 문제(11.3), 바닥 상품 회피 후 막힌 중앙 waypoint로 되돌아오는 문제(11.4 flow), 대기 지점까지 이동 시간을18초 점유 대기에 포함한 문제(Prompt4)를 발견했다. 각각3초 예약 설정 유예, 막힌 waypoint 측면 우회, 도착 후 대기 시간 측정으로 수정했다. 수정 중 타입 추론 오류가 포함된11.7 두 실행은 종료0이었어도 SCRIPT ERROR가 있어 무효 처리하고 오류0 재실행으로 교체했다. Prompt4의6명 대기열,11.4 flow의 관광객 진행,11.3의 공유 point 예약 및11.7 Neutral/Food 검사가 수정 후 통과했다. 신규 영구 점유 fixture도 이동 시간과 실제18초 대기를 별도로 관찰하도록 정리했다. 그 과정에서 기존 점유 대기가 main aisle 왕복 경로를 계속 재생성하는 문제를 발견해 도착 위치에서 재시도하도록 수정하고 관련 군중 회귀를 다시 실행했다. 기존 검사의 기대값/기준은 낮추지 않았다.
- 강제 정체 검사:3초 감지, 실제 이동/의도적 대기 제외, 동일 목적6회 제한, 정상 reservation 보존/누락 claim 복구/불필요 point 해제, 상품 삭제,18초 point 점유 fallback, 실제6단계 후 상태 진행 확인.
- 배송 검사: 실제6개 중1개 하역/5개 회수 표시. interval17초/wait5초로 설정해 summary3.1초 뒤00:09→2초 뒤00:07→두 번째 arrival 전환 및 두 번째 departure 수량 보존 확인.
- 최종 전체 결과: Prompt0~12.7 기존62개 / 3,358 PASS, 신규12.8 3개 / 150 PASS(Recovery19, UI·Delivery121, Stress10), 합계65개 / 3,508 PASS / 0 FAIL. 선택 실행 모두 exit0, SCRIPT ERROR/ERROR/FAIL/WARNING0. 중복 재실행은 합산하지 않았으며 선택 로그 manifest는 `.godot/p128_results.csv`다. 최종 Import exit0, Main headless7,200 physics frames(120초)와 Main 창600frames 모두 exit0/오류·경고0. 로그는 `p128_final_import.log`, `p128_main_headless.log`, `p128_main_window.log`. `project.godot` 변경 없음. 자동 실행 창은 순차 실행하며 Broom 밸런스/실제 기본 내구도 손맛은 이 검사로 확정하지 않는다.

### 90초 복합 재현 결과

최종 코드의 두 실행에서30·60·90초 동일 위치/목표 장기 정체는 모두0명이었다. Customer RNG seed는115이며 Drunk의 자체 RNG와 복합 물리 결과는 실행마다 달라질 수 있다. 아래는 좌표 추적을 추가한 마지막 실행(`p128_bounds_prompt12_8_stress.log`)이다. Queue/Checkout은 의도적 대기이므로 stuck에서 제외한다. 실제 계산대 결제 입력을 자동 대행하지 않은 관찰이다.

| 시간 | Active Customer | 30→60→90 동일 이동목표 정체 | 누적 복구 | Queue | Checkout | Exit 완료 |
| --- | ---: | ---: | ---: | ---: | --- | ---: |
| 30초 | 12 | 관찰 중 | 2 | 0 | 없음 | 0 |
| 60초 | 12 | 관찰 중 | 6 | 0 | 없음 | 0 |
| 90초 | 12 | 0 | 11 | 9 | 있음 | 0 |

90초에12명 모두 선반에서 최소1개 상품을 획득했고 queue9/checkout 활성 상태였다. 새 장애물에 복구 중이던1명은105초까지 level6 Out-of-stock/Exit fallback으로 진행했다. 기존 미결제 상품 손실 회계도 그대로 적용됐다. 바로 앞 최종 코드 실행은90초 active10/queue7/recovery7/exit2였으며 장기 정체0, 최소1개 상품 획득10명으로 통과했다. 장기 정체 판정은30·60·90초 세 표본이 모이는90초에 확정한다. NPC id별 state/position/route/current·next waypoint/거리/progress/point occupancy/goods/claims/nearby bodies/slides/exceptions/recovery 상태를 로그에 남긴다. Rat 이동·Charge Damage와 전체 world progress도 함께 검사한다.

### 추가 QA 관찰 — 범위 밖, 원인 미확정

`p128_waitfix_prompt12_8_stress.log` 한 실행에서 Boss 누적3D 이동량3,981.62m와 빈 배경 캡처를 관찰했다. 당시 좌표를 기록하지 않아 맵 밖 낙하라고 확정할 수 없다. 이를 숨기지 않고 테스트에30/60/90초 Rat/Player/Cart 좌표와 y<-2 최초 감지 로그를 추가했다. 추적 재실행은 Boss22.25m, Rat y≈0, Player y≈0, bounds 감지 없음으로 재현되지 않았다. 기본 게임 경계/장시간 무입력·고HP 전투 조건과의 관계는 미확정이다. 기존 자동 assertion은 두 실행 모두 PASS지만 이것을 전투 안정성 보장으로 해석하지 않는다. 요청된 세 수정 범위 밖의 Boss/World 정책은 변경하지 않았으며 다음 gameplay-qa Auditor에서 이 관찰을 우선 재확인한다.

### 수동 검사 / Known Issues

사람의 실시간 A~G 검사는 미수행: Tourist1~2분 복합 관찰, Product/Cart 길막, 같은 Rack point 경쟁,1280×720 Checkout, 일부 미하역 후 회수 summary, countdown, 두 번째 배송을 확인한다. 스크린샷 확인과 실제 자동 창 입력은 수동 손맛 판정과 구분한다.

Known TODO 유지: NPC Knockdown Mesh/Collider mismatch; Cart Contact Repeated Damage; Day Reset Prototype; Monster/Character visual overlap; Extreme Cart overload Chaos; simple waypoint 유지(이번 generic recovery 추가); KING RAT contact sound/screen final polish; Broom balance는 기본 내구도 수동 검증 후 결정. 수동 확인이 정상이면 gameplay-qa Auditor 재검사 후 Round/Day Progression 준비 상태이며 해당 기능은 구현하지 않았다.

## Prompt 12.7 — Attack Phase Correction / Held Weapon Collision

2026-11-10 구현·자동 검증 완료. Prompt 12.6 커밋의 clean working tree에서 시작. 아래 정책은 12.6의 Approach 복귀 및 Charge 실행 pause/resume 정책을 대체한다. 62개 스크립트 / 3,358 PASS / 0 FAIL / 최종 오류·경고0, 최종 선택 실행 모두 종료0. 사람의 실시간 수동 검사는 미수행. `project.godot` 변경 없음. commit/amend/reset/push 없음.

환경: Project C:\Users\JHS\orca\night-shift-mart, Godot D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe. res:// 경로 변경 없음.

### 실제 원인과 수정 전 재현

- Main의 실제 Grab→Hammer Swing으로 Approach/Telegraph/Charge를 각각 재현했다. `.godot/p127_before_prompt12_7_phase.log`에 before/after state, attack instance, target ID, velocity, AI velocity, recoil, remaining을 기록했다. Approach 후 HOLD, Telegraph 후 동일 TELEGRAPH, Charge 후 동일 CHARGE 복귀를 확인했다. Approach 재개/Charge 취소 기대 검사 2 FAIL. 기존 Approach도 Aggro/target 자체를 지우지는 않았지만 HOLD→새 Decision이었으며 같은 대상의 명시적 접근 재개가 없었다.
- 12.6은 `attack_committed`가 Charge까지 살아 있고, 피격 시 `state=CHARGE`를 보존하며 `_left`를 반응 동안 pause했다. 따라서 recoil 이후 남은 같은 돌진을 다시 실행했다. 12.7에서는 양수 유효 Damage가 Charge에 들어오는 순간 `cancel_attack("combat_hit")`로 실행을 끝낸다.
- Held 무기는 기존 RigidBody World layer를 유지했다. Rat↔Weapon 예외는 성공한 melee hit 이후 recoil 동안만 존재해, 그냥 들고 있는 무기는 여전히 movement body를 막았다. 수정 전 3초 idle held 검사에서 Bat/Hammer/Broom의 무기 slide contact가 각각 102/111/117 ticks, symmetric pair=false였다(총 6 FAIL). 이번 평평한 시험 배치에서는 최종 중심 거리는 약1.33m였으므로 항상 긴 거리에서 완전히 멈췄다고 주장하지 않는다. 실제 물리 길막 접촉과 누락된 pair policy를 재현한 것이다.

### 최종 Phase 정책: CONTINUE / CONTINUE / INTERRUPT

- **APPROACH:** `is_aggro/aggro_target`가 전투 의도이며 아직 Telegraph instance는 없다. `interrupt_approach()`는 이동 interruption 계수만 올리고 `_approach_resume_target`을 저장한다. Damage/Flash/Recoil/Stagger 동안 움직임을 멈춘 뒤 같은 Player의 PURSUIT로 복귀한다. 다른 damage instigator도 이 복귀 대상을 교체하지 않는다. 다음 거리/경로 판단에서 전체 Telegraph를 시작해야 Charge할 수 있다. Aggro 종료/대상 무효 시에는 기존 유효성 정책을 따른다.
- **TELEGRAPH:** 기존 12.6 overlay 정책 유지. 같은 state/attack instance/주황색/`!` 신호를 유지하고 반응 중 timer pause. `resume_telegraph()`는 남은 시간을 그대로 사용하며 Commit/Start count를 올리지 않는다. 새 위치에서 Player 방향을 다시 확인하고 실제 Charge 시작 순간 방향 lock.
- **CHARGE:** 실제 양수 유효 Combat Damage에서 수평 velocity/AI velocity를 즉시0으로 만들고 current instance를 끝낸다. `ended_attack_instance_id`와 `charge_interrupt_count`로 추적한다. Charge started/resume/pending과 남은 실행 시간을 제거한다. incoming recoil은 정상 적용하고 environmental rearm 때문에 첫 interrupt recoil이 사라지지 않게 한다. Recoil/Stagger→기존 Brief Hold→새 Combat Decision. 기존 charge cooldown을 보존하며 다음 공격은 새 ID와 전체 Telegraph를 사용한다. Damage 없는 외력은 취소하지 않는다.
- Hold Ground, Contact10HP/1초 cooldown/입력 감쇠/카메라/no Knockdown, Charge30HP/Knockdown, Neutral/Aggro/Food, Weapon 수치 및 non-blocking Character 정책은 변경하지 않았다.

### Held melee collision lifecycle

- WeaponBody가 Grab 성공 시 현재 모든 Monster와 양방향 pair exception을 소유한다. 새 Monster 생성도 이미 Held인 무기에 즉시 등록한다. Monster removal은 weak reference와 tree-exiting callback을 정리한다.
- Held 동안 예외는 recoil 종료와 무관하게 유지된다. Drop/Throw의 `end_carry()`에서 즉시 양쪽 예외를 제거한다. Break/직접 Delete/Monster Delete도 정리한다. Rat의 이전 임시 recoil-weapon 예외 코드는 제거하여 두 주체가 서로의 예외를 해제하지 않게 했다.
- CombatTarget의 Area 기반 `contact_push()`도 Held melee를 제외한다. 물리 pair만 제외하고 Area의 가상 몸밀기를 남기는 문제를 방지한다. Sweep/ShapeCast는 기존 Monster query로 Damage를 주며, 들고만 있으면 Damage가 없다. World/Shelf/Cart/Product layer/mask와 실제 RigidBody 운반·낙하·투척은 유지한다.

### 검사 계약 변경 / 실패 이력

- 12.4 hold 검사의 recoil 만료 collision restore 기대를 Held 전체 예외 및 Drop restore로 변경했다. 12.5/12.6의 Charge 피격 후 동일 실행 유지 기대는 이번 명세에 따라 interrupt/end로 변경했다. Telegraph continuity, 피해량, 물리 recoil, target/path 유효성, neutral/contact 검사 기준은 유지한다.
- Held 길막 제거 뒤 접근 시험의 Hammer swing 중 Rat이 몸 접촉 HOLD 거리까지 도달해 첫 수정 재검사에 Approach 1 FAIL이 있었다. 접근 중 타격을 분리하기 위해 해당 fixture의 pursuit speed만1.5로 제한했다. 게임 속도는 변경하지 않았다. 최종 결과는 아래에 기록한다.

### 자동 검증 결과와 재현 수치

- 기존 58개 스크립트와 신규4개(phase/held/lifecycle/sources)를 실제 창에서 `--path . --fixed-fps 60 --script res://tests/<name>.gd --quit-after 24000 --log-file ...` 방식으로 순차 검증했다. 최종 합계: **62개 / 3,358 PASS / 0 FAIL / 0 ERROR / 0 WARNING**, 모두 종료0. 최종 선택 로그 목록 `.godot/p127_results.txt`; 최초 전체 `.godot/p127_suite_status.txt`, 재검사 `.godot/p127_final_status.txt`, 압박 재완주 및 Main `.godot/p127_main_status.txt`.
- 신규 Phase71 PASS: 실제 Main Grab/Swing에서 Approach Hammer의 첫 반응 종료 상태 PURSUIT, target 유지, 아직 instance0. Telegraph Hammer는 같은 instance1 유지. Bat/Hammer/Broom의 실제 돌진 도중 Swing Hit 모두 즉시 수평 motor0, instance1 종료, 반응 후 HOLD, 같은 Charge 재개 없음. 기존 cooldown 후 새 ID2/전체 Telegraph→두 번째 Charge 확인.
- Telegraph 통제 회귀:0.65초 중0.30초 사용 후 남은0.35초→Hammer 반응 후0.35초 그대로. 이어 Bat을 맞아도 Commit1/Start1/Resume2/Charge1. 동일 경고 재시작 없음.
- 신규 Held15 PASS: 세 무기 모두3초 idle 접근에서 Rat↔Weapon slide collision0 ticks, 중심 거리1.280m, Rat Damage0, 양방향 pair=true. 무기 길이가 movement body를 막지 않는다.
- 신규 lifecycle37 PASS: 세 무기의 Grab/Drop/재Grab/Throw, 새 Monster 등록/삭제, 실제 released weapon 충돌 Damage, Break/Delete 정리. World mask 유지. 새로운 Monster 추가 시 기존 Held 예외 즉시 적용.
- 신규 sources28 PASS: 실제 Main의 Frying Pan 투척/빈 Cart/Cart Bomb 충돌 전달로 Charge instance를 한 번만 종료하고 Flash/Recoil 유지. 여기서는 충돌 경로 재현성을 위해 Rat motor만 고정한 Charge phase fixture를 사용하며, 실제 움직이는 Charge 중 무기 타격은 phase 검사에서 별도로 검증했다. Damage0 push는 Charge를 취소하지 않는다.
- 기존12.1 이동 Swing 카메라 간격2 FAIL은 Rat을 순간 재배치한 직후의 physical carry 정착 과도 상태였다. 해당 fixture에30 physics frame 정착만 추가했고 기준0.1m는 그대로 유지했다. 재검사56 PASS, 최소간격 Bat0.469/Hammer0.438/Broom0.411m. Player/카메라/무기 motor 코드는 수정하지 않았다.
- 기존12.5 pressure에서 Broom Charge7회가 실제 Hit으로7회 즉시 취소돼 관찰된 Charge motor tick0 조건1 FAIL. 이번 명세에 맞춰 실제 Damage가 모든 실행을 중단한 경우를 인정하고, 취소수=Charge interrupt수 및 Hit수 검증을 유지했다. 움직이는 motor7.5m/s→Hit 즉시0은 신규 Phase가 별도 보장한다. 4,000-frame 제한을 사용한 첫 압박 재검사는 전체3종30초 전에 종료되어 최종 결과에서 제외했고24,000-frame 한도로 재실행하여3종 각각30초를 완주했다.
- Hold Ground pressure의 AI 추가 후퇴는 Bat/Hammer/Broom 모두0m. 기존 Contact45개 및12.3 Contact41개, Recoil96개 검사를 통과했다. 수치/일반 접촉 피해/차지 피해/중립/군중/고객 동작의 기존 회귀 기준은 유지한다.

- 최종30초 압박: Bat32 Hit / Commit7 / Start7 / Resume14 / Charge7 / Charge interrupt0 / 최대 실행 공백4.62초. Hammer16 Hit / Commit7 / Start7 / Resume13 / Charge6 / interrupt0 / 공백5.32초. Broom53 Hit / Commit7 / Start7 / Resume14 / Charge7 / interrupt7 / 공백5.10초. Broom의7회는 실제 Damage가 시작한 Charge를 중단한 결과이며 같은 실행의 재개가 아니다. HP/내구도를 늘리고 떨어진 무기를 재배치해 실제 입력으로 다시 줍는 통제 시험이다.
- 최종 import `--headless --path . --editor --import --quit`, Main headless7,200 ticks, Main window-mode600 ticks 모두 종료0, ERROR/SCRIPT ERROR/WARNING 없음. `git diff --check` 통과. `project.godot` diff 없음. `.godot` 실행 로그는 로컬 검증 산출물이며 Git에 추가하지 않았다.

### 수동 확인 및 Known Issues

사람의 실시간 수동 테스트는 미수행. A Approach Hammer 후 같은 대상 재접근/새 전체 예고, B Telegraph Hammer 후 동일 예고, C 실제 Charge Hammer 후 중단/반동/새 판단, D Broom idle 접근 허용, E 실제 Sweep의 큰 push, F Drop/Throw 물리 복구를 확인한다. 자동 창 입력 검사는 수동 손맛 판정이 아니다.

Known TODO 유지: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap, Extreme Cart overload Chaos, Simple waypoint navigation limits, KING RAT contact sound/screen feedback final polish. QA Agent/Skill, 새 공격/무기/Boss/진행 시스템/최종 효과는 추가하지 않았다.

## Prompt 12.6 — Attack Phase Separation / True Telegraph Continuity

2026-11-07 구현·자동 검증 완료. Prompt12.5 완료 상태의 clean working tree에서 시작했다. **58개 스크립트 / 3,207 PASS / 0 FAIL / 최종 오류·경고0**, 모두 종료0. 실제 창 캡처의 경고 표시는 확인했지만 사람의 실시간 수동 전투 손맛 검사는 미확인이다. `project.godot` 변경 없음. commit/amend/reset/push 없음. 아래 정책은12.5의 반복 최소0.25초 재예고와 Charge→Telegraph→재실행 정책을 대체한다.

### 12.5의 실제 동작과 사용자 의도 차이

- 실제 Main에서 Bat/Hammer/Broom Grab→Swing으로 Telegraph 도중 Hit을 재현했다(`.godot/p126_before.log`). 피격 직후 Bat/Broom은 RECOIL, Hammer는 STAGGER, 경고 text는 각각 `-22/-12/-48`로 바뀌었다. 세 경우 모두 Commit1/Resume1이지만 관찰된 Telegraph 재진입1이었다. **새 Commit이 발생한 것이 아니라**, 별도 intent만 살아 있고 상태·주황색·`!` 표시가 끊겼다가 다시 나타난 것이 문제였다. 경고 연속성6개 및 Charge 재Telegraph1개, 총7 FAIL을 수정 전 확인했다.
- `receive_impact/_on_damage`의 상태 치환, `advance_committed_attack`의 TELEGRAPH 재설정과0.25초 resume timer, Charge 피격 시 `_charge_started=false`가 원인이었다. 후자는 동일 intent라도 실행을 다시 시작하고 방향·duration을 다시 만들었다. 이전 완료 보고의 “재예고/재실행 포함”은 실제로 이 동작을 포함했다.

### Phase별 Hit 규칙

- `attack_phase`는 COMBAT_APPROACH/TELEGRAPH/CHARGE와 비공격 NONE을 구분한다. 기존 PURSUIT/REPOSITION은 미확정 Approach다. `interrupt_approach()`는 실제 Damage 때 접근 count를1회 올리고 route를 폐기한다. 정상 Recoil/Stagger→기존0.2초 HOLD→새 Combat Decision을 거친다. 저장된 intent/Telegraph는 없으며 다음 Telegraph가 생기면 전체0.65초의 새 Commit이다. HP만 깎는 damage 경로와 Weapon/Product impact 모두 같은 정책이다.
- 유효 대상·거리·cooldown·World lane을 통과한 기존 Decision의 `begin_telegraph()`가 true Commit point다. `attack_instance_id`를 그때 생성하며 Approach에서는 생성하지 않는다. ID는 진단용으로 마지막 값을 유지하지만 활성 여부는 `attack_committed/telegraph_active`로 구분한다.
- Committed Telegraph는 피격돼도 **State.TELEGRAPH 그대로**다. Recoil/Reaction timer와 `_attack_stagger_left`가 별도 반응을 적용하며 AI 이동보다 우선한다. Hammer의 기존0.45초 Stagger와0.25초 recoil, Flash/몸 tilt/실제 world collision을 유지한다. 강한 overlay 중 Contact Damage는 비활성화한다. 원래 공격 위치로 복귀하거나 추가 backward reposition하지 않는다.
- Telegraph body 기본색은 주황색으로 유지하고 Flash overlay를 잠깐 올린다. 기존 Label3D는 피격 중 `! -피해량`, Flash 종료 후 `!`를 유지한다. 흰 Flash가 몸 색을 가려도 경고 표시는 사라지지 않는다. Approach는 기존 보라색 몸/COMBAT_APPROACH, 피격 후 RECOIL/STAGGER 표시여서 확정 공격과 구분된다. 새 UI/Audio/Animation 시스템은 없다.
- Telegraph timer는 반응 동안 pause하고 `resume_telegraph()`는 pending/counter만 처리한다. full duration·minimum warning·enter 이벤트를 다시 설정하지 않는다. 경고를 계속 표시하므로 별도0.1~0.15초 보정도 넣지 않았다. 실제 통제 검사에서0.65초 중0.30초 사용→남은0.35초→Hammer 반응→0.35초 그대로, 이어 Bat Hit 후에도 같은 ID로 남은 시간이 보존됐다. 늦은 Hit의 남은0.0333초도 반응 후0.0333초에 실제 motor가 시작했으며, 반응 동안에도 `!`가 계속 보였다.
- Charge phase·방향 lock·start count·실제 motor를 같은 physics tick에 시작한다. Charge 중 피격은 기존 Damage/Flash/Recoil/Stagger를 적용하고 **동일 실행의 남은 시간만 pause**한다. 실행 방향·duration·start count·대상별 hit guard를 새로 만들거나 Telegraph로 돌아가지 않는다. 반응 종료 후 남은 실행만 이어가므로 새 launch로 집계하지 않는다.30HP/Knockdown/동일 대상 중복 방지/비유도 dodge 유지.
- Target Downed/삭제, Defeated, Aggro 종료, 준비 경로1.25초 연속 불가 시 기존 cancel 정책을 유지한다. 일시적인 경로 차단도 동일 경고와 남은 시간을 유지한다. Neutral Food/Zone Roam, harassment, Hold Ground, Contact10HP/1초 cooldown/control/camera/no Knockdown, Weapon/Product/Cart 수치는 변경하지 않았다.

### 계수 / 검사 / 수동 기준

- 새 이름 `new_attack_commit_count`, `telegraph_resume_count`, `charge_start_count`는 기존 실제 계수의 읽기 alias이며 `telegraph_start_count`, `approach_interrupt_count`, `attack_instance_id`를 추가했다. Resume는 Start/Commit을 올리지 않는다. 실제 Hammer→반응 완료→Bat→반응 완료→Charge 통제 검사: **ID1 / Commit1 / Start1 / Resume2 / Charge1**. 반응 중 여러 hit이 겹치면 반응이 끝나는 실제 Resume 이벤트만 센다.
- 신규3개: `prompt12_6_phase.gd`는 세 무기의 실제 Grab/Swing 및 State/경고/ID 연속성·물리 변위·단일 Charge, `prompt12_6_approach.gd`는 세 무기 접근 중단과 실제 frying_pan 투척, `prompt12_6_continuity.gd`는 정확한 timer·중첩 stagger·반복 hit 계수·늦은 hit·Charge clock/direction/no retelegraph를 검사한다. 초기 신규71 PASS/오류0.
- 근접 Approach fixture는 Telegraph가 먼저 시작되지 않도록 시험에서만 charge_range/desired_attack_distance를0.1m로 두고 실제 pursuit motor와 held Swing을 사용한다. 피격 후 즉시 정상 범위를 복원해 HOLD 뒤 실제 Decision을 검사한다. 세 무기 모두 interrupt1/Hold13ticks/새 Telegraph0.65초였고 recoil Z 변위는 Bat0.420m/Hammer0.990m/Broom1.372m. 이 값은 진행 중 접근 fixture의 반응 전체 변위이며0.25초 단발 통제 force 측정과 혼동하지 않는다. Product는 정상9m 거리에서 실제 투척으로 Approach 중단을 확인했다.
- 기존12.5 intent 검사는 reaction 종료를 state 재진입이 아닌 overlay 종료로 관찰한다. 사용자 정책 변경에 따라 늦은 Hit의0.25초 재예고 기대를 “반응 중 경고 유지+정확한 remainder”로, Charge2 기대를 “단일 Charge+no Telegraph Resume”로 교체했다. 경로 차단의 HOLD/재예고 기대도 동일 Telegraph 연속성으로 바꿨다. Damage/Push/대상 유효성/경로 차단/Charge 피해 중복 방지 기준은 유지한다. pressure에는 Commit=Start 및 Charge≤Start 검증3개를 추가했다.
- 최종30초 지속 압박(`p126_suite_prompt12_5_pressure.log`): Bat32Hit/Commit7/Start7/Resume14/Charge7/최대 실행 공백4.62초, Hammer14Hit/Commit7/Start7/Resume4/Charge7/공백5.25초, Broom39Hit/Commit6/Start6/Resume12/Charge6/공백5.32초. 의도 취소는 모두0. 관찰된 TELEGRAPH 상태 진입도7/7/6으로 Start와 일치한다. 이번 Charge count에는 피격 재실행이 포함되지 않는다. 기존과 같이 HP/내구도를 늘리고 Knockdown으로 떨어진 무기를 가까이 재배치해 실제 LMB로 다시 줍는 통제 압박 시험이며 사람의 무중단 공격/DPS 측정이 아니다.
- 실제 창 캡처 `p126_approach_sledgehammer.png`, `p126_telegraph_sledgehammer.png`를 직접 확인했다. Approach 표시와 피격 중 흰 몸/`! -48` 경고가 구분된다. 이는 정지 화면 확인이며 사람의 실시간 전투 손맛·읽기 쉬움 확정은 아니다. 신규 시험의 `-- --capture` 옵션으로 재생성할 수 있다.
- 최종 전체 결과: 기존55개3,136 PASS(기존3,133의 정책 변경 반영 및 계수 검증3 추가) + 신규3개71 PASS(Phase26/Approach28/Continuity17) =58개3,207 PASS. 최종0 FAIL/0 SCRIPT ERROR/0 ERROR/0 WARNING, 모두 종료0. 선택 로그 목록 `.godot/p126_results.txt`, 전체 실행 상태 `p126_suite_status.txt`, 최종 Phase/Continuity 재검사 `p126_final_status.txt`. 중복 실행은 PASS 합계에 포함하지 않았다. 수정 전7 FAIL 로그는 그대로 보존했다.
- 실행 환경: Project `C:\Users\JHS\orca\night-shift-mart`, Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. Import, Main headless7,200ticks(120초 분량), 실제 창600ticks 모두 종료0·오류·경고0 (`p126_final_import.log`, `p126_main_headless.log`, `p126_main_window.log`). 실제 창 입력 검사는 순차 실행했다.
- 기존 무기0.25초 통제 force 측정은 Bat0.342m/Hammer0.739m/Broom0.986m, TV0.528m/Loaded Cart0.664m 유지.12.3 Hammer Recoil96 PASS,12.4 Contact45 PASS, Hold41 PASS이며 세 무기 압박 모두 AI 후퇴0m/Reposition0ticks. Neutral/Aggro/Food/Zone/Active Combat, Customer/Tourist/가족 이벤트, Product/Cart, 피해·내구도·비차단 군중 회귀도 통과했다.
- `git diff --check` 공백 오류0, `project.godot` 변경 없음. KING RAT script, 신규3개 검사와 UID, 기존12.5 검사3개, PROJECT_NOTES/README/gameplay skill 변경은 모두 uncommitted. commit/amend/reset/push하지 않았다. 수동 검사가 정상이라면 KING RAT/Melee Combat Foundation을 고정하고 Round/Day Progression으로 넘어갈 준비 상태이며 새 기능은 구현하지 않았다.
- 수동 미확인: Approach Hammer interrupt, Telegraph 중 Bat/Hammer/Broom, 같은 무기의 Phase별 비교, Telegraph 반복 Bat,30초 근접 전투. Approach는 접근을 끊고 다시 판단하는지, Telegraph는 몸만 반응하면서 동일 경고가 계속 보이는지, Charge 뒤 재Telegraph가 없는지 확인한다.
- 유지 TODO: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap, Extreme Cart overload Chaos, Simple waypoint navigation limits, KING RAT contact sound/screen feedback final polish.

## Prompt 12.5 — Persistent Attack Intent / Anti-Stunlock

2026-11-04 구현·자동 검증 완료. Prompt12.4 완료 커밋의 clean tree에서 시작했다. **Prompt0~12.4 회귀3,046 + 신규87 = 총3,133 PASS / 최종0 FAIL**, 선택된55개 스크립트 모두 종료0·오류0·경고0. 사람의 수동 전투 손맛 검사는 미확인이다. Contact physics/Screen/Sound는 확장하지 않는다. `project.godot` 변경 없음, commit/amend/reset/push 없음.

### 재현과 원인

- 실제 Main의 Grab→Swing으로 Telegraph 도중 Bat/Hammer/Broom을 맞히고 frying_pan 실제 투척도 재현했다. 기존에는 별도 공격 의도가 없고 `state`와 `_left` 하나에 준비/피격 시간을 함께 담았다. `receive_impact`/`_on_damage`가 TELEGRAPH를 RECOIL/STAGGER로 바꾸며, Hammer는 `_left`까지 Stagger 시간으로 덮었다. 이후 HOLD→일반 Decision으로 돌아가지만 Charge cooldown은 약4초 남아 있었다. 보존할 Telegraph progress가 없으므로 준비가 사라졌다.
- 수정 전 단발 시험은 피격 후3초 안에 공격이 재개되지 않았다(`p125_before.log`, `p125_before_product.log`). 수정 전 짧은 연속 압박은 Bat14hit/Charge0, Broom16hit/Charge0, Hammer4hit/Charge2였다(`p125_pressure_before.log`). Hammer도 모든 조건에서 공격 불가였다고 해석하지 않는다.

### 공격 의도 / 재개 정책

- 일반 Combat Decision이 Aggro·유효 대상·공격 거리·준비된 cooldown·열린 lane을 만족해 `begin_telegraph()`를 호출하면 commit한다. `attack_committed`, `_attack_target`, `telegraph_remaining`을 Damage Reaction의 state/_left와 분리했다. commit/resume/cancel/실제 Charge motor 실행 횟수를 진단용으로 기록한다.
- 우선순위는 Defeated→Recoil/Reaction→Stagger→기존 committed attack 재개→Charge/일반 Decision이다. 피격 중 Telegraph 진행을 멈추고, 남은 시간은 되돌리지 않는다. 복귀 시 별도 `resume_warning_left=0.25초`를 보장하며 두 타이머의 최댓값이 끝나야 실행한다. 준비된 공격은 추가0.2초 HOLD 대신 제자리 재예고로 복귀하고, 아직 commit하지 않은 일반 피격의12.4 HOLD는 유지한다.
- Bat/Hammer/Broom/Product의 Damage/Flash/Recoil/Stagger 값·조건은 그대로다. World 충돌을 무시하거나 원래 위치로 되돌리지 않는다. 새 위치에서 현재 대상을 바라보고 매 준비 tick LOS와 boss 폭을 포함한 swept lane을 다시 검사한다. 공격 거리 밖으로 밀려났다는 이유만으로 취소하지 않는다.
- 실제 Charge motor 시작 순간 방향을 확정하고 그 실행 중에는 추적하지 않는다. 시작 직후 피격으로 중단돼도 의도는 완료 전까지 유지하고, Recoil 후 최소0.25초 재예고를 거쳐 실행한다. 이는 준비 완료 직후 첫 이동이 거의 없는 시점에 Broom이 다시 맞아 공격이 소모되던 경계 문제도 막는다. 재개한 동일 공격의 `_hit_targets`는 유지해 같은 Player에게30HP를 중복 적용하지 않는다. Charge 정상 종료 시 의도를 완료 처리한다.
- 명시적 `cancel_attack(reason)`는 Defeated, 유효하지 않거나 Downed/삭제된 대상, Aggro 종료, 준비 중 경로가1.25초 연속 막힌 경우에만 호출한다. 일시적 가림은 진행을 보존하고 열린 뒤 최소 경고를 다시 준다. 일반 피격은 취소 API를 호출하지 않는다. 실제 막힘 취소 뒤에는 기존 route/reposition Decision으로 복귀한다.
- Neutral Food/Zone Roam, 지속 harassment, Hold Ground, non-blocking 군중, Contact10HP/1초 cooldown/입력 감쇠/camera/no Knockdown, Charge30HP/Knockdown은 유지한다. Contact 손맛의 최종 Sound/Screen polish는 별도 단계다.

### 검사 이력 / 수동 확인

- 신규3개: `prompt12_5_intent.gd`(실제3무기+상품, 진행 보존, 늦은 피격0.25초, 방향 lock/dodge, 실행 경계 및 중복 피해), `prompt12_5_validity.gd`(Downed/삭제/Defeat/Aggro 종료, 일시/지속 geometry, range 밖 recoil), `prompt12_5_pressure.gd`(무기별30초 실제 Grab/Swing/전진).
- 지속 압박 fixture는 Rat/Player HP와 무기 내구도만 늘리고 실제 Charge Knockdown은 유지한다. Charge에 떨어뜨린 무기를 다시 실제 LMB로 줍도록 가까이 재배치한다. 사람의 무중단 공격/DPS 측정이 아니라 반복 피격과 반격을 함께 관찰하는 통제 시뮬레이션이다. 실제 motor 실행 횟수와 이동 tick도 요구한다.
- 최초 pressure fixture는 루프 안 입력 대기로 관찰 시간이 늘고, Knockdown 후 떨어진 무기를 줍지 않아 Bat/Hammer의 타격 수가 부족했다. physics-frame 기준30초와 재획득으로 수정했다. Broom은 별개의 실제 결함으로 준비 종료 직후 피격이 실행 의도를 소모했다. 완료 전까지 의도를 유지하고 재예고하도록 수정했다. 실패 로그 `p125_first_prompt12_5_pressure.log`, `p125_broom_diagnostic.log`, `p125_broom_boundary_fixed.log`를 보존한다.
- 기존11/11.5/11.8의 dodge fixture는 Telegraph 시작이 아니라 실제 Charge 시작 뒤 옆으로 피하도록 변경했다. 방향 lock 이후 비유도/회피/Knockdown 검증은 유지한다.11의 직접 Telegraph 호출은 명시적 provoke를 추가했다. 최초 NPC Knockdown 검사는 새 launch 대기41ticks를 더한 만큼 관찰 시각이 늦어졌으므로 기존 전체70ticks를 유지하도록 후속 대기를29ticks로 조정했다(`p125_target_prompt11_smoke.log`).
- 전체 회귀에서도 NPC 검사1개가 남아 시간 조정만으로는 불충분함을 확인했다(`p125_suite_prompt11_smoke.log`). 입력 없는 Main 물리 진단에서 LOS/world lane은 모두true였지만, Telegraph 대기 중 겹쳐 둔 NPC가 frozen Player 위 y1.809m로 올라가 Player의 x5m 회피를 platform 이동으로 따라갔다(`p125_npc_physics.log`). NPC를 대기 중 별도 위치에 두고, Charge가 시작된 뒤 Player collision transform을2ticks 갱신한 다음 원래 공격 경로에 배치하고 NPC motor를 재개하도록 fixture를 수정했다. 총70ticks 관찰·실제 Charge contact·NPC event state/Knockdown/회복 계약은 유지한다. 진단은 정상fall_count1을 확인했으며(`p125_npc_staged.log`) 실제 창 재검사 결과는 아래 최종 목록에 반영한다. 가림 로직은 원인이 아니므로 게임 코드 변경은 하지 않았다.
- 최종 신규 검사87 PASS(의도44/유효성25/압박18), 오류0. 30초 실제 전진 압박에서 Bat32hit/Telegraph 진입21/commit7/Charge 실행6/최대 실행 공백4.80초, Hammer16hit/진입16/commit6/실행6/공백5.52초, Broom39hit/진입32/commit7/실행20/공백5.40초. 모두 의도 취소0. Broom 실행20에는 피격으로 중단된 동일 공격의 재예고·재실행이 포함되므로20개의 독립 Charge나20회 피해를 의미하지 않는다. 상태 진입/이동 tick은 입력 대기 사이의 표본이며 실제 실행은 motor counter로 센다. Rat/Player 수동 손맛 검증과 구분한다(`p125_suite_prompt12_5_*.log`).
- 최종 결과: 기존52개3,046 PASS + 신규3개87 PASS =55개3,133 PASS/0 FAIL/0 SCRIPT ERROR/0 ERROR/0 WARNING. 최종 선택 로그 목록은 `.godot/p125_results.txt`, 전체 실행 상태는 `p125_suite_status.txt`, NPC 실제 창 재검사는 `p125_final_status.txt`와 `p125_final_prompt11_smoke.log`(62 PASS/종료0)이다. 첫 실패 로그를 덮어쓰지 않았으며 진단·중복 재검사는 합계에서 제외한다.
- 환경: Project `C:\Users\JHS\orca\night-shift-mart`, Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. Import, Main headless7,200ticks(120초 분량 시뮬레이션), 실제 창600ticks 모두 종료0·오류·경고0 (`p125_final_import.log`, `p125_main_headless.log`, `p125_main_window.log`). 저장한 PowerShell runner는 로컬 execution policy 때문에 직접 실행되지 않아 동일 명령을 도구 셸에서 실행했으며 정책을 변경하지 않았다.
- 회귀 측정: 동일0.25초 통제 impact의 Bat0.342m/Hammer0.739m/Broom0.986m, TV0.528m/Loaded Cart0.664m 유지.10초 DPS35.2/38.4/21.6 유지. 일반30초 Active Combat은 Telegraph7/Charge7/불필요 idle0/최대 recovery0.567초/HP10000→9790.12.4 압박의 세 무기 모두 AI 후퇴0m/Reposition0ticks이며 Customer/Tourist·Neutral/Food·Product/Cart·Contact/Charge·Hammer 근접 Recoil 회귀도 통과했다.
- 최종 `git diff --check` 공백 오류0, `project.godot` 변경 없음. KING RAT script, 신규3개 검사와 UID, 기존3개 dodge/NPC fixture, PROJECT_NOTES/README/gameplay skill 변경을 uncommitted로 남긴다. commit/amend/reset/push 없음. 수동 검사가 정상이라면 KING RAT/Melee Combat Foundation을 고정하고 Round/Day Progression으로 넘어갈 준비 상태이며 해당 기능은 구현하지 않았다.
- 수동 미확인: Bat 압박, Telegraph 중 Hammer/Broom, 연속 근접 전투, 재예고 후 dodge, 예고 종료 직전 Hit,30초 혼합 전투. 자동 검사만으로 공격 타이밍 가독성이나 최종 손맛을 확정하지 않는다.
- 유지 TODO: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap, Extreme Cart overload Chaos, Simple waypoint navigation limits, KING RAT contact sound/screen feedback final polish.

## Prompt 12.4 — Contact Impact / Hold-Ground Combat

2026-11-04 신규 작업. 사용자 reset/clean 이후 Prompt12.3 commit `7970a02`의 clean tree를 확인하고 새로 재현·구현했다. 이전 중단 작업의 구현·검사 결과를 이어받지 않는다. **구현·자동 검증 완료: 기존 Prompt0~12.3 회귀2,955 + 신규91 = 총3,046 PASS / 최종0 FAIL.** 선택된52개 스크립트 모두 종료0·오류·경고0. 사람의 수동 손맛 검사는 미확인이다. `project.godot` 변경 없음. commit/amend/reset/push 없음.

### 재현 / 원인

- 새 `prompt12_4_probe.gd`가 실제 Main에서 Hammer Grab→Swing의 성공 Hit를 먼저 확인한다. 타격 반응 후 Player를1.5m 거리로 계속 따라붙이는 통제 배치에서1.5초간 Rat 추가 후퇴4.912m, AI 후퇴 적분4.788m, Reposition90/90ticks를 재현했다(`.godot/p124_fresh_before.log`). 일반 접촉 후 옆 입력5m/s가 그대로 남고 camera offset은4ticks 뒤0.0033m에 불과했다. 이는 사람 손맛 검사가 아니라 원인 분리용 자동 재현이다.
- 기존 `_spacing_grace`가 가까운 Player에 대해 `_retreating`을 켜고3.2m까지 후퇴를 유지했다. `CombatDecision`은 cooldown 대기도 Reposition으로 보내 추가 radial/orbit 이동을 만들었다. 접촉 motor는 바깥 방향 최저 속도만0.2초 보장하고 기존 접선 운동과 입력을 감쇠하지 않았다.
- 수정 후 같은 검사: Rat 추가 이동0.124m(잔여 combat external force), AI 후퇴0m, Reposition0ticks. 접촉 후 옆 속도1.75m/s, camera0.0283m. 두 실패 계약이 통과했다(`p124_fresh_after.log`).

### Contact Impact

- Damage10HP/per-player1초 cooldown/no Knockdown 유지. 초기 수평 밀침은2.4→2.8m/s로 소폭 조정하고0.24초 동안30%까지 감속한다. 큰 수직 force를 추가하지 않는다. 접촉 순간 기존 접선 속도를35%로 줄이고 입력 목표속도·가속도는0.16초간35%, 이후0.08초에100%로 복구한다. 시점·Grab·Swing·점프는 잠그지 않으며 Charge Knockdown이 우선한다.
- 기존 Interaction camera translation을0.02→0.045m로 사용하며 기존0.25m/s 복원으로 약0.18초에 돌아온다. HP HUD는 기존 PlayerHealth 경로를 사용한다. 새 UI/Audio/공격 animation 없음.
- 몸통의 기존1.2m 수평 separation shell과 시각적 꼬리 축(local z0.65~1.8m, Player 포함반경0.42m)을 합쳐 가장 깊게 겹친 부위의 바깥 normal을 구한다. 정면/측면/꼬리 끝/꼬리 옆/회전한 Rat에 같은 sampling을 피해·Player soft separation에 사용한다. 수직 범위·가림 검사는 유지한다. 정확한 중심 겹침은 Rat local right를 fallback한다.
- 일반 contact 후보만 player_health에서 확인해 꼬리 끝도 포함한다. 기존 Charge HitArea는 확장하지 않는다. 정상 접촉은 Rat에 impulse를 쓰지 않고, hard collision exceptions를 유지한다. Damage가 없는 Rat에는 Flash 없음. 같은 tick 성공 Melee 우선/deferred contact 재검사, Recoil·Stagger·Defeated·Downed 예외와 Neutral/지속 harassment 정책은 유지한다.

### Hold Ground / Reposition

- Hit→기존 Recoil·Stagger→0.2초 HOLD→Combat Decision. HOLD는 target을 향하고 AI translation은0이다. 남은 combat external force·소화기 push는 정상 감쇠하므로 공격 외력을 인위적으로 삭제하지 않는다.
- 열린 공간에서 근접 또는 Charge cooldown만으로 후퇴하지 않는다. Player body shell 밖1.35m부터 Charge가 준비됐으면 기존0.65초 Telegraph를 시작한다. 깊은 overlap은 Player motor가 분리하고 Rat은 버틴다. cooldown 중 제자리 HOLD는 다음 공격을 기다리는 정상 상태다.
- 시야는 있지만 실제 swept attack lane이 막혔고 Charge 범위 안인 경우에만 local Reposition. 우선 lateral 방향을 선택하고 기본2m/s·최대0.375초(0.75m)로 제한한다. 옆 출구가 막히거나 보정으로 해결되지 않으면 기존 aisle route/stuck recovery를 사용한다. 단순 거리2.5m 미만·뒤쪽에 벽이 있다는 이유만으로 escape하지 않는다. 새 navigation/attack 없음.
- 무기22/18(Bat),48/40(Hammer),12/150(Broom), recoil 우선순위, Charge30HP/Push/Knockdown/4.5초 cooldown은 유지한다.

### 검사 / 변경된 계약

- 신규 `prompt12_4_contact.gd`:5방향 실제 접촉, 피해·방향·수평 변위·control/camera 복원·수직 bounce 없음·Rat 안정성·Neutral·cooldown·벽 차단.
- 신규 `prompt12_4_hold.gd`:실제3무기 Hit/짧은 HOLD/다음 Telegraph, 연속 전진 Swing,1.5m 근접, 중심 overlap, 물리 corner/blocked lane 탈출. 최종 신규 검사에서도 열린 공간 Bat13/Hammer4/Broom16 추가 Hit, Telegraph2/3/2회, 모두 AI 후퇴0m/Reposition0ticks.5방향 Player outward 변위 약0.425m/Rat0m, 중심 overlap은0.75초 후 간격1.266m/Rat0.0096m(바닥 정착)였다. corner/blocked lane에서도 기존 경로 탈출 뒤 Telegraph까지 통과했다.
- 기존 후퇴 강제/항상 orbit 기대만 HOLD 계약으로 교체했다.11.8 관찰은 cooldown/brief hold의 의도적 대기를 인정하되, 공격 준비·거리 조건을 만족하고도 멈추면 idle로 계산한다. 기존30초6회 이상 공격/비전투0/회복1초 미만 기준은 유지한다. 첫 관련 검사에서Telegraph7/Charge7, cooldown 포함HOLD19초, 공격 준비 후 불필요 idle0, recovery0.567초였다.
- 12.3 Approach 재현 fixture는 charge_range0.1로 실제 Approach를 명시한다. 일반 side shell 밖 검사도 꼬리가 없는 측면1.32m로 옮겨 broad-area만으로 피해 없음 계약을 유지한다. 기존 Hammer recoil/Charge 중복/no-deadlock/Product/Cart 회귀 기준은 유지한다.
- 관련 회귀 최초 실패:12.3 contact1개는 local tail 옆 밀침을 무조건 world+Z로 기대했다. 동일한0.2m displacement 기준을 실제 바깥 normal에 투영하도록 고쳤다.12.3 recoil에서는 frozen Player 준비 단계의 tail bump timer가 다음 시험에 남아 정지 Swing을 빗나가게 했다. 각 독립 시험의 body bump와 Rat facing을 초기화했다. 최초 실패는 `p124_fresh_target_prompt12_3_contact.log`, `p124_fresh_target_prompt12_3_recoil.log`에 보존한다.
- 추가로 Hold Ground에서1.5m 근접 Hammer의 머리 collider가 자기 타격의 Recoil 경로를 막는 것을 실제 slide collider 로그로 확인했다(`p124_fresh_recoil_diagnostic.log`, `p124_fresh_recoil_fixture.log`). 성공한 Melee의0.25초 Recoil 동안 해당 held Weapon↔Rat 쌍만 충돌 예외로 두고, 종료·Drop·삭제·Rat exit 시 양쪽 예외를 정리한다. World/Cart/Product와 던진 Weapon은 유지한다. 이 수정 후 같은 근접 검사0.673m Recoil이며 신규 검사에 양방향 복구·Drop·삭제를 추가했다. 지역 변수 type inference 오류2건은 각각 Node/Vector3 명시로 수정했고 실패 로그 `p124_fresh_recoil_pair.log`, `p124_fresh_retry_prompt12_3_contact.log`를 보존한다.
- 전체 회귀 최초11.5의 진열대 우회 검사1개 실패(`p124_fresh_suite_prompt11_5_smoke.log`): Rat은x=-4.72까지 실제 우회하고 열린 swept attack lane/거리6.99m에 도달했으나, 새 HOLD 때문에 옛 기준 z>15.8까지 계속 이동하지 않았다. cooldown을 풀고3ticks 내 Telegraph 진입+실제 lateral detour+열린 lane을 함께 요구하도록 계약을 바꿨다. 임의 좌표 통과보다 실제 공격 가능성을 확인하며, 실패 로그는 보존했다. 독립 재검사58 PASS/종료0/오류0 (`p124_fresh_final_prompt11_5_smoke.log`).
- 전체12.1 투척 내구도 검사3개 실패(`p124_fresh_suite_prompt12_1_smoke.log`): frozen Rat의 physics tick만으로 melee collision 예외를 제거하면 Drop 후에도 예외가 남아 실제 투척 피해가 누락됐다. WeaponBody 기존 end_carry에서 carry_ended signal을 보내 Drop/Throw 순간 동기적으로 복구하고, tree_exiting에도 연결했다. timer 종료/Drop/삭제 시 signal도 해제한다. 신규 Drop 검사는 Rat motor를 켜지 않아도 양쪽 충돌이 즉시 복구되는 것을 요구한다. 최종 투척·내구도56 PASS, Hold/충돌 복구41 PASS, Hammer recoil96 PASS 모두 종료0·오류0 (`p124_fresh_final_prompt12_1_smoke.log`, `p124_fresh_final_prompt12_4_hold.log`, `p124_fresh_final_prompt12_3_recoil.log`).
- 최종 전체52개 스크립트/3,046 PASS/0 FAIL/0 ERROR/0 WARNING, 모두 종료0. 선택 목록 `.godot/p124_fresh_results.txt`, 순차 실행 `.godot/p124_fresh_suite.txt`, 재검사 `.godot/p124_fresh_final_status.txt`. 신규 probe5/contact45/hold41=91, 기존 회귀2,955. 최초 실패·중복 재검사·진단 전용 실행은 PASS 합계에 중복 포함하지 않는다. 이번 작업 로그는 `p124_fresh_*`이며 이전 중단 작업 로그는 사용하지 않았다.
- 새 PC Project `C:\Users\JHS\orca\night-shift-mart`, Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. 최종 Import와 Main headless7,200ticks(120초 분량 시뮬레이션), 실제 창600ticks 모두 종료0·오류·경고0 (`p124_fresh_import_checked.log`, `p124_fresh_main_headless.log`, `p124_fresh_main_window.log`).
- 최종0.25초 동일 초기 상태 단발 외력 비교: Bat0.342m/Hammer0.739m/Broom0.986m, TV 대표 impulse0.528m/Loaded Cart 대표 impulse0.664m. 실제 투척·Cart 충돌은 별도 smoke 통과. 10초 무기 DPS35.2/38.4/21.6 유지. Force 비교는 직접 impact를 넣은 통제 측정이며 실제 Swing 변위와 혼동하지 않는다.
- 최종30초 관찰 Telegraph7/Charge7/불필요 idle0/비전투0/최장 회복0.567초, HP10000→9790. Chaos 구매 손님11/최대 queue9/추적138ticks/보스 이동38.524m/HP10000→9630으로 기준 통과. Customer/Tourist/non-blocking 군중·Aggro·Product/Cart·무기 회귀 통과.
- `git diff --check` 공백 오류0. `project.godot` 변경 없음. 모든 변경 uncommitted이며 commit/amend/reset/push하지 않았다. 수동 결과가 정상이라면 Combat Foundation을 고정하고 Round/Day Progression으로 넘어갈 준비 상태다. 해당 기능은 구현하지 않았다.
- 수동 미확인: 꼬리/정면/측면 접촉 손맛, Hammer/Bat 전진 압박, Broom push 뒤 hold, Hammer Miss 접촉 위험, 일반 contact vs Charge,30초 근접 혼합 전투. 자동 검사로 무게감·멀미 여부를 확정하지 않는다.
- 유지 TODO: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap Final Combat Polish, Extreme Cart overload Chaos, Simple waypoint navigation limits.

## Prompt 12.3 — Sledgehammer Recoil Reliability / KING RAT Contact Damage

2026-11-02 구현·자동 검증 완료. **Prompt0~12.2 회귀2,818 + 신규137 = 총2,955 PASS / 최종0 FAIL**, 49개 스크립트의 선택된 최종 로그 오류·경고0. 시작 Git clean. 아래 정책은12.2의 무피해 일반 접촉·밀착 측면 탈출 정책을 대체한다. 새 Weapon/Boss/Attack/Navigation/Multiplayer/Round 기능은 추가하지 않는다. `project.godot` 변경 없음, commit/amend/reset/push 없음.

### 재현과 원인

- 실제 Main·Player·물리 Hammer Grab→Swing 경로를 사용했다. 첫 성공 Hit 뒤 실제 무기 cooldown이 끝나면 두 번째 Swing을 하고, Player 정지/5m/s 걷기/10m/s 고속 접근과 Rat 정지/Approach/Reposition/Charge Recovery를 비교했다. Sprint Input Map은 없으므로 시험 중 이동속도만 변경했다. 관찰 시 Rat HP만10000으로 늘렸다.
- 핵심 원인: 강타의 `_on_damage`가 Stagger 재발동 보호를 위해 `_recoil_wait`까지2초로 올렸다. Hammer cooldown1.35초 뒤 다음 실제 Hit 때에는 대기0.65~0.68초가 남아 `_recoil_left=0`이었다. Damage48/impulse40/Flash는 발생해도 Recoil 상태에 들어가지 않아 일반 external velocity만 AI에 합산됐다. 첫 강타의 오래된 recoil_velocity 값이 남아 있어 값만 보면 적용된 것으로 오인할 수도 있었다.
- 수정 전 실제 Approach 속도 약4.8m/s에서 두 번째 Hit의0.2초 투영 변위는 정지 Player0.143m / 걷기0.156m / 고속0.156m. Rat 정지·Player 정지 fixture에서는 Recoil이 누락돼도 피격 뒤 AI 후퇴가 같은 방향으로 움직여0.948m로 보였다. 따라서 거리만 보지 않고 recoil timer/상태/AI 속도를 함께 검사한다.
- Player body correction은 Player에만 적용됐으며 Rat 외력을 직접 상쇄하는 경로가 아니었다. Stagger가 velocity를0으로 초기화하는 문제도 아니었다. 보조 취약점으로 Melee 방향이 Player→Rat 벡터 하나뿐이어서 중심이 겹치면0벡터가 될 수 있었다.
- 실패 원본: `.godot/p123_recoil_before.log`, `p123_recoil_before2.log`, `p123_recoil_approach_before.log`. 초기 Approach fixture가 가까운 거리의 Reposition 분기를 타는 것을 로그에서 확인하고, 시험용 거리/경로 조건을 명시해 실제4.8m/s Approach를 재현했다. Reposition 조건의 정상 Miss는 더 가까운1.5m 배치로 타격 자체를 보장하고 검사했다. 성공할 때까지 무조건 반복한 것이 아니다.

### Recoil 우선순위 / 무기

- Melee 성공 이벤트에만 공통 `receive_impact`의 선택적 `melee_hit=true`를 전달한다. 기존 once-per-swing 대상 집합과 무기 cooldown이 중복을 제한하므로, 새로운 Swing의 성공 Hit는 Stagger/environment rearm과 별개로0.25초 Recoil을 시작한다. 단순 외력·상품/Cart의 환경 충돌은 기존 재발동 보호와 Stagger2초 보호를 유지한다. 무적을 추가하지 않는다.
- 우선순위는 Defeated → Combat Recoil → Stagger/짧은 reaction → Charge → AI movement. Recoil 동안 AI desired velocity는0이며, 반대 방향의 잔여 external velocity가 현재 recoil을 상쇄하지 못하게 투영 성분만 제외한다. 실제 `move_and_slide`의 Wall/Shelf/Cart 충돌은 유지해 장애물을 관통하지 않는다. Player body correction은 계속 Rat velocity에 쓰지 않는다.
- 방향은 기존 안정적인 Player→Rat 수평 방향을 유지하고, 중심이 거의 같으면 해당 sweep 방향→Player facing 순으로 fallback한다. Player 이동속도를 impulse에서 빼지 않는다. `last_ai_velocity`, `last_impact_impulse`는 검사·진단을 위한 마지막 적용값이다.
- Bat22 Damage/18 Knockback, Hammer48/40, Broom12/150을 유지했다. Hammer Stagger45 이상/0.45초와 재발동2초도 유지한다. Broom의 거리 확보 역할을 Hammer로 대체하지 않는다. Flash/pose/기존 weapon hit-stop·camera kick·내구도 규칙은 그대로다.

### 일반 Contact / Neutral / Charge

- 기본 `contact_damage=10`, `contact_knockback=2.4`, `contact_damage_cooldown=1.0초`. Rat의 CharacterHitArea 후보 중 수평거리1.23m 이내·수직 범위·가림을 검사한다. 넓은 HitArea에 들어온 것만으로 피해를 주지 않는다. Player별 cooldown dictionary는 대상 제거 시 정리하며 Cart Contact Repeated Damage와 공유하지 않는다.
- 피해 성공 시 Player motor에0.2초 동안 바깥 방향 속도2.4m/s를 보장한다. 안쪽 입력으로 즉시 상쇄하지 못하지만 옆 이동·시점·점프는 유지하고 실제 world 충돌로 이동한다. 기존 camera_impact0.02m를 재사용한다. 별도 Audio system/공격 animation 없음. 일반 접촉은 Knockdown을 시작하지 않는다(HP0의 기존 Downed는 유지).
- 접촉 후보는 해당 physics tick의 무기 sweep이 끝난 뒤 deferred로 재확인한다. 그 사이 성공한 Hit가 Recoil/Stagger를 시작했다면 피해를 취소한다. Recoil/Stagger/짧은 AI reaction/Defeated/Downed·Knockdown Player에게는 일반 Contact 피해 없음. 정상 Roam/Seek/Approach/Reposition/Recovery에는 가능하다.
- Charge는 기존 전용 HitArea logic으로30HP·Push·Knockdown을 적용한다. 같은 Charge 대상의 일반 Contact cooldown도 채워30+10 중복을 막는다. 일반 Contact cooldown이 있어도 이후의 명확한 Charge 공격을 무효화하지는 않는다.
- 몸 접촉은 `provoke`를 호출하지 않는다. 한 번 부딪혔다고 즉시 Aggro하지 않으며, 기존2.5m 내1.25초 연속 가까운 위협 감지는 유지한다. 계속 달라붙으면 Aggro할 수 있다.
- 12.2의 밀착 측면 탈출 방향 기억을 제거했다. 정상 밀착에서는 Rat이 버티고 Player가 튕겨나며, Contact 때문에 후퇴하는 radial reposition을 시작하지 않는다. 의도적인 피격 뒤 spacing grace에서는 기존 후퇴·측면 장애물 회피로 다음 공격 간격을 만든다. 몸 접촉 이외의 능동 AI orbit/Approach/Charge와 non-blocking character exceptions는 유지한다.
- 후퇴하지 않는 일반 상태에서는 Player가 body shell+0.15m=1.35m 바깥으로 분리되면 기존 Telegraph→Charge를 선택할 수 있다. 이전처럼 반드시2.5m를 확보하도록 두면 가까운 거리에서 오래 옆으로 돌며 공격하지 않는 문제가 생겼다. Telegraph0.65초/Charge30HP/4.5초 cooldown은 유지하고 새 Attack을 추가하지 않았다. 피격 뒤 retreat 중에는 기존 공격 간격을 확보한다.

### 검사와 알려진 사항

- 신규 `prompt12_3_recoil.gd`: 실제 Swing 반복·12개 이동/AI 조합,0.5/1.5m 근접, 세 무기, 뒤 Wall, 정확한 중심 겹침 fallback, 직전 환경 외력/반대 외력. Hit/Damage/impulse/recoil/전후 velocity/AI/body correction/상태/투영 변위를 출력한다.
- 신규 `prompt12_3_contact.gd`:10HP·Player 이동·camera,1초 cooldown/다음 접촉/Player별 독립성/제거 정리, 정상 상태/피격 상태/Defeated, Charge 중복 배제, Neutral/harassment, 같은 틱 Hit 우선,3초 몸밀기.
- 첫 수정 후 일반12개 Hammer 조합의0.2초 변위0.631~0.673m, 실제0.5m 근접0.334m. 일반 접촉3초 검사 HP100→60,4회 피해, Rat 이동0m, Knockdown 없음. 신규 Recoil96 + Contact41 =137 PASS. 전체 회귀 최종 결과는 아래와 같다.
- 실제 Main의0.2초 Swing 변위는 Bat0.274/Hammer0.673/Broom0.559m였다. 들고 있는 실제 Weapon collider와의 접촉까지 포함하므로 이 수치를 순수 knockback 비교로 사용하지 않는다. 무기별 고유 외력 비교는 기존 동일 초기 상태·15ticks의 단발 통제 측정도 함께 수행한다. Hammer 데이터를 키워 Broom보다 큰 힘을 주는 수정은 하지 않았다.
- 기존11.6의 Player 일반 overlap2~3회 push/초 검사는 새 명시적1초 cooldown 피해 계약으로 변경했다.11.8의 피격 전 밀착 후퇴 검사는 Player가 밀려나고 Rat이 버티는 계약으로 변경했다.11.6 rear-wall spacing fixture는 실제 가벼운 Hit 후의 spacing으로 명시해 장애물 회피 계약을 보존했다.12.2의 no-damage/측면 도주 기대만 새 접촉 정책에 맞췄으며 일반 접촉 이동거리·non-blocking·Flash·Charge 피해 기준은 유지한다.
- 최초11.8 관찰은 Player motor를 끈 고정 fixture였다. Charge 후 Knockdown이 영구히 끝나지 않아 접촉 밀침/회복이 작동하지 않고 Rat이 몸 범위에 머무는 실패를 확인했다(`p123_target_11_8_smoke.log`). Player motor를 켜 실제 밀침과 회복을 시뮬레이션하도록 변경했지만, 여전히 최소 공격 거리2.5m 때문에 Charge3회에 그쳤다(`p123_11_8_live.log`). 위1.35m 분리 후 Charge 판단을 수정한 뒤 기존6회 이상/긴 idle 없음/회복1초 미만 기준을 그대로 통과했다(`p123_11_8_cadence.log`): Telegraph7/Charge7, inactive0, 최장 idle0.017초, 회복0.567초, HP10000→9790.
- 전체 회귀 최초10.1에서 Scan/Pay/Bread Grab·Throw 관련6개 실패. 모두 `mouse=0`(VISIBLE), Knockdown=false였고, 입력 비활성화 상태에서 발생했다(`p123_suite_prompt10_1_smoke.log`). 해당 fixture에는 Rat이 없으며 새 body bump timer도0이다. Focus를 강제로 되잡는 코드를 추가하거나 검사 기준을 낮추지 않고, 동일 검사를 독립된 새 창에서 재실행하여216 PASS/종료0/오류0을 확인했다(`p123_retry_prompt10_1_smoke.log`). 원래 실패 로그를 보존한다.
- 전체 회귀의11.5 Chaos도 같은 고정 Player motor 문제로 Charge 후 영구 Knockdown 상태에 머물렀다(`p123_suite_prompt11_5_chaos_smoke.log`, shopper12/queue10 정상, combat 검사1개 실패). 이 fixture 역시 실제 Player motor를 켜고, 이벤트 준비 동안만 Rat을 정지했다가 관찰 시작 시 켜 초기 Approach부터 측정한다. Tourist6명 이상/queue2명 이상/Approach60ticks 초과/경로20m 초과/실제 피해 조건은 유지한다.
- Chaos 재검사8 PASS/종료0/오류0: 구매 손님11명/최대 queue10/Approach208ticks/보스 이동63.526m/Player HP10000→9750 (`p123_retry_prompt11_5_chaos_smoke.log`). 실제 Player motor와 초기 Approach 관찰을 복원했으며 기존 합격 기준을 완화하지 않았다.
- 최종 단발 동일 초기 상태15ticks=0.25초 통제 측정: Bat0.342m/Hammer0.739m/Broom0.986m, TV 대표 impulse0.528m/Loaded Cart 대표 impulse0.664m. 직접 `receive_impact`를 전달한 외력 비교이며 실제 Swing 경로 수치는 위와 구분한다. 몸밀기만의 Rat 이동은0m. 무기10초 DPS Bat35.2/Hammer38.4/Broom21.6 유지.
- 전체49개 최종 선택 목록 `.godot/p123_results.txt`: 2,955 PASS/0 FAIL/Script·엔진 오류·경고0, 모두 종료0. 중복 실행·최초 실패·진단 probe는 합계에 포함하지 않는다. 신규2개137 + 기존 회귀2,818. Product/Cart/Customer/Tourist/non-blocking 군중 회귀 통과. 최초 실패2개 스크립트/7개 assertion과 최종 재검사를 함께 보존한다.
- 새 PC Project `C:\Users\JHS\orca\night-shift-mart`, Godot `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`로 실행. Import, Main headless7,200ticks(120초 분량 시뮬레이션), 실제 창600ticks 모두 종료0/오류·경고0 (`p123_final_import.log`, `p123_main_headless.log`, `p123_main_window.log`). `git diff --check` 공백 오류0. `project.godot` 변경 없음. 변경은 모두 uncommitted.
- 수동 미확인: 정지/전진/접근 Rat Hammer, 세 무기 각각3회, 맨몸 접촉과 지속 밀착, 일반 접촉 vs Charge, 최대 Reach Broom 안전성, Hammer Miss 위험/Hit spacing, Product/Cart를 포함한30초 혼합 전투.
- 유지 TODO6개: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap Final Combat Polish, Extreme Cart overload Chaos, Simple waypoint navigation limits. Contact10/2.4/1초는 수동 feel 조정 대상이다.

## Prompt 12.2 — Combat Hit Feedback / KING RAT Physical Presence

2026-11-02 구현·자동 검증 완료. **Prompt0~12.1 회귀2,676 + 신규142 = 총2,818 PASS / 최종0 FAIL**, 선택된 최종 로그 Script/엔진 오류·경고0. 기존 회귀 수에는11.8의 새 반응 경계 검사1개 추가가 포함된다. 시작 Git clean. `project.godot` 변경 없음. Commit/amend/reset/push 없이 uncommitted로 남긴다. 사용자 수동 손맛 확인은 아래 절차로 필요하다.

### 새 PC 환경

- Project: `C:\Users\JHS\orca\night-shift-mart`
- Godot: `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`
- 실제 실행 버전 `4.7.2.stable.official.ed1daf0bf`, Compatibility / RTX 3060 Laptop GPU. README와 이 문서의 이전 실행 경로, godot-testing Skill의 환경 정보를 갱신했다. `res://` 경로는 유지한다.

### 원인과 수정

- 기존 Flash는 0.18초 동안 조명 영향을 받는 몸 재질의 albedo만 흰색으로 바꿨다. 별도 local body pose가 없고 Recoil은 모두 0.25초였다. 이제 몸·머리·귀·눈·꼬리의 7개 Mesh에 unshaded overlay를 즉시 적용한다. 기본 material/색을 Flash용으로 덮어쓰지 않는다. 최초 Hit 때 원래 overlay reference를 저장하고 연속 Hit는 만료 시간만 갱신하며, 종료 시 같은 reference로 복구한다. TELEGRAPH 색도 기존 상태 표현으로 유지한다.
- Light: Flash 0.10초, pose/reaction 0.10초, 기울기 0.055rad. Medium: 0.12/0.16초, 0.13rad. Heavy: 0.15/0.24초, 0.24rad 및 흰색 Flash. 나머지는 밝은 노란색. visual root만 뒤로 기울고 짧게 이동하며 끝에 정확히 0으로 복귀한다.
- Melee는 기존 피해량으로 구분: Broom12 Light, Bat22 Medium, Hammer48 Heavy. Product/Cart는 공통 `receive_impact`의 선택적 mass 정보도 전달: 1kg 이상 Medium, 6kg 이상 Heavy. Bread0.5kg Light, Can/Watermelon/Pan Medium, Microwave/TV/Cart Heavy. Damage/impulse 계산과 공격자 귀속은 그대로이며 강한 표현만으로 Stagger를 추가하지 않는다. Stagger는 기존 Damage45 이상 조건과 2초 재발동 제한을 유지한다.
- 피격 reaction 중 AI 접근/공격 전이는 보류하고 기존 recoil/external velocity를 우선한다. 기존 0.25초 recoil과 0.45초 Stagger를 유지하며 종료 후 기존 Combat Decision으로 복귀한다. AI reaction 재발동 간격은 일반0.35초/Heavy2초이며 연속 접촉으로 무한 정지하지 않는다. 시각적 pose는 별도 timer로 모든 Hit에 갱신하므로 재발동 제한 중에도 피격이 보인다. 기존 무기의 local hit-stop, camera kick, Damage/내구도/리듬, HP bar를 유지한다. SceneTree time scale 변경 없음.
- 실제 양수 HP Damage signal에서만 Flash/pose를 발생시킨다. Miss/일반 overlap/0 Damage/소화기 같은 단순 외력은 Flash 없음. 마지막 치명타도 Flash 후 기존 defeat 동작을 따른다.

### Body separation과 Combat force

- 수정 전 재현 `.godot/p122_presence_before.log`: AI를 SPAWN에 고정한 Rat은 걷기5m/s·고속10m/s의 3초 몸 접촉에 **이동0m/외력0**이었지만 Player 중심이 Rat 중심 약0.06m까지 통과했다. 즉 이 버전의 실제 body impulse가 보스를 운반한 것은 아니다. Aggro를 켠 동일 전진 실험에서는 Rat이 약5.95m 이동했으며 여전히 외력0이었다. 근접 AI 후퇴와 약한 overlap 대응이 운반처럼 보이는 핵심 원인이다. 이전 대비 Rat body displacement 감소를 허위로 주장하지 않는다.
- Player motor에서 Rat과 수평1.20m 안으로 향하는 속도를 제한하고, 이미 겹친 경우 Player 쪽만 최대2m/s로 해소한다. 접선 이동/뒤로 빠지기/점프를 유지하고 실제 이동은 `move_and_slide`로 처리해 벽을 통과하지 않는다. Rat 쪽 BODY_SEPARATION displacement/impulse는0. 기존 reciprocal collision exception은 유지한다. 방어적으로 Player의 slide impulse 경로도 KingRat에는 적용하지 않는다.
- 활성 전투의 밀착 거리에서는 기존 측면 재배치 방향을 선택하고 공격 간격 확보까지 유지한다. 매 frame Player 위치에 맞춰 방향을 돌리면 다시 후방 운반처럼 되는 것을 막는다. 세계 장애물이 있으면 기존 방향/통로 처리로 돌아간다. Combat Approach/Charge/neutral food 행동은 유지한다.
- COMBAT_IMPACT와 소화기 `receive_impulse`는 body correction을 거치지 않아 정상적으로 Boss를 민다. 일반 접촉은 Damage/Knockdown 없음. Charge 중에는 Player soft separation을 적용하지 않고 기존 Area attack의30 HP/Knockdown/Push가 작동한다. Downed/Knockdown Player의 기존 처리도 유지한다.
- 프로젝트에 Sprint Input Map은 없다. 신규 검사에서는 Player 속도를 시험 중에만5→10m/s로 바꿔 고속 접촉을 검증한다. 새 Sprint 기능이나 입력은 추가하지 않는다.

### 검사 / 재검사 기록

- 신규 `tests/prompt12_2_smoke.gd`: 실제 melee/6종 product throw/빈 Cart·Cart Bomb, 모든 mesh Flash, 정확한 기존 overlay 복구, 반복 Hit, Miss/무피해 외력, local pose 복원, 연속 강타 중 전투 복귀, 화면 캡처.
- 신규 `tests/prompt12_2_presence.gd`: 3초 정면/측면 걷기·2배 속도, 후면 밀기, 접선 탈출/깊은 overlap 복구, 활성 AI 측면 탈출, body와 combat impulse 변위 비교, Charge30/Knockdown.
- 초기 body 검사는 기존 정책에서 Player 통과로4개 실패해 재현을 확인했다. 수정 후 정면/측면 최소 거리1.20m, Rat body displacement0m. 첫 두 AI 측면 수정은3초 뒤 전체 이동거리 기준을 만족하지 못했다(`p122_presence_final.log`, `p122_suite_prompt12_2_presence.log`). 방향을 매번 갱신하지 않고 간격 확보까지 유지하도록 수정했고, AI가 이후 Player를 추적하는 이동과 접촉 탈출을 혼동하지 않도록 검사를 실제 측면 이탈량 기준으로 바꿨다. 일반 body displacement/최소 간격 기준은 그대로 유지한다.
- 단발 COMBAT_IMPACT 비교는 동일 Rat 위치·외력0, 15physics ticks=0.25초 기준이다. Bat22/18→0.342m, Broom12/150→0.986m, Hammer48/40→0.739m, TV 예시51/18→0.528m, Loaded Cart 예시48/32→0.664m. 뒤 두 수치는 일정한 대표 impulse를 직접 전달한 통제 실험이며 실제 충돌 측정으로 오해하지 않는다. 실제 상품·Cart 충돌 경로는 별도 smoke로 검증한다.
- 최초 피격 smoke102 PASS/0 ERROR. 화면 캡처가 타격 직전 렌더 프레임을 읽는 것을 발견해 `frame_post_draw` 대기 후 캡처하도록 수정했다. 최종 회귀/신규/임포트/Main 결과는 아래 최종 검증 항목에 기록한다.
- 11.8 최초 회귀에서2개 실패: direct Damage의 새0.1초 reaction 중 상태가 TRAVEL_ZONE에 남아 비전투0.1초로 집계됐고, 기존2tick 즉시 Telegraph 검사와도 충돌했다. reaction에 RECOIL 상태를 명시해 비전투 상태 잔류를 수정했다. route 검사는2tick에 Aggro+RECOIL, 총0.6초 내 Telegraph를 모두 요구하도록 변경했다. 새로운0.1초 반응+기존0.35초 spacing grace를 인정하면서 과거4초 발견 대기 재발은 계속 차단한다. 30초 관찰의 inactive0/회복1초 미만 기준은 변경하지 않았다. 실패 원본은 `p122_suite_prompt11_8_route_smoke.log`, `p122_suite_prompt11_8_smoke.log`에 보존한다.
- 최종 신규 smoke111 + presence31 =142 PASS/0 ERROR. 3초 일반 접촉은 정면/측면5·10m/s 모두 Rat0m/최소 간격1.20m, HP100 유지. 후면 밀기·접선 탈출·깊은 overlap 해소·Charge30/Knockdown 통과. 활성 AI는2.574m 측면 탈출 후 전투를 계속했으며3초 전체 이동은5.874m다. 이 전체 이동에는 측면 탈출 후 추적/재배치가 포함되어 있으므로 몸 접촉 변위로 계산하지 않는다. 외력은 계속0이다.
- 최종 연속 강타4초 검사에서 AI 비정지 전투181ticks, pose는 재발동 제한 중에도 표시됐다. `.godot/p122_hit_sledgehammer.png`와 `p122_restored_sledgehammer.png`를 실제로 열어 흰색 silhouette/피격 표시와 원래 분홍색 재질 복원을 확인했다. Bat/Broom도 같은 방식으로 캡처를 보존한다. 이는 자동 고정 배치 화면 검증이며 사람의30초 혼합 전투 손맛 검사 완료를 뜻하지 않는다.
- 최종 전체47개 스크립트 선택 목록/합계: `.godot/p122_results.txt`. 실제 창 순차 실행 상태는 `p122_suite.txt`, 재검사·Main 상태는 `p122_final_status.txt`. 모든 선택 검사 EXIT0/FAIL0/ERROR0/WARNING0. 파일명에 smoke가 없는 기존 `prompt11_4_reproduce.gd`의 고정 TV 통로 탈출1개도 실행해 포함했다. 진단 probe/중복 재실행/최초 실패는 PASS 합계에 중복 합산하지 않는다.
- 11.8 최종 route10 + combat26 PASS. 30초 관찰은 RECOIL0.10초, Telegraph7회, Charge7회, 비전투0초, 최장 회복0.567초, Player HP10000→9790. 기존0~12.1의 Customer/Tourist/군중 통과·Product/Cart·Aggro·Weapon 회귀도 통과했다. 기존10초 Weapon DPS는 Bat35.2/Hammer38.4/Broom21.6으로 유지됐다.
- 최종 import, Main headless7,200ticks=120초, 실제 창600ticks=10초 모두 종료0·Script/엔진 오류·경고0 (`p122_final_import.log`, `p122_main_headless.log`, `p122_main_window.log`). 배송 도착/출발 정상. `git diff --check` 공백 오류0. Git의 CRLF→LF 안내는 게임 로그 경고가 아니다.

### 수동 확인 / Known Issues

- 자동 검사와 캡처는 실제 사람의 손맛 평가를 대신하지 않는다. HP bar를 보지 않고 Bat·Hammer·Broom 각각의 Hit/Miss, Pan/Watermelon/TV Throw, Cart/Cart Bomb 피격을 확인한다. Hammer가 더 강하게 읽히고 Broom은 작은 피해에도 밀치기가 보여야 한다.
- Rat 중립 정면/측면/후면에3초씩 걷기, 몸 접촉→Broom 비교, 붙은 상태에서 옆으로 탈출, Rat+Customer/Tourist 근접을 확인한다. 일반 접촉은 무피해·비Knockdown, Charge는30HP·Knockdown이어야 한다. 마지막으로 무기·상품·Cart를 섞어30초 전투의 피격 가독성과 능동 전투 복귀를 확인한다.
- 유지 TODO: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap Final Combat Polish, Extreme Cart overload Physics Chaos, Simple waypoint navigation limits. 밀집·벽 코너의 시각적 겹침을 완전히 제거하는 Navigation 재작성은 하지 않았다.
- 수동 결과가 정상이라면 다음 큰 단계인 Round / Day Progression으로 넘어갈 준비 상태다. 이번 변경에는 해당 기능을 추가하지 않는다.

## Prompt 12.1 — Weapon Feel / Balance Polish

2026-10-30 구현·자동 검증 완료. **기존2,609 + 신규66 = 2,675 PASS / 최종0 FAIL**, 최종 Script/엔진 오류·경고0. 시작 Git clean, 변경은 uncommitted. 사용자가 Prompt12의3종 사용감·물리 조작·배송·Rat/혼합 전투를 수동 확인했다. Prompt12.1의 최종 손맛은 아래 수동 절차로 확인 필요. 새 Weapon/총기/탄약/경제/새 Boss/Networking은 추가하지 않았다.

### 실제 수치 / 역할

| Weapon | Damage | Knockback | Range | Wind-up / Active / Recovery | 전체 motion | Cooldown | 내구도 | 무게 | Throw multiplier |
|---|---:|---:|---:|---|---:|---:|---:|---:|---:|
| Bat | 22 | 18 | 2.2m | 0.04 / 0.16 / 0.10초 | 0.30초 | 0.65초 | 14 | 1.3kg | 1.8 |
| Sledgehammer | 48 | 40 | 2.0m | 0.20 / 0.22 / 0.38초 | 0.80초 | 1.35초 | 10 | 5.5kg | 2.4 |
| Heavy Broom | 12 | 150 | 2.8m | 0.025 / 0.165 / 0.09초 | 0.28초 | 0.55초 | 18 | 1kg | 1.4 |

- Damage/사거리/cooldown/내구도/무게 유지. Hammer는 지속 DPS가 Bat보다 압도적이지 않고 긴 준비·Miss 회복 위험이 있으므로 내구도를 임의로 줄이지 않았다. 한 자루 최대 근접 피해는 Bat308, Hammer480, Broom216. HP300 Rat에 필요한 성공 타격14/7/25회로 Broom은 다른 수단 또는 추가 무기가 필요하다.
- WeaponDefinition에 windup/recovery, sweep_angle, hit_stop, camera_kick, 준비/마무리 offset·rotation 추가. 상품명 if/switch 없이 Resource의 수치로 물리 목표 pose를 보간한다.
- Bat은 짧은 대각선(-8,-40,-12)→(12,40,12)도, Hammer는 큰 대각선(-55,-35,10)→(25,45,-15)도, Broom은 수평 yaw ±55도. Collider/실제 RigidBody를 유지하고 기존 carry force와 각속도로 이동한다. Hit 판정은 Active 구간에만, frame당4개 arc sample. Sweep half-angle은 Bat0.65/Hammer0.8/Broom0.95rad.
- Player movement modifier는 세 무기 모두1.0. Hammer 위험은 준비·회복과 근접 거리에서 만든다. 이동 고정/무적 없음. Cart 적재·안정화·Throw 물리 규칙은 유지.

### Hit feedback / Rat 반응

- Hit-stop Bat0.04/Hammer0.075/Broom0.03초. 해당 Weapon motion 진행만 정지하며 Rigidbody force/SceneTree/Player/AI/Cart를 멈추지 않는다. cooldown은 실제 시간으로 계속 감소한다. Hit 때 무기 hold 목표가 최대6cm 뒤로 반응한다.
- Camera local Z kick 최대 Bat0.008/Hammer0.025/Broom0.005m,0.25m/s로 원위치 복귀. Mouse look/Head Knockdown pose와 분리. Miss에는 Hit-stop/Camera kick 없음. 기존 Target Flash/Damage number/Recoil을 사용한다.
- 기존 `_on_damage`는 강한 피해마다 Stagger timer를0.45초로 재설정할 수 있었다. `stagger_rearm_time=2.0`을 추가해 강타 후 Stagger/Recoil 재시작을 제한한다. HP 피해·일반 외력·Aggro는 계속 적용한다. 무적이 아니며 기존 Cart 밀착 반복 피해도 그대로다.
- 4초 동안0.1초마다48 Damage를 주는 강타 검사(시험 HP10000, 방향 교대): HP8080, 비경직186ticks, Telegraph/Charge77ticks. 경직을 계속 갱신하지 않고 Combat Decision으로 복귀했다.
- UI는 기존 이름/내구도/조작 유지. 내구도25% 이하는 Salmon 색, Hit는 짧은 Gold, Break 알림 유지. N 주문 시 우측 상단에 선택한 무기를2초 표시하고 후면 Crate 표지도 유지한다.

### 10초 DPS / 단발 Control 측정

실제 Main Player/Weapon sweep, 움직이지 않는 Rat을 대상으로10초 성공 타격을 반복했다. **DPS 격리를 위해 시험 Weapon 내구도만1000으로 늘렸으며**, 실제 한 자루 예산은 위308/480/216이다. 정상 플레이의 거리·회피·빗맞힘을 포함한 실전 DPS는 아니다.

| Weapon | 이전/현재 10초 Hit | 이전/현재 DPS | 이전0.25초 밀림 | 현재0.25초 밀림 | Stagger |
|---|---:|---:|---:|---:|---|
| Bat | 16 / 16 | 35.2 / 35.2 | 0.342m | 0.342m | 없음 |
| Hammer | 8 / 8 | 38.4 / 38.4 | 0.740m | 0.740m | 있음 |
| Broom | 18 / 18 | 21.6 / 21.6 | 0.793m | 0.986m | 없음 |

Control은 이전 외력/속도를0으로 초기화한 같은 Rat의 단발 impulse 후15physics ticks 이동을 측정했다. Broom은 긴 Reach+가장 큰 밀림, Hammer는 높은 burst+Stagger, Bat은 빠르고 안정적인 기본 역할. 최초 진단은 DPS 후 누적 외력이 남아0.94~1m로 오염되어 제외했고, 수정 전 clean 기준 `.godot/p121_before_clean.log`와 변경 후 `p121_new_12_1_measure.log`를 비교했다. 최초 로그도 보존한다.

### Throw / 내구도 정책

- 기존 price/charge 공식과 weight throw penalty 유지. throw_value60/120/30 유지, multiplier만1.8/2.4/1.4. Full Charge 실제 충돌 피해 Bat11.88 / Hammer24.48 / Broom6.72, 발사 속도25.116 / 12.706 / 27m/s. Hammer는 짧고 강한 투척, Broom은 빠르게 날아가지만 낮은 피해. TV Full Charge51 등 기존 상품/Cart의 가치는 유지된다.
- Melee·Weapon Throw·Cart로 armed된 Weapon이 **실제 Monster HP를 감소시킨 경우** 내구도1 소모. World/바닥/일반 NPC/빗맞힘은 소모 없음. 한 throw의 첫 유효 외부 충돌 규칙은 그대로.
- GrabbableBody의 기존 deferred impact를 작은 `_deliver_impact` hook으로 분리했다. Weapon은 동일 피해 처리를 완료한 뒤 HP 감소를 확인하고 내구도를 소비한다. 마지막 내구도에서도 Target 피해→파손 순서 보장. 일반 Product의 공식/attribution/충돌 조건은 변경하지 않았다.
- Prompt12의 “Throw 소모 없음” 검사1개는 새 정책에 맞춰13/14를 기대하도록 변경했다. 기존 Weapon/Cart/제품/손님 회귀는 유지한다.

### 검사 / 수동 / Known Issues

- 신규 `prompt12_1_measure.gd`:10초 실제 sweep DPS, 단발 밀림/강타 비교. `prompt12_1_smoke.gd`: windup 무타격, local hit-stop, bounded camera 복귀, Miss/low durability, 실제 세 Weapon 투척·최종 파손·바닥 무소모, Player 이동/카메라 여유, 반복 강타 경직 방지, 주문 HUD.
- 최종 회귀 Prompt0~12 전체43개 스크립트2,609 PASS (`.godot/p121_suite.txt`, `p121_reg_*.log`). 신규 smoke56 PASS (`p121_final.log`), 측정10 PASS (`p121_new_12_1_measure.log`). 입력 검사는 실제 창에서 순차 실행했다. 모든 최종 검사 EXIT0, FAIL/ERROR/WARNING0.
- Main import, headless7,200ticks=120초, window600ticks=10초 EXIT0/오류0 (`p121_main_status.txt`, `p121_main_import/headless/window.log`). `git diff --check` 공백 오류0. Git의 LF→CRLF 안내만 있으며 게임 로그 경고가 아니다.
- 신규 smoke 첫 실행은 시험 스크립트의 Variant 계산 `expected` 타입 추론 오류로 로드 실패했다. float 명시 후 재실행 통과. `.godot/p121_new_12_1.log` 실패 원본과 `p121_retry1.log` 보존. Gameplay parse 오류는 없었다.
- 자동 pose 캡처 `.godot/p121_hit_bat/sledgehammer/broom.png`에서 준비·Sweep 시야를 확인했다. 고정 Rat의 시험 장면이며 실제30초 전투 손맛/멀미/리듬을 수동 통과로 간주하지 않는다.
- 수동: 세 무기 각각30초 전투 및3 Hit 비교, Hammer Miss 회복/큰 피격, Broom Reach/거리 확보, Full Charge Throw, 내구도1의 Melee/Throw 파손, Weapon+상품+Cart 혼합 확인.
- 유지: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap, Extreme Cart overload Chaos, Simple waypoint navigation limits. Throw/Melee와 경직 보호 간격은 향후 실제 Multiplayer 밸런스에서 재검토한다.

## Prompt 12 — Weapon Progression Foundation

2026-10-30 구현·자동 검증 완료. 기존 **2,508 + 신규101 = 2,609 PASS / 최종0 FAIL**, 최종 로그 Script/엔진 오류0. 시작 Git clean, 모두 uncommitted. 사용자가11.8의 중립→도발→Active Combat을 수동 확인했다. 이번 단계는 실제 물리 근접 Weapon 3종과 Debug 배송 기반이며, Economy/구매 UI/총기/탄약/신규 Boss/Inventory/Networking은 구현하지 않는다.

### 데이터 / 물리 / 조작

- `WeaponDefinition` Resource + `data/weapons/*.tres`: id/name, damage, knockback, swing cooldown/duration, range, durability max/cost, weight, throw modifier/value, MELEE class, tier1, primitive 치수/색. ProductCatalog 18종에 무기를 섞지 않아 Customer/Thief/AutoStock/Boss 먹이 계약을 유지한다.
- `WeaponBody extends GrabbableBody`: shaft/head Box compound collision과 Primitive Mesh. 실제 RigidBody이며 기존 Carry force·중력 복원·CCD·투척 attribution·Cart cargo·ProductRecovery를 재사용한다. 물체를 Cart에 parent/freeze/snap하지 않는다. 잡은 동안 각속도 보정과 carry target offset으로 Swing을 표현한다.
- 빈손 LMB=기존 Grab, Weapon held LMB=Swing, Q=`drop_item`(기존 물체도 Drop 가능), RMB=기존 Charge Throw. Swing과 Throw 충전은 상호 배제. Knockdown/Downed/Drop/포커스 해제 시 Swing 중단. 이동 잠금/무적 없음.
- 이름·내구도·입력은 들고 있을 때만 우측 하단 UI. Hit는 황금색 feedback, Break는 1초 알림. 개별 무기의 상시 상세 3D Label은 꺼져 있으며 기존 Product Aim UI/Customer 아이콘은 유지.

| Weapon | Damage | Knockback impulse | Range | Cooldown / Swing | Durability | Weight | Throw value / modifier |
|---|---:|---:|---:|---:|---:|---:|---:|
| Baseball Bat | 22 | 18 | 2.2m | 0.65 / 0.30초 | 14 | 1.3kg | 60 / 1 |
| Sledgehammer | 48 | 40 | 2.0m | 1.35 / 0.55초 | 10 | 5.5kg | 120 / 1 |
| Heavy Broom | 12 | 65 | 2.8m | 0.55 / 0.28초 | 18 | 1.0kg | 30 / 1 |

Throw value는 기존 price/charge damage 공식에 전달하는 Prototype 값이며 구매 가격/매출이 아니다. Broom은 낮은 Damage를 보완하는 큰 impulse로 거리 확보, Hammer는48 Damage로 기존45 Stagger threshold를 넘는다. Rat의 공통 Damage+impulse Recoil 공식은 변경하지 않는다. Bat14회/Hammer7회/Broom25회로 HP300이 소진되지만 Broom 한 자루 내구도18이므로 다른 수단과 혼합해야 한다.

### Melee / 내구도 / 기존 Combat

- Camera 전방 ±0.65rad의 부채꼴 Arc. Swing 활성15~85% 구간에서 frame 사이를4개 sample로 보간하고, 각 sample의 반경0.22m Capsule shape로 Monster를 찾는다. 별도 중심 Ray 한 개만으로 타격하지 않는다. 타겟으로 향하는 차폐 ray가 Wall/Shelf/Cart/상품에 막히면 피해 없음.
- 한 Swing의 instance ID set으로 동일 Target1회. `CombatTarget.receive_impact(damage, impulse, player)` 사용→기존 receive_damage/공격자 전달/Recoil/Flash/Aggro/Stagger→11.8 Active Combat. Customer는 CombatTarget이 아니므로 근접 피해 없음. Mop은 변경하지 않는다.
- 성공한 Monster melee hit마다 내구도1. Miss/World/일반 손님은 소모 없음.0에서 기존 release 후 실제 Weapon 삭제. 이번 Prompt의 Throw/Cart Bomb hit는 내구도를 소모하지 않음. 투척은 기존 무게·충전·첫 외부 충돌 피해에 Weapon modifier를 곱한다.

### Weapon Delivery

- 기존 DeliveryManager의 자식 `WeaponDelivery` 사용. N 주문마다 Bat→Hammer→Broom 순환, 물리 배치 공간이 비어 있을 때1crate 생성. 기존 일반 상품 배송 주기·shipment·회수 통계와 독립적인 즉시 Debug 배송.
- 후면 Delivery 오른쪽 실제 world `(3, 0.3, -5/-3.4/-1.8)` 3슬롯. 플레이어 물건/Crate가 있으면 다음 빈 슬롯 사용, 모두 막히면 보류하고 순환 index 유지. 후면 벽/직결 문/일반 팔레트와 분리.
- Player가2.8m 이내 Crate를 조준해 E→상부 생성 공간 확인→Weapon1개 spawn→Crate 제거. 열린 flag로 중복 spawn 차단. 놓여 있는 Player 물건을 삭제하지 않는다. 최초 매장에는 Weapon 없음.

### 검사 / 수동 / Known Issues

- 신규 `prompt12_smoke.gd`: 실제 Main 입력 Grab/Swing/Throw/E/N/Q,3종 정확한 피해·내구도·Aggro·Recoil,Miss,벽,파손,배송.
- `prompt12_combat_smoke.gd`: 쿨다운/상호 배제,실제 피격 위험·강제 Drop,사거리 차이,움직이는 Rat 복귀,Weapon Cart 적재/충격 산개,기존 Product Cart Bomb,Human 비전투 Target.
- `prompt12_recovery_smoke.gd`: 좁은 통로의 고정 Weapon을 실제 NPC가 벗어나고 collision pair 복구,배송 슬롯 점유/한도.
- 초기 검사 수정 이력: 벽 충돌 fixture는 기존 Cart scripted spill 보조의 CombatTarget 조건이 없어 Rat 충돌로 변경했다. Rat에는 실제3회 타격/47.95 Damage가 발생했으나2초 뒤 최종 거리만으로 산개를 판정하던 검사는 실패했다. 충돌 전 구간의 최대 이탈 거리·assist 해제로 측정하여 최종1.038m 이탈/assist off 통과. 배송3슬롯 중 후면 끝 슬롯이 벽과 겹쳐 생성 보류되어 slot간격/중심을 조정했고 최종3개 생성·추가 주문 보류 통과. 실패 로그는 `.godot/p12_combat1.log`, `p12_final_12_combat.log`, `p12_final_12_recovery.log`에 보존.
- 산개 진단용 headless probe는 최초 CustomerManager의 존재하지 않는 property를 설정해 중단됐다(`p12_cargo_probe.log`). 진단 fixture를 실제 process 중단으로 수정한 후1.453m 이탈을 확인(`p12_cargo_probe2.log`). 이는 추가 진단이며 PASS 합계에는 포함하지 않는다.
- 같은 Rat에 Bat→실제 Watermelon Grab/Throw→Loaded Cart를 연속 적용: HP300→278→274→267.4. 이 배치는 Cart 본체 hit0, 산개한 Can hit2로 피해가 발생했다. 최초 mixed 검사는 본체 충돌만 요구해 실패(`p12_mixed_final.log`). 혼합 공격 계약을 실제 Cart **또는 armed cargo impact**와 HP 감소로 검사하여 통과했으며, 별도 Cart 본체/Weapon cargo3타격·47.95피해 검사와 기존 Cart damage 공식 검사는 그대로 유지한다. 새 무기가 기존 물리 공격을 대체하지 않음을 같은 Target에서 확인했다.
- 자동 화면 확인에서 Weapon held UI가 기존 좌측 HUD와 겹쳐 우측 하단으로 이동했다. 수동 손맛은 아직 미확인.
- 최종 신규 core60 + combat37 + recovery4 PASS. `.godot/p12_retry_12.log`, `p12_mixed_retry.log`, `p12_retry_12_recovery.log` 선택. 기존 Prompt0~11.8의40개 회귀 실행은 모두2,508 PASS. 실패/진단/중복 실행은 합산하지 않는다. 결과 ledger `.godot/p12_results.txt`, 기존 회귀 상태 `.godot/p12_suite.txt`.
- Import/Headless Main7200 ticks(120초)/창 Main600 ticks 모두 종료0·오류0 (`p12_main_import/headless/window.log`). 기존 Chaos에서도12 Tourist·Shopping/Queue·Fire/Spill·Boss 전투 흐름 유지. 최종 `.godot/p12_held.png`에서 우측 하단 무기 이름/내구도/조작과 기존 HUD 비중첩을 확인했다. `git diff --check` 통과. 실제 수동 전투 feel/밸런스는 별도 사용자 확인 필요.
- 수동: N/E로3종 배송, LMB Swing·Q Drop·RMB Throw, Miss/파손, Rat 중립→첫 타격 Aggro, Hammer Stagger/Broom 거리, Rat Charge 회피, Weapon+상품+Cart 혼합, 바닥 Drop 후 Tourist 흐름 확인.
- 유지: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap, 극단적 Cart 과적 Chaos, 단순 waypoint 길찾기 한계. Weapon graybox Swing은 정식 애니메이션이 아니며 Reach/Push/내구도는 수동 밸런스 대상. Throw 내구도 소모는 아직 없음.

## Prompt 11.8 — KING RAT Active Combat Loop

2026-10-29 구현·자동 검증 완료. 기존 회귀 **2,473 + 신규35 = 2,508 PASS / 최종0 FAIL**, 최종 선택 로그 Script/엔진 오류0. 시작 Git clean, 변경은 uncommitted 유지. 사용자가11.7 중립/Aggro 동작을 수동 확인했다. Neutral·도발·attacker attribution·12초 Aggro decay는 유지하고 Aggro 이후의 의사결정/이동/공격 박자만 변경한다. Weapon/새 공격/새 Boss/Networking/NavMesh는 추가하지 않았다.

### 원인과 재현

- 기존8초 cooldown 중에는 Player 중심을 향해 Pursuit하다가3.2m에서 모터가0을 반환했다. Charge/피격 회복 후에도 이 generic Pursuit로 돌아갔으므로 긴 정지·추종 시간이 생겼다. Spawn의 기본 공격 대기4초도 첫 전투 시작을 늦출 수 있었다.
- 실제 Main의 Rat과5m 거리 정지 Player(관찰용 HP10000), 열린 중앙 통로에서30초 관찰. 이전: Telegraph4회/2.60초, Charge4회/3.20초, Recovery1.27초, Reposition1.12초, Pursuit21.82초. Pursuit/재배치 중 수평 속도0.25m/s 미만의 총 정지21.82초, 최장 연속6.08초. `.godot/p118_before.log`에 수정 전 측정 보존.

### Combat Decision / 거리 / 이동

- 작은 재사용 `CombatDecision.choose`는 거리·공격 경로·준비 여부로 APPROACH/ATTACK/REPOSITION만 선택한다. 실제 Charge 실행·물리 이동은 KingRat에 남겨 과도한 framework를 만들지 않는다.
- 너무 가까움<2.5m: 뒤/옆으로3.2m spacing 확보. 중거리2.5~7m: 열린 공격 경로이고 cooldown/grace 종료면 즉시 Telegraph. 쿨다운이면 정지하지 않고 약4m 반경을 유지하도록 측면 이동+거리 보정을 한다.7m 초과 또는 공격 경로가 막혔으면 Combat Approach.
- 기존 enum `PURSUIT` 값은 회귀/외부 참조 호환을 위해 유지하지만 이제 의미는 **COMBAT_APPROACH**이며 머리 위 표시도 이 이름을 사용한다. Aggro 이동을 Neutral Food/Zone 분기에서 분리했다. 접근 목표도 열린 경로에서는 Player 중심이 아니라3.2m 앞 공격 위치다. 다음 frame마다 Attack 가능 여부를 먼저 결정한다.
- Reposition: 근접 탈출3.5m/s, 쿨다운 측면 재배치2m/s. 안정된 한쪽 방향과 거리 보정,0.7m body probe로 벽 회피,0.6초 진행 정체 시 방향 변경. 양쪽이 모두 막히면 기존 aisle graph로 접근 경로를 다시 찾는다. 근접 탈출은3.2m 확보까지 유지하여 경계에서 공격/후퇴를 매 frame 바꾸지 않는다.

### 공격 박자 / 장애물 / 피격

| 값 | 이전 | 현재 |
|---|---:|---:|
| Charge cooldown (Telegraph 시작 기준) | 8초 | 4.5초 |
| 초기 공격 대기 | 4초 | 0초 |
| Telegraph | 0.65초 | 0.65초 |
| Charge 최대 시간 / 속도 | 0.8초 / 7.5m/s | 유지 |
| Attack Recovery | 0.3초 | 0.55초 |
| Approach / Roam 속도 | 4.8 / 3.6m/s | 유지 |
| Combat repath / 정체 판정 | 0.8 / 1초 | 0.4 / 0.8초 |

- Aggro가 Spawn 대기를 중단해 다음 physics tick부터 결정한다. Recoil/Stagger 등 명확한 피격 동작은 우선한다. Charge cooldown은 먼 거리에서도 계속 감소한다. Charge miss는 최대 거리 후 Recovery, 실제 Aggro Target hit는 추가0.12초까지 진행 후 Recovery로 연결한다. NPC를 스친 것만으로 돌진을 조기 종료하지 않는다.
- LOS 외에 기존0.63m sweep으로 World/Shelf/Cart를 통과할 공격 경로인지0.2초마다 확인한다. 시야가 있어도 바구니/낮은 장애물로 몸체 경로가 막히면 Telegraph 대기 대신 aisle 우회한다. 바닥 상품에 실제 정체되면 기존 상품 포함 detour를 사용한다. 길찾기 전체를 다시 작성하지 않았다.
- Recoil/Stagger 종료→0.35초 post-hit grace→Combat Decision, Charge Recovery 종료→Combat Decision. 일반 overlap push는 공격으로 취급하지 않는다. Damage30, Knockdown, direction lock, Cart solid와 기존 Product/Cart Damage 공식을 유지한다.
- 최종 같은30초 관찰: Telegraph7회/4.55초, Charge7회/3.63초, Recovery3.97초, Reposition7진입/17.85초, Approach0초(처음부터5m 정지 Target이므로). 추적·재배치 중 정지0초, 비전투 상태0초, 최장 연속 Recovery0.567초, Player HP10000→9790. 이는 자동 고정 배치의 운동/상태 측정이며 수동 전투 손맛이나 모든 장애물의 무정체를 보장하지 않는다. Far/후퇴 Target 접근은 별도 검사로 통과했다.

### 검사 / Known Issues

- `prompt11_8_observation.gd`: 수정 전후 같은30초 관찰, 상태 시간/진입 횟수, 정지 총량/최장 구간, Recovery 다음 동작 공백 측정.
- `prompt11_8_smoke.gd`: 거리별 결정, Mid 즉시 Telegraph, Far/움직이는 Player 접근→Attack, close 탈출, cooldown 각도 변경, strong hit 우선순위/복귀,30초 cadence.
- `prompt11_8_route_smoke.gd`: 선반 LOS 차단→우회→공격, solid Cart 우회, 첫 도발의 초기 대기 제거, Aggro 해제 후 Food/Zone 복귀.
- 기존11.5 속도 검사는 공격 거리 밖으로 Target을10→15m에 배치하여 빠른 접근 기준을 보존한다.11.5 miss 회복은 설정된 새 Recovery 시간을 기다린 뒤 Approach/Reposition 재개를 검사한다.11.6 cooldown 기억 유지 검사는 정지 Pursuit 대신 능동 Reposition을 기대하도록 변경한다. 피격·물리·피해·거리 기준을 완화하지 않는다.
- 전체 회귀 최초 실행에서11.5 extra의 고정 TV 검사1개 실패: Rat이 `(2.58, 0, 16.00)`까지 능동 재배치로 우회했으나 기존 검사가 요구하는 `_pursuit_detour_left` 타이머 발동은 없었다. 정체 복구 자체를 계속 검증하도록 이 fixture의 Player도10→15m로 이동하여 TV를 공격 거리 진입 전에 만나게 했다. 재검사26 PASS, `detoured=true`, Rat `(-1.04, 0, 16.04)`. 실제 전진·정체 타이머·Target 유지 기준 모두 보존. 실패 원본 `.godot/p118_reg_11_5_extra.log`, 재검사 `.godot/p118_retry_11_5_extra.log` 보존.
- 신규 core26 + route9 PASS. Shelf 차단 우회 후 Rat `(-3.77, 0, 14.20)`, Target 거리6.92m에서 Telegraph, 열린 공격 경로 재확보→공격 대기0.017초. 고정 Cart 우회→Telegraph, Cart solid, 최초 도발 즉시 결정,12초 기억 만료 후 Food/Zone 복귀 통과. 기존 중립10초·실제 Product/Cart 도발·피격/Revive·Tourist/Chaos·cargo 회귀 모두 통과.
- 최종 로그 집계 `.godot/p118_results.txt`: 회귀38개 실행 + 신규2개 실행, 중복 재검사 PASS는 합산하지 않음. `.godot/p118_final_11_8.log`에30초 측정, `.godot/p118_final_11_8_route.log`에 장애물 결과. Headless editor import, Main headless7200 physics ticks(120초), 창 Main600 ticks 모두 종료0·오류0 (`p118_main_import/headless/window.log`). `git diff --check` 통과. Main 창 검사는 자동 시뮬레이션이며 수동 조작 완료를 뜻하지 않는다.
- 수동: I→U OFF→R 후 중립 관찰, Pan 투척으로 전투 시작,4~6m에서 Telegraph, Main aisle 도주, 가까이 붙기, Charge Dodge, Shelf 반대편 이동, TV/Pan 반격과30초 전투 박자를 확인한다. 수동 조작 결과는 아직 미확인.
- 유지: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap Final Combat Polish, 극단적 Cart 과적 Physics Chaos. 고정 aisle graph는 Full Navigation이 아니며 모든 통로가 봉쇄된 경우의 경로 보장은 없다.

## Prompt 11.7 — KING RAT Provocation / Aggro

2026-10-27 구현·자동 검증 완료. 기존 회귀 **2,427 + 신규46 = 2,473 PASS / 0 FAIL**, 최종 선택 로그 Script/엔진 오류0. 시작 Git clean, 변경은 uncommitted 유지. 사용자가11.6 flat cargo 안정화와 Recoil→Reposition 개선을 수동 확인했다. 이번 변경은 Weapon/새 Boss/네트워크/Threat Table 없이 기존 전투의 시작·종료 조건과 공격자 전달만 확장한다.

### 원인 / Neutral / 도발

- 기존 `update_awareness`는22m 이내 LOS만으로 매 frame 전투 기억을6초로 갱신했다. 따라서 상품 탐색 중 지나가는 Player도 Food보다 먼저 추적했다. 기존11.5 회귀도 이 자동 전투 시작을 전제로 했다.
- Spawn은 `is_aggro=false`, `aggro_target=null`. 중거리 LOS/상품 Grab/목표 상품 가져가기는 새 Aggro를 만들지 않는다. 기존 Food/Zone 이동을 그대로 우선한다.
- 실제 양수 피해로 HP가 감소했고 유효한 Alive Player instigator가 있으면 해당 Player를 목표로 한다. 가장 최근 유효 공격자가 우선이며 큰 Threat Table은 없다.0피해/무효·Downed 공격자는 제외한다. 공격자 없는 환경 Damage는 새 Aggro도, 기존 Player 기억 갱신도 만들지 않는다.
- Self-defense: `player_health` 그룹의 각 Alive Player를 확인한다. LOS가 있고2.5m 이내 상태가 같은 Player 기준1.25초 연속 유지되면 도발한다. 거리 이탈/가림은 해당 체류 시간을 초기화한다. 여러 Player의 접촉 시간을 합산하지 않으며 벽 반대편에서 가까운 것만으로 도발하지 않는다.

### 공격자 전달 / API

- 작은 `AttackAttribution`은 Player WeakRef와8초의 physics-frame 기반 만료 시점을 보관한다. Grab/Drop/Throw 때 기록하고, 카트는 Grab/운전 중/Launch 때 갱신한다. Cart Bomb 상품은 Launcher 기록을 전달받는다. 오래 방치한 물체의 접촉을 영구 소유권으로 해석하지 않는다.
- 상품·Cart의 실제 충돌이 `CombatTarget`이면 `receive_impact(amount, impulse, instigator)`로 전달한다. 기존 NPC/TestTarget에는 기존2인자 호출을 유지한다. 상품 price/charge/weight 및 Cart Damage 공식, hit 횟수, 산개, Known Issue인 Cart rubbing Damage는 변경하지 않는다.
- `CombatTarget.receive_damage(amount, source=null, instigator=null)`를 통해 향후 Weapon도 명시적인 공격자를 전달할 수 있다. 현재 source로부터 공격자를 임의 추정하지 않는다.0 이하/비정상 피해는 기존 검증에서 차단한다.
- 삭제된 Player가 deferred impact와 겹칠 수 있으므로 instigator의 Node 형식을 진입 전에 강제하지 않고 `is_instance_valid` 후 CharacterBody3D/PlayerHealth를 검사한다. 최초 신규 검사에서 삭제된 target을 typed Node 인자로 넘기면서 생긴 Script Error를 이 방식으로 수정했다. 초기 로그 `p117_new.log`는 보존한다.

### Aggro Combat / 해제

- Aggro 중에는 기존 LOS/last_known_position 및 aisle 우회를 재사용한다. awareness22m, Roam3.6/Pursuit4.8/Charge7.5m/s, Charge cooldown8초/telegraph0.65초/피해30, recoil/stagger/3.2m spacing은 유지한다.
- 기억 기본값은 `aggro_memory_time=12초`. 대상이 시야에 들어오거나 유효 공격자 피해를 다시 주면 갱신한다. 가려졌거나 awareness 밖이면 마지막 위치를 추적하며,12초 동안 갱신되지 않으면 해제한다. 최신 instigator는 거리 밖에서도 공격으로 도발할 수 있다.
- 해제 시 target/memory/추적 경로를 지우고 현재 위치의 nearest zone에서 실제 Product를 재탐색한다. Store 중앙으로 teleport/강제 복귀하지 않는다. Recoil/Stagger가 진행 중이면 마친 뒤 중립 행동을 재개한다. 대상 삭제/Downed도 즉시 해제한다.
- 미래 다인 Player는 공격 event의 instigator reference로 교체 가능하며, 근접 방어 후보도 등록된 Player별로 처리한다. Networking은 구현하지 않았다.

### 검사와 수동 확인

- 신규 `prompt11_7_smoke.gd`:10초 중립 관찰, 실제 Grab→Throw 충돌, Cart Bomb, 첫 피격 회복,12초 도주/재도발, 근접 스침/체류, 환경 피해, 다른 Player 재타겟/삭제/Downed, attribution 만료.
- 신규 `prompt11_7_food_smoke.gd`:실제 음식 목표 Grab 후 재탐색, 해제 후 현위치 탐색, 벽 너머 근접 방어 차단, LOS memory/피해 갱신, 카트 driver attribution.
- 기존11.4 Charge,11.5 추적/Chaos,11.6 피격·공격 간격 회귀는 자동 LOS 도발 대신 명시적인 도발 전제를 추가했다. 기존 이동·우회·피해·산개·회복 기준은 유지한다.11.5의 기존6초 기억 시간 검사만 Inspector 값6초로 지정하여 기존 계약을 그대로 검사하고, 새 기본12초 해제는11.7에서 검사한다. Neutral 관찰 검사는 도발하지 않는 별도 fixture다.
- 최종 신규 기본34개/음식·환경12개 모두 통과. 최초 `p117_new.log`의 삭제 target 오류는 수정 후 동일 제거 검사에서 통과했다. 실제 Throw/Cart Bomb의 attacker 전달, 만료된 소유자 기록의 실제 투사체 피해가 새 Aggro를 만들지 않는 것, 다른 Player 재타겟 및 삭제/Downed, 근접 스침과 지속 체류, 가려진 위치 기억/해제/재도발을 검사했다.
- 전체0~11.6 회귀2,427개는 `p117_reg_<stage>.log`, 신규 최종은 `p117_final_11_7.log`/`p117_final_11_7_food.log`. 선택 목록과 합계는 `.godot/p117_results.txt`에 보존한다. 초기 실패/중복 재실행은 합산하지 않는다. 임포트와 Main headless7,200ticks/120초, 실제 창600ticks 모두 종료코드0·오류0(`p117_main_import.log`, `p117_main_headless.log`, `p117_main_window.log`).
- 중립60초 관찰: visited zones[0,1,2], 총 이동176.59m, 실제 상품 손실330. 도발 후120초 혼합: Tourist12명 중11명 상품 방문, Queue peak10, Pursuit5,490ticks, Rat 총 이동100.05m, 관찰 Player HP10000→9550. Customer 업무와 도발 후 Combat을 각각 유지했다. 혼합 검사는 시작 시 명시적으로1피해를 주며, 중립 검사는 공격하지 않는다.
- 수동: I→U OFF→R 후5~10m에서 관찰/빠른 스침/음식 가져가기, Pan·TV 투척으로 전투 시작, 선반 뒤 장거리 도주 후12초 해제, 재공격으로 두 번째 전투,2.5m 이내 체류로 Self-defense를 확인한다. 자동 통과만으로 손맛을 확정하지 않는다.
- 유지: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap Final Combat Polish, 극단적인 Cart 과적 Physics Chaos. 고정 aisle route의 복잡 장애물 한계도 남는다.

## Prompt 11.6 — Flat Cargo / KING RAT Post-hit Recovery

2026-10-26 구현·자동 검증 완료. 기존 회귀 **2,386 + 신규41 = 2,427 PASS / 0 FAIL**, 최종 선택 로그 Script/엔진 오류0. 작업 시작 Git clean. Weapon/새 콘텐츠/Navigation 전면 교체는 없으며 변경은 uncommitted로 유지한다.

### 재현과 Cargo 수정

- 실제 Main Cart에 Pan 단독(수평/0.15rad 기울기), Pan+Can, Pan+Watermelon, Pan2개를 적재했다. 2초 정착 후5초 측정하고 별도로 직진3초/회전1.5초/정지1.5초를 실행한다. 변경 전 `.godot/p116_before.log`, 신규 검사 `.godot/p116_new.log`. 이 배치에서는 큰 튀김은 재현되지 않았다. 관찰된 문제는 작지만 지속되는 접촉 속도이며 Pan+Can의 평균 선속도0.00629m/s가 단독보다 컸다. 수동 보고의 모든 배치를 재현했다고 주장하지 않는다.
- Pan은 이미 0.85×0.12×0.48m 단일 BoxShape/BoxMesh이고 COM은 자동 중앙(0,0,0)이다. 높은 COM이나 복잡한 손잡이 compound collider가 원인은 아니므로 형상·COM·질량·basket 충돌은 변경하지 않았다. 기존 assist는 낮은 상대 속도만 확인하고 지속 지지 접촉 여부를 구분하지 않아 미세 접촉 회전을 충분히 감쇠하지 않았다.
- 상품명 분기 없이 Definition의 가장 얇은 축이 다음 축의30% 이하인 물체에 적용한다. 실제 상향 접촉 normal>0.8, Cart 또는 다른 cargo 지지, 낮은 상대 속도<0.25m/s/회전<0.35rad/s, 회전을 반영한 높이≤두께+다음 축×0.12, rim 안 footprint가0.35초 유지되어야 한다. 원래 Y축이 두꺼운 상품도 옆으로 평평하게 놓이면 같은 판정을 사용하며 회전된 실제 외곽 크기로 rim 여유를 확인한다.
- 기존 assist에 회전 감쇠18/s, 작은 상대 수직 속도(<0.08m/s) 감쇠12/s를 추가한다. 정지에서 강하고 이동·회전 시 연속 감소,3m/s 이상에서는 추가 감쇠0. 기존 Launch/충돌/Grab/기울기/높은 상대 속도 해제 조건을 유지하고 지원 타이머도 초기화한다. 위치 snap/강제0속도/freeze/parenting/강제Sleep 없음.
- 초기 동일 배치 비교(평균 선속도 / |수직속도| m/s / 각속도 rad/s):

| 배치 | 이전 | 이후 |
|---|---|---|
| Pan 수평 | 0.00006059 / 0.00003674 / 0.00014551 | 0.00005795 / 0.00003058 / 0.00010785 |
| Pan+Can | 0.00629258 / 0.00006288 / 0.00129606 | 0.00629393 / 0.00005927 / 0.00098981 |
| Pan2개 | 0.00005070 / 0.00002624 / 0.00012931 | 0.00005029 / 0.00001637 / 0.00009244 |

- 수평 Pan 수직 평균 약17%, 회전 약26% 감소. Pan+Can 선속도/변위는 개선되지 않았으므로 모든 진동이 제거됐다고 해석하지 않는다. 수평 최대 변위0.00006295→0.00004356m, Pan2개0.00011149→0.00015737m. 300측정 frame 중 자연Sleep0. 단독은Cart1개, 혼합은Cart+상품2개 접촉. 직진 수직peak0.12197→0.12306m/s로 거의 같고 직진/회전/정지 후 적재1개 유지.

### KING RAT 원인과 전투 흐름

- 수정 전 강한 hit 후3초에 Player 거리0.341m, PURSUIT, Charge cooldown996.42초(검사에서 공격을 억제하기 위한1000초 설정)로 밀착 추적이 재현됐다. 실제 기본 cooldown은8초다. 기존 모터는 마지막 Player 위치까지 접근하고 최소 정지 거리가 없었다. Stagger 종료는 SEEK_FOOD 다음 tick에 곧바로 PURSUIT가 되고, recoil 중에도 AI 판단/Charge 전이는 계속 실행됐다. 일반 overlap push도 매 frame 적용됐다.
- RECOIL/REPOSITION 상태를 기존 enum 끝에 추가해 기존 상태 index를 보존한다. 피격 시 Pursuit/Telegraph/Charge를 중단하고 recoil 이동만 우선한다. Strong hit은 기존 Stagger45피해/0.45초를 유지한다. 종료 후 목표 기억을 유지하면서 가까우면 Reposition, 거리가 충분하면 Pursuit, 기억이 없으면 Food/Zone으로 복귀한다.
- 공격 간격3.2m, Reposition3.5m/s, 진입 hysteresis0.25m, 피격 종료 후 Telegraph 유예0.35초. 가까울 때 뒤/옆으로 물러나고0.7m body probe로 막힌 뒤쪽 대신 측면을 선택한다.0.6초 진행이 없으면 측면 방향을 바꾼다. Charge 종료0.3초 Recovery도 같은 거리 재평가를 사용한다. 쿨다운 동안 보이는 Player의3.2m 이내로 계속 전진하지 않는다.
- 일반 overlap push는 Character별0.4초 간격, 한 번 최대0.3 impulse(기본0.2)로 제한한다. Recoil/Stagger/Reposition/ChargeRecovery/Downed에는 적용하지 않는다. Charge Hit Area의 피해30/Knockdown/한 Charge당1회는 별도 유지한다. 소화기 외력/상품 Damage 계산/Cart 밀착 반복 Damage는 변경하지 않았다.
- Roam3.6/Pursuit4.8/Charge7.5m/s, awareness22m, memory6초, recoil0.25초/최대4.5m/s, 기존 route/food/zone 흐름 유지. 간단한 측면 probe이며 모든 장애물로 둘러싸인 배치의 탈출을 보장하는 Full Navigation은 아니다.

### 검사 / 수동 확인 / Known Issues

- 신규 `prompt11_6_probe.gd`: 실제 적재와 피격 재현·비교. `prompt11_6_smoke.gd`: 적재5종, 주행/발사/Cart Bomb, 피격→거리 확보→Charge, 실제1초 동안 일반Push2~3회 제한/Downed 제외. `prompt11_6_extra_smoke.gd`: 실제 support timer, 가장자리 자유 낙하, 다른 얇은 축의 임의 상품, 약한 hit/연속 hit/뒤쪽 벽에서 측면 복구.
- 추가 임의 상품 검사에서 접촉 법선 좌표를 중복 변환한 구현 오류가 발견됐다. 0.45×0.35×0.06m 물체를90° 눕히면 backend의 `get_contact_local_normal`이 이미 약(0,1,0)을 반환하는데 body basis를 다시 곱해 지지 판정이 실패했다. 직접 반환값을 사용하도록 수정했다. `.godot/p116_extra_diagnostic.log`에 실패·회전·속도·접촉 법선 기록을 보존한다. Pan 정상 적재의 평균 접촉점4개, Pan+Can/두Pan8개, Pan+Watermelon5개이고 basket 접촉shape index는0(바닥)였다. 상시 정상지원300frame을 확인한다.
- 초기 전체 회귀0의 전진 벽 접촉,1의 투척4항목이 실패했다.1 로그의 Player yaw가 약0.9rad로 변해 투사체가 목표를 빗나간 입력 조건을 확인했다. 같은 검사/코드의 단독 재실행에서0은22개,1은48개 모두 통과했다. 물리 검사를 약화하거나 Player 입력 로직을 바꾸지 않았으며 초기 실패 로그를 보존한다.11.3의 군중 통과 검사도3초 뒤 최종 변위가2m 미만으로 실패했다. Charge 뒤 새 Reposition/Pursuit로 되돌아올 수 있으므로 관찰 중 최대 실제 변위가2m 초과인지 검사하도록 수정했다. 충돌 통과 기준을 낮춘 것이 아니라 공격 종료 후 다른 상태의 최종 위치와 통과 진행을 분리했으며 재검사135개 통과.
- 최종 Prompt0~11.5 전체2,386개, 신규 기본30/추가11개 합계2,427개 통과. 선택 로그 목록은 `.godot/p116_results.txt`. 초기 회귀 `p116_reg_<stage>.log`,0/1/11.3은 `p116_final_<stage>.log`, 최종 cargo/추적 회귀11.5 및11.5_extra와 신규11.6/11.6_extra는 `p116_verified_<stage>.log`를 사용한다. 실패한 실행도 별도로 남기며 중복 재실행은 PASS 합계에 넣지 않는다. 임포트 `p116_verified_import.log`, Main headless7,200ticks/120초 `p116_verified_main.log`, 실제 창 Main600ticks `p116_main_window.log` 모두 오류0.
- 120초 Chaos 검사: Tourist12명 중11명 실제 상품 방문, Queue peak10, Pursuit5,490ticks, Rat 총 이동100.05m, 관찰용 Player HP10000→9550. Thief/Drunk/Lost Family/Fire/Spill/Cart/상품 Scatter 중 사업과 전투가 계속 진행했다. 렌더 `p115_chaos.png`도 확인했다(기존 검사 스크립트의 출력 파일명). 공격성이나 수동 손맛의 최종 판정은 사용자 조작으로 확인한다.
- 수동 확인: Pan 평평하게5~10초, Pan+Can/Milk/Watermelon, 주행/회전/급정지와 불안정 edge/Cart Bomb. I→U OFF→R 후 Pan/Watermelon/TV 투척, 아주 가까운 거리, Charge 직후 쿨다운, 연속hit, Tourist/Fire/Spill 혼합에서 공격 박자를 확인한다. 자동 측정으로 수동 전투 손맛이 검증됐다고 표시하지 않는다.
- 유지: **NPC Knockdown Mesh / Collider mismatch**, **Cart Contact Repeated Damage**, **Day Reset Prototype**, **Monster / Character visual overlap Final Combat Polish**. 극단적인 과적·비정상 걸침의 흔들림/낙하는 허용된다. 고정 aisle route 및 간단한 Reposition의 복잡 장애물 한계는 남는다.

## Prompt 11.5 — Cart Cargo Stability / KING RAT Pursuit / Hit Recoil

2026-10-25 구현·자동 검증 완료. 기존 회귀 **2,294 + 신규92 = 2,386 PASS / 0 FAIL**, 최종 선택 로그 Script/엔진 오류0. 작업 시작 Git 상태는 clean이었으며 변경은 uncommitted로 유지한다. Weapon/새 Boss/네트워크/인벤토리 슬롯/NavMesh는 추가하지 않았다.

### Cart 원인 재현 / 안정화

- 수정 전 빈 Cart, Can9개, Watermelon/Microwave/TV 단독, 혼합11개를 실제로 적재해 정지3초+측정3초, 직진3초, 회전1.5초, 급정지1.5초를 비교했다. `.godot/p115_before.log`에 결과를 보존한다. Can9개의 정지 수직 속도 평균0.0307/최대0.0726m/s, 주행 최대0.881m/s, 혼합11개 주행 최대1.031m/s였다. 이 배치에서는 심한 이탈까지 재현되지는 않았다.
- 차체는 `_integrate_forces`에서 handle 목표 속도/회전을 빠르게 보정하고 바구니 material bounce0.05를 사용하지만, 기존 적재물에는 상대 운동 감쇠가 없었다. 반복 바구니/상품 접촉 후 미세 속도가 남는 것을 확인했다. 차체/상품 질량 이중 합산이나 상품을 Parent/Static으로 고정한 구조는 아니었다. 이번 수정은 질량·바구니 충돌·운전 가속을 바꾸지 않고 이 낮은 상대 운동을 제한적으로 감쇠한다.
- 추가 16kg 적재 프레임 추적에서 차체가 먼저6m/s에 도달하고 저마찰 바구니의 상품은 뒤처진 뒤, 뒤벽 접촉 순간 차체 수직 속도 약0.7m/s와 수평 감속이 발생했다. 안정화 OFF에서도 같은 현상이 한 프레임 늦게 나타났다. 이는 정상 급가속의 물리 산개 가능성을 남기는 동작이며, 상시 velocity 고정으로 제거하지 않는다.
- 기존 LoadVolume의 실제 cargo 목록을 재사용한다. GrabbableBody가 WeakRef로 지원 Cart를 참조하고 자기 `_integrate_forces`에서 soft assist를 받는다. Cart 이동+회전에 따른 접촉 위치 속도에 대한 상대 속도만 감쇠하며 위치 snap/centering/parenting/freeze는 없다.
- 기본값: 상대 속도 상한1.6m/s, linear damping4/s(수직 절반), angular damping5/s, 보정 가속 상한3m/s². local x±0.72/z±0.82/y≤1.12 내부만 적용해 rim/상단 과적은 붙잡지 않는다. 원래 `linear_damp`/`angular_damp`를 덮어쓰지 않아 Carry/Spill과 복원 충돌이 없다.
- Grab, armed throw, basket 이탈, Cart Launch4초, impact spill1초, 급가감속24m/s² 초과, 회전2.5rad/s 초과, 약20° 이상 기울기, 상대 속도/회전 초과에서 해제한다. 급가감속/기울기 후0.45초 재진입 유예. Cart 속도0.15m/s 이상이면 sleeping cargo를 깨워 지원 물체 이동에 반응하게 한다.
- 카트 밖으로 나온 상품 Label을 무조건 show하던 기존 경로도 11.4의 `show_debug_label` 정책으로 복구한다. 상품 가격 정보가 산개 후 다시 상시 나타나지 않게 한다.
- 최종 동일 배치 Can9개 ON/OFF 비교: 정지 수직 속도 평균0.0647→0.0129m/s, 최대0.0780→0.0269m/s. 정지·직진·회전/급정지 후9개 유지. 주행 peak는0.486→0.972m/s여서 모든 주행 충격이 감소했다고 주장하지 않는다. 혼합11개는11개 유지, 정지 평균0.000394/주행 peak0.968m/s. 단독 Watermelon/Microwave/TV도 적재 유지.
- 4초 정지에서 모든 적재물이 자연 Sleep에 들어가지는 않았다. 별도 Sleep→Wake 검사는 출발 직전 물체를 Sleep 상태로 두고 실제 카트 이동 시 깨어나1m 이상 이동하는지 확인한다. 정지 중 강제 Sleep 후 한 프레임 유지라는 추가 전제는 실제 접촉이 이미 Wake시켜 실패했으므로 제거했고, 이동/물리 유지 검사는 그대로 통과했다(`p115_sleep_fixture_initial.log`). 보정이 자연 Sleep을 일정 시간 내 보장한다는 의미는 아니다.

### KING RAT 위협 / 경로

- Roam3.6m/s, Food search42m, 구역 순회는 유지한다. Player awareness22m, Pursuit4.8m/s, target memory6초를 추가했다. 실제 LOS에서 인지하고, 시야가 끊기면 마지막으로 본 위치를 추적한다. 숨은 Player의 현재 위치를 계속 읽어 추적하지 않는다. Downed Player는 추적 대상에서 제외한다.
- 우선순위: Defeated → Stagger → Charge/짧은 Recovery → Pursuit → Food/Zone. Charge7.5m/s, Telegraph0.65초, cooldown8초, 피해30 및 고정 방향 Hit Area는 유지한다. Charge가 끝나면0.3초 Recovery 후 기억이 남으면 Pursuit 재개.
- `RatAisleRoute`는 기존 Main/Cross/Service aisle 좌표에 고정 교차점을 둔 작은 그래프다. Boss 크기 sweep으로 통과 가능한 인접 간선 및 출발/도착 연결만 사용한다. Customer/기존 Food 경로를 전면 교체하지 않는다. 0.8초 간격 재탐색, 실제 진행이1초 막히면4초 동안 바닥 상품도 경로 장애물에 포함한다. Cart/World는 항상 경로 장애물이며 실제 solid collision도 유지한다.
- 첫 우회 검사 실패: 경로 sweep 반경0.68m가 실제 몸체0.65m보다 커 벽 접촉 위치에서 모든 출발 경로를 막았다. sweep 반경0.63m/중심높이0.65m로 작은 접촉 여유를 두었다. 같은 선반 우회 재검사에서 측면 통로로 이동해 Player와0.33m까지 접근했다.
- 고정 TV 검사에서는0.8초 경로 갱신이1초 정체 timer를 매번 지우는 오류를 추가 발견했다. 경로 갱신과 정체 timer를 분리해, 실제 진행 또는 정체 대응 시에만 초기화한다. 중간 실패 로그는 보존한다.

### Combat Recoil

- 기존 상품/Cart `receive_impact(amount, impulse)`의 피해 계산과 충격 방향을 그대로 사용한다. `min(4.5, damage×0.055 + impulse.length()/18×0.25)`m/s의 수평 recoil을0.25초 감쇠 적용한다. 해당 짧은 시간에는 AI 이동 대신 recoil이 우선하며 외력과 합친 실제 수평 속도도4.5m/s로 제한한다.
- Recoil은 누적하지 않고0.3초 cooldown을 둔다. 기존 strong hit threshold45 / Stagger0.45초를 유지한다. Damage만 받거나 일반 Character overlap/소화기 `receive_impulse`만 받으면 recoil을 시작하지 않는다. Cart 반복 접촉 Damage 자체는 의도대로 수정하지 않는다.
- 실제 Full Throw 측정 recoil: Bread0.226, Can0.238, Watermelon0.457, Frying Pan0.673, Microwave1.309, TV2.972m/s. 값은 원래 price/weight/charge/impact 결과를 사용하며 Boss 전용 상품 Damage는 만들지 않는다.
- 실제 움직이는 Boss에 Can2개 Loaded Cart를 발사한 최종 검사: 차체 피해27.21, 총 피해33.81, Boss 이동3.18m, recoil speed1.747m/s. 별도 충돌 분리 검사에서도 Cart 본체+상품2개 총3회 Hit 및 실제 산개를 확인했다. 물리 이동 거리는 충돌 배치에 따라 달라진다.

### 검사 / 수동 확인 / Known Issues

- 신규 `prompt11_5_cargo_probe.gd`는 수정 전/후 측정용, `prompt11_5_smoke.gd`는 적재/추적/실제 상품 충돌58개, `prompt11_5_extra_smoke.gd`는 고정 상품 우회/Charge miss/경사/극단 recoil/실제 이동 Boss Cart 충돌26개, `prompt11_5_chaos_smoke.gd`는 통합8개를 검사한다.
- Prompt3.1 최초 회귀1건 실패: 0.3초의 마지막 한 프레임 속도가 위 뒤벽 접촉에 걸려2.76m/s였다. 실제로는 같은0.3초 안에 이미6m/s에 도달했고, 보정 OFF도 다음 프레임에2.74m/s로 감속했다. 검사 의도인 '0.3초 이내4.5m/s 초과 도달'을 구간 내 최대 속도로 검사하도록 바꿨다. 입력 반응/회전/정지/전복/질량/Launch 기준은 유지했고 재검사 통과했다. `.godot/p115_handling_trace.log`, `p115_final_prompt11_5_handling_trace.log`, `p115_reg_3_1.log`를 보존한다.
- 초기 통합 검사에서는 같은 프레임 특수 손님 생성으로 입구 안전 검사에 걸려 Drunk 생성이 거부됐다. Debug 입력처럼1.5초 간격으로 생성했다. 초기60초에서는 Tourist12명 모두 상품 방문했지만 Queue0명이었고, 관찰을120초로 늘려 다품목 구매 후 Queue 진입까지 검사했다. 최종: Tourist12/12 상품 방문, peak Queue9, pursuit5,610ticks, Rat 총 경로173.41m, Charge로 관찰 Player HP10000→9550. 긴 관찰 동안 solo Day Failure로 종료되지 않도록 테스트에서만 HP를 높였다. Thief/Drunk/Lost Family/Fire/Spill/Cart/상품 Scatter 동시 존재를 확인했다. 초기 로그 `p115_chaos_initial.log`를 보존한다.
- 최종 Prompt0~11.4 회귀 **2,294 PASS**, Prompt11.5 **92 PASS**, 합계 **2,386 PASS / 0 FAIL**. 선택 로그 목록/개수는 `.godot/p115_results.txt`. 초기 실행은 `p115_reg_<stage>.log`, 재검사 및 후반 회귀는 `p115_final_prompt<stage>_smoke.log`, 통합은 `p115_chaos.log`를 사용한다. 진단 전용 중복 실행은 합계에 넣지 않는다. 고정 상품 우회 재검사에서도 Player 기억을 유지한 채 TV 뒤 z16.05까지 진행했다.
- 최종 코드 import(`p115_final_import.log`), Main headless7,200ticks/120초 simulation(`p115_main120.log`), 실제 창 Main600ticks(`p115_main_window.log`) 모두 종료코드0 및 Script/엔진 오류0. 통합 렌더 `p115_chaos.png`도 직접 확인했다. 자동 검사 결과는 모든 배치의 무정체나 수동 조작감을 보장하지 않는다.
- 자동 검사와 별도로 F5→I 후 Can/Milk/Watermelon/TV/Microwave 혼합 적재, 직진/회전/U턴/급정지/Cart Bomb을 수동 확인한다. I→U OFF→R 후 시야 진입, 선반 뒤 이동, 장거리 도주, 상품별 Throw와 Loaded Cart 충격을 비교한다. Rush/Thief/Fire/Spill 동시 손맛은 수동 평가가 남는다.
- 유지: NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype, Monster/Character visual overlap Final Combat Polish. 과적·rim에 걸린 상품·급회전·강한 충돌에서는 여전히 흔들림/이탈이 가능하며 cargo physics는 Final Polish에서 추가 평가한다. 고정 aisle 그래프는 Full Navigation이 아니므로 여러 물체가 모든 통로를 막은 경우의 경로 보장은 없다.

## Prompt 11.4 — Floor Product Recovery / Rat Mobility / Dense Racks / Aim Info

2026-10-23 구현·자동 검증 완료. 기존 회귀 1,830 + 신규 464 = 총 **2,294 PASS / 0 FAIL**, 최종 선택 로그 Script/엔진 오류0. 작업 시작 Git 상태는 clean이었으며 변경은 uncommitted로 유지한다. Weapon/새 Boss/Network/Navigation 전면 교체는 구현하지 않았다.

### 바닥 상품 정체 재현과 복구

- 수정 전 실제 BasicCustomer 모터로 좁은 통로의 고정 TV를 향해 이동시켰다. 8초 뒤 z=1.55에 막혀 목적지에 도달하지 못했다(`.godot/p114_before.log`). 기존 CartRecovery는 ShoppingCart만 감지하여 상품에는 우회/복구가 없었다.
- 별도 작은 `ProductRecovery`를 BasicCustomer 및 CarryableCharacter에 연결한다. Basic 파생 Thief/Parent/Accident/Dangerous/Tourist와 Drunk/Child가 같은 정책을 사용하며 Monster에는 적용하지 않는다. CartRecovery는 수정하지 않는다.
- 낮은 높이의 전방 probe1.25m, push force12, side speed0.9m/s, side delay0.2초, stuck threshold1.1초, pair clear distance1.8m. 작은 상품은 실제 impulse로 먼저 밀며, 목표 방향 progress가 `max(0.15m/s, 명령 속도×0.3)`보다 낮을 때만 안정된 한쪽으로 비킨다. SHOP/Queue는 보정0.4, Drunk는0.6 배율이다.
- 낮게 넘어진 TV 모서리는 capsule과 접촉해도 전방 ray 아래에 있을 수 있어, probe가 놓칠 때 실제 slide/contact 목록도 확인한다. 인접한 상품 사이에서 감지가 바뀌어도 상품별 timer/side를1.5초 동안 보존한다. 실제 pass-through pair는 거리가 벌어지거나 물체 상태가 바뀔 때 별도로 해제한다.
- 높이/회전을 고려해 바닥 상품만 처리하고, 진열대 상품·들고 있는 상품/도구·빠른 투사체는 복구 대상에서 제외한다. Child의 capsule 높이도 고려한다. AI가 Shelf 재고를 미리 밀어내지 않도록 한다.
- 동일 장애물에 계속 막힐 때 해당 Human/Product 양방향 pair만 잠시 통과한다. 여러 pair를 별도로 관리하고 거리 이탈·Grab·대상 제거·NPC 제거/Carry 시 복구한다. WeakRef와 tree_exiting cleanup으로 삭제된 physics RID를 남기지 않는다.

### KING RAT Mobility

- 기본 move_speed2.4→3.6m/s, search radius24→42m. Player 이동5m/s와 Charge7.5m/s/telegraph0.65초/cooldown8초는 유지한다.
- 여섯 구역의 빈 통로 진입점: (0,6), (26,6), (26,27), (0,27), (-26,27), (-26,6). 같은 구역2개 섭취 또는18초 체류 또는 주변 상품 없음이면 다음 구역으로 이동한다. 실제 진입한 구역을 visited_zones에 기록한다.
- 구역 도착 후 그 구역의 실제 상품을 우선 탐색한다. 이동 중에도 기존 Player 근접 Charge가 작동하고 이후 구역 이동을 재개한다. 같은 측면 통로는 중앙을 왕복하지 않으며, 기존 고정 StoreRoutes와2.5초 stuck recovery를 유지한다.
- 실제 모터 자유 이동 비교: 5초12.00→18.00m, 10초24.00→36.00m. 60초 자동 관찰에서 Produce/Cookware→Household→Electronics 3구역, 총 이동176.59m, 실제 상품 손실330을 기록했다. 이 coverage 검사는 Player Charge를 억제한 이동 관찰이며 이후 근접 Charge를 별도 확인했다. 복잡한 장애물 길찾기를 해결한 것은 아니다.

### Shelf Density / Signage / UI

- 바닥72×36m 및 Rack footprint/통로는 유지한다. 다단 Rack3→13개, 3단1→6개. Pantry/Snacks/Drinks/Household의 기존 island 위에15개 Tier Section을 추가한다. 큰 상품 Display는 유지한다.
- 전체 Stock Section41→56개, Auto Stock198→318개. 각 단은 실제 deck/Area/slot을 가지며 같은 Rack의 Shopping Point 예약을 공유한다. 반복 facing과 기존 물리 상품을 사용한다. 배송 안전 상한256→400으로 조정하여 전체 진열 상태에서도 소량 배송을 허용한다.
- 전체 진열 직후4초 검사에서318개 생성,286개 Sleep, 최고 속도 약0.053m/s였다. 상품은 Static으로 전환하지 않는다. 순간 FPS/다양한 PC 성능을 보장하는 수치는 아니다.
- Shelf edge의 작은 Label3D에는 상품 이름만 표시한다. Zone Category Sign은 유지하고, 상시 Stock Count/Price/Weight 표시는 제거한다.
- 판매 상품의 World 상세 Label은 기본 OFF, Inspector `show_debug_label`로 선택 표시한다. 소화기 용량/도구 이름과 Customer Purchase Icon은 유지한다.
- PlayerInteraction의 기존 Grab Candidate ray 결과를 crosshair 색과 ProductInfo UI가 함께 사용한다. 별도 Hover ray를 만들지 않는다. 조준한 판매 상품의 실제 instance Name/Price/Weight 및 Catalog Food Heal만 화면 중앙 아래에 표시한다. 대상 변경/삭제/비상품/잡은 상태/입력 제한 상태에서는 갱신 또는 Hide한다.

### 검사 이력

- 최초 신규 실행의 probe origin 타입 추론 Parse Error를 Vector3 명시로 수정했다. 이후 실행에서 상단 deck과 Detergent 하단 상품 간섭으로4개 slot이 비어 Household 상단을0.75m offset으로 높였다.
- Godot에서 지원하지 않는 `%g` 숫자 서식은 `%.0f`/`%.1f`로 수정했다. 렌더 확인에서 깨진 장식 기호도 제거해 `Name / $Price | Weight kg / +Heal HP`로 표시한다.
- 초기 coverage에서 앞쪽 Shelf Row 위의 구역 진입점이 막혀, 진입점을 z27 횡단 통로로 이동했다. 최초 실패 로그는 보존한다.
- Prompt11 회귀의4개 연쇄 실패는 빈 매장에서 이미 구역 이동을 시작한 Rat를 테스트가 임의 위치로 옮기고 상품을 추가한 뒤, 이전 구역 경로가 남은 fixture에서 발생했다. 배치 위치 기준으로 SEEK_FOOD/구역을 초기화하되 실제 이동→Eat→Stock/Loss/OOS 계약은 그대로 검사하여 재통과했다.
- 추가 Scatter 검사에서 처음에는 취객이4초에1.98m 전진해 고정2m 경계에 못 미쳤다. 관찰을 전체 Scatter 통과로 확장하자 낮은 TV 접촉을 ray가 놓치는 현상과 인접 상품 전환 때 timer가 초기화되는 실제 문제를 확인했다. 실제 접촉 보조 및 상품별 encounter timer를 추가한 뒤 약11.8초에 z26→33.03으로 통과,4개 pair recovery를 수행했다. 진행률 기준만 높인 중간 수정은 충분하지 않았으며 해당 실패 로그도 보존한다.
- 신규 핵심 검사: light Can 실제 push/예외0, 연속 pinned TV2개 통과 및 pair복구, held tool 제외, 실제5/10초 이동, 전체 Tier 실재고/Name Tag/318개 top-up, Sleep, 실제 ray 기반 Bread/TV 정보와 대상 삭제 Hide, 60초 구역 방문/실제 Eat/근접 Charge.
- 최종 결과: Prompt0~11.3 회귀 **1,830 PASS**, 신규 핵심450 + flow13 + 최초 재현 재검사1 = **464 PASS**, 합계 **2,294 PASS / 0 FAIL**. Section/상품 증가에 따라 기존 동적 반복 검사의 수도 증가했다. 전체 회귀 실행 후 마지막 ProductRecovery 보완에 대해서는 신규 핵심/flow 및 Prompt5/6.1/10.2를 다시 실행했다.
- 최종 로그: 기존 `.godot/p114_reg_<stage>.log`, Prompt11은 `p114_final_11.log`, 재검사5/6.1/10.2는 `p114_tuned_<stage>.log`, 신규는 `p114_tuned_11_4.log`/`p114_flow_pairs.log`/`p114_reproduce_after.log`. 선택 결과 목록은 `.godot/p114_results.txt`. 모든 최종 선택 로그 종료코드0, SCRIPT ERROR/ERROR/FAIL 없음. 중간 실패 로그는 위 이력과 함께 보존한다.
- 최종 코드 import, Main headless 7,200 physics ticks(120초 simulation), 실제 창 Main600 ticks 모두 종료코드0/오류0. 로그는 `p114_tuned_import.log`, `p114_tuned_main120.log`, `p114_tuned_main_window.log`.
- 실제 318개 재고+바닥 상품12개+Tourist12명 시나리오에서10명 이상의 목적지 진행을 확인했고, Thief Scatter 통과 및 Drunk 약11.8초 통과도 확인했다. 정상 Rush에서는 다중 Shelf/Queue 진행과 예약 일관성을 검사했다. 자동 시나리오 통과가 모든 물체 배치의 무정체나 수동 조작감까지 보장하지는 않는다.
- 실제 렌더로 Product Aim UI와 Pantry3단 진열/Name Tag를 확인했다(`p114_aim.png`, `p114_rack.png`, `p114_store.png`). 전체 Chaos의 손맛과 가독성 최종 평가는 아래 수동 검사로 남긴다.

### 수동 검사 / Known Issues

- F5→I: 318개 다단 진열, 가까이서 Tag와 상품 시야 확인. 상품 조준 시 상세 UI, 다른 곳을 보면 Hide. 하/중/상단 Grab/수동 재진열을 확인한다.
- 통로에 Can/TV/Mop을 놓고 U ON/B/T/K로 일반 손님·Rush·Thief·Drunk 진행 확인. Player가 들고 있는 도구/날아오는 상품 및 Cart 충돌은 계속 실제 물리로 작동해야 한다.
- I→U OFF→R 후1분 관찰: 구역 이동, 상품 섭취, 일반 이동과 Charge 차이를 확인한다. Cart+상품 Scatter+Rush+Fire+Spill 동시 손맛은 수동 확인이 남는다.
- NPC Knockdown Mesh/Collider mismatch, Cart Contact Repeated Damage, Day Reset Prototype은 유지한다. KING RAT simple pathing/구역 진입 막힘 및 Monster/Character visual overlap은 Final Combat Polish에서 재평가한다.

## Prompt 11.3 — Large Supermarket / Multi-tier / Character Hit Area

2026-10-21 구현·자동 검증 완료. **기존 회귀1,590 + 신규120 = 총1,710 PASS / 0 FAIL**, 최종 선택 로그 Script/엔진 오류0. 변경은 uncommitted다. Prompt 11.2 이후 사용자가 Food Self Heal 및 Shelf 뒤 Player 탈출의 정상 동작을 확인했다. 아래 11.2의 미재현 설명은 당시 조사 이력으로 보존한다.

### 매장 규모와 이동

- Store 바닥 36×18=648㎡ → **72×36=2,592㎡, 정확히 4배**. Floor mesh/collision 면적 비교이며 진열대가 차지하는 면적을 뺀 순수 보행 면적은 아니다. Scene scale과 Player 속도5/Jump4.5는 변경하지 않았다.
- Store x±36, z0..36. 중앙은 후면 기존11.2m, 전면 진열 구간 최소9.2m 폭이다. 전면 Shelf 중심 x±6/±13/±21/±29, z24/30. 섹션 간 측면 최소4.2m, 두 row 간 횡단4.6m. 뒤쪽과 양끝을 통해 여러 순환 경로로 복귀한다.
- Backroom3m+Loading3m, 중앙 Rear Door5m를 유지한다. Truck→rear store 거리 증가 없이 주요 기존 재고가 가까이 있다. 앞쪽 먼 재고에는 카트 사용 가치가 생긴다.
- Entrance x[-6,0], z36, 폭6m. Bus와 외부 apron도 z+18 이동. Checkout은 (11,34) 한 개, Queue는 x1..11/z32.6 및31.35로 중앙 배송·전투 축 오른쪽에 둔다.
- Produce, Drinks/Dairy, Snacks/Pantry, Household, Cookware, Electronics, Checkout, Rear Delivery를 표지와 바닥 띠로 구분한다. 19개 기본 Stock section(호환 Appliance 포함)+22개 분산 section, 총41개로 밀도를 확보한다. 다단 section 4개는 기본 rack과 공간을 공유한다. 분산 section 용량은 최대4개로 제한해 빈 공간과 과도한 물리 상품 증가를 함께 줄인다.

### Catalog / 실제 크기

기존9개 id와 Appliance 호환을 유지한다. 새 상품도 기존 GrabbableBody/Definition/price damage/weight throw/Cart/Fire/Thief/Consume를 사용한다. 크기는 x×y×z(m), Tier는 주 진열대 기준이며 분산 진열은 독립 낮은 display다.

| 상품 | 가격 | kg | 크기 | Food / Heal | 가연성 | 주 진열 |
| --- | ---: | ---: | --- | --- | --- | --- |
| Can | 5 | 1 | .28×.32×.28 | 아니오 | 예 | Pantry 1단 |
| Bread | 10 | .5 | .50×.22×.24 | 예 /15 | 예 | Bread 1단 |
| Milk | 15 | 1.5 | .25×.48×.25 | 예 /20 | 아니오 | Dairy 1단 |
| Glass Drink | 25 | 1.2 | .20×.45×.20 | 아니오 | 아니오 | Drinks display |
| Detergent | 30 | 2.5 | .36×.50×.30 | 아니오 | 예 | Household display |
| Watermelon | 50 | 4 | .56×.56×.56 | 예 /30 | 아니오 | Produce display |
| Frying Pan | 120 | 3 | .85×.12×.48 | 아니오 | 아니오 | Cookware display |
| Microwave | 300 | 7 | .68×.50×.45 | 아니오 | 예 | Electronics display |
| TV | 800 | 10 | 1.05×.75×.25 | 아니오 | 예 | Electronics display |
| Chips | 8 | .3 | .35×.30×.16 | 예 /8 | 예 | Pantry 3단 |
| Instant Noodles | 6 | .4 | .30×.18×.25 | 예 /10 | 예 | Pantry 2단 |
| Cereal | 18 | .8 | .30×.40×.20 | 예 /12 | 예 | Bread 2단 |
| Juice | 20 | 1.5 | .24×.38×.24 | 예 /15 | 아니오 | Dairy 2단 |
| Cooking Oil | 35 | 2 | .28×.40×.25 | 아니오 | 예 | Pantry display |
| Shampoo | 25 | 1 | .20×.35×.20 | 아니오 | 예 | Household display |
| Toilet Paper | 22 | 1.8 | .65×.45×.40 | 아니오 | 예 | Household display |
| Rice Bag | 45 | 5 | .55×.30×.40 | 예 /25 | 예 | Pantry display |
| Vacuum Cleaner | 250 | 6 | .60×.75×.50 | 아니오 | 예 | Electronics display |

### 다단 진열 / 업무 연결

- ProductDefinition의 `rack_base_name`, `shelf_tier_height`, `shelf_tier_clearance`로 주 진열 rack과 단을 지정한다. 각 단은 기존 StockShelf를 재사용하며 독립 deck collision/Area/실제 재고/용량을 가진다. 같은 rack의 단들은 floor-level Shopping Point 예약을 공유한다.
- Pantry deck 상면 .65/1.20/1.60m, Bread/Dairy .65/1.30m. 상단 deck 깊이 .9m, 후방 offset .25m, slot 열 간격 .5m로 하단 상품을 바라보는 시야와 상단 접근을 확보한다. 기둥은 x±1.34m에 두어 넓은 Bread와 겹치지 않는다. 상단 높이는 점프 없이 Carry로 접근하는 범위이며 실제 손맛은 수동 확인한다.
- 상품 종류와 해당 단의 높이·영역·속도·소유권이 모두 맞아야 정상 Stock이다. 잘못 놓은 상품이나 overstock은 삭제/정렬하지 않는다. AutoStock은 단 높이를 더한 실제 slot에 부족분만 생성하고 겹친 slot은 건너뛴다.
- Customer는 같은 예약·Basket·Scan/Pay를 사용한다. `shopping_focus`와 얼굴 표지가 구매 단을 향하며 몸 capsule은 upright다. Thief/Fire/Monster도 각 section의 실제 상품을 재사용한다.
- Delivery는 한 번에 기존처럼 3종×2개만 공급하고 이후 배송에서 18종을 순환한다. 전체 물리 상품 안전 상한은96→256으로 조정해 전체 자동 진열만으로 배송이 중단되지 않도록 했다.

### Monster / Character 이동과 공격 분리

- 원인: 기존 Rat mask193와 Human/Player mask의 Monster bit가 capsule 간 hard blocking을 만들고, Charge 피해도 `move_and_slide` 충돌 결과에 의존했다. 군중이 둘러싼 상태에서는 이동과 공격 판정이 서로 묶여 있었다.
- KingRat의 Human mask를 제거하고, Human 및 등록된 PlayerHealth 소유 body와 **상호 pair exception**을 둔다. Player/World/Product가 layer1을 공유하므로 layer1을 통째로 제거하지 않는다. 새로 등장하는 사람도 처리하고 카트에는 exception을 적용하지 않는다. WeakRef registry와 `tree_exiting`으로 대상 제거 전에 양쪽 예외를 해제하며, Rat 제거 때도 정리한다. Human↔Human Soft Separation 및 Human CartRecovery는 유지한다.
- `CharacterHitArea`: capsule radius1m/height1.8m, layer0, mask1|64. Charge 중에는 기존 `_charge_hit`의 charge별 id set으로 한 대상1회만 피해30/KD/push를 준다. 일반 겹침은 impulse12×delta의 약한 분리만 적용하며 HP를 깎지 않는다. Carry 중인 NPC와 Defeated boss는 접촉 반응을 생략한다.
- Player는 공통 `apply_external_impulse`를 받으며 속도2m/s clamp/감쇠5로 bounded 보정을 합산한다. 기본 이동·점프·Backward Fall은 유지한다. Rat은 HumanSeparation에 들어가지 않는다.
- World/Shelf/Cart/Product/Tools의 solid collision과 기존 상품·Cart Damage/Cart Bomb은 유지한다. 이 방식은 시각적 겹침을 완전히 없애는 crowd navigation이 아니다.
- Rat Food 범위는 Store x±35.5/z0..36, 검색반경24m의 가까운 실제 상품이다. 중앙/횡단 waypoint와2.5초 stuck retarget를 사용한다. 외곽 후면 섹션(abs x>20,z<21)은 x±26 서비스 통로와 z1/21 중 짧은 횡단점을 경유한다. 같은 서비스 통로의 목표는 중앙까지 왕복하지 않는다. Customer/Thief/Rat가 이 작은 고정 통로 그래프를 공유한다. Shopping Point 대기도 해당 Shelf 인근이며 대기점까지 같은 경유 경로를 사용한다.
- Eat는 수평1.9m 및 높이2.25m 제한과 실제 LOS를 검사한다. 대상 단 높이에 맞춘 bite ray로 높은 상품도 실제 제거/Loss 경로에 들어간다. 멀리 있는 상품만 남으면 search 반경 밖이라 먹이 탐색이 멈출 수 있고, 복잡한 장애물 우회는 여전히 한계다.

### 검증 이력

- 최초 신규 script 실행은 테스트 결과 변수명 오타로 Parse Error가 발생했다. `failures`로 수정한 뒤 초기 신규 검사에서 Catalog/물리 진열/공유 예약/top-up/Area Charge를 통과했다. 초기 로그를 보존한다.
- Prompt3의 초기 실패5건: 분산 진열대도 모두 동일 재고라고 가정한 옛 fixture와 상단 deck에 가려진 하단 Grab이 원인이었다. 배치한 주 진열대만 기대 재고를 검사하고, 실제 하단 Grab 시야를 확보하도록 상단 deck 깊이를 줄였다. 기존 공급 fixture는 상품 크기와 tier 높이를 사용해 deck 사이에 생성한다.
- 매장 확대에 따라 계산대/Queue/Entrance 좌표 및 이동 대기 상한을 갱신한다. 기존 판매·예약·Loss·물리 계약은 유지한다. Catalog/전체 진열 수/배송 순환 검사는18종 및 분산 section 기준으로 확장한다.
- 추가 발견·수정: 손님 despawn 후 Rat가 매 프레임 `get_collision_exceptions`로 삭제된 물리 RID를 조회하면서 엔진 오류가 발생했다. WeakRef registry 및 제거 전 양방향 cleanup으로 수정하고 despawn 회귀를 추가했다. 상단 기둥에 걸린 Bread 4개 슬롯도 기둥 위치 조정으로 수정했다.
- 초기 대량 검사에서 기존 직선 접근 sweep은 새 서비스 통로 경유와 맞지 않아 실패했다. 실제 StoreRoutes의 모든 구간을 capsule sweep하도록 바꾸고, Shelf 뒤 탈출도 연결된 통로로 검사한다. 한 Rush 대기점은 직선으로 걸어가다 선반에 막혀 동일 경유 경로를 적용했다.
- 퇴장 거리 증가에 따른 가족/Spill 접근 대기 상한과, 입구 이동 후 취객 제거 fixture를 조정했다. 수동 이동시킨 Thief fixture는 이동 후 실제 위치에서 경로를 다시 계산한다. Rush 손실 검사는 helper의60초 대신 실제 기본 Patience25초를 명시한다. Prompt10.1의 기대 수량 변수 범위 오타로 발생한 초기 Parse Error도 수정했다.
- 최종 결과: Prompt0~11.2 **1,590 PASS**, Prompt11.3 **120 PASS**, 총 **1,710 PASS / 0 FAIL**. Catalog/section 수가 늘어 기존 동적 반복 검사의 개수도 증가했다. 모든 최종 검사 종료코드0, `SCRIPT ERROR:`/`ERROR:`/`FAIL:` 없음.
- 실제 12명 Rush: 11명 상품 방문, 9명 Queue 도달, 15종 구매 경로 분산, peak Queue9, 예약 중복 없이 이벤트 종료. 별도12명 Rush+Cart2+Rat 검사에서 Rat 이동3.67m, 강제 Cart/Rat/Human 교차에서 Rat 이동1.58m 및 Human 경로 완료. 이는 자동 시나리오의 결과이며 모든 배치에서 혼잡이 사라진다는 보장은 아니다.
- 신규 검사는 41개 section 총198개 실제 자동 진열 및 재입력0/부족분1, 세 단 실제 ray Grab, 하·중·상단 실제 Pickup→Scan→Pay, 새 Food5종 실제 G, 상단 Rat Eat/Loss, 이전 hard blocking 재현과 동일 경로 해제, Area Charge 피해/KD1회, 일반 접촉 HP 불변, NPC despawn pair cleanup을 포함한다.
- 최종 로그 선택: `.godot/p113_reg_<stage>.log` 기본, stage3/4/5/5_1/6_1/7_1/8_1/9/10/10_1은 `p113_retry_<stage>.log`, 10_2/11_2/11_3은 `p113_final_<stage>.log`. 최초 실패 로그는 삭제하지 않았다. 실행은 문서의 Godot 경로에서 `--path . --fixed-fps 60 --script res://tests/prompt<stage>_smoke.gd`로 순차 수행했다.
- 최종 import(`p113_final_import.log`), Main headless7,200 ticks/120 simulated seconds(`p113_main120.log`), Main 창600 ticks(`p113_main_window.log`) 모두 종료코드0/오류0. `.godot/p113_store.png` 실제 렌더에서 확장 floor/진열 island/구역 색상/전면·후면 연결을 확인했다. `git diff --check` 정상. 4인 조작감, 큰 매장의 이동 시간, Loaded Cart 회전 및 시각적 겹침은 아래 수동 검사가 남는다.

### 수동 확인 / Known Issues

- F5→I로 전체 진열, 하/중/상단 Grab/수동 재진열/잘못된 단 확인. U OFF→B로 Rush, R로 KING RAT를 함께 실행한다. Player+Human+Rat 겹침에서도 진행되는지, Charge 피해/KD와 Cart Bomb은 유지되는지 확인한다.
- 각 Shelf 뒤/side/cross aisle 순환, Loaded Cart U턴, 후면 직결 배송, 전면 Queue, G Food Heal 및 동료 Revive 테스트 scene을 확인한다. 실제4인 네트워크 검증은 아직 아니다.
- **NPC Knockdown Mesh/Collider mismatch**, **Cart Contact Repeated Damage**는 의도적으로 유지한다. Cart rubbing 손맛/악용 여부는 Final Combat/Physics에서 수동 평가한다.
- Day Reset은 Prototype이다. Monster navigation은 단순 waypoint/stuck recovery이며, 이번 변경 후 사람과 겹쳐 보이는 정도는 Final Combat Polish에서 재검토한다. Weapon/새 Boss/Multiplayer/Round Director는 구현하지 않는다.

## Prompt 11.2 — Combat Store / Food Input / Recovery Routes

2026-10-20 구현·자동 검증 완료. **기존1,208 + 신규108 = 총1,316 PASS**, 최종 Script/실행 오류0. 단, 사용자 보고의 싱글플레이 G 실패 원인은 아래와 같이 미확정이며 수동 조건 재확인이 필요하다. 시작 시 있던 `project.godot` G/H 키 에디터 직렬화 변경은 보존했다. commit/amend/reset/push하지 않았으며 변경 사항은 uncommitted다.

### Food 입력 조사와 수정 범위

- 수정 전 Main Player의 실제 ray Grab → `InputEventKey(KEY_G)` 경로에서 Bread/Milk/Watermelon은 각각 HP50→65/70/80 및 실제 삭제에 성공했다. 따라서 사용자 보고의 **싱글플레이 Self Heal 실패 자체는 현재 작업 트리에서 재현되지 않았고 정확한 원인이 확정되지 않았다.** G 등록, Catalog is_food/heal_value, holder, TeamLife 등록은 정상이다. API만 호출하는 검사를 재현 증거로 사용하지 않았다.
- 별도로 재현한 분기 오류: 앞에 살아 있는 PlayerHealth 대상이 있으면 기존 입력 코드가 이를 `use_food`에 전달했고, 해당 메서드가 Downed가 아니라는 이유로 거부하면서 Self Heal까지 막았다. `.godot/p112_reproduce_normal.log`에 수정 전 실패를 보존한다. Main에 가짜 Player가 없는 점을 고려하면 이것을 신고 원인으로 단정할 수 없다.
- G를 Grab과 같은 물리 프레임 요청으로 처리한다. 유효한 가까운 Downed 동료 Feed가 성공하면 종료하고, 그 외에는 자기 자신에게 `use_food`를 시도한다. Self Heal에는 조준 조건이 없다. Full HP/Non-food/Downed/소유권/소비된 상품 차단과 중복 비용 방지는 기존 PlayerHealth가 담당한다. 이 변경은 입력 시점의 물리 조회를 한 경로로 모은 것이며, 미재현 실패의 확정 원인이라고 주장하지 않는다.
- 신규 검사는 실제 Main, 자동 진열 상품, ray Grab, 활성 Player motor, 물리 H/G 이벤트를 포함한다. Food별 회복량/실제 소비/소비 비용, Full HP/Non-food 보존, Alive 조준 대상 fallback, Downed 동료 우선순위를 검사한다.

### 공간과 동선

| 항목 | 기존 | 변경 |
| --- | --- | --- |
| Store floor | 30×12m, 360㎡ | 36×18m, 648㎡ (1.8배), 개별 geometry 재배치 |
| 중앙 전투 통로 | 중앙 3개 Shelf row | 좌우 내부 island 사이 11.2m, 중앙 x=0 배송/이동 축 |
| 측면 통로 | Shelf 끝과 외곽 상품이 인접 | 내부 island와 외곽 Shelf 사이 약4.9m |
| 내부 island 횡단 간격 | 단일 중앙 row | z=6/12 두 row 사이 약4.5m |
| 외곽 Shelf 사이 gap | 오른쪽 약0.3m | 왼쪽3.2m, 오른쪽 최소2.6m |
| 외벽 뒤 서비스 통로 | 외곽 Shelf 뒤 협소한 일부 공간 | 약3.1m, 양끝과 Shelf 사이 gap으로 복귀 |
| Rear door / backroom | 문5m, backroom3m+loading3m | 그대로 유지, 배송 이동 길이 증가 없음 |
| Entrance | 폭4m, z=12 | 폭6m, z=18 |
| Checkout | (5,10) | (11,16), 1개 유지 |
| Queue | 중앙 가로줄 | 전면 우측 9명×2줄, 1.25m 간격; x≥1, z=13.35/14.6 |

- 내부 Shelf: Can(-7,6), Watermelon(7,6), Frying Pan(-7,12), 호환 Appliance(7,12). 외곽: x=-14에 Bread/Milk/Glass Drink(z=3/9/15), x=14에 Detergent/Microwave/TV(z=3/8.4/14). 정규9종 및 기존 Appliance 호환, 물리 크기/가격/무게/용량은 유지한다. TV의 전면 Shopping Point 접근이 계산대와 겹치지 않도록 우측 끝 두 Shelf 간격을 조정했다.
- 모든 Shelf 뒤에는 보행 가능한 공간을 둔다. 외곽 뒤에서 Shelf 간 gap → 측면 통로 → 횡단 통로 → 중앙으로 복귀한다. Jump4.5는 변경하지 않았다. 좌우 각각 순환 동선이 있으며 긴 벽형 Shelf를 추가하지 않았다.
- `StoreRoutes.via_main`은 새 레이아웃의 고정 중앙 경유 waypoint만 제공한다. 기존 Customer/Thief/Monster 모터·예약·충돌·stuck recovery를 대체하지 않는다. KING RAT는 상품 검색 범위만 x±17.5/z0..18로 확장하고 기존 Eat/Charge/Damage를 유지한다. Knockback 후 임의 위치에서의 복잡한 장애물 경로는 여전히 한계다.
- Bus 외부 apron/정차/승객 입구는 전면 이동에 맞춰 z+6. 취객 Spawn/Removal은 Entrance 기준이다. Lost Family 근거리 생성 범위는 유지한다. Fire는 기존 실제 Floor ray/Area 방식이므로 고정 Store bounds 변경이 필요하지 않았다. Auto Stock slot은 Shelf local 좌표여서 새 Shelf transform을 따른다.
- Human↔Human, Human↔Cart, Monster 충돌 mask 및 CartRecovery는 변경하지 않았다. Queue 첫 지점이 TV Shelf와 겹쳤던 초기 배치를 회귀 검사에서 발견해 수정했다.

### 검증 이력 / 수동 재평가

- 샌드박스 실행의 인증서/편집기 설정 저장 오류 후 정상 사용자 환경으로 임포트·검사를 재실행했다. 최초 로그도 보존한다.
- 기존 테스트의 계산대 위치는 station 상대 좌표, 취객 배송은 새 Entrance, Shelf 충돌은 새 Shelf 위치에 맞춘다. 늘어난 실제 쇼핑 이동 거리 때문에 Checkout 대기 상한을 조정한다. 물리/판매/예약 검증 조건은 삭제하지 않는다.
- Prompt4 최초 재검사는 두 종류를 사는 첫 손님보다 단일 상품의 두 번째 손님이 먼저 도착해 기존 fixture의 생성순서=도착순서 가정이 깨졌다. 두 사람의 예약은 동시에 유지하고, 첫 사람이 실제 Checkout에 도착한 뒤 두 번째 motor를 재개해 FIFO의 실제 도착순서를 통제한다. 이 실패에서 후속 검사까지 연쇄 실패 및 freed-reference 오류가 발생해 해당 실행만 종료했고 로그를 보존한다. Gameplay의 Queue 규칙은 바꾸지 않는다.
- 신규 경로 검사의 첫3건 실패는 중앙에 배치된 이동 가능한 소화기와 충돌한 결과였다. 해당 소화기를 계산대 옆(16,17)에 배치해 초기 통로를 비우고 동일한 capsule sweep 조건으로 재검사했다.
- 최종 자동 검사: Prompt0~11.1 **1,208 PASS**, Prompt11.2 **108 PASS**, 합계 **1,316 PASS / 0 FAIL**. 정상 사용자 환경의 최종 임포트, Main headless7,200 ticks(120 simulated seconds), Main 창600 ticks 모두 종료코드0 및 SCRIPT ERROR/ERROR:0. `git diff --check` 정상.
- 최종 로그: 기존 항목은 `.godot/p112_reg_<stage>.log`; 재검사0/5/5_2/7_1/10_1 및 신규11_2는 `.godot/p112_verified_<stage>.log`; Prompt4는 `.godot/p112_final_4.log`. 실행 로그는 `p112_final_import.log`, `p112_main_120s.log`, `p112_main_window.log`. 초기 실패 로그는 덮어쓰지 않았다. Prompt0 초기 입력6건 실패는 코드 변경 없이 별도 실행에서22건 모두 통과했다.
- 신규 결과: 모든 Shelf 뒤 capsule 보행 탈출 경로,30 Shopping Point 접근, 중앙/측면 cart-sized sweep,18명 논리 Queue 좌표,55개 실제 Auto Stock 및 top-up, 실제 재고 Grab/H/G 입력 검사가 통과했다. 12명 Rush가8종 Shelf를 방문하고 Queue4명에 도달했다. Boss+카트2대 공존10초에서 Boss가6.79m 진행하고 Queue9명까지 형성됐다. 강제 Cart/Rat/Human 교차10초에서는 Human이 목적지에 도달했고 Boss가2.36m 이동했다. 이 한 사례를 정체 발생 빈도 전체의 증명으로 해석하지 않는다.
- 창 렌더 개요 `.godot/p112_store.png`를 확인했다. 넓은 중앙 공간, 좌우 Shelf island/뒤 서비스 통로, 전면 우측 Queue 및 외부 Bus가 표시된다. 기존 개발 HUD와 계산 패널 일부 겹침은 UI polish 범위이며 이번 작업에서 수정하지 않았다.
- 수동: F5→I→H→Food Grab→G, Full HP/TV G 확인. 각 Shelf 뒤에서 점프 없이 탈출. Loaded Cart U턴/90도/Launch, I→U OFF→R의 Dodge, I→U OFF→B의 Rush, 이어 R/T/K/L/O/P로 복합 상황 확인.
- Cart+KING RAT+Human 맞물림 발생 빈도와 실제 4인 조작감은 수동 재평가가 필요하다. 단순 공간 검사/단일 시뮬레이션 통과만으로 모든 정체가 해소되었다고 판단하지 않는다.
- 기존 Final TODO 유지: **NPC Knockdown Mesh/Collider mismatch**, **Cart Contact Repeated Damage**(Boss rubbing 수동 판단), **Day Reset은 Prototype**, **KING RAT 단순 Pathing**. 근접 상품 Label의 Downed 시야 가림 등 기존 외형 polish도 유지한다. Weapon/Multiplayer/새 Boss/Full Day Reset은 구현하지 않는다.

### 변경 파일 역할

- `player_interaction.gd`: 물리 프레임 Consume 요청 및 Downed 동료 우선/Self fallback.
- `mart_graybox.gd`, `mart_graybox.tscn`, `data/products/*.tres`: 개별 Floor/Wall/Entrance/도구 위치와 Shelf island 배치. 상품 물리 수치는 그대로다.
- `store_routes.gd`: 고정 중앙 경유점. `basic_customer.gd`, `customer_manager.gd`, `thief_manager.gd`, `thief_customer.gd`, `king_rat.gd`: 새 Shelf/전면 좌표 및 검색 범위 연동. 전투/충돌 정책은 유지한다.
- `tourist_bus.gd`, `drunk_test_manager.gd`: 외부 정차/입장/퇴장 위치 연동.
- `tests/prompt11_2_smoke.gd`: 신규108검사. 기존 테스트의 계산대/진열대/출구/Spill/Cart fixture와 도착순서·이동 대기 상한을 새 배치에 맞췄다. 기존 assertion은 유지한다.
- `README.md`, `PROJECT_NOTES.md`: 조작/레이아웃/검증 이력과 미확정 사항 기록. AGENTS/Skill은 변경하지 않았다.

## Prompt 11.1 — Cart Recovery / Player Health / Food Revive

2026-10-19 구현 및 자동 검증 완료. **기존1,151 + 신규57 = 총1,208 PASS**, 최종 실패/실행 오류0. 시작 시 `project.godot`의 R 입력 Editor 직렬화 변경이 이미 있었고 보존했다. commit/amend/reset/push하지 않고 모든 변경을 uncommitted로 유지한다. 실제 군중/전투 조작감은 수동 테스트가 필요하다.

### Cart 원인 / 복구

- 기존 Human motor는 Cart 충돌 후 같은 목적지 방향을 계속 요구했다. Human Separation은 다른 Human만 다루므로 Cart 장애물에는 복구가 없었다.
- 같은 좁은 통로 fixture에서 기존 직진 motor는 z≈0.479에서 600 ticks 후에도 막혔다. 수정 motor는 열린 통로에서 측면 x≈-1.22로 우회해 z>4.5 도달, 좁은 통로에서는 쌍별 통과 후 z>4.5 도달 및 양쪽 exception 제거를 확인했다. 실제 Customer AI motor의 목적지 진행도 검증했다.
- `CartRecovery`는 Human 전용 작은 Node다. 진행 방향2.2m에 capsule 폭을 고려한3개 probe로 Cart를 찾는다. 벽 너머 Cart를 탐지하지 않는다. 양쪽1.5m 여유를 비교해 encounter 동안 고정된 side를 선택한다.
- side_speed1.5, 최대 desired speed의80% 보정. Queue/Checkout/SHOP은0.4, Drunk0.6, 나머지 이동1.0. 목표 이동과 외부 push는 유지한다. Basic 기반 Tourist/Accident/Dangerous/Thief/Parent와 Carryable 기반 Drunk/Child Follow에 연결했다. 들기/Cart 위 적재/Knockdown/Fire는 기존 동작을 우선한다.
- 실제 forward progress가0.15m/s 미만인 정체2초 후 해당 NPC–Cart 양쪽에만 exception.2.5m 이상 떨어지면 복구하며 Cart 삭제/Character 삭제/Carry 시작에서도 정리한다. World/Player/다른Cart/Product/Monster mask는 변경하지 않았다. KING RAT에는 적용하지 않는다.
- 가까이 이어진 Cart 두 대는 각 쌍을 독립적으로 처리한다. 이미 통과 중인 Cart를 probe에서 제외해 다음 Cart도 감지하며, 첫 Cart 예외를 유지한 채 둘째 Cart 복구가 가능하다. 좁은 통로의 두 Cart 통과 및 모든 exception 복구 검사도 통과했다.

### Player Health / Downed

- `PlayerHealth`: Player별 max/current_health, is_downed, receive_damage(amount, source), heal, enter_downed, revive, reset_for_day, changed/downed/restored 신호. 기본HP100.
- KING RAT charge_damage30. 기존 돌진별 hit set으로 동일 대상1회이며 NPC에는 HP를 추가하지 않았다. Player Damage 후 기존 Knockdown. 이미 Downed면 추가 피해 없음.
- 공통 Knockdown에 persistent_down을 추가했다. HP0이면 started 신호로 held Product/Character/Cart/Charge/Tool을 해제하고 FALLING→DOWN에서 멈춘다. 기존 Spill Knockdown의 시간/연출/면역은 변경하지 않았다.
- DOWNED 중 이동/Jump/Grab/Throw/Tool/Checkout 제한, Mouse Look 유지. 기존 upright Capsule과 Backward Camera pose 유지. revive하면 기존0.4초 STANDING_UP 후 입력 복귀. Day reset은 pose/velocity/시작 transform/Head look을 복구한다.

### 음식 / 부활 / 통계

- ProductDefinition에 is_food(false), heal_value(0). Bread15/Milk20/Watermelon30만 음식으로 설정했다. 다른 가격·무게·물리 설정은 유지한다.
- `G = consume_item`. 자신 회복은 Full HP 차단. 들고 있는 실제 상품 ownership, food flag, 유효성 검사 후 회복/노드 삭제. `consumed_product_value += 실제 price`1회. queued 상태로 Customer/Fire/Thief/Boss의 기존 소비 검증과 연결된다.
- `PlayerHealth.use_food(food, target)`는 살아 있고 조작 가능한 제공자, 같은 Team에 등록된 Downed 대상, 거리2m, World LOS를 검증한다. G 입력은 Camera Ray로 대상 PlayerHealth를 고른다. 동료는 heal_value×2(30/40/60)로 부활하며 다른 Alive Player가 반드시 필요하다.
- Self revive/비식품/거리 초과/벽 너머/전원 Downed 이후 부활은 차단한다. 네트워크 동기화 없음.
- `tests/food_revive_test.tscn` F6 전용으로 테스트 동료를 생성한다. 실제 PlayerHealth·Knockdown과 물리 Body를 사용하며 Main에는 가짜 Player를 두지 않는다.

### Team / Day prototype

- `TeamLifeManager`가 PlayerHealth 목록을 등록하고 Alive 수를 센다. 한 명이라도 Alive면 계속 영업. 마지막 Downed 순간 day_failed signal을1회 발생시키고 feeding 허용을 즉시 닫는다.
- 기본2초 DAY FAILED 표시 후 current_day+1, 모든 등록 Player Full HP/시작 위치/정상 pose. 보스는 통계 보상 없이 정리하고 각 시작점3m 안의 Fire/Spill을 정리한다. 기타 Inventory/매출/Customer/모든 Event를 reset하지 않는다. 전체 Round Director/Day economy persistence는 미구현이다.
- 작은 HUD에 HP/ALIVE/DAY/FOOD 표시. `H = debug_damage_player`로30 HP 감소. G/H는 기존 입력과 중복 없음. R/I/U/B 및 특수 Spawn은 기존대로다.

### 검사 이력 / 결과

- 초기 sandbox import는 인증서/AppData editor settings 접근 오류. 정상 사용자 환경에서 재실행했다. 최초 Main compile의 Cart probe origin 타입 추론 오류는 Vector3 명시로 수정했다.
- 첫 신규 검사15실패: 부활 fixture가 기존 Checkout 위치여서 Counter에 LOS가 막혔다. 열린 후면 통로로 옮기고 실제 G Ray 입력으로 검증했다. 첫 부활 실패로 뒤의 Downed/Day 단계가 연쇄 실패했으며 실패 로그를 보존했다. 수정 재검사0실패. 벽·거리 차단과 실제 Customer motor, HP0 Character/Cart release 검사를 보강한 신규55개도 통과했다.
- 연속 Cart 검사2개 보강 후 신규57 PASS. 첫 전체 회귀의 일부 입력 검사에서36개 실패가 발생했다. Cart/Checkout/Fire 이동/Thief 포획 실패 로그에는 mouse=0(잠금 해제), blocked=false가 기록됐고 Full Charge 캡처에서도 조준점/Charge UI가 숨겨져 있었다. 실패 로그는 `.godot/p111_before_focus_*.log`에 보존했다.
- 테스트 시작 시 Window.grab_focus를 한 번 요청하도록 보강했다. 실행 중 자동 재잠금이나 포커스 상실 무시는 하지 않는다. Prompt0 yaw는 시작 각도0 가정 대신 입력 전후 회전량과 sensitivity를 정확히 비교한다. 공통 실패 진단에 mouse/yaw/held/charge/blocked를 기록한다. 입력 검사 재검증 결과는 아래 최종 합계에 반영한다.
- 최종 결과: Prompt0~11 1,151 PASS + Prompt11.1 57 PASS = 1,208 PASS. 최종 `p111_verified_*.log`에 SCRIPT ERROR/ERROR:/FAIL:0, 모든 검사 종료코드0. 신규 연속 Cart 변경 뒤 관련 Checkout/Drunk/Family/Fire/Thief도 재검증했다. Import, Main 7,200 physics ticks(60Hz 기준120초 시뮬레이션), F6 부활 Scene 180 ticks 모두 정상 종료, 오류/경고0.
- 최종 로그 `.godot/p111_verified_*.log`, `.godot/p111_import_final.log`, `.godot/p111_main.log`, `.godot/p111_manual_scene.log`. `.godot/p111_downed.png`에서 실제 DOWNED HP0/ALIVE1 HUD와 기상하지 않는 자세를 확인했다. 입력 상태 관련 실패를 코드 성공으로 숨기지 않고 최초 로그와 재검증 이력을 함께 보존한다.

### 수동 / Known Issues

1. I→U OFF→B, 통로에 Cart: 열린 공간 우회/좁은 공간 임시 통과/충돌 복구, Queue 위치 복귀 및 Thief/Drunk/Family 확인.
2. I→R, Charge 피격:30HP 감소·Backward Fall. H로도 감소 가능. 세 음식 Grab→G 회복과 Full HP/비식품 차단 확인.
3. 단독 Player HP0: DAY FAILED→2초 후 다음 날 Full HP/정상 조작/Spawn, KING RAT 제거 확인.
4. `tests/food_revive_test.tscn` F6: 후면에 있는 음식 Grab→2m 안 Downed 동료 겨냥→G. Bread30/Milk40/Watermelon60HP 부활 확인.
5. Boss/Rush/Thief/Fire/Spill/Cart와 병행하여 각 업무·음식 경쟁·Stock 감소를 확인한다. 실제 Full Chaos 조작감은 수동 판단 대상.
- NPC Knockdown Mesh / Collider mismatch 유지. Player Downed Capsule도 upright이며 최종 물리 표현은 별도 검토.
- Cart Contact Repeated Damage 유지. 실제 보스전에서의 재미/악용 여부는 Final Combat/Physics에서 결정.
- 기존 바닥 경계 고속 Cart 도약 및 보스 단순 waypoint 길찾기 한계 유지.
- DOWNED 캡처에서 바로 앞에 떨어진 상품의 큰 Graybox Label이 시야를 가리는 현상을 관측했다. 상품 근접 Label 표시 조정은 추후 Visual Polish 검토 사항이다.
- Day Reset은 Player 중심 Prototype이다. 전체 경제/재고/이벤트 리셋과 네트워크 Multiplayer는 없다.
- 수동 검증 정상 후 Prompt12 근접 도구/무기 progression 준비. 정식 Weapon은 아직 추가하지 않았다.

## Prompt 11 — Combat Foundation / KING RAT

2026-10-17 구현 및 자동 검증 완료. **기존1,089 + 신규62 = 총1,151 PASS**, 최종 실패/실행 오류0. 시작 Git은 clean(Prompt10.2 사용자 정리 완료)이었다. 이번 작업은 commit/amend/reset/push하지 않고 uncommitted로 유지한다. 무기/Player Health/보상 경제/다른 보스는 구현하지 않는다. 전투 손맛과 Cart rubbing 평가는 수동 테스트가 필요하다.

### Monster / 공통 Combat Target

- `scripts/combat/combat_target.gd`: 작은 CharacterBody3D 기반. max_health/current_health, receive_damage, receive_impulse, 기존 `receive_impact(damage, impulse)` 및 PhysicsPush의 `apply_external_impulse`를 제공한다. damaged/defeated signal과 중복 처치 방지, 제한된 external_velocity를 가진다.
- Monster는 기존 예약 layer8(bit128)을 실제 사용한다. Human 그룹/Soft Separation에 등록하지 않는다. Monster mask193(기존 World/Player/Physics1 + Human64 + Monster128), Human mask129 유지. Player/Cart/Product/Tool mask에128을 추가했다. 선택 Ray·소화기·화재 LOS도 Monster를 장애물/외력 대상으로 인식한다.
- 공통 접촉 Area에서 움직이는 RigidBody의 접근 속도·질량을 읽어 제한된 Push를 받는다. Mop/툴에 피해 공식을 새로 붙이지 않는다. 외부 Push는 AI desired velocity와 합산한다. World/선반 Capsule 충돌은 유지한다.
- 기존 상품·Cart는 이미 receive_impact 호출 인터페이스가 있으므로 피해 공식과 충돌 코드를 바꾸지 않았다. 상품은 기존 price/Charge 피해, impact_min_speed 게이트, weight 기반 속도·impulse를 사용한다. Cart는 기존 impact speed×effective mass 및 상한, cargo의 개별 arm_cart_impact 경로를 그대로 사용한다.

### KING RAT / 먹기 / 손실

- `scripts/combat/king_rat.gd`, `scenes/combat/king_rat.tscn`: Capsule 충돌, 타원형 body/head, 귀·눈·꼬리 primitive. 외부 에셋 없음.
- SPAWN(0.5초) → SEEK_FOOD → MOVE_TO_FOOD → EAT → SEEK_FOOD. TELEGRAPH → CHARGE, 강한 피격 STAGGER, DEFEATED 상태도 있다.
- 실제 grabbable 그룹에서 product_type이 있는 Store 내부 상품만 선택한다. 도구/들고 있는 상품/삭제 예정/sold/stolen/broken/boss_eaten은 제외한다. 가장 가까운 유효 상품을 선택하며 별도 가짜 상품이나 인벤토리는 없다.
- Shelf 상품은 기존 Shelf 앞 Shopping Point 위치를 접근 목표로 사용하되 고객 예약을 점유하지 않는다. 기존 중앙 통로 z=3.1을 통해 접근하며 바닥 상품도 지원한다. 전체 Navigation을 새로 만들지 않았다. 목표 변경/삭제/Grab은 재탐색, 2.5초 진행 없음 또는 접근 경로 소진 시 해당 상품을 5초 피하고 재탐색한다.
- 돌진 후 중앙 Shelf 앞쪽(z>6.7, |x|<7.4)에 남으면 z=7.7 → 가까운 측면 x=±7.6 → z=3.1 순서로 우회한다. 모든 목표가 같은 선반 벽에 재접근하는 상황을 피하는 Graybox 한정 경로이며 기존 Store나 NPC 경로를 바꾸지 않는다. 실제 예약 상품 먹기 검사 시작 위치를 앞쪽으로 바꿔 이 복귀 경로도 검증한다.
- 먹기에는 거리1.9m + World 가시성 + 최종 유효성 검사가 필요하다. 1.5초 먹기 완료 시 `boss_eaten` 표시 후 실제 노드를 즉시 queue_free하고 Shelf.refresh_stock을 호출한다. queued 플래그가 같은 tick의 판매/절도/화재 검증도 무효화한다. 예약 손님은 기존 OOS로 연결된다.
- `boss_product_loss_value += 실제 price`만 기록한다. Sales/unpaid/stolen/fire/broken ledger에 중복 손실을 넣지 않는다. 먹다가 Player가 옮기거나 다른 시스템이 상품을 소비하면 먹기를 취소한다.

### Charge / Stagger / Defeat / UI

- Player가 7m 이내이고 cooldown이 끝나면 0.65초 주황색·`!` 준비 후 0.8초 동안7.5m/s 돌진한다. 방향은 준비 시작 시 고정되어 Player가 옆으로 이동하면 추적하지 않는다. 초기 cooldown4초, 이후8초다.
- 실제 slide collision에 닿은 Player/Human의 기존 Knockdown.try_start를 사용한다. 돌진당 대상1회, 기존 immunity/Carry 예외를 존중한다. Player의 held Drop/Cart release/charge cancel/Backward Fall은 공통 Knockdown signal로 그대로 발생한다. NPC 작업 상태는 별도로 변경하지 않는다.
- Cart/상품은 기존 PhysicsPush로 밀 수 있으며 선반을 파괴하거나 통과하지 않는다. Monster 자체에는 Spill Knockdown/Fire Panic/화재 HP를 추가하지 않았다.
- 한 hit45 이상이면0.45초 Stagger. 흰색 hit flash0.18초와 피해 숫자 표시. max_health300, HP0이면 처치 signal1회,1.5초 몸 기울임 후 Despawn.
- `king_rat_manager.gd`: R debug action, 동시1마리(처치 연출 포함), 안전 공간 query와 Player3m 이상 거리 확인. 후면 후보 (0,0.02,2),(-4,0.02,2),(4,0.02,2) 순서로 시도한다. 막히면 생성하지 않는다. UI는 보스 활성 중 KING RAT/HP만 표시하고 평시에는 숨긴다. 작은 [R] 통계는 계속 표시한다.
- `bosses_defeated`: defeated signal당+1. `boss_product_loss_value`: 실제 먹은 값 누적. 보상/Unlock 없음. 어떤 Boss Mode도 없으며 U 선택·Customer·Checkout·Delivery·Rush·특수 Event를 멈추지 않는다.

### 실제 조절값

| 위치 | 변수 | 기본값 |
| --- | --- | --- |
| CombatTarget | max_health / target_mass / max_push_speed | 300 / 18 / 5m/s |
| CombatTarget | push_drag | 3.0(비례 감쇠) |
| KingRat | move_speed / eat_time / eat_reach | 2.4m/s / 1.5초 / 1.9m |
| KingRat | charge_cooldown / charge_range | 8초 / 7m |
| KingRat | telegraph_time / charge_speed / charge_duration | 0.65초 / 7.5m/s / 0.8초 |
| KingRat | charge_push | 3.5 |
| KingRat | stagger_threshold / stagger_time | 45 / 0.45초 |
| KingRat | defeat_time / stuck_time | 1.5초 / 2.5초 |

### 파일 / 검사 이력

- 신규 CombatTarget/KingRat/KingRatManager 스크립트(+UID), king_rat.tscn, tests/prompt11_smoke.gd(+UID).
- 수정 Mart에 Bosses 연결, project.godot R/Monster 레이어 이름, Player/Grabbable/Cart/Interaction/Extinguisher/Fire LOS 마스크, README/이 문서. 기존 prompt2_1의 정확한 Cart mask 기대값에 Monster bit를 추가했고 World/Player/Human 보존 계약은 그대로다.
- 샌드박스 import에서 사용자 AppData Godot 설정 저장 권한 오류가 발생해 정상 사용자 권한으로 재실행했다. 프로젝트 parse 오류와 구분한다. 초기 로그 보존.
- 최초 신규 검사에서 Cart 관련3건 실패. Backroom z=-1.5에서 Store의 보스 z=2로 발사하면 바닥 경계에서 카트가 튀어 보스 위로 지나갔다. 로그에서 cart y≈2.22/0.98까지 상승한 실제 궤적을 확인했다. 직접 보스 충돌 검사만 같은 Store 바닥 z=1→4.3으로 분리했다. Cart 물리/피해/바닥 구조는 수정하지 않았다.
- 다음 분리 검사에서 실제 Cart 피해는 정상이나, cargo가 흩어진 뒤 현재 effective_mass로 피해를 다시 계산하던 검사1건이 실패했다. 충돌 당시 last_impact_mass를 사용해 원래 공식을 검증하도록 수정했다. 빈 카트 약25.55 피해, 적재 Cart 약27.71 + Can2개 개별 명중을 관측했다. 물리 산포가 있는 관측값이며 고정 밸런스 수치가 아니다.
- `.godot/p11_boss.png` 실제 렌더에서 보스 외형/HP/UI를 확인했다. 최초 통합3실패와 원인 분리 로그, 수정 후 통합0실패 로그를 보존한다. 수동 전투 손맛/Cart rubbing 평가를 자동 통과라고 보고하지 않는다.
- 최종 자동 회귀: Prompt0~10.2 1,089 PASS, Prompt11 62 PASS, 합계1,151 PASS. 모든 검사 종료코드0, 최종 로그 SCRIPT ERROR/ERROR:/FAIL: 0. 실제 창 입력 검사는 순차 실행했다. 최종 import와 Main 7,200 physics ticks(60Hz 기준120초 시뮬레이션)도 종료코드0, 오류/경고0.
- 최종 로그: `.godot/p11_verified_*.log`, `.godot/p11_import_final.log`, `.godot/p11_main.log`. 신규 검사에서 실제 상품 명중, 빈/적재 Cart 명중 및 개별 cargo 피해, 선반 앞쪽 우회 후 예약 상품 먹기, 중복 손실 방지, Player/Human 돌진 피격·회복, 옆 회피, 소화기 실제 분사 Push, 동시 Bus/Thief 진행을 확인했다. 전체 Full Chaos 조작감은 수동 확인 대상으로 남긴다.
- 보강한 실제 소화기 검사에서1건 실패: 분사 impulse/18kg의 tick 증가량보다 기존 고정 감속3m/s²가 커 작은 외력이 매번0이 되었다. 보스 외력 감속을 exp(-push_drag×delta) 비례 감쇠로 수정해 작은 지속 외력도 반응하도록 했다. 실패 로그 `.godot/p11_before_drag_fix.log`를 보존하고 최종 재검사62 PASS에서 실제 분사 이동/HP 불변을 확인했다.

### 수동 테스트 / Known Issues / 다음 단계

1. F5 → I → U OFF → R: HP/안전 Spawn/여러 실제 Shelf 및 바닥 상품 먹기/Stock 감소/BOSS LOSS 확인. 목표 상품 Grab 및 삭제 시 재탐색 확인.
2. Bread/Can/Watermelon/Pan/Microwave/TV의 Tap/Full Charge 피해와 거리 비교. 빈 Cart 및 Loaded Cart Full Charge로 본체+산개 상품 명중과 Stagger 확인.
3. 준비 `!`를 보고 옆으로 회피, 일부러 피격해 Drop/Backward Fall/회복 확인. NPC 피격 후 Shopping/Thief Escape/Family Exit 복귀 확인.
4. 소화기 F Push와 Mop 접촉 확인. R active 중 U/B/K/L/O/P/T·Delivery·Checkout을 병행한다.
5. 처치1회 통계/HP숨김/1.5초 후 제거/다시 R 확인. 기존 상품을 전투에 쓰는 재미와 가격·무게별 유효성은 사용자 수동 판단 대상이다.
- **NPC Knockdown Mesh / Collider mismatch** 유지.
- **Cart Contact Repeated Damage** 유지. KING RAT에 카트를 비빌 때 재미있는 기술인지 과도한 exploit인지는 **수동 테스트 필요**, 이번에는 수정하지 않았다.
- **바닥 경계 고속 Cart 도약**: 초기 보스 검사에서 실제 관측. 경계에서 튀면 공격이 빗나갈 수 있다. 이번 Prompt에서는 기존 바닥/카트 물리 변경 범위를 늘리지 않았다. Final Physics에서 동선/전투 조작감과 함께 확인한다.
- 보스는 통로 waypoint+재탐색 수준이며 완전한 길찾기는 아니다. 물리 장애물로 막힌 특정 상품은 잠시 피하며, 모든 길이 막힌 경우 플레이어의 환경 정리가 필요할 수 있다.
- 수동 검증 정상 후 Prompt12 근접 도구/무기 기반 확장 준비. 이번에는 전용 무기를 구현하지 않는다.

## Prompt 10.2 — Human NPC Soft Separation / Crowd Flow

2026-10-17 구현 및 자동 검증 완료. **기존1,058 + 신규31 = 총1,089 PASS**, 최종 실패/실행 오류0. 시작 Git은 clean(Prompt10.1은 사용자에 의해 정리된 상태)이었다. 변경은 uncommitted이며 commit/amend/reset/push하지 않았다. 실제 군중 조작감은 아래 수동 절차로 확인한다.

### 재현 원인 / 충돌 정책

- 기존 BasicCustomer/CarryableCharacter와 모든 World/Player/상품/Cart가 기본 layer 1을 공유했다. BasicCustomer의 move_and_slide가 NPC Capsule에 막히고, 목표 이동을 매 tick 다시 시도했다. 기존 분리는 manager.customers만 대상으로 0.85m 이내 반발을 제한 없이 합산해 Human 전체를 다루지 못했다.
- 수정 전 실물 교차 재현에서 두 손님은 x=-0.317701/+0.317701에서 정지하고 180 physics ticks 후에도 지나가지 못했다. `.godot/p102_baseline.log`에 실패 기록을 보존한다.
- 기존 레이어를 전면 재배치하지 않고 **layer7(bit64)=Human NPC**, **layer8(bit128)=Future Monster**를 추가했다. Human body는 layer64/mask129(기존 물리1 + 미래Monster128)다. Human↔Human은 양쪽 mask 모두 제외한다. Player/Cart/Product/Tool은 기존 layer1을 유지하고 mask에64를 더한다. Monster는 구현하지 않았으며 향후 layer128/body mask64로 상호 충돌 가능하다.
- Grab Ray, Fire/Spill Area, Drunk ExitRemoval 영역, 소화기/화재 LOS도 Human 감지를 보존한다. Shelf Stock/Cart cargo 감지는 상품 대상이므로 기존 mask1을 유지한다. 바닥 생성 Ray는 기존 World 대상으로 유지한다.
- 가족의 기존 재회 시 쌍방 예외는 호환성을 위해 그대로 두었다. 이제 일반 Human 정책상 중복이지만 새 NPC마다 예외를 추가하는 구조로 Crowd 정책을 구현한 것은 아니다. Follow Offset/퇴장 정리/재회 판정은 유지한다.

### 공통 Soft Separation / 상태별 적용

- 신규 `scripts/systems/human_separation.gd` Resource. `human_npcs` 그룹 중 자기 자신·삭제 예정·Carry 중 NPC를 제외하고 수평 근거리만 계산한다. 높이 차 1.5m 이상은 제외한다. 10~20명 규모의 단순 그룹 거리 검사이며 Navigation/RVO/ORCA를 추가하지 않는다.
- 기본값: radius1.1m, personal_space0.8m, strength1.5, max_separation_speed0.65m/s, side_bias0.35. 거리 감소에 따라 반발이 커지고 최종 속도 벡터를 clamp한다. 반대 방향 보정은 목표 속도의15%까지만 허용해 전진 의도를 보존한다. 물리적 겹침을 막기 위한 강제 위치 이동은 없다.
- 정면 상대에는 자기 진행 방향의 오른쪽 보정을 사용한다. 서로 반대 방향으로 걷는 두 NPC는 반대 월드 방향으로 비킨다. 매 frame random 선택 없음. 정확히 같은 위치의 반발 방향은 instance_id 순서로 고정한다.
- Basic/Tourist/Accident/Dangerous 이동1.0, Queue/Checkout0.35, SHOP/EVENT_WAIT0. 목표 0.5m 이내에서는 거리 비례로 보정을 줄여 waypoint/Queue 도착을 방해하지 않는다. Shopping Point 예약·해제·retry와 논리 Queue spacing은 기존 그대로다.
- Thief0.4, Drunk0.6. LostParent0.35(Queue 보정과 별도), LostChild 대기/Follow0.25이며 Follow 목표에 가까울수록 감소한다. Drunk의 wobble은 유지한다.
- Carry/Cart 지지 상태의 캐릭터에는 분리 이동을 적용하지 않는다. FireReaction/Knockdown 중에는 기존 조기 반환/물리 적분 경로를 우선한다. Basic의 external push는 AI+separation 뒤에 합산하고, Carryable의 외부 impulse 반응 시간은 기존 우선순위를 유지한다.

### 변경 파일 / 검사 계약

- `human_separation.gd`(+UID): 공통 레이어 및 Steering 설정.
- `basic_customer.gd`, `carryable_character.gd`, `drunk_customer.gd`, `lost_child.gd`, `lost_parent.gd`, `thief_customer.gd`: 기존 motor에 공통 보정 연결.
- Player/Grabbable/ShoppingCart/Interaction: Human 충돌·선택 마스크. Fire/Spill/Drunk 제거 영역 및 Fire/Extinguisher Ray: 감지 유지. `project.godot`: 레이어 이름.
- `tests/prompt10_2_smoke.gd`(+UID): 재현·모든 Human 타입 매트릭스·반경/반발/clamp/진행 보장/교차/Carry 제외/World·Player 충돌/실제12명 Rush 검사.
- 기존 2.1/6.1/6.2의 mask==1 검사는 확장 마스크 또는 World bit 유지로 변경했다. 6.1의 예외 없음 설명을 이제 충돌 있음으로 오해하지 않도록 갱신했다. 물리 World 및 Player/Cart 검사는 유지한다. 기존 검사를 삭제하지 않았다.
- Store Layout/AutoStock/Catalog/새 Event는 변경하지 않는다.

### 검증 결과

- 수정 전 교차 재현은 예상대로 1 FAIL. 수정 후 같은 180tick에서 x=+5.000001/-5.000001까지 지나갔다. Steering을 켠 별도 정면 교차·반경 밖0·근거리 반발·18명 밀집 clamp·방향 진행 보장·모든8종 Human 매트릭스·World/Player 양방향 test_move도 통과했다.
- 신규 첫 통합 실행 및 최종 재검사 모두 **31 PASS / failures0**. 실제 버스12명 모두 Shelf 방문 및 Queue 진입, 방문9종, 최대Queue12명. 중복 실제 상품 예약 없음, 이벤트 IDLE 복귀. 기존 Prompt4의 6명 Queue 최소 간격은 약0.894m로 기존 계약 통과.
- 기존 Prompt0~10.1 **1,058 PASS**, 신규10.2 **31 PASS**, 총 **1,089 PASS**. 기존 단계별 수는 Prompt10.1 기록과 동일하다. 임포트 → 신규10.2 → 기존0~10.1 창 모드 순차 검사 → headless Main 7,200tick(120초 시뮬레이션)을 수행했다. 모두 exit0, 최종 로그에서 SCRIPT ERROR/ERROR:/FAIL: 없음. 입력 검사는 동시에 여러 창을 실행하지 않았다.
- 문서의 기존 Godot 실행 파일 사용. 검사 인수 `--path . --fixed-fps 60 --script res://tests/prompt<단계>_smoke.gd --quit-after 30000 --log-file .godot/p102_verified_<단계>.log`. 최종 로그 `.godot/p102_import_final.log`, `.godot/p102_verified_*.log`, `.godot/p102_main.log`. 최초 재현/신규 로그도 보존했다. 연결 중단 후 실제 파일/실행 상태를 확인하고 신규 검사를 이어서 작성했으며 구현을 중복 적용하지 않았다.
- 최종 Git: 기존20파일 수정, 신규4파일(스크립트2+UID2), 모두 uncommitted. README 입력 변경 없음, AGENTS/Skill 불필요한 변경 없음. 공통 Human 원칙은 이 문서와 helper에 기록했다. `git diff --check` 공백 오류 없음.

### 수동 확인 / Known Issues / 다음 단계

1. F5 → I → U OFF → B: 승객이 입구에서 뭉쳐 정지하지 않고 여러 Shelf/Queue로 진행하는지 확인한다.
2. 정면 교차·Shelf 통로 교차·같은 Shelf 방문을 확인한다. 좁은 곳의 잠깐 겹침은 허용하지만 영구 정체는 안 된다. SHOP 위치와 Queue spacing이 흐트러지지 않는지 확인한다.
3. Player 몸 밀기, Cart 충돌, 상품 투척, Mop 접촉, 소화기 분사를 확인한다. Human끼리만 비충돌이며 이 대상들은 계속 실제 물리 상호작용해야 한다.
4. Rush 중 K/L/T/O/P로 Drunk·가족·Thief·Spill·Fire를 함께 테스트한다. Carry→Drop, Knockdown/Fire 후 원래 목적지 재개, 가족 퇴장을 확인한다.
- Soft Separation은 완벽한 군중 회피가 아니다. 극단적 밀집에서는 겹쳐 통과하며 World/Cart/Player가 막은 길은 여전히 실제 장애물이다.
- **NPC Knockdown Mesh / Collider mismatch**, **Cart Contact Repeated Damage**는 최종 Polish/Combat Physics 재검토 항목으로 유지한다.
- 수동 테스트 정상 후 Prompt11 Combat/Mini Boss 기반 작업으로 이어갈 준비 여부를 판단한다. Monster/Boss/Weapon은 추가하지 않는다.

## Prompt 10.1 — 확장 테스트 매장 / Product Catalog / Auto Stock

2026-10-15 구현 완료. 작업 시작 Git은 clean이었다. 기존 Prompt 기록은 아래에 보존한다. 이번 변경은 commit/amend/reset/push하지 않고 사용자의 수동 검증을 위해 uncommitted로 유지한다. 신규 검사는 **113 PASS / failures 0**이며 전체 회귀 결과는 아래 검증 항목에 기록한다.

### 매장 / 상품 데이터

- Store 바닥은 18×12m에서 **30×12m**로 폭만 확장했다. Backroom/Delivery와 5m rear door, 중앙 진입 동선, Checkout/Entrance/Exit는 유지한다. 기존 중앙 Shelf 3개에 좌측 3개·우측 4개 섹션을 추가했다. 좌우 Shelf는 안쪽을 바라보며 각각 기존 Stock Zone과 다중 Shopping Point를 사용한다. 새 섹션의 Shopping Point span은 0.8m, 기존 것은 0.95m다.
- `ProductDefinition` Resource와 `ProductCatalog`가 id, 표시, scene, 가격/무게/크기/가연성, Shelf 이름/배치/수량/슬롯을 공유한다. `data/products/*.tres`에서 편집한다. 상품 타입마다 새로운 Grab/Throw 시스템을 만들지 않는다.
- **기본 카탈로그 9종 + 기존 Appliance 호환 항목 1종**이다. Appliance의 기존 500달러/8kg과 테스트 씬·회수 호환성을 보존했다. 총 10개 Shelf, 기본 최대 55개. Can 수량은 기존 overstock 계약과 슬롯 크기를 유지하기 위해 권장 10 대신 8이다.

| 상품 | 가격 | kg | 크기 XYZ(m) | 형상 | 가연성 | Shelf 수량 |
| --- | ---: | ---: | --- | --- | --- | ---: |
| Can | 5 | 1 | 0.28×0.32×0.28 | 원기둥 | true | 8 |
| Bread | 10 | 0.5 | 0.50×0.22×0.24 | 긴 Box | true | 8 |
| Milk | 15 | 1.5 | 0.25×0.48×0.25 | Carton Box | false | 8 |
| Glass Drink | 25 | 1.2 | 0.20×0.45×0.20 | 원기둥 | false | 8 |
| Detergent | 30 | 2.5 | 0.36×0.50×0.30 | Box | true | 6 |
| Watermelon | 50 | 4 | 0.56×0.56×0.56 | 구 | false | 5 |
| Frying Pan | 120 | 3 | 0.85×0.12×0.48 | 넓고 얇은 Box | false | 4 |
| Microwave | 300 | 7 | 0.68×0.50×0.45 | Box | true | 3 |
| TV | 800 | 10 | 1.05×0.75×0.25 | 넓은 Box | true | 2 |
| Appliance(호환) | 500 | 8 | 0.70×0.60×0.50 | Box | true | 3 |

### Auto Stock / 실제 물리 진열

- `debug_auto_stock = I`, Mart의 `auto_stock_on_start = false` 기본값. 시작 옵션은 물리 공간 초기화 후 같은 top_up 경로를 호출한다. HUD와 로그에 실제 추가 수를 표시한다.
- 각 Shelf에서 해당 타입의 실제 물리 상품을 세고 Capacity 부족분만 생성한다. 정착 대기 중인 상품도 포함해 같은 프레임에 I를 반복해도 중복 보충하지 않는다. 들고 있거나 판매/삭제 예정인 상품은 제외한다. Stock 숫자를 직접 수정하지 않으며 기존 StockShelf 정착/영역 검사가 정상 등록한다.
- Definition의 행/열 슬롯과 실제 상품 Shape query를 사용한다. 물리 서버에 아직 등록되지 않은 이번 호출의 상품도 임시 AABB 목록으로 확인한다. 슬롯이 막히면 건너뛰며 잘못 놓인 상품·플레이어가 쌓은 물체를 삭제하거나 이동하지 않는다. 따라서 장애물이 있는 Shelf는 I 한 번으로 완전히 차지 않을 수 있다. 공간 확보 후 다시 I를 누른다.
- 예약 상품은 실제 Shelf에 남아 있는 동안 수량에 포함된다. SHOP에서 이미 Picked된 상품은 부족분으로 보충할 수 있으며 기존 Basket을 변경하지 않는다. Physical Overstock을 제한하는 새 규칙은 없다.

### 기존 시스템 연결 / 파일

- 신규 `scripts/systems/product_definition.gd`, `product_catalog.gd`(+UID), `data/products/` 10개 Resource: 공유 데이터와 primitive mesh/shape/slot 생성.
- 신규 `scenes/interactables/products/`의 bread/milk/glass_drink/detergent/frying_pan/microwave/tv 씬. 기존 can/watermelon/appliance도 Definition을 참조한다. 모두 기존 GrabbableBody를 사용한다. 도구는 Definition 없이 기존대로 동작한다.
- `grabbable_body.gd`: Definition 할당 시 기본값 적용, ready에서 mesh/shape 구성. 이후 인스턴스별 값 편집은 유지한다. `thief_manager.gd`: 회수 시 Definition을 먼저 복원하고 저장한 개별 export 값을 나중에 복원해 수정된 가격/무게를 덮어쓰지 않는다.
- `basic_customer.gd`, `purchase_icons.gd`, `customer_manager.gd`: 아이콘/색상/카탈로그 후보를 공통 데이터에서 읽는다. 실제 구매는 기존 실제 Stock/예약 구조를 그대로 사용한다. Tourist도 같은 구매 경로이며 Thief의 실제 Stock 검색, Fire flammable/price, Cart 질량/가격 합산은 기존 구조다.
- `stock_shelf.gd`: Shopping Point span 조절값. `mart_graybox.gd`: 폭 확장, 데이터 기반 추가 Shelf, AutoStock 연결. `auto_stock.gd`(+UID): 보충/슬롯 충돌 검사/HUD. `project.godot`: I 입력.
- `delivery_manager.gd`: 첫 배송은 기존 3종×2개 유지, 이후 9종 카탈로그에서 3종×2개씩 순환한다. `use_catalog_rotation = true`, false이면 기존 Inspector scenes 사용. 팔레트 공간 검사는 실제 상품 크기를 사용한다. `max_active_products = 96`으로 늘려 전체 55개 진열 후에도 배송이 막히지 않게 했다. 배송 위치/카트 운반/수동 진열은 유지한다.
- 신규 `tests/prompt10_1_smoke.gd`(+UID), 수정 `tests/prompt3_smoke.gd`, README와 이 문서. AGENTS/Skill 변경 없음.

### 검증 / 재검사 이력

- 신규 창 모드 검사: 9종 생성/값/전용 Shelf, 55개 실제 진열/정착, 같은 프레임 중복 I, 잘못된 상품 보존/빈 슬롯 보충, 9종 예약, 실제 Bread+TV 양쪽 Shelf 방문 및 E Scan/Pay **$810**, 보충 시 Basket 보존, Grab/Throw/Cart 적재, 주요 측면 통로 1.4m 물리 공간 검사를 포함한다.
- TV 실제 절도 → 좌클릭 Capture → 가격800/무게10/Definition 회수, Fire로 TV 파손 시 **$800 손실 정확히 1회**, 10명 Rush의 여러 상품 구매와 Queue 진행, 4회 배송으로 9종+호환 Appliance 제공, 시작 보충 경로도 검사한다.
- 최초 신규 실행에서 배송의 Glass Drink 2개에 대한 `mass == weight`만 실패했다. 1.2kg 물리 엔진 저장값의 부동소수 정밀도 비교를 `is_equal_approx`로 수정했다. 최종 신규 113 PASS / errors 0. 게임 무게나 배송 기준은 변경하지 않았다.
- 기존 Prompt3의 모든 Shelf가 최초 배송으로 1개씩 채워진다는 fixture는 신규 빈 Shelf 7개 때문에 맞지 않는다. 원래 3종은 1개, 추가 7종은 0개를 검증하도록 갱신했다. 원래 검사 유지 + 신규 빈 Shelf 7건이 추가되어 Prompt3는 32→39개다.
- 실제 매장 렌더 `.godot/p101_store.png`에서 전체 배치와 진열 상태를 확인했다. 자동 검사로 조작감/멀미/혼잡 FPS를 확정하지 않는다.
- 최종 전체 검사 **1,058 PASS / failures 0 / errors 0**: 기존 Prompt0~10은 **945**(기존938 + Prompt3 추가7), 신규10.1은 **113**. 각 실행 exit 0. 0=22, 1=48, 1.1=40, 2=41, 2.1=28, 3=39, 3.1=29, 4=54, 5=33, 5.1=36, 5.2=57, 6=40, 6.1=35, 6.2=48, 7=55, 7.1=57, 7.2=26, 7.3=16, 8=59, 8.1=62, 9=62, 10=58, 10.1=113.
- 문서의 기존 Godot 실행 파일로 headless import 후 신규10.1→기존0~10을 실제 창에서 순차 실행했다. 각 검사 명령은 `--path . --fixed-fps 60 --script res://tests/prompt<단계>_smoke.gd --quit-after 30000`. Main은 headless `--fixed-fps 60 --quit-after 7200`(120초 시뮬레이션)으로 exit 0. 임포트/Main/전체 최종 로그의 SCRIPT ERROR, ERROR:, FAIL: 없음. 로그: `.godot/p101_import_final.log`, `.godot/p101_verified_*.log`, `.godot/p101_main.log`. 최초 실패 로그 `.godot/p101_first.log` 보존.
- 최종 신규 Rush 측정: 승객 10명, 선택 상품 종류 9개(호환 Appliance 포함), Queue 최대 3명. 최종 Git은 기존 파일 15개 수정 + 새 파일 25개(UID 포함), 모두 uncommitted. `git diff --check` 공백 오류 없음(LF/CRLF 안내만 존재).

### 수동 확인 / 알려진 문제 / 다음 작업

1. F5 → U OFF → I: 55개 진열과 물리 폭주 여부 확인. 몇 개를 Grab/Cart/Throw로 꺼내 I로 부족분만 보충. 잘못 쌓인 물체가 삭제되지 않는지 확인.
2. Bread/Can/Watermelon/Pan/Microwave/TV의 무게별 투척 및 크기별 Cart 적재·Cart Bomb 비교. 좌우 통로 직진/회전/U턴 조작감 확인.
3. I → 일반 손님 또는 B: 여러 Shelf 방문, Pickup, Queue, Scan/Pay, 품절/Patience 확인. U 설정은 버스 종료 후에도 보존되어야 한다.
4. I → T: 고가 상품 절도/회수 후 재진열. I → P: Bread/Detergent/TV 등 연소, Fire LOSS 가격 및 소화기 확인. I 없이 배송 상품 직접 운반도 확인.
5. 기존 Fire/Spill/Drunk/LostFamily/Thief/Rush를 함께 실행해 혼잡과 카트 동선을 수동 검증한다.

- 슬롯이 장애물로 막혀 있으면 자동 보충을 건너뛰는 것은 의도된 동작이다. 상품은 최종 아트가 아닌 primitive이며 Pan도 넓고 얇은 Box다.
- **NPC Knockdown Mesh / Collider mismatch**는 Final Polish TODO로 유지한다.
- **Cart Contact Repeated Damage**는 Final Combat/Gameplay/Physics TODO로 유지한다.
- 수동 테스트가 정상이라면 Prompt11 Combat/Mini Boss 기반 작업으로 이어갈 수 있다. 이번 작업에는 Boss/Weapon/새 Event를 구현하지 않았다.

## Prompt 10 — Tourist Bus / Customer Rush

2026-10-15 구현 및 자동 검증 완료. **기존 880 + 신규 58 = 총 938 PASS**. 임포트 및 Main 실행 오류 없음. 작업 시작 Git은 clean으로 Prompt 9가 사용자에 의해 정리된 상태였다. 아래 이전 Prompt의 uncommitted 기록은 당시 이력이다. 이번 작업도 commit/amend/reset/push하지 않았다. 수동 Rush 조작감/혼잡 성능 검증은 사용자 확인 대상이다.

### Event / 승객 / 시각 표현

- 신규 `scripts/systems/tourist_bus.gd`의 `TouristBus`는 Mart의 TouristBus 노드로 연결되는 작은 외부 이벤트다. TouristCustomer 클래스나 별도 쇼핑/계산 AI는 없다. 개발용 `debug_tourist_bus = B`, IDLE에서만 시작한다.
- IDLE → ARRIVING(2초) → UNLOADING → RUSH_ACTIVE → DEPARTING(2초) → IDLE. 노란 Box 차체, 푸른 창문, 바퀴 표시, 이동하는 문, BUS 표식을 사용한다. 외부 (16,0,15)에서 주차 위치 (2,0,15)로 단순 이동하고 같은 방향으로 떠난다. 차량 물리/운전/피해는 없다. 차체 StaticBody collision은 유지한다.
- 기존 외부 입구 바닥을 덮지 않고 좌/우/뒤의 3개 바닥 조각으로 버스 앞 공간을 확장했다. 최초 렌더에서 같은 높이의 바닥 중첩으로 보인 줄무늬를 제거하기 위한 분할이다. 내부 마트·배송 동선은 바꾸지 않았다.
- 승객은 실제 PassengerDoor 앞 (-1.4,0.01,13.0)에서 생성한다. (-4.15,0.01,13) → (-4.15,0.01,10.8)로 입구의 한쪽을 사용한 뒤 기존 매장 waypoint에 합류한다. 기본 0.4초 간격이며 같은 physics tick에 여러 명을 생성하지 않는다. 문 앞 고객과 최소 0.85m 거리 및 radius 0.4 물리 공간을 확인해 겹치면 다음 기회에 retry한다. 순간이동/전역 collision ghost/crowd avoidance는 추가하지 않았다.
- 기본 10명, 2~4개 구매. 가능한 실제 비예약 재고에서 기존 Purchase List를 생성한다. 남은 재고가 1개라면 1개를 요청하며, 재고가 없으면 기존 OOS 요청/퇴장 흐름이다. 기존 Reservation → Shopping Point → SHOP → 실제 상품 제거/Basket → Queue → Scan/Pay → Exit를 모두 재사용한다.
- 승객은 `tourist` 메타데이터만 가진 원래 BasicCustomer다. Patience는 기존 CustomerManager 값 25초 그대로이며 tourist 전용 값이 없다. Shopping Point 점유/retry, FireReaction, Knockdown, 외력은 기존 코드다.

### Customer 제한 / U 설정 보존 / 완료 조건

- `CustomerManager.max_active_customers = 6` 유지. 정상/Accident/Dangerous 등 비관광 Customer 수를 이 제한으로 센다. 관광 승객은 별도 생성 요청으로 이 제한을 넘을 수 있으며 기존 관광 손님이 남아 있어도 정상 손님 제한을 영구 변경하지 않는다.
- 신규 `absolute_customer_cap = 18`은 CustomerManager 관리 목록 전체(정상/Accident/Dangerous/관광)에 적용한다. 버스 목표 인원은 1~absolute cap으로 clamp한다. Thief/Drunk/LostFamily는 원래 독립 매니저/자체 상한을 유지하며 이 18명에는 포함하지 않는다. 전체 월드 NPC를 하나의 전역 Manager로 통합하지 않았다.
- 사용자 `spawning_enabled`와 신규 `event_spawn_paused`를 분리했다. 버스 중에는 자동 생성 타이머만 멈춘다. 표시에는 `(BUS PAUSE)`가 붙는다. 버스 종료 시 pause만 해제하므로 ON은 재개, OFF는 유지된다. 버스 도중 사용자가 U를 변경해도 가장 최근 선택을 존중한다. Event Manager가 제거될 때도 pause를 해제한다.
- 모든 승객을 생성하면 RUSH_ACTIVE. 기본 80%가 resolved(정상 결제/OOS/미결제 처리) 또는 이미 제거되면 출발한다. 한 명이 끼어도 기다리지 않는다. `max_rush_duration = 100초`는 ARRIVING부터 UNLOADING까지 포함하는 안전 타이머이므로 문/상한 때문에 마지막 승객을 생성하지 못해도 이벤트가 종료된다.
- 이미 생성된 손님은 버스 출발 시 강제로 삭제하지 않는다. 기존 구매/Queue/Patience/퇴장을 계속한다. 중단된 하차의 미생성 인원은 강제로 추가 생성하지 않는다. 다음 B 이벤트는 IDLE에서 가능하며 기존 남은 승객까지 absolute cap에 포함된다.

### Stats / 기존 업무 압박

- `tourist_buses_arrived`: 실제 정차 완료 시 +1.
- `tourist_customers_served`: CustomerManager의 성공적인 정상 결제 후 `customer_paid` signal을 받아 관광 승객만 +1. 기존 resolved guard와 결제 instance_id 중복 방지로 이중 집계하지 않는다. OOS/Patience Escape는 served가 아니다. 버스 출발/다음 이벤트 후 늦은 정상 결제도 누적 통계에 포함할 수 있도록 현재 passenger 배열에 한정하지 않는다.
- Sales/Unpaid Loss는 원래 회계 그대로이며 별도 Tourist Revenue/Stock Penalty는 없다. 상품 감소와 Queue 압박은 실제 쇼핑의 결과다. HUD의 ACTIVE는 아직 해결되지 않은 이번 버스 승객 수이며 월드에 남아 있는 전체 NPC 수가 아니다.
- 기존 K/L/O/P/T/F 및 계산/카트/배송 입력은 막지 않는다. 수동 특수 손님은 원래 자체 제한·입구 점유 규칙을 계속 따른다. 관광 인원만으로 비관광 손님 6명 제한을 채우지 않으므로 Rush 중 O/P도 생성 가능하다(absolute cap 미만일 때).

### 실제 Inspector 기본값

| 위치 | 변수 | 기본값 |
| --- | --- | --- |
| TouristBus | tourist_count | 10 |
| TouristBus | passenger_spawn_interval | 0.4초 (최저 0.1초) |
| TouristBus | min_purchase_units / max_purchase_units | 2 / 4 |
| TouristBus | arrival_time / departure_time | 2 / 2초 |
| TouristBus | max_rush_duration | 100초 |
| TouristBus | completion_ratio | 0.8 |
| CustomerManager | max_active_customers / absolute_customer_cap | 6 / 18 |

### 파일 / 검사 이력

- 신규 `scripts/systems/tourist_bus.gd`(+UID): 이벤트, 버스 Graybox, 순차 생성, 타임아웃, HUD, 도착/served 통계.
- 수정 `scripts/systems/customer_manager.gd`: 선택적인 event_options로 기존 생성 경로 재사용, 비관광/전체 cap, 사용자 설정과 event pause 분리, 정상 결제 signal.
- 수정 `scripts/systems/mart_graybox.gd`: TouristBus 연결. `project.godot`: B 입력.
- 신규 `tests/prompt10_smoke.gd`(+UID): 실제 창에서 입구→Shelf→Pickup→Queue→결제, 10명 순차 생성/상한/설정/품절/타임아웃/다른 이벤트 검증.
- README와 이 문서에 조작/구조/한계 기록. AGENTS/Skill/기존 Prompt 테스트는 변경하지 않았다.
- 첫 신규 통합 검사 failures 0: 실제 재고 14개, 승객 10명, 활성 Customer 최대 9명, Queue 최대 5명 측정. 한 명은 실제 E Scan/Pay로 결제하고 나머지는 기존 Patience/OOS를 진행했다. 서로 같은 상품을 예약하지 않는 것도 매 tick 검사했다.
- 검사를 보강하면서 `get_node()` 반환값의 `accident :=` 타입 추론으로 신규 테스트가 parse 실패했다. 명시 `AccidentCustomer` 타입으로 수정했다. 그 다음 실행에서 생성 간격 검사 1개가 실패했다. 계산 입력 await 동안 물리 시간이 흐르는데 테스트 루프 반복 횟수만 세던 측정 오류였다. 물리 프레임 번호로 바꿔도 관측 자체가 계산 입력 await 뒤에 이루어져 같은 항목이 다시 실패했다. 최종적으로 `CustomerManager.child_entered_tree` signal에서 실제 생성 순간을 기록하도록 수정했다. 게임 spawn_interval은 그대로이며 검사 하한은 정확한 24 physics ticks(0.4초)로 강화했다. 최초 로그는 보존한다.
- 실제 버스 렌더 `.godot/p10_bus.png`를 확인하고 바닥 Z-fighting 제거 및 HUD를 계산 패널 아래 y=260으로 이동했다. 수정 후 렌더도 확인했다. 외부 바닥 수정 후 가족 퇴장(6.1)/도둑(9)/버스(10)/Main 추가 검증도 통과했다.
- 기존 전체 회귀: 0=22, 1=48, 1.1=40, 2=41, 2.1=28, 3=32, 3.1=29, 4=54, 5=33, 5.1=36, 5.2=57, 6=40, 6.1=35, 6.2=48, 7=55, 7.1=57, 7.2=26, 7.3=16, 8=59, 8.1=62, 9=62 → **880 PASS**, 각 exit 0 / errors 0.
- 최종 Prompt 10 **58 PASS / failures 0 / exit 0**. 생성 순간 physics frames = [303,328,353,378,403,428,453,603,753,903]: 최소 25 ticks, 입구 점유 시 더 오래 기다렸다. 총 10명, peak active 9, peak queue 5. 정상 결제 1명, 재고 감소/Patience 손실/중복 Reservation 없음, U 상태 보존, OOS 입구 퇴장, 절대 cap/하차 타임아웃, Fire/Spill 상태 복구, K/L/O/P/T 수동 생성 모두 통과.
- 외부 바닥 수정 후 6.1=35 PASS, 9=62 PASS 추가 확인. 기존 880개에 중복 재실행 수는 더하지 않는다. 합계 **938 PASS**.
- 기존 Godot 경로 `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe` 사용. 임포트는 `--headless --path . --editor --import --quit`; 창 테스트는 `--path . --fixed-fps 60 --script res://tests/prompt<번호>_smoke.gd --quit-after 24000`로 순차 실행(파일명의 소수점은 `_`). Main은 `--headless --path . --fixed-fps 60 --quit-after 7200`로 120초 시뮬레이션, exit 0.
- 최종 로그: `.godot/p10_import_final.log`, `.godot/p10_regression_*.log`, `.godot/p10_verified_6_1.log`, `.godot/p10_verified_9.log`, `.godot/p10_spawn_verified.log`, `.godot/p10_main_final.log`. 최종 선택 로그에 SCRIPT ERROR/ERROR:/FAIL: 없음. `p10_final.log`(테스트 parse), `p10_recheck.log` 및 `p10_verified_10.log`(간격 측정 실패)은 진단 이력으로 보존한다. `git diff --check` 통과.

### 수동 테스트 / 알려진 한계 / 다음 단계

1. F5 → U OFF → 충분한 실제 상품 진열 → B. 외부 버스 도착/문 이동/승객 순차 입장, 다른 자동 손님 없음 확인.
2. 진열 재고 소비/여러 Shopping Point 분산/Queue 증가 확인. Scan/Pay로 정상 결제할 때만 SERVED와 Sales 증가 확인. 재고가 적으면 품절 손님이 많으므로 입고 상품을 계속 보충한다.
3. U ON/OFF 각각 버스 종료 후 설정 유지 확인. 이벤트 중 U 변경도 확인한다. 기존 손님이 많은 상태에서도 cap과 타임아웃이 작동해야 한다.
4. Rush 중 K/L/O/P/T로 특수 손님 생성. Spill Recover/FireReaction 후 구매 상태 유지, Thief 추격/포획, 가족 퇴장과 계산/카트/배송 병행 확인.
5. 버스 출발 후 남은 손님 계속 진행/늦은 결제 집계/다음 B 호출 확인.

생성 간격은 최소 재시도 간격이며 입구 공간이 막히면 실제 하차가 더 느릴 수 있다. 100초 만료 시 전원을 생성하지 못한 채 출발할 수 있다. 기본 Shelf 권장 재고 합계는 16개라 10명이 2~4개씩 모두 구매하려면 재진열이 필요하다. 기존 waypoint NPC는 실제 물리 장애물을 우회하는 완전한 Crowd AI가 아니며, 극단적 혼잡의 수동 feel/성능 검증은 남는다. 일반 손님 수만 늘렸으며 게임을 잠그는 모드나 새 관광 전용 규칙은 없다.

**Final Polish TODO 유지:** NPC Knockdown Mesh ↔ upright Collider mismatch / Cart Contact Repeated Damage. 이번 단계에서 수정하지 않았다.

수동 검증 정상 후 Prompt 11 Combat / Boss progression으로 확장할 기반이 된다. 무기/Boss/Random Event Director/Round Director/Result Screen/Multiplayer는 구현하지 않았다.

## Prompt 9 — Thief Customer / Chase / Stolen Goods

2026-10-14 구현 및 자동 검증 완료. 기존 818 + 신규 62 = 총 **880개 통과**, 임포트/Main 오류 없음. 실제 추격 조작감은 사용자 수동 확인 대상이다. 이번 시작 시 Git 변경은 `project.godot`의 기존 U 입력 직렬화 변경만 존재했으며 보존했다. 이전 Prompt의 uncommitted 파일 목록은 당시 이력이다. 이번 작업에서 commit/amend/reset/push하지 않았다.

### 상태와 기존 코드 재사용

- `ThiefCustomer extends BasicCustomer`. 전용 상태는 APPROACH → STEAL → ESCAPING → CAPTURED, 또는 상품이 없어진 경우 LEAVING이다. BasicCustomer의 waypoint 이동, CharacterBody 충돌, 외력, FireReaction, Knockdown을 재사용한다. 내부 Basic state EXIT는 waypoint 이동 분기를 쓰기 위한 값이며, 절도 전에도 실제 퇴장을 뜻하지 않는다. `finish_exit()`가 APPROACH 도착이면 STEAL로 전환한다.
- `ThiefManager`는 Mart의 `Thieves` 노드다. T 개발용 생성, 최대 2명, 입구 점유 검사를 수행한다. 일반 CustomerManager의 customers/Queue에는 등록하지 않는다. U OFF에서도 T는 작동하고 기존 다른 특수 손님 및 업무를 정지시키지 않는다.
- 실제 Shelf Stock 후보에서 `1 + 0.25 * log(1 + price)` 가중치로 하나를 선택한다. 고가에 약한 편향만 있다. 실제 상품 가까운 기존 Shopping Point를 예약해 기존 통로로 접근한다. 재고/Shopping Point가 없거나 목표가 이동·삭제·파손되면 빈손 퇴장한다. 가짜 상품/손실을 생성하지 않는다.
- 도착 후 0.6초 동안 Shelf를 바라보고 다시 `has_stock`으로 확인한 다음 절도한다. FireReaction/Knockdown 동안 기존 이동 및 절도 타이머 진행을 쉬고 동일한 상태로 복귀한다. 넘어져 있어도 절도 후에는 포획 가능하다.
- Escape는 3.8m/s(기본 Customer 2.2, Player 5)다. 기존 매장 통로 waypoint를 따르되 정상 손님의 내부 Exit 지점에서 끝내지 않고 Entrance보다 바깥쪽 1.75m 지점을 추가한다. 현재 실제 종료 좌표는 약 (-3, 0.01, 13.6), 판정 거리 0.5m다. 실제 출구 밖에 도달해야 손실을 기록한다.

### 실제 상품 / 논리 Loot / Reservation

- 훔치는 순간 원래 상품을 hide + queue_free하고 Shelf.refresh_stock(0)로 수량을 즉시 반영한다. `stolen_item`은 product_type, price, weight, source_id, 원래 scene 경로, 실제 인스턴스의 exported script 설정 및 주요 native physics 설정을 저장한다.
- 상품 3D 오브젝트를 손에 붙이지 않는다. 머리 위에는 원래 Mesh/material을 이용한 작은 상품 표시만 생성한다. 도주 중 `!!`, 포획 후 ✓와 상품 표시 숨김을 사용한다. 실제 렌더 `.godot/p9_theft.png`에서 Appliance 표시와 빈 Shelf를 확인했다.
- 이미 일반 손님이 예약한 상품도 훔칠 수 있다. 기존 예약은 원래 Node를 가리키므로 삭제 후 정상 Out of Stock으로 빠진다. 일반 Basket에 이미 들어간 상품은 Shelf에 없으므로 절도 후보가 아니다. Checkout/Sales/Unpaid Loss 구조는 변경하지 않는다.
- queued node는 기존 판매/Fire 검증에서 제외된다. 회수 상품은 새 instance_id이며 원래 stolen/broken 메타데이터를 복제하지 않는다. 같은 원본을 목표로 삼은 도둑 2명 중 먼저 훔친 한 명만 Loot를 소유하고 나머지는 빈손 퇴장한다.

### Capture / 실제 상품 회수 / 회계

- 기존 PlayerInteraction 좌클릭에서 실제 Ray에 잡힌 `ThiefCustomer`를 구분한다. 거리 1.8m 이내, ESCAPING, Loot 보유, Player가 Knockdown 아님일 때 Capture. 들고 있던 물건이 있으면 기존대로 먼저 Drop한다. Carry 대상이나 Charge Throw 대상으로 만들지 않는다.
- Ray mask는 기존 상품/카트용 body layer 1|2를 사용한다. Fire/Spill 등의 센서가 도둑을 가리지 않으며 실제 벽은 계속 Grab을 막는다.
- Capture 시 원래 PackedScene을 instantiate하고 저장한 설정을 복원한다. 주변 네 방향과 중심에서 carry_radius 기반 sphere 검사로 바닥 위 회수 공간을 찾는다. Player/벽/다른 물체를 제외하지 않는다. 성공하면 Mart/Products에 실제 물리 상품을 추가하고 thieves_caught +1, Loot clear, 0.7초 ✓ 후 도둑 Despawn.
- 주변 다섯 위치가 모두 막히면 Capture를 완료하지 않고 Loot도 보존한다. 공간을 확보하고 다시 좌클릭할 수 있다. 상품을 geometry 안에 강제 생성하거나 회수 없이 성공 처리하지 않는다.
- 밖으로 도주하면 resolved guard를 설정하고 stolen_goods_value에 Loot.price를 한 번만 더하고 Loot clear 후 Despawn. 포획에는 stolen_goods 손실이 없다. Sales/Unpaid/Fire/Broken 통계를 따로 증가시키지 않는다. HUD `[T] CAUGHT n / STOLEN $n`으로 확인한다.
- 회수 시 현재 상품 scene의 형상과 저장한 exported/physics 설정을 복원한다. 임의 런타임 자식 Mesh/Collider 편집까지 통째로 직렬화하는 Inventory는 만들지 않았다. 현재 3종 및 price/weight/carry_radius/flammable 인스턴스 변경을 검증했다.

### Toy Interaction / 다른 가족과의 충돌

- Spill Knockdown / FireReaction은 상속된 공통 처리다. 회복 후 원래 Escape waypoint와 Loot를 유지한다. Extinguisher도 기존 apply_external_impulse로 밀며 전용 Thief stun이 없다.
- 기존 Cart contact push를 그대로 재사용한다. Mop/상품 RigidBody 접촉은 상대속도·질량에 따른 제한된 외력을 같은 NPC motor에 전달한다. Player의 기존 접촉 push 경로에도 CharacterBody의 apply_external_impulse를 연결했다. 몸/카트/소화기 접촉은 자동 Capture하지 않는다.
- BasicCustomer에 `basic_customers` 그룹을 등록하고 LostFamilyManager의 출발 가족 exception 갱신이 이 그룹을 사용하도록 최소 수정했다. 정상 손님 명단 밖의 기존 도둑도 Departing Family와 양방향 예외를 받는다. 가족 외 NPC를 전역 ghost로 바꾸지 않는다.
- 실제 카트/상품/벽 길막은 유지한다. 새로운 Crowd AI/우회 경로 탐색은 만들지 않았으므로 물체로 통로를 막으면 도둑이 멈출 수 있다.

### Inspector 기본값 / 파일

| 위치 | 변수 / 값 |
| --- | --- |
| ThiefCustomer | escape_speed 3.8m/s / steal_time 0.6초 |
| ThiefCustomer | capture_distance 1.8m / capture_feedback_time 0.7초 |
| ThiefManager | enable_thief_test_spawn true / max_active_thieves 2 |
| ThiefManager | high_value_bias 0.25 |

- 신규: `scripts/systems/thief_customer.gd`, `thief_manager.gd`, 각각의 Godot UID, `scenes/interactables/thief_customer.tscn`, `tests/prompt9_smoke.gd` 및 UID.
- 수정: `project.godot`(T), `player_interaction.gd`(Capture Ray/input), `player_controller.gd`(NPC body push), `basic_customer.gd`(그룹), `lost_family_manager.gd`(departing exception 대상), `mart_graybox.gd`(Thieves), README, 이 문서.
- AGENTS/Skill 및 기존 Prompt 테스트는 변경하지 않았다.

### 검증 이력 / 최종 결과

- 신규 테스트의 첫 실행에서 PhysicsBody로 넓힌 push 분기의 closing_speed 타입 추론 오류를 발견해 명시 float로 수정했다. 그로 인한 Player script 로드 실패 후 검사는 중단하고 재실행했다.
- 빈손 퇴장의 불필요한 실내 역주행을 입구 근처 직접 outside route로 수정했다. 신규 테스트의 잘못된 Cart node 경로도 실제 `Cart`로 수정했다. 이후 핵심 절도/회수/도주/Spill/Fire 검사는 통과했다.
- 물리 접촉 검사 확장 중 분사 후 Escape 재개 한 항목이 실패했다. 실제 slide collider를 조사하니 테스트 동선의 원래 Cart가 막고 있었다. 해당 접촉 fixture에서만 Cart를 옮기고, 별도 Cart 충돌 검사는 유지했다. AI 속도 기준을 약화하거나 실제 길막을 제거하지 않았다.
- 첫 전체 회귀에서 Prompt 6.1의 `unresolved other family collision remains enabled` 1개가 실패했다. 새로운 basic_customers 그룹에 LostParent도 포함되어 미해결 부모를 예외 대상으로 확장한 실제 회귀였다. 그룹 순회에서 LostParent를 제외하여 기존 규칙을 복원했다. 재회한 가족끼리는 원래 departing 목록에서 별도 처리하며, 도둑과의 예외는 유지한다. 기존 테스트는 수정하지 않고 Prompt 6.1(35 PASS), 9(62 PASS)를 재검증해 모두 통과했다. 최초 실패 로그도 보존했다.
- 최종 Prompt 9: **62 PASS / failures 0**. 실제 입구→Shelf→절도, 실제 밖으로 도주, U OFF T 생성, 예약 OOS, 중복 절도/손실 방지, 좌클릭 Capture, 벽으로 Capture 차단, 넘어져 있을 때 Capture, 인스턴스 설정 복원, 실제 Grab/Throw/재진열/Cart 적재, 소화기/Mop/Cart/Player push 및 Escape 복귀, 출발 가족 예외를 검사했다.
- 최종 회귀: 0=22, 1=48, 1.1=40, 2=41, 2.1=28, 3=32, 3.1=29, 4=54, 5=33, 5.1=36, 5.2=57, 6=40, 6.1=35, 6.2=48, 7=55, 7.1=57, 7.2=26, 7.3=16, 8=59, 8.1=62, 9=62. 합계 **880 PASS**, 최종 각 실행 failures 0 / exit 0. 수정된 가족 예외 범위를 사용하는 Knockdown/Fire 회귀도 통과했다.
- Godot 4.7.2 경로는 기존 `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`. 임포트는 `--headless --path . --editor --import --quit`, 창 테스트는 `--path . --fixed-fps 60 --script res://tests/prompt<번호>_smoke.gd --quit-after 24000`으로 순차 실행했다(소수점은 파일명에서 `_`). Main은 `--headless --path . --fixed-fps 60 --quit-after 7200`, 시뮬레이션 120초, 정상 종료 및 배송 도착/출발 확인.
- 로그: `.godot/p9_import_final.log`, `.godot/p9_final.log`, `.godot/p9_regression_*.log`, `.godot/p9_recheck_6_1.log`, `.godot/p9_recheck_9.log`, `.godot/p9_main.log`. 최종 선택 로그에서 SCRIPT ERROR/ERROR:/FAIL: 없음. 최초 회귀 6.1 로그는 실패 이력으로 남겨둔다. `git diff --check` 통과(Windows 줄바꿈 안내만 존재).

### 수동 확인 / 알려진 문제 / 다음 작업

1. F5 → U OFF → 이미 있던 손님 처리 → 상품 진열 → T. 진열대 앞 절도 후 해당 상품 하나가 사라지고 상품 표시/!!와 함께 도주하는지 확인한다.
2. 추격해 빈손으로 도둑을 바라보고 1.8m 이내 좌클릭. ✓/CAUGHT 증가/바닥 상품 회수, STOLEN 불변을 확인한다. 회수 상품 Grab/Throw/Cart/재진열도 확인한다.
3. 다시 T로 생성하고 놓친다. 실제 문 밖에서만 사라지고 원래 가격만큼 STOLEN이 한 번 증가해야 한다.
4. 예약 상품 절도 시 정상 Customer는 OOS, 재고 없는 도둑은 빈손 퇴장인지 확인한다.
5. Spill을 도주 경로에 두어 넘어짐→회복→도주, 넘어진 중 좌클릭 Capture를 확인한다. Fire 및 F 분사/Mop/Cart로 물리적으로 밀어도 자동 Capture되지 않는지 확인한다.
6. Customer/Checkout/Drunk/LostFamily/Fire/Spill/Delivery와 함께 실행하고 사건이 전체 게임을 잠그지 않는지 확인한다.

자동 검사는 완료 여부와 기능을 확인하지만 추격 반응 시간/혼잡 구간/상품 표시 가독성의 최종 feel 승인은 수동 테스트로 남는다. 입구가 점유되면 Debug Spawn은 생략하므로 길을 비우고 다시 T를 누른다. 회수 공간이 완전히 없으면 Capture 재시도가 필요하다. 기존 waypoint AI는 실제 물리 장애물을 자동 우회하지 않는다.

**Final Polish TODO (의도적으로 미수정):** NPC Knockdown Mesh ↔ upright Collider mismatch, Cart Contact Repeated Damage. 전체 기능/전투 구현 뒤 재검토한다.

수동 검증 정상 시 다음 요청 Prompt 10 Tourist Bus / Customer Rush로 진행할 기반이 있다. 이번 단계에서 Tourist Bus, 무기, Health, Round Director, Multiplayer는 구현하지 않았다.

## Prompt 8.1 — Fire Character Reaction / Fire LOSS Test Controls

2026-10-03 시작, 2026-10-04 구현·전체 자동 검증 완료. 총 818개 통과, 상세 결과는 아래 최종 검증 기록을 확인한다. 손맛 수동 검증은 별도다. 시작 시 Prompt 8의 tracked 수정 7개 / untracked 15개가 그대로 존재했으며 보존하고 이어서 작업했다. 아래 Prompt 8 기록을 덮어쓰거나 commit/reset하지 않았다.

### 실제 원인과 공통 반응 구조

- 기존 FireManager는 상품 피해 tick(0.5초)에서 NPC에 작은 단발 impulse만 주었다. NPC는 원래 목적지 AI를 계속 실행하여 외력을 곧 상쇄했고 Player는 대상 목록에 없었다. 상태/업무가 잠시 중단되는 표현도 없었다.
- 신규 `FireReaction`은 작은 공통 RefCounted helper다. Player / BasicCustomer / CarryableCharacter가 각각 한 개 보유한다. Accident/Dangerous/LostParent는 Basic 경로, Drunk/LostChild는 Carryable 경로를 상속한다. 새 이벤트나 Health 시스템을 만들지 않았다.
- FireManager는 매 physics tick 실제 Area overlap + 기존 몸통 LOS로 접촉을 검사한다. 열 누적 tick과 분리하여 진입 반응 지연을 줄였다. 캐릭터별 active/cooldown이 모든 Fire에 공통 적용되어 겹친 Fire가 반응을 중첩하지 않는다. `_panic`은 기존 테스트에서 사용하는 최근 반응 진단 기록으로 유지한다.
- Player: 0.3초 화면 좌우 각 3% 폭 주황 표시 + 수평 바깥 방향 가속 30m/s². 기존 이동/마우스/점프/Interaction/도구는 잠그지 않는다. 카메라 회전·Backward Fall offset은 변경하지 않는다. 바깥 방향 밀림은 기존 가속/충돌과 함께 적용되며 순간이동하지 않는다.
- NPC: 0.65초 큰 `:O !!` Bubble과 최대 목표 속도 2.6m/s의 바깥 방향 이동, 수평 보정 가속 18m/s². CharacterBody는 move_and_slide, Carryable은 integrate_forces의 기존 물리 충돌을 유지한다. World collision이나 가족 NPC collision exception을 변경하지 않았다.
- NPC 기존 state enum, Shopping Points, 예약/Basket, Queue 순서, waypoints는 보존한다. 반응 동안 업무 타이머·AI 진행을 잠시 쉬고 종료 후 다음 정상 tick에서 그대로 재개한다. 계산 대상이 반응 중이면 Scan/Pay도 잠시 거절하지만 Player 전체 입력은 잠그지 않는다. Drunk의 방향 선택, Child Follow도 반응 후 계속된다.
- 캐릭터당 시작 간격 1.1초, 동시 한 반응. Carry/Knockdown 중 새 반응을 막고, 반응 도중 Carry/Knockdown이 시작되면 반응 표시를 정리한다. 따라서 Fire→Spill Knockdown은 가능하지만 Fire 자체는 Knockdown을 발생시키지 않는다. 소화기 외력과 중첩되어도 반응 시간을 반복 초기화하지 않는다.

### Customer Auto Spawn / 개발용 키

- `toggle_customer_spawn = U`. 기존 CustomerManager.spawning_enabled를 토글한다. `[U] CUSTOMER SPAWN: ON/OFF` 표시와 로그가 즉시 갱신된다. Inspector/코드에서 flag를 변경해도 표시가 맞도록 setter를 둔다.
- 기본 ON과 6~10초 간격, 인원 제한은 그대로. OFF 동안 자동 생성 타이머만 정지하며 ON 시 남은 타이머부터 재개한다. 기존 손님을 삭제하거나 쇼핑을 멈추지 않는다.
- 수동 K/L/O/P 생성은 별도 경로라 OFF에서도 동작한다. 각 기존 인원 상한/입구 점유 검사는 유지한다. P 손님도 정상 구매하므로 테스트할 상품을 여러 개 준비해야 한다.

### 상품 Burn / Loss 표시

- 연소 노출 중인 실제 상품 위에 `🔥 진행률%` Label3D를 표시한다. 초기 렌더에서 불꽃에 가려져, 상품의 회전과 무관하게 world up 2.2m 위치로 표시를 올렸다. 복잡한 Shader/재질 공유 변경 없이 기존 상품 물리를 유지한다.
- 현재 노출이 없어지면 다음 피해 tick(최대 약 0.5초)에 표시를 숨긴다. Prompt 8처럼 누적 heat는 유지되고 추가 누적만 중단한다. 진압했다고 이미 누적된 열을 초기화하지 않는다.
- threshold 도달 시 기존 실제 상품 제거/단일 price 손실은 즉시 수행한다. 위치에 `🔥 -$가격` 표시가 0.65초 위로 올라가며 사라진다. 판매/연소 구분을 위해 통계를 명시적 **FIRE LOSS: $...**로 바꿨다. 파괴 시 지연 판매 가능 상태를 남기지 않는다.

### 주요 값 / 파일

| 위치 | 변수 / 기본값 |
| --- | --- |
| FireManager Inspector | fire_reaction_cooldown 1.1초 |
| FireManager Inspector | player_reaction_duration 0.3초 / npc_reaction_duration 0.65초 |
| FireManager Inspector | retreat_speed 2.6m/s |
| FireReaction motion | 수평 보정 가속 18m/s² |
| Player reaction | 바깥쪽 가속 30m/s², 좌우 표시 각 화면 폭 3% |
| Burn 표시 | world up 2.2m / 소실 표시 0.65초 |

- 신규 `scripts/interaction/fire_reaction.gd`와 UID: active/cooldown/방향/공통 피드백/후퇴 이동.
- 신규 `tests/prompt8_1_smoke.gd`와 UID: 실제 입력 토글·Player 반응·3종 쇼핑 NPC·Queue/결제 재개·취객·가족 퇴장·Burn/Loss 검사.
- 수정 `scripts/player/player_controller.gd`, `scripts/systems/basic_customer.gd`, `scripts/interaction/carryable_character.gd`: 공통 반응 수명 및 이동 연결.
- 수정 `scripts/systems/accident_customer.gd`, `dangerous_customer.gd`, `drunk_customer.gd`, `lost_child.gd`: 반응 중 파생 AI/timer 진행 중단. LostParent는 상속 처리하고 별도 스크립트를 고치지 않았다.
- 수정 `scripts/systems/fire_manager.gd`: 즉시 Character 접촉, 설정, Burn/소실 표시, 명시적 손실 통계.
- 수정 `scripts/systems/customer_manager.gd`, `checkout.gd`, `project.godot`: U 토글/표시, Panic 중 Scan/Pay 방지, InputMap.
- README/PROJECT_NOTES 갱신. 기존 Prompt 0~8 테스트 파일, Hold/Cart/Spill/Knockdown/Extinguisher 코드는 이번 단계에서 변경하지 않았다. Agent/Skill도 변경하지 않았다.

### 검사 이력

- `.godot/p81_new.log`: BurnFeedback 노드를 Dictionary key에서 조회할 때 타입 추론 오류. Label3D 명시로 수정했다. 이 때문에 의존 스크립트가 실패한 최초 검사 실행은 중단했고 성공으로 세지 않는다.
- `.godot/p81_new2.log`: 신규 fixture에서 무재고 고객의 정상 실망 대기를 이동 실패로 판단했고, 실제 반응 방향이 +Z인데 X 이동만 가정한 3개 검사가 실패했다. 재고 준비 및 실제 바깥 방향 dot/displacement 확인으로 수정했다. 생산 코드 기준을 완화하지 않았다. `.godot/p81_new3.log` 당시 전체 신규 검사 통과.
- 추가 Queue 검사/상태 표시 중 setter 선언의 콜론 누락으로 `.godot/p81_final.log`와 `p81_regression_8.log` 파싱 실패. 구문 수정 후 `.godot/p81_verified.log`에서 추가 Queue fixture가 SHOP 전제 없이 Pickup을 직접 호출한 오류를 발견했다. 실제 쇼핑→Checkout을 기다리는 흐름으로 수정했다. `.godot/p81_verified_8.log` 기존 Prompt 8은 59개 통과.
- `.godot/p81_complete.log`: 최종 신규 **62개 통과**, 종료 0/실행 오류 없음. Player 반응·조작 유지·겹친 불·cooldown·Knockdown 우선, 일반/사고/화재 손님 업무 복귀, 실제 Basket/계산 복귀, Drunk/Child/Parent, 재회 가족의 최종 Despawn, U 토글/기존 고객/수동 생성, Burn/진압 중단/단일 손실을 확인했다.
- `.godot/p81_player_feedback.png`, `p81_burn_feedback.png` 렌더를 확인했다. 화면 가장자리와 불꽃 위 연소 아이콘이 보이는 것을 확인했지만 사용자 수동 손맛 검증을 대신하지 않는다.
- 최종 테스트 검토에서 K/L 검사를 관리 노드의 자식 수 대신 실제 DrunkCustomer 인스턴스와 가족 pair 수로 강화했다. `.godot/p81_complete_verified.log`에서 신규 62개 모두 다시 통과했다. 초기 파싱 실패 당시의 `p81_regression_8.log` 경로는 전체 회귀 실행에서 최종 정상 로그로 갱신되었으며, 해당 파싱 오류 내용은 `p81_final.log`에 남아 있다.

### Prompt 8.1 최종 자동 검증

**기존 756개 + 신규 62개 = 총 818개 통과.** 기존 테스트 파일/검사 기준 변경 없음. 전체 회귀 순차 실행에서는 실패 없이 통과했다. 위 신규 개발 중 수정·재검사 이력과 구분한다.

| Prompt | 통과 |
| --- | ---: |
| 0 / 1 / 1.1 | 22 / 48 / 40 |
| 2 / 2.1 | 41 / 28 |
| 3 / 3.1 | 32 / 29 |
| 4 | 54 |
| 5 / 5.1 / 5.2 | 33 / 36 / 57 |
| 6 / 6.1 / 6.2 | 40 / 35 / 48 |
| 7 / 7.1 / 7.2 / 7.3 | 55 / 57 / 26 / 16 |
| 8 / 8.1 | 59 / 62 |

- `.godot/p81_regression_<번호>.log`, `.godot/p81_complete_verified.log`: 모두 종료 0, FAIL/SCRIPT ERROR/ERROR 0건. 창 모드 fixed-fps 60으로 순차 실행했다.
- `.godot/p81_import_verified.log`: 최종 임포트 종료 0/오류 없음. `.godot/p81_main.log`: Main headless 7200 tick / 120초 시뮬레이션 종료 0/오류 없음, 배송 도착·출발 확인.
- 신규 검사 재실행: `& 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe' --path . --fixed-fps 60 --script res://tests/prompt8_1_smoke.gd --quit-after 10000`.
- `git diff --check` 통과. 이전 Prompt 8 변경을 포함한 working tree: tracked 수정 13개 / 신규 19개(UID 포함). 이번 단계 신규 파일은 FireReaction/Prompt 8.1 검사와 각각의 UID다. 전부 uncommitted이며 commit/amend/reset/push는 하지 않았다.
- 로그/렌더는 `.godot` 로컬 산출물로 Git에 추가하지 않는다. Git global ignore 접근 경고 및 LF→CRLF 안내는 실행 오류와 별개다.

### Fire LOSS 수동 테스트 / 다음 단계

1. F5 직후 U → OFF 표시 확인. 이미 있는 손님은 정상 처리하거나 퇴장을 기다린다. 기존 고객을 지우는 기능은 없다.
2. Can/Appliance 등 상품을 여러 개 진열하고 P로 위험 손님 한 명 생성. 고객 구매분 외 남은 상품이 불에 노출되는지 확인한다.
3. 불 아이콘·진행률 → 상품 소실 + 짧은 손실 표시 → FIRE LOSS 증가를 확인한다. 같은 상품은 한 번만 손실 처리되어야 한다.
4. 같은 조건에서 threshold 전에 소화기를 F로 분사하면 추가 연소/표시가 멈추고 살아남는지 확인한다. 이미 파손된 상품은 복구하지 않는다.
5. Player로 불 접근: 양옆 주황 표시·짧은 밀림·Look/입력 유지. 일반 손님/Drunk/가족은 잠시 물러난 뒤 업무·퇴장을 계속해야 한다.
6. U ON 복귀 후 Fire + O Spill + K Drunk + L 가족 + 계산 병행. Panic→Spill Knockdown은 가능하고 기상/가족 Follow/소화기 사용이 정상이어야 한다.

Known Issues: 단순 바깥 방향 후퇴이므로 벽/상품으로 막힌 화재에서 완전한 우회 탈출을 보장하지 않는다. 공간이 막히면 cooldown 이후 다시 반응할 수 있다. 상품 연소 표시는 공중 Label이라 밀집 배치에서 겹칠 수 있으며 수동 가독성 조절 대상이다. 반응 강도/가속/시간의 손맛은 수동 확인 대기.
**NPC Knockdown Mesh / Collider mismatch**, **Cart Contact Repeated Damage**는 의도적으로 유지하며 최종 Gameplay/Physics Polish에서 재검토한다. Player/NPC Health, Thief 등 새 이벤트는 추가하지 않았다. 수동 테스트가 정상이라면 Prompt 9 Thief + Chase + Stolen Goods로 진행할 수 있다.

## Prompt 8 — Dangerous Customer / Fire / Extinguisher

2026-09-30. 구현 및 신규 자동 검사 완료. 전체 회귀/Main 결과는 아래 검증 기록을 확인한다. 사용자 수동 조작감 검증은 별도다. 작업 시작 시 Git은 clean이었으며 이번 변경은 모두 uncommitted로 유지한다. 이전 절의 dirty 파일 수는 당시 이력이다. 아래 이전 Prompt 7.3의 다음 단계였던 Fire는 이제 구현되었다.

### 구조와 기존 시스템 연결

- `DangerousCustomer`는 `BasicCustomer` 상속. P 개발용 입력 → 기존 CustomerManager 생성/구매 목록/예약/Shopping Points/물리 Pickup/Basket을 그대로 사용한다. 첫 상품 종류 쇼핑 완료 후 `accident_triggered`로 한 번만 화재 생성을 시도하고 `:O !` 표시 및 0.8초 정지 후 쇼핑/계산을 계속한다. 재고가 없으면 기존 품절 퇴장이라 사고가 발생하지 않는다. 화재 수 제한에 막힌 사고를 반복 재시도하지 않는다.
- `FireManager`는 Mart의 `Fires` 자식이다. 아래 방향 ray로 실제 StaticBody 표면과 위쪽 normal을 확인해 FireZone을 생성한다. 수평 Shelf 표면도 가능하다. 별도의 Round Director나 전역 게임 정지 상태가 없다.
- FireZone은 Area3D + 원통 감지 영역 + 발광 원뿔 두 개 + 조명이다. intensity가 성장하면 시각 크기·반경이 증가한다. 자동 소멸 시간은 없으며 진압되면 Area와 Visual을 함께 제거하고 통계는 한 번 증가한다.
- 가연성 판매 상품의 노출을 0.5초 간격으로 누적한다. 여러 불이 겹쳐도 해당 상품에는 최대 intensity 한 개만 적용한다. 누적 heat가 6에 도달하면 기존 `broken` 상태를 설정하고 실제 상품을 제거하며 실제 `price`를 손실에 한 번 더한다. 범위를 벗어나거나 진압하면 열 누적은 멈추되 기존 노출량은 남는다. 이미 sold/broken/삭제 예정인 물체는 제외한다.
- `GrabbableBody.flammable` 기본 true: 현재 3종은 단순 포장재 가연성 프로토타입으로 동일 처리한다. false로 바꾸면 연소/확산 대상에서 제외된다. 빈 product_type인 Mop/소화기는 판매 상품 연소 대상이 아니다. Player Health는 없다.
- intensity 0.55 이상 불 주변 2.6m 이내, 벽에 가리지 않은 가연성 상품이 3초 노출되면 2초마다 최대 한 개의 새 불을 시도한다. 최대 10개, 최소 간격 1.2m로 제한한다. 상품이 없으면 빈 바닥으로 무한 확산하지 않는다. Spread와 상품 피해는 별도 누적이다.
- 연소 상품은 기존 Shelf 실제 Stock/Reservation 검사에서 빠진다. SHOP 이전 예약 상품이 타면 기존 Out of Stock 처리이며 새 예약/판매 시스템은 없다. 이미 Basket에 든 상품은 물리 오브젝트가 없어 화재 손실 대상이 아니다.
- Basic/Drunk/Parent/Child에 1초 간격의 짧은 놀람 표시와 바깥 방향 힘을 적용한다. 몸통 기준 LOS를 검사해 벽 너머 반응을 막는다. Carry/Knockdown 중인 Character에는 추가 반응을 주지 않는다. Child 실패/가족 성공 통계나 NPC Health를 추가하지 않는다. 복잡한 Fire avoidance 경로는 없다.

### Fire Extinguisher / 공통 힘 전달

- 실제 RigidBody3D 소화기는 기존 GrabbableBody의 Grab/Carry/Drop/Charge Throw와 Safe Hold/Break Grace를 그대로 사용한다. weight 3, price 0, product_type 비어 있음, flammable false. 판매되지 않는다. 별도 Combat Damage 콜백은 비활성화하고 실제 물리 충돌은 유지한다.
- Backroom (6.2, 0.45, -1.5), Store (8.2, 0.45, 6)에 2개 배치, `[F]` 표시. F `use_tool`을 들고 누르면 카메라가 가리키는 방향으로 소화기 위치에서 분사한다. 우클릭 Charge Throw는 그대로이며 충전 중에는 분사를 일시 중단한다.
- Cone 범위 + 대상별 시선 ray를 사용한다. 카메라→노즐 차폐도 검사하므로 소화기가 벽 뒤에 걸려도 벽 너머 분사하지 않는다. 반투명 cone으로 분사를 표시하며 중앙 ray 장애물 거리로 표시 길이를 제한한다. 물리 대상의 실제 CollisionShape 중심도 검사하여 바닥에 있는 Cart 원점만 검사하던 누락을 방지한다. 한 tick에 한 body 한 번 힘을 적용한다.
- F 분사 동안 capacity 100에서 초당 8 감소, 최대 약 12.5초. 남은 용량을 소화기 Label에 표시한다. 0이면 분사/진압/힘이 멈추며 빈 통도 Grab/Throw 가능하다. refill은 구현하지 않았다.
- `PhysicsPush.apply()`가 `apply_external_impulse` 인터페이스 또는 RigidBody central impulse를 사용한다. Cart 타입 특례/boost는 없다. 힘은 `90 / (1 + 0.1 * max(mass - 1, 0)) * delta`이며 질량에 따른 가속 차이가 추가로 생긴다. BasicCustomer는 기존 `_push` 상한 3.5를 재사용한다. CarryableCharacter는 impulse에 1.5 반응 배율·최대 6 제한, 0.2초 자력 보행 보정 유예를 주어 AI가 받은 힘을 즉시 지우지 않게 한다. 평소 보행/Carry/Knockdown 경로는 유지한다.
- Player에는 수평 반대 방향 1.5m/s²의 약한 반동만 준다. 직접 Knockdown/피해를 발생시키지 않는다. Spill로 넘어지면 기존 Drop/Charge Cancel에서 분사도 즉시 종료되며 불은 계속 존재한다. Fire와 Spill은 독립적이며 물웅덩이가 자동 소화하지 않는다.

### Inspector 기본값

| 위치 | 변수 / 기본값 |
| --- | --- |
| DangerousCustomer | panic_time 0.8초 |
| FireManager | enable_dangerous_test_spawn true, max_dangerous_customers 2 (일반 손님 총원 제한도 적용) |
| FireManager | max_active_fires 10, minimum_fire_spacing 1.2m |
| FireManager | damage_interval 0.5초, burn_exposure 6 intensity·초 |
| FireManager | spread_interval 2초, spread_exposure 3초, spread_intensity 0.55, spread_distance 2.6m |
| FireZone | intensity 0.3, growth_rate 0.025/초, minimum_radius 0.6m, maximum_radius 1.7m |
| FireExtinguisher | capacity 100, capacity_drain 8/초, spray_range 4m, spray_half_angle 12° |
| FireExtinguisher | extinguish_rate 0.3/초, spray_force 90, push_weight_penalty 0.1, recoil_acceleration 1.5 |
| CarryableCharacter | external_push_response 1.5 |

기본 시작 반경 0.93m, intensity 1까지 약 28초. 다른 요인이 없으면 작은 불은 약 1.1초 집중 분사, 최대 불은 약 3.6초(성장과 동시 계산)에 꺼진다. 이는 수식상 예상이며 실제 조준/이동에 따라 달라진다.

### 생성·수정 파일

- 신규 `scripts/systems/dangerous_customer.gd`, `fire_zone.gd`, `fire_manager.gd`: 특수 손님·불·확산/피해/통계/디버그 생성.
- 신규 `scripts/interaction/fire_extinguisher.gd`, `physics_push.gd`: 소화기 사용·연료·진압·범용 힘 전달.
- 신규 `scenes/interactables/dangerous_customer.tscn`, `fire_zone.tscn`, `fire_extinguisher.tscn`: 씬 및 소화기 Mesh/Collision.
- 수정 `scripts/interaction/grabbable_body.gd`: 가연성 flag. `carryable_character.gd`, `scripts/systems/basic_customer.gd`: 작은 외력 인터페이스.
- 수정 `scripts/systems/mart_graybox.gd`, `project.godot`: FireManager/소화기 배치, P/F Input Map.
- 신규 `tests/prompt8_smoke.gd` 및 스크립트 UID들. 기존 Prompt 검사는 수정하거나 삭제하지 않았다.
- 수정 README/PROJECT_NOTES: 조작법·실제 결과·한계. AGENTS/Skill은 기존 원칙으로 충분하여 수정하지 않았다.

### 검사 이력과 최종 결과

- 임포트 `.godot/p8_import.log`, `p8_import2.log` 종료 0, 오류 없음.
- 최초 `.godot/p8_first.log`: 동적 Node 호출에 Array literal을 넘겨 `Array[RID]` 타입 오류가 발생했다. 생산 코드의 명시적 RID 배열과 검사 fixture의 AccidentManager 타입을 수정했다. 오류로 coroutine이 중단된 최초 실행은 종료시켰으며 성공으로 세지 않는다.
- `.godot/p8_second.log`: 신규 테스트 Player가 (0,3)에서 쇼핑 통로를 막아 화재 손님의 Queue 도착과 종속 결제가 실패했다. 실제 정체 위치를 확인하고 Player fixture를 계산대 쪽으로 옮겼다. 상품/Cart 분사 검사는 collider 중심 검출로 보완했고 NPC가 힘을 즉시 상쇄하던 자력 보행/마찰 문제는 공통 외력 유예와 제한된 배율로 수정했다. 기존 회귀 기준을 낮추지 않았다.
- `.godot/p8_third.log`: 당시 신규 검사 전부 통과. 추가 통합 검사의 `.godot/p8_extended.log`에서는 BasicCustomer 화재 반응 한 항목이 실패했다. `.godot/p8_panic_probe.log`에서 고객 발 원점 Y=-0.000208m, Fire overlap은 있으나 floor가 LOS를 차단함을 확인했다. CharacterBody는 몸통으로 검사하도록 고쳐 바닥 수치 오차를 처리했고 벽 차폐 검사는 유지했다.
- 최종 신규 `.godot/p8_final.log`: **59개 통과, 실패 0, 종료 0, 오류 0**. 단일 사고→실제 Checkout, 성장/확산 상한, 연소 단일 손실, 겹친 불 비누적, 예약 상품 연소 품절, 소화기 실제 입력/진압/고갈/투척/급회전, NPC/Product/Cart 힘, 벽 차폐, Spill Drop, Parent/Child 반응을 검사한다.
- 실제 렌더 `.godot/p8_spray.png`에서 소화기/분사 cone/주황 불/잔량 표시를 확인했다. 이것은 사용자 손맛 수동 검증을 대체하지 않는다.
- 최종 동일 형상 상품의 40 tick 분사 비교: 1kg 이동 3.129m, 8kg 이동 0.00231m. 취객 외력 분리 검사에서는 0.232m 이동했다. 고정 위치 결과를 보장하는 밸런스 수치가 아니라 바닥 마찰/접촉을 포함한 이번 실행 측정이며, 무거운 상품은 거의 움직이지 않는 설정이다.
- 전체 회귀와 Main까지 완료했다. 로그는 `.godot`의 로컬 산출물이며 Git에 추가하지 않는다.

### Prompt 8 최종 검증 결과

**기존 697개 + 신규 59개 = 총 756개 통과.** 최종 전체 회귀 실행에서 실패/재실행 없음. 앞서 기록한 신규 개발 중 실패를 수정한 뒤 순차 실행한 결과다.

| Prompt | 통과 |
| --- | ---: |
| 0 / 1 / 1.1 | 22 / 48 / 40 |
| 2 / 2.1 | 41 / 28 |
| 3 / 3.1 | 32 / 29 |
| 4 | 54 |
| 5 / 5.1 / 5.2 | 33 / 36 / 57 |
| 6 / 6.1 / 6.2 | 40 / 35 / 48 |
| 7 / 7.1 / 7.2 / 7.3 | 55 / 57 / 26 / 16 |
| 8 | 59 |

- 최종 `.godot/p8_final.log` 및 `.godot/p8_regression_<번호>.log` 전부 종료 0, `FAIL:`/`SCRIPT ERROR`/`ERROR:` 0건. 입력 검사는 창 모드 `--fixed-fps 60` 순차 실행했다.
- `.godot/p8_main.log`: Main headless 7200 tick / 120초 시뮬레이션, 종료 0, 오류 없음. 배송 6개 도착 및 Left Behind 6개 출발 로그 확인.
- 재실행 명령: `& 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe' --path . --fixed-fps 60 --script res://tests/prompt8_smoke.gd --quit-after 16000`. 기존 검사도 같은 방식으로 번호를 바꿔 실행한다. Main은 `--headless --path . --fixed-fps 60 --quit-after 7200`.
- `git diff --check` 통과. tracked 수정 7개 / 신규 15개(UID 포함), 모두 uncommitted. commit/amend/reset/push는 하지 않았다. Git의 global ignore 파일 접근 경고와 LF→CRLF 안내는 Godot 실행 오류와 별개다.

### 수동 확인 / Known Issues / 다음 작업

1. F5 → 3종 상품 진열 → P. 첫 Pickup 후 불이 한 번 생기고 손님이 잠시 놀란 뒤 계산으로 오는지 확인한다. 품절/입구 막힘/최대 손님 수에서는 생성 또는 사고가 없을 수 있다.
2. 불을 방치하여 크기/상품 노출/제한 확산과 LOSS를 확인한다. 같은 상품 가격이 중복 증가하면 안 된다. 실제 상품이 Shelf에서 사라져 Stock도 줄어야 한다.
3. 빨간 소화기를 좌클릭으로 집고 F로 진압한다. 벽 뒤는 진압되지 않아야 한다. 잔량 소진 후 효과 중단, 빈 통 Drop/Charge Throw, 급회전 Hold를 확인한다.
4. Can/Watermelon/Appliance, Drunk/일반 손님, 빈 Cart에 분사해 질량별 반응을 비교한다. 강한 공격이나 전용 Cart Rocket은 없다.
5. O로 Spill, K 취객, L 가족과 함께 P 화재를 만들고 계산·배송·청소를 병행한다. 소화기 보유 중 넘어지면 Backward Fall+Drop+분사 중단, 기상 후 회수 가능, 화재는 계속 유지되는지 확인한다.
6. 수동 검증 대기: 분사 조준과 원뿔 가독성, 제한 용량의 여유, 불 성장/확산 속도, 여러 손님이 막힌 공간에서의 Panic 이동은 실제 플레이로 조절할 수 있다. NPC는 짧은 밀림만 사용하며 완전한 우회 AI가 없어 불에서 항상 완벽히 탈출한다고 보장하지 않는다.

의도적으로 유지한 최종 점검 항목: **NPC Knockdown Mesh / upright Collider mismatch**(Final Polish), **Cart Contact Repeated Damage**(전체 전투 이후 Final Gameplay/Physics). 이번 작업에서 수정하지 않았다.
소화기 refill, Fire/Water 자동 상호작용, Player Health, Electrical Hazard, Cart Rocket, Thief, Tourist Bus, 무기 진행/보스/멀티플레이/정산은 미구현이다. 수동 테스트가 정상이라면 Prompt 9 Thief + Chase + Stolen Goods에 기존 Customer/Basket/외력 구조를 재사용할 준비가 된 상태이며 Thief 코드는 추가하지 않았다.

## Prompt 7.3 — First-person Backward Fall Rework (구현·자동 검사 완료, 수동 손맛 확인 대기)

2026-09-30. 사용자 수동 테스트에서 7.2 기능은 정상이지만 옆으로 쓰러지는 방향이 의도와 달랐다. `KnockdownState._player_pose()`의 주 회전을 local Z Roll에서 **local X Pitch +75°**로 바꿨다. 이동 방향에 따른 좌우 `_fall_side` 선택은 제거했다. 기존 dirty 상태(tracked 수정 15 / untracked 21)를 보존하고 추가 작업했다. 아래 이전 절은 당시 기록이며 현재 Player 연출은 이 절을 우선한다.

### Camera Pose / Direction / Look

- FALLING: 0.2초 smoothstep 보간, 높이 최대 1.1m 하강 + Pitch 75° 증가. 기본 Roll 0°. DOWN 0.8초 동안 유지. STANDING_UP 0.4초에 높이와 visual offset을 원래 값으로 복구한다.
- 부호 검증: 실제 Camera `-global_basis.z`의 위쪽 성분이 0.9를 넘고, 전방 ray가 테스트용 천장에 맞는지 검사했다. `.godot/p73_backward_down.png` 실제 렌더에서 천장과 보를 위로 바라보고 화면이 옆으로 눕지 않는 것을 확인했다. 천장/보는 검사 씬에만 추가한 fixture이며 Mart에 새 에셋/구조를 넣지 않았다.
- Player 몸 yaw / Head mouse pitch는 그대로 두고 자식 Camera에 독립적인 visual Pitch/Roll을 적용한다. 현재 Look을 초기화하거나 덮어쓰지 않으며, 기상 후 마지막 Look 방향을 유지한다. 약간의 마우스 입력으로 누운 offset이 사라지지 않는다.
- A/D 이동으로 들어와도 동일 Backward pose다. 기존 수평 속도 방향의 slip boost 1.2m/s, 최대 수평 속도 6.5m/s, 감속 5m/s²는 그대로여서 발은 진행 방향으로 짧게 미끄러진다. 새 힘/이동 시스템을 추가하지 않았다.
- 기존 바닥 ray / floor margin 0.18m / upright capsule 중심선 수직 하강을 재사용한다. 기본 Eye 1.6m → 약 0.5m. 카메라를 옆/뒤로 밀어 넣지 않으며 Player collider와 NPC 표현/AI/Collider도 변경하지 않았다.

### 조절 값

| 변수 | 기본값 |
| --- | ---: |
| fall_camera_pitch_degrees | 75° (신규, 뒤로 젖히는 양의 X 회전) |
| fall_camera_roll_degrees | 0° (이전 75°) |
| fall_camera_drop | 1.1m |
| fall_camera_floor_margin | 0.18m |
| fall_down_time / knockdown_duration / stand_up_time | 0.2 / 0.8 / 0.4초 |
| slip_speed_boost / max_slip_speed / down_braking | 기존 1.2 / 6.5 / 5 |
| slip_immunity_time | 기존 1.3초 |

### 변경 파일 / 검사 계약

- `scripts/interaction/knockdown_state.gd`: Player camera Pitch 추가, 큰 Roll 기본값/좌우 선택 제거. 그 외 NPC/물리/Drop 경로는 그대로.
- `tests/prompt7_3_smoke.gd`와 UID: 정면·좌우 실제 Spill 진입, 방향/천장 ray/렌더, 낮은 시점, DOWN pose, Look/복구/반복 검사 16개.
- `tests/prompt7_1_smoke.gd`: 기존 시각 회전 검사의 축을 Pitch로 변경하고 복구 때 모든 visual 회전이 0인지 확인한다. 기존 57개 유지.
- `tests/prompt7_2_smoke.gd`: 사용자 요구로 폐기한 75° Side Roll/좌우 방향 assertion을 75° backward Pitch/Side Roll 없음으로 대체했다. 65° 이상, 높이, 보간, Look 독립, 반복 복구, Wall/Floor 안전의 동일 기준과 기존 26개 검사를 유지한다. 이전 렌더를 덮어쓰지 않도록 새 이미지 경로를 사용한다. 통과를 위해 threshold를 낮추지 않았다.
- `README.md`, 이 문서: 현재 표현/검사/수동 확인 갱신. Agent/Skill이나 다른 gameplay 코드는 변경하지 않았다.
- 신규 검사 `.godot/p73_new.log`: 16개 통과, 종료 0. 전체 회귀 결과는 아래 최종 검증 기록을 참고한다. 실제 렌더 방향은 확인했으나 사용자 수동 손맛을 대신 검증했다고 주장하지 않는다.

### Prompt 7.3 최종 자동 검사 결과

**기존 681개 + 신규 16개 = 총 697개 통과.** 이번 실행에서 검사 실패/재실행 없음. 모든 창 테스트는 `--fixed-fps 60`으로 순차 실행했다.

| Prompt | 통과 |
| --- | ---: |
| 0 / 1 / 1.1 | 22 / 48 / 40 |
| 2 / 2.1 | 41 / 28 |
| 3 / 3.1 | 32 / 29 |
| 4 | 54 |
| 5 / 5.1 / 5.2 | 33 / 36 / 57 |
| 6 / 6.1 / 6.2 | 40 / 35 / 48 |
| 7 / 7.1 / 7.2 / 7.3 | 55 / 57 / 26 / 16 |

- 기존 회귀 로그 `.godot/p73_regression_<번호>.log`(소수점 대신 `_`), 신규 `.godot/p73_new.log`: 전부 종료 코드 0, `ERROR:`/`SCRIPT ERROR`/`FAIL:` 없음.
- 임포트 `.godot/p73_import.log` 및 Main 120초 시뮬레이션 `.godot/p73_main.log`도 종료 0/오류 없음. 기존 배송 도착/출발까지 확인했다.
- 명령 예: `& 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe' --path . --fixed-fps 60 --script res://tests/prompt7_3_smoke.gd --quit-after 3000`.
- 이전 Prompt의 실패/재검사 기록은 과거 이력으로 그대로 보존한다. 현재 각종 physics/NPC 검사를 새로 실행한 결과다.
- `git diff --check` 통과. 이전 변경을 포함한 전체 working tree는 tracked 수정 15 / untracked 23개. 이번 신규 파일은 7.3 검사와 UID이며 자동 commit/amend/reset/push는 하지 않았다.

### 수동 검증 / Deferred Final Checks

1. F5 → 상품 진열 → O로 사고 손님/Spill 생성. 정면 이동으로 중앙 진입: 발은 짧게 미끄러지고 시점은 낮아지며 뒤로 젖혀져 위쪽을 봐야 한다.
2. A/D 진입에서도 같은 Backward pose인지 확인한다. 큰 좌우 Roll이 발생하면 안 된다.
3. DOWN 중 둘러보기, 기상 후 마지막 Look 유지, 반복 넘어짐 후 잔여 offset 없음 확인. 극단적인 기존 Look pitch와 visual pitch가 합쳐지는 상황의 가독성도 수동 비교한다.
4. Shelf/Wall/좁은 통로에서 바닥·벽 관통 없이 기상하는지 확인한다. 상품/Child/Cart 보유 중에는 기존 Drop/Release/Charge Cancel이 발생해야 한다.

다음 항목은 **의도적으로 수정하지 않았으며 전체 기능 구현 이후 반드시 재검토**한다:

- **NPC Knockdown Mesh / Collider mismatch:** NPC는 Mesh만 눕고 collider는 upright. Final Physics/Polish TODO.
- **Cart Contact Repeated Damage:** 밀착 반복 피해. 전투 완성 후 Final Gameplay/Physics TODO.

수동 테스트가 정상이면 Prompt 8 Dangerous Customer + Fire + Fire Extinguisher를 진행할 준비가 되어 있다. 이번에 Fire나 새 Gameplay 콘텐츠는 구현하지 않는다. 변경은 uncommitted로 유지하며 commit/amend/reset/push하지 않는다.

## Prompt 7.2 — First-person Fall Presentation Polish (구현·자동 검사 완료, 수동 손맛 확인 대기)

2026-09-30 작업. 사용자 수동 확인으로 Prompt 7.1 Knockdown과 NPC 표현은 정상이나 Player의 0.65m 하강/15° Roll은 앉았다 일어나는 느낌이었다. Player 카메라 표현만 강화했다. 기존 uncommitted 변경(tracked 15 / untracked 19)을 보존했다. 아래의 이전 Prompt 기록은 당시 동작이며 현재 카메라 값은 이 절을 우선한다.

### Player Camera Pose / Look

- 공통 `KnockdownState`의 **Player 분기만** 수정. Head는 높이와 기존 mouse pitch를 담당하고 자식 `Head/Camera3D`에는 넘어짐 local Roll만 적용한다. Player yaw와 mouse pitch를 덮어쓰지 않는다. 노드 경로/씬 구조를 바꾸지 않아 기존 Interaction 참조도 그대로다. 추가 강제 pitch 연출은 사용하지 않는다.
- FALLING 0.2초: smoothstep 보간으로 Head를 최대 1.1m 낮추고 Camera를 75° 눕힌다. 기본 Eye 1.6m → 바닥 위 약 0.5m. DOWN 0.8초: 누운 높이/Roll 유지. STANDING_UP 0.4초: 같은 곡선으로 원래 높이/Roll 복구. 기존 기상 후 면역 1.3초 유지.
- 진입 방향과 Player right 벡터 내적이 ±0.2m/s를 넘으면 해당 옆 방향으로 눕는다. 애매한 전진/정지 방향은 일정한 기본 방향으로 눕는다. 방향은 넘어짐 시작 때 한 번 정하며 마우스를 움직였다고 좌우가 뒤집히지 않는다.
- 카메라는 옆/앞으로 이동시키지 않고 upright capsule의 중심선에서 수직으로만 낮춘다. 따라서 근처 벽 방향으로 카메라를 밀어 넣지 않는다. near plane은 기존 0.05m, Player 반경 0.35m 유지.
- 정상 Eye 위치에서 바닥 방향 ray(자신 제외)로 확인해 표면 위 최소 `fall_camera_floor_margin=0.18m`를 확보한다. 하강값을 과도하게 올려도 Player 발 기준 margin으로도 제한한다. mouse pitch와 관계없이 하강은 upright body 좌표에서 적용한다. 복잡한 전역 Camera Collision 시스템은 추가하지 않았다.
- 복구 시 Head 높이 및 Camera local 회전을 저장한 기본값으로 돌린다. 사용자가 넘어져 있는 동안 변경한 look pitch/yaw는 유지한다. 반복 넘어짐에서 offset을 누적하지 않는다.

### 조절 값 / 범위

`KnockdownState` 런타임 Component의 Remote Inspector 또는 스크립트 기본값:

| 변수 | 기본값 |
| --- | ---: |
| fall_camera_drop | 1.1m |
| fall_camera_roll_degrees | 75° |
| fall_camera_floor_margin | 0.18m (최소 안전 제한 0.1m) |
| fall_down_time | 0.2초 |
| knockdown_duration | 0.8초 |
| stand_up_time | 0.4초 |
| slip_immunity_time | 기존 1.3초 |

기존 `camera_drop`/`camera_roll_degrees`는 명확한 Player 전용 이름으로 변경했다. NPC tilt/AI pause/Collider, Spill 조건, Held Drop/Cart Release/Charge Cancel, Product/Cart Wet Physics, Mop Cleaning은 수정하지 않았다. Player 몸과 Capsule도 upright를 유지하여 floor detection과 이동/상호작용 복구를 보존한다.

### 파일 / 검사

- `scripts/interaction/knockdown_state.gd`: Player 전용 보간/바닥 여유/독립 Camera Roll.
- `tests/prompt7_2_smoke.gd` 및 UID: 실제 Spill에서 강한 하강·Roll, DOWN 유지, mouse pitch/yaw 독립, 보간, 좌우 방향, 반복 복구, 과도한 하강 설정 제한, 벽 근처 안전 검사.
- `tests/prompt7_1_smoke.gd`: 카메라 Roll의 소유자가 Head에서 Camera로 분리되어 시각적 Roll/복구 assertion 2개의 참조만 Camera로 변경했다. 기존 57개 계약과 threshold는 유지한다. 나머지 기존 테스트는 수정하지 않는다.
- `README.md`: 새 Player 표현 및 검사 명령. Agent/Skill은 변경하지 않았다.
- 신규 검사 `.godot/p72_new.log`: 26개 통과/종료 0. `.godot/p72_down.png` 렌더에서 낮은 시점과 약 75°의 측면 자세를 확인했다. 실제 사용자 조작감/멀미 여부는 수동 확인 대기다.

### Prompt 7.2 최종 검증 결과

**기존 655개 + 신규 26개 = 681개 통과.** 모든 창 검사는 순차 실행했으며 `--fixed-fps 60` 사용. 최종 통과 로그에서 `ERROR:`/`SCRIPT ERROR`/`FAIL:` 없음.

| Prompt | 통과 |
| --- | ---: |
| 0 / 1 / 1.1 | 22 / 48 / 40 |
| 2 / 2.1 | 41 / 28 |
| 3 / 3.1 | 32 / 29 |
| 4 | 54 |
| 5 / 5.1 / 5.2 | 33 / 36 / 57 |
| 6 / 6.1 / 6.2 | 40 / 35 / 48 |
| 7 / 7.1 / 7.2 | 55 / 57 / 26 |

- 기존 검사의 통과 로그: `.godot/p72_regression_<번호>.log` (소수점은 `_`). **7.1의 최종 통과 로그는 `.godot/p72_isolated_7_1.log`**. 신규 `.godot/p72_new.log`. 각 종료 코드 0.
- 임포트 `.godot/p72_import.log`, Main 120초 시뮬레이션 `.godot/p72_main.log` 모두 종료 0/오류 없음. Main에서 배송 도착/출발까지 확인했다.
- 실패 이력: 최초 전체 실행의 `.godot/p72_regression_7_1.log`는 PAY ray와 그에 따른 판매 확인 2개 실패(55개 통과). 해당 시점의 포커스/충돌 대상 기록이 없어 원인을 단정하지 않는다.
- 조사: `.godot/p72_pay_probe.gd/.log`로 원래 7.1을 상속하고 동일 assertion을 실행하면서 focus, Head/Camera transform, 실제 ray collider를 추가 기록했다. Scan/Pay 모두 mouse capture=2, operator=true, 실제 Scanner/Payment collider에 명중했고 Player Knockdown은 UPRIGHT, Head 높이는 1.6m, 카메라 위치는 원점이었다. 잔여 Fall offset은 없었다. 진단 실행 57개 통과/종료 0. 게임 코드나 검사 기준을 더 바꾸지 않은 원래 검사 단독 실행도 57개 통과했다. 실패를 삭제하거나 최초부터 모두 통과했다고 보고하지 않는다.
- 기존 카트/상품/진열/계산/취객/미아/가족 퇴장/Spill/Mop 회귀도 통과했다. 카메라 연출 외의 추가 gameplay 수정은 없었다.
- 실행 예: `& 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe' --path . --fixed-fps 60 --script res://tests/prompt7_2_smoke.gd --quit-after 3000`.
- `git diff --check` 통과. 전체 working tree는 이전 Prompt 변경을 포함해 tracked 수정 15 / untracked 21개. 이번 신규는 Prompt 7.2 검사와 UID이며 commit/amend/reset/push하지 않았다.

### 수동 확인 / Deferred Final Checks

1. F5, 상품 진열 후 O로 사고 손님/Spill 생성. 중앙을 빠르게 지나 누운 화면 → 약 0.8초 유지 → 부드러운 기상을 확인한다.
2. DOWN 중 마우스를 위아래/좌우로 움직여도 화면이 갑자기 upright가 되지 않고 바닥 내부가 보이지 않는지 확인한다.
3. Shelf/Wall 근처에서도 반복한다. 넘어짐은 시각 효과이므로 몸의 벽 충돌은 그대로여야 한다.
4. 상품/미아 Carry 및 Cart Grab 상태에서 각각 Fall → Drop/Release/Charge 취소 → 기상 후 재Grab을 확인한다.
5. 면역 뒤 다시 넘어져도 높이/Roll이 쌓이지 않는지 확인한다. 75°가 실제 플레이에서 과하면 Inspector로 줄여 비교한다.

**전체 기능 구현 이후 반드시 재검토할 항목:**

- **NPC Knockdown Mesh ↔ Collider mismatch:** 현재 Mesh만 약 80° 눕고 실제 Collider는 upright다. 이번에는 의도적으로 유지했다. Final Physics/Polish에서 전용 shape, 회전/전환, ragdoll 또는 현 방식 유지 중 플레이 테스트로 결정한다.
- **Cart Contact Repeated Damage:** 밀착해 비빌 때 반복 피해가 발생하는 현상을 의도적으로 유지했다. 전체 전투 구현 후 Final Gameplay/Physics 점검에서 재평가한다.

수동 확인이 정상이라면 Prompt 8 Dangerous Customer + Fire + Fire Extinguisher로 진행할 준비가 되어 있다. 이번에 Fire나 새로운 gameplay 시스템을 구현하지 않았다. 변경은 uncommitted로 유지한다.

## Prompt 7.1 — Character Slip Knockdown + Recovery (구현·자동 검사 완료, 수동 조작감 확인 대기)

Prompt 7의 캐릭터 관성만으로 약했던 피드백을 명확한 넘어짐/기상으로 확장했다. 이전 Prompt 7의 tracked 수정 11개 / untracked 15개를 그대로 보존하고 그 위에 작업했다. 상품/카트 wet physics와 카트 밀착 반복 Damage는 수정하지 않았다. 새로운 고객 종류, 화재, 무기, 체력, ragdoll은 추가하지 않았다.

### 공통 Knockdown 구조 / Trigger

- `scripts/interaction/knockdown_state.gd`: 작은 Character 전용 Node. 각 Player / BasicCustomer / CarryableCharacter의 `_ready()`에서 `Knockdown` 자식으로 연결한다. Basic에서 Accident/LostParent, Carryable에서 Drunk/LostChild로 재사용한다. 상품/Cart에는 이 Component를 붙이지 않는다.
- 상태: UPRIGHT → FALLING → DOWN → STANDING_UP → IMMUNE → UPRIGHT. 한 캐릭터에 하나만 존재하고 active/immunity 중 다시 시작할 수 없다. `try_start(direction)`는 공통 중단 시작점이며 현재 실제 gameplay 호출자는 Spill 판정뿐이다. 미래 전투를 구현한 것은 아니다.
- 각 Character가 정상 이동/AI보다 먼저 `tick(delta)`를 호출한다. 기존 SlipState의 현재 영역 weak reference를 읽고 **바닥 접촉 + 활성화된 Spill Core 내부 + 충분한 수평 속도**를 만족하면 시작한다. 무작위 확률은 없다.
- Spill `core_ratio=0.7`: 기본 반경 1.5m의 안쪽 1.05m. 청소로 줄어드는 실제 반경과 함께 줄어든다. Body 가장자리가 아닌 중심의 수평 위치를 비교한다. `activation_delay=0.3초` 후부터 넘어짐 판정이 켜지며, 기존 저마찰 modifier는 즉시 적용한다.
- Carry 중 Character, 공중 Character, Cart 위에 지지된 CarryableCharacter는 별도 Spill Fall을 시작하지 않는다. 여러 Spill에서도 이미 발생한 넘어짐을 중첩하지 않는다. Spill 삭제 시 신규 Trigger는 즉시 없어지지만 이미 시작한 짧은 기상은 끝까지 진행한다.

### Player / Held 대상

- 넘어짐 시작 신호에서 기존 `Interaction.drop_held()`를 호출한다. Product/Character/Cart 모두 기존 소유권·충돌 예외 해제 경로를 사용하고 Charge도 취소한다. 강제 Drop이므로 미아의 명시적 Drop 인계 콜백을 실행하지 않는다.
- Fall 중 WASD/Jump/Grab/Throw/계산 입력은 제한하지만 mouse look/Esc는 유지한다. 기존 Head의 Y와 roll만 수정하여 사용자가 보는 pitch/yaw를 덮어쓰지 않는다. 약 0.65m 낮아지고 roll 15° 뒤 원래 높이/roll로 돌아온다.
- 진행 방향 속도 +1.2m/s(수평 상한 6.5m/s), 이후 5m/s²로 짧게 감속한다. 중력과 CharacterBody move_and_slide는 계속 사용한다. Collider를 눕히거나 Transform을 순간이동시키지 않아 Wall 충돌이 유지된다.
- 총 Fall/Down/Stand 약 1.4초, 이어서 1.3초 재넘어짐 면역. 기상이 끝나면 이동과 상호작용은 바로 가능하다. Product/Character를 다시 잡으려면 좌클릭한다.

### NPC / 상태 보존

- NPC의 실제 Capsule은 그대로 두고 Mesh만 약 80° 기울인다. Capsule Mesh의 height/radius로 외형 높이를 낮춰 작은 미아도 바닥 안으로 과도하게 들어가지 않게 한다. 아이콘/Family Symbol은 계속 읽을 수 있다.
- BasicCustomer는 넘어지는 동안 경로 진행·쇼핑 타이머·Queue Patience·Scan wait를 보존하고 AI 이동을 건너뛴다. Rigidbody Character는 중력/접촉을 유지하면서 자율 보행만 쉬고 현재 수평 속도를 감속한다.
- Drunk의 방향 갱신/흔들림/능동 상품 파손은 잠시 쉬며 기상 후 Wander를 재개한다. LostChild Follow/LostParent Exit는 기존 목적지를 그대로 사용한다. Prompt 6.1 가족 충돌 예외는 제거하지 않는다.
- 다운된 일반 손님에게는 Scan/Pay를 진행하지 않는다. 복구 후 기존 Basket·예약·계산 흐름을 그대로 사용한다. 사고 손님은 자기 Spill에서 당황한 뒤 움직이다 넘어질 수 있고, 복구 후 추가 사고 없이 Checkout으로 간다.
- 다운된 CarryableCharacter도 기존 Grab으로 들 수 있다. 들 때 외형을 복구하고 면역 상태로 전환하여 Carry 도중 이중 이동 제어가 생기지 않게 한다. 기존 Drunk 85% / Child 98% 운반 배율과 Character Throw 금지는 유지한다.

### 조절 값 (Knockdown Component Inspector)

| 변수 | 기본값 |
| --- | ---: |
| minimum_fall_speed | Player/Basic/Accident/Child 1.5m/s; Drunk 1.2; Parent 1.3 |
| fall_down_time | 0.2초 |
| knockdown_duration | 0.8초 |
| stand_up_time | 0.4초 |
| slip_immunity_time | 1.3초 |
| slip_speed_boost / max_slip_speed | 1.2 / 6.5m/s |
| down_braking | 5m/s² |
| camera_drop / camera_roll_degrees | 0.65m / 15° |
| npc_tilt_degrees | 80° |
| Spill core_ratio / activation_delay | 0.7 / 0.3초 |

Parent의 기존 보행 속도 1.5m/s에서도 발생하도록 조건을 1.3으로, 취객은 더 쉽게 넘어지도록 1.2로 초기화한다. 런타임 생성 Component는 Remote Inspector 또는 스크립트 기본값에서 조정한다.

### 파일 / 검사

- 추가: `scripts/interaction/knockdown_state.gd`/UID, `tests/prompt7_1_smoke.gd`/UID.
- 수정: `spill_zone.gd` Core/활성화; `player_controller.gd` 카메라·이동; `player_interaction.gd` 넘어짐 중 입력 차단; `carryable_character.gd` 공통 물리 중단; `basic_customer.gd`, `drunk_customer.gd`, `lost_child.gd`, `lost_parent.gd`, `accident_customer.gd`의 AI/외형 일시 정지; `checkout.gd` 다운된 Player/고객 처리 제한.
- 회귀 보존 수정: `grabbable_body.gd`에서 Cart Bomb 상품의 실제 이동 속도 기록을 보정했다. 아래 진단 근거를 참고한다. 상품 물리 힘/마찰/가격/피해 공식과 Cart 본체 반복 피해는 바꾸지 않았다.
- `tests/prompt7_smoke.gd`: 기존 저마찰/관성/밀침 수치만 분리해 검사하는 fixture Spill에 활성화 지연 60초를 지정했다. 기존 55개 assertion은 유지한다. 실제 사고 손님 시나리오는 기본 Spill로 검사한다. 신규 7.1은 기본 0.3초 활성화와 실제 넘어짐을 검사한다. 다른 기존 테스트는 변경하지 않는다.
- 초기 `.godot/p71_first.log`: 기본 신규 흐름 오류 없이 통과. 이후 Wall 충돌, Queue/Patience 중단, 실제 Spill 위의 가족 퇴장 검사를 추가했다. 최종 전체 결과는 아래에 기록한다.
- 회귀 `.godot/p71_final_prompt2.log`(고정 간격), `p71_verified_prompt2.log`(기존 일반 실행)에서 Cart Bomb의 차체 타격/적재물 이탈은 통과했지만 개별 상품 피해는 0건이었다. 단순 시간 간격 문제로 단정하지 않고 `.godot/p71_bomb_probe.gd/.log`로 접촉 순서와 실제 속도를 기록했다.
- 진단에서 상품이 약 5m/s로 타깃 앞을 통과하는데 `_incoming_velocity`는 약 0.0008m/s인 사례를 확인했다. 기존 코드는 **접촉 0개일 때만** 속도를 기록하므로 계속 바구니/다른 적재물과 접촉 중인 상품은 Launch 전 정지 속도를 보존했다. 진단 실행에서는 일부 상품이 접촉에서 떨어져 기록이 갱신되어 3건 타격도 발생했다. 해당 진단 자체는 다른 적재 카트 손잡이 선택 1건과 그에 따른 Full Launch 1건이 실패했으므로 전체 통과 로그로 사용하지 않는다.
- 최소 수정: Cart source 및 다른 Grabbable과의 기존 무시 대상 내부 접촉 중에도 최신 물리 속도/최근 3 tick을 기록한다. 실제 외부 충돌 때는 기존 기록을 유지해 CCD 속도 손실을 피한다. 일반 Throw의 접촉 규칙, 첫 외부 충돌 1회 소모, 피해 공식/상한은 유지한다. 오래된 Launch 최고 속도를 사용하거나 피해 임계치를 낮추지 않았다. 기존 Prompt 2 assertion/fixture는 변경하지 않았다.
- 실제 렌더 `.godot/p71_player_down.png`에서 낮아진 시점과 약 15° 기울기를, `p71_npc_down.png`에서 약 80° 누운 NPC 외형을 확인했다. 수동 조작감 테스트를 수행했다고 주장하지 않는다.

### 최종 자동 검사 결과 (2026-09-29)

기존 598개 + 신규 57개 = **655개 통과**. 아래는 각 검사의 최종 통과 로그이며, 최초 실행부터 모두 통과했다는 뜻은 아니다. 실패/진단 로그도 `.godot`에 보존했다. 입력 검사는 실제 창에서 순차 실행했고, 3.1/7/7.1 최종 검사는 `--fixed-fps 60`을 사용했다.

| Prompt | 통과 | `.godot/` 최종 로그 |
| --- | ---: | --- |
| 0 | 22 | p71_final_prompt0.log |
| 1 | 48 | p71_complete_prompt1.log |
| 1.1 | 40 | p71_complete_prompt1_1.log |
| 2 | 41 | p71_complete_prompt2.log |
| 2.1 | 28 | p71_complete_prompt2_1.log |
| 3 | 32 | p71_verified_prompt3.log |
| 3.1 | 29 | p71_isolated_prompt3_1.log |
| 4 | 54 | p71_verified_prompt4.log |
| 5 | 33 | p71_verified_prompt5.log |
| 5.1 | 36 | p71_verified_prompt5_1.log |
| 5.2 | 57 | p71_verified_prompt5_2.log |
| 6 | 40 | p71_verified_prompt6.log |
| 6.1 | 35 | p71_verified_prompt6_1.log |
| 6.2 | 48 | p71_last_prompt6_2.log |
| 7 | 55 | p71_isolated_prompt7.log |
| 7.1 | 57 | p71_last_prompt7_1.log |

- 최종 위 로그에서 `ERROR:` / `SCRIPT ERROR` / `FAIL:` 없음. 임포트 `p71_complete_import.log` 및 Main 120초 시뮬레이션 `p71_complete_main.log`도 종료 코드 0, 오류 없음. Main에서는 배송 도착/출발까지 진행했다.
- Cart Bomb 회귀 수정 뒤 기존 Prompt 1/1.1/2/2.1, 3.1, 6.2, 7, 7.1을 재검사했다. Prompt 2에서는 적재 5개, 이탈 2개, 개별 상품 타격 3회, 차체 타격 1회를 기록했다.
- 추가 실행 `p71_complete_prompt3_1.log`에서 적재 카트 회전/Grab 관련 6개 실패가 있었다. 진단 `p71_control_probe.log`는 창 `FOCUS EXIT`, mouse capture 0, Grab 해제, fall_count 0을 실제 기록했다. 진단 실행의 총 10개 실패 중 앞부분 회전 산포까지 모두 포커스 탓이라고 단정하지 않는다. 게임 제어/회귀 assertion은 변경하지 않고 단독 실행 `p71_isolated_prompt3_1.log`에서 29개 통과를 확인했다.
- `p71_last_prompt7.log`는 Scan/Pay 조준 실패 3개와 그에 따른 판매/퇴장 실패 2개가 있었다. 해당 실행에는 포커스 계측이 없어 포커스 문제라고 확정하지 않는다. `aimed_action()`의 마우스 캡처/조준 조건과 실제 GUI 의존성을 확인하고, 코드/검사 조건을 바꾸지 않은 단독 실행 `p71_isolated_prompt7.log`에서 55개 통과했다. 입력 검사 중 Alt+Tab이나 실제 마우스 조작을 섞지 않는다.
- 재실행 명령 예: `& 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe' --path . --fixed-fps 60 --script res://tests/prompt7_1_smoke.gd --quit-after 16000`. Headless는 임포트/Main에 사용하며 실제 입력 검사를 대체하지 않는다.
- `git diff --check` 통과. 현재 전체 작업 트리는 이전 Prompt 7 변경을 포함해 tracked 수정 15개 / untracked 19개이며 commit/amend/reset/push하지 않았다. 이 중 이번 신규 파일은 KnockdownState 및 Prompt 7.1 검사와 각각의 UID다. 기존 Prompt 7 파일 일부에도 통합 수정이 들어갔다.

### 수동 확인 / Known Issues / 다음 단계

1. 상품을 진열하고 O로 사고 손님 생성. Spill 가장자리를 느리게 스치기와 중앙을 빠르게 걷기를 비교한다.
2. 중앙 진입 시 짧은 미끄러짐·낮은 카메라·기울기·이동/점프 제한과 mouse look 유지를 확인한다. 약 1.4초 후 복귀, 1.3초 면역 중 빠져나갈 수 있어야 한다.
3. Product Charge / Cart Grab / L 미아 Carry 각각에서 넘어져 Drop·Release·Charge 취소가 되는지 확인한다. 기상 후 다시 잡고 업무를 계속한다.
4. K 취객의 Fall/기상/Wander, 일반 손님의 쇼핑/Queue 복구, 재회 가족의 Fall 후 Follow/Exit를 확인한다.
5. Mop을 들고 제자리에 서서 머리를 움직여 청소한다. Spill 삭제 뒤 같은 바닥에서 넘어지지 않는지 확인한다. Product/Cart는 계속 slide-only다.

- **Cart Contact Repeated Damage 유지.** 이번에도 수정하지 않았다.
- NPC는 시각적 넘어짐으로, 실제 upright Capsule은 유지된다. 외형과 피격/접촉 공간이 완전히 일치하는 ragdoll이 아니다. 통로를 잠깐 막을 수 있으며 기존 실제 장애물에 의한 경로 정체는 남는다.
- 카메라 높이·roll·넘어짐 속도와 기간은 실제 사용자 손맛 확인이 필요하다. 입력 검사는 실제 창에서 순차 실행하며, Prompt 3.1의 기존 시간 간격 민감성 때문에 해당 검사는 `--fixed-fps 60`을 사용한다. 신규 7.1도 같은 고정 간격으로 상태 기간을 검사한다.
- 다음 Prompt 8에서는 기존 고객/물리 도구/환경 영역 구조로 Dangerous Customer + Fire + Fire Extinguisher를 확장할 준비만 되어 있다. 이번에 화재·새 특수 손님·체력·전투·ragdoll을 추가하지 않았다.

## Prompt 7 — Accident Customer / Spill / Slippery Floor / Mop (구현·자동 검증 완료)

현재 구현은 아래와 같다. 이전 절은 각 Prompt 당시의 이력이며, 새 기본 동작은 이 절을 우선한다. 작업 시작 시 Git은 clean이었다. Commit/amend/reset/push는 하지 않으며 사용자가 수동 확인 후 commit한다. Agent/Skill 지침은 그대로 유지했다.

### 구조와 실제 플레이 흐름

- `AccidentCustomer extends BasicCustomer`: 기존 Purchase List / Shopping Points / 실제 Pickup / Basket / Queue / Scan / Pay / Patience / Exit를 상속한다. 첫 상품 종류의 SHOP 완료 후 바닥에 Spill을 한 번 만들고 `:O !` 표정으로 0.8초 당황한 뒤 계속 진행한다. 상품은 여전히 NPC에 붙이지 않는다. `accident_triggered`로 반복 사고를 막는다.
- `AccidentManager`: Mart의 `Accidents` 노드. 개발용 **O / debug_spawn_accident**로 생성하며 동시에 최대 2명. 일반 Customers의 최대 인원 및 입구 겹침 검사도 그대로 적용한다. 별도 확률/Event Director는 없다. 먼저 재고를 진열해야 실제 쇼핑·사고가 발생한다. 재고가 없거나 Pickup 전에 상품을 빼앗으면 기존 품절 퇴장이므로 Spill도 생기지 않을 수 있다.
- `CustomerManager.spawn_customer()`에 선택적 PackedScene 인자만 추가했다. 일반 생성 경로의 예약/가격/금전 처리는 바꾸지 않았다. 사고 이후 Checkout 검사는 실제 Scan/Pay 입력으로 확인한다.
- `SpillZone`: 사고 위치 아래 StaticBody 바닥에 ray를 쏘고 위쪽 면을 확인한 뒤 생성한다. 파란 반투명 원판 Mesh와 바닥 접촉용 얇은 Area3D를 사용한다. 고체 충돌체/액체 시뮬레이션은 없고 자동 소멸하지 않는다. 물리 대상은 layer 1, Spill 감지는 layer 16, Mop 감지 mask 16이다.
- `SlipState`: 진입한 Body에 하나만 붙는 공통 상태. Spill weak reference들을 추적하며 가장 강한 효과만 사용한다. 겹친 Spill의 배율을 곱하지 않는다. 하나에서 나와도 다른 영역 안이면 유지하고, 마지막 영역 이탈/청소/삭제 시 원상복구한다.
- RigidBody에는 기존 PhysicsMaterial을 복제해 개별 마찰과 linear_damp만 낮춘다. 공유 리소스를 수정하지 않고 원래 material 참조 및 damping을 복구한다. Carry 중 상품/Character는 modifier를 잠시 끄므로 Hold 조작감을 훼손하지 않는다. 공중에서는 바닥 Area와 겹치지 않는다.

### 대상별 반응

| 대상 | Spill 위 변경 | 유지하는 것 |
| --- | --- | --- |
| Player | 바닥 위 이동 가속/감속 ×0.3; 이전 방향의 관성 증가 | 최고 속도 5m/s, WASD/Jump/Grab/계산 입력 |
| 상품 | 마찰 최대 0.04, 기존 linear_damp ×0.2 | 실제 RigidBody, price/weight, Throw/충돌 |
| Held Cart | 전진 가속 ×0.85, 제동 ×0.3, 조향 ×0.6, 횡방향 속도 보정 감소 | 마른 바닥의 빠른 제어값, 질량·Launch·Cart Bomb·기존 Damage |
| Free Cart | 구름 저항 ×0.3, 바디 마찰/감쇠 감소 | 실제 물리 이동·적재·탑승 |
| Basic Customer / Parent | 젖은 바닥에서 목표 속도까지 가속 14×0.3 | 쇼핑/가족 상태 흐름과 기존 충돌 규칙 |
| Drunk | 방향 흔들림 ×1.8, 보행 가속 ×0.3 | Carry 85%, 카트 탑승, 파손/Removal |
| Lost Child | 바닥 물리 마찰 및 재회 후 Follow 가속 감소 | Carry 98%, 매칭, Throw 차단, Family Exit |

마른 바닥은 기존 이동 분기를 그대로 실행한다. Spill로 전체 gameplay/input을 잠그는 상태는 없다.
젖은 NPC는 보행과 기존 Cart `_push`를 합친 목표 속도를 한 번 추종한다. 이전 속도에 `_push`를 매 프레임 다시 더해 폭주하지 않도록 했고 반복 밀침의 실제 속도 상한을 검사한다.

### Mop / 청소 / Hold

- Mop은 `GrabbableBody`를 상속한 실제 2kg RigidBody다. 손잡이와 머리에 각각 Box Collision이 있고 머리에 CleaningHead Area가 있다. Mart Backroom 오른쪽 `(7.5, 0.85, -1.5)`에 한 개 배치한다.
- 기존 좌클릭 Grab/Drop, 우클릭 Charge Throw를 그대로 사용한다. `product_type`은 비어 있고 price=0이라 판매 상품이 아니며, Mop 전용 scripted combat damage도 없다. 고체 머리/손잡이는 상품·NPC·카트를 물리적으로 밀 수 있다. 자동 귀환하지 않는다.
- CleaningHead의 **실제 수평 위치 변화 / physics delta**로 속도를 구한다(회전으로 움직인 머리도 포함). 들고 있음 + Spill과 실제 Area 겹침 + 최소 속도 이상일 때만 `clean_rate × delta`를 더한다. 정지/공중/내려놓은 도구는 자동 청소하지 않는다. 순간이동 같은 지나친 속도는 제외한다.
- 진행에 따라 원판과 실제 감지 반경을 함께 줄인다. 완전히 닦으면 `cleaned` 신호를 한 번 보내고 삭제한다. UI 청소 모드/E 원클릭 삭제/별도 Inventory는 없다.
- 긴 Mop에도 Prompt 6.2 Safe Hold를 적용하기 위해 PlayerInteraction의 현재 바디→후보 목표 Sweep을 모든 직접 자식 CollisionShape3D(머리+손잡이)에 적용했다. 기존 단일 Shape 상품/캐릭터는 동일하게 동작한다. Transform 순간이동/World Collision 제거 없이 기존 거리 보정, Grace, Safety Drop을 유지한다.
- 실제 조작은 바닥을 내려다봐 머리를 닿게 하고, 줄어드는 물웅덩이 중앙을 따라 좌우로 문지른다. 걸어가 버리면 머리가 영역을 벗어나 청소가 멈춘다.

### Inspector 기본값 / 통계

| 스크립트 | 변수 | 기본값 |
| --- | --- | ---: |
| AccidentManager | enable_accident_test_spawn / max_accident_customers | true / 2 |
| AccidentManager | spill_radius | 1.5m |
| AccidentCustomer | embarrassment_time | 0.8초 |
| SpillZone | radius / control_multiplier | 1.5m / 0.3 |
| SpillZone | wet_friction / damping_multiplier | 0.04 / 0.2 |
| Mop | weight / carry_radius | 2kg / 0.86m |
| Mop | clean_rate | 0.6/초 |
| Mop | minimum_clean_speed / maximum_clean_speed | 0.3 / 8m/s |
| ShoppingCart | wet_drive_multiplier / wet_steering_multiplier | 0.85 / 0.6 |
| DrunkCustomer | wet_wobble_multiplier | 1.8 |

`AccidentManager.spills_created`는 바닥 Spill 생성 성공 시, `spills_cleaned`는 완전 청소 신호 시 +1. 화면 오른쪽 상단 O 안내 옆에 표시한다. 씬 재시작 시 초기화하며 저장/정산/Spill 자체 금전 손실은 없다. 런타임 생성 노드 설정은 해당 스크립트 기본값 또는 Remote Inspector에서 확인할 수 있다.

### 생성 / 변경 파일

- 새 스크립트: `scripts/interaction/slip_state.gd`, `mop.gd`; `scripts/systems/accident_customer.gd`, `accident_manager.gd`, `spill_zone.gd`.
- 새 씬: `scenes/interactables/accident_customer.tscn`, `spill_zone.tscn`, `mop.tscn`.
- 기존 수정: `player_controller.gd`, `basic_customer.gd`, `drunk_customer.gd`, `lost_child.gd`, `shopping_cart.gd`의 wet 이동 분기; `player_interaction.gd`의 복합 Shape Sweep; `customer_manager.gd`의 생성 씬 선택; `mart_graybox.gd`의 배치; `project.godot`의 O action.
- 검사: `tests/prompt7_smoke.gd` 추가. 기존 Prompt 0~6.2 검사는 최종적으로 변경하지 않았다(3.1 fixture 진단 변경은 원복, 아래 근거). Godot 생성 `.gd.uid`도 함께 보존한다. 조작 안내는 README에 추가했다.

### 검사 이력 / 현재 검증

- 초기 `.godot/p7_first.log`: 동적 Node 호출 결과의 `second` 타입 추론 오류. 명시적 타입으로 수정했다.
- `.godot/p7_second.log`: 동적 Node를 통해 Array[StringName]/Array[RID] 인자를 보낼 때 타입 변환 실패. AccidentManager class_name 및 타입 지정, 명시적 RID 배열로 실제 코드와 검사를 수정했다. 중단 로그를 보존했다.
- `.godot/p7_third.log`: 좌우 보행 검사에서 관성으로 물웅덩이를 벗어나 청소 완료 실패. 청소 조건을 약화하지 않고 축소 영역 중심에서 카메라 yaw로 실제 Mop 머리를 움직이는 동작으로 검사를 수정했다.
- `.godot/p7_fourth.log`: 실제 문지르기 청소 1.65초 통과. 자유롭게 선 Mop이 먼저 넘어져 상품을 빗나가는 충돌 fixture가 실패했다. 해당 검사에서만 회전을 잠그고 실제 머리 접촉을 재현하도록 초기 간격을 좁혔다. gameplay Mop 회전은 그대로 자유다.
- 실제 렌더 캡처에서 새 Spill 통계와 기존 취객 HUD가 겹친 것을 확인해 신규 통계만 오른쪽 상단에 배치했다.
- 첫 회귀 `.godot/final7_prompt3_1.log`: 적재 카트 1초 정지 속도 0.66m/s로 <0.5 기준 실패. 다른 가속/회전/Grab은 통과했다. 진단 `.godot/p7_cart_probe.log`에서 Player/Cart wet=false, 기존 제동 21.43 유지, 제어 입력 0을 확인했다. 별도 진단 실행에서는 0.43으로 통과했지만 정지 중 사용하지 않는 **ObjectD**와 충돌하여 속도가 다시 증가하는 간섭을 기록했다. 첫 실패 순간의 접촉 로그는 없어 그 원인을 동일하다고 단정하지 않는다. 제어 검사만 unused 상품을 경로 밖에 freeze하고 실제 16kg 동적 적재물 B/E·기존 모든 기준은 유지했다. gameplay Cart 제동을 변경하거나 성공할 때까지 반복하지 않았다.
- fixture 분리 후 `.godot/final7_verified_prompt3_1.log`에서도 0.74로 실패하여 단일 원인으로 확정하지 않았다. **마지막 커밋을 `.godot/p7_baseline`에 별도 추출한 수정 전 프로젝트** 역시 동일한 검사에서 0.67로 실패했다(`.godot/p7_baseline_cart.log`). 기존 문서에 기록된 3.1 물리 검사 산포가 재현된 것으로, 원인을 고쳤다고 주장하지 않는다. 불필요한 fixture 변경을 원복하고 기존 검사 계약과 마른 카트 코드는 유지했다. 원본 프로젝트/Git 이력은 건드리지 않았다.
- 비교 조건을 `--fixed-fps 60`으로 통제하자 **수정 전/현재 프로젝트 모두 동일하게 통과**했다(`p7_baseline_fixed_cart.log`, `final7_fixed_prompt3_1.log`). 빈/적재 카트 1초 후 속도는 두 프로젝트에서 각각 정확히 약 0.112/0.103m/s였다. 가속/회전 측정도 동일했다. 기존 3.1 검사는 render/physics 대기 타이밍에 민감하므로 이 검사 재현 시 고정 간격 옵션을 사용한다. 일반 실행의 물리 산포 원인을 완전히 제거한 것은 아니며 기존 검사를 완화하지 않았다.

### 최종 자동 검사 결과

**Prompt 0~7 총 598개 통과(기존 543 + 신규 55), 최종 검사 로그 오류 0건.** 아래 최종 결과와 위 초기 실패 이력을 구분한다. Prompt 3.1 최종 결과는 실제 창의 `--fixed-fps 60` 실행이며 나머지 입력 검사는 기존 실제 창 순차 실행이다. 자동 검사로 사람의 조작감 평가를 대신하지 않는다.

| Prompt | 통과 |
| --- | ---: |
| 0 | 22 |
| 1 / 1.1 | 48 / 40 |
| 2 / 2.1 | 41 / 28 |
| 3 / 3.1 | 32 / 29 |
| 4 | 54 |
| 5 / 5.1 / 5.2 | 33 / 36 / 57 |
| 6 / 6.1 / 6.2 | 40 / 35 / 48 |
| 7 | 55 |

- 최종 로그: `.godot/final7_prompt{0,1,1_1,2,2_1,3}.log`, `.godot/final7_fixed_prompt3_1.log`, `.godot/final7_verified_prompt{4,5,5_1,5_2,6,6_1,6_2,7}.log`. NPC 속도 누적 방지 이후 Prompt 4 추가 검사는 `.godot/final7_npc_prompt4.log`다. 로그는 로컬 Godot 작업 자료이며 Git에 넣지 않는다.
- 임포트 `final7_import.log` 및 최종 코드 재임포트 `final7_import_verified.log` 모두 종료 0. Main `final7_main.log`: `--headless --path . --fixed-fps 60 --quit-after 7200`로 120초 시뮬레이션 종료 0, 배송 도착/출발 및 SCRIPT ERROR/ERROR:/FAIL: 0건. NPC 수정 후 추가 Prompt 4도 54개 통과했다.
- 신규 검사는 사고 손님의 실제 두 종류 Shelf 방문/물리 Pickup/Scan/Pay($55)/퇴장, O 입력/2명 제한, 겹친 Spill과 원본 material 복구, Player 조향/정지, 1kg 상품 마찰, 카트/취객/부모 반응, NPC 밀침 속도 누적 방지, 실제 Mop Grab/급회전/바닥 접촉/정지/문지르기/축소/청소 통계/Drop/물리 밀기/Charge Throw를 검사했다.
- 실측(테스트 조건, 보장 거리 아님): Player 5m/s에서 0.5초 제동 이동량 마른 0.48m / 젖은 1.57m; 1kg Can 회전 잠금으로 sliding만 분리하고 같은 2.8Ns impulse 후 0.75초 이동량 0.45m / 1.83m. 실제 Hold로 바닥에 닿은 Mop을 좌우로 움직여 약 1.65초에 청소 완료했다.
- `.godot/p7_mop.png` 실제 렌더 캡처를 확인했다. 파란 Spill 경계/흰 Mop 머리/오른쪽 상단 통계가 보이며 신규 HUD 겹침은 해소됐다. 사람의 수동 조작감 테스트를 수행했다고 주장하지 않는다.
- 최종 `git diff --check` 통과. tracked 수정 11개 / 새 파일 15개(UID 6개 포함), 전부 uncommitted. 기존 Prompt 0~6.2 테스트 파일의 최종 diff는 없다.

재실행 예(프로젝트 루트 PowerShell, 기존 ZIP 경로 유지):

```powershell
& 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe' --headless --path . --editor --import --quit
& 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe' --path . --script res://tests/prompt7_smoke.gd
& 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe' --path . --fixed-fps 60 --script res://tests/prompt3_1_smoke.gd
```

전체 회귀는 위 표의 `tests/prompt*_smoke.gd`를 창 하나씩 순차 실행한다. headless는 입력 검사의 대체가 아니다. 이전 테스트를 삭제하거나 실패 로그를 덮어 통과로 만들지 않는다.

### 수동 확인 / Known Issues / 다음 작업

1. F5 → 배송 상품 진열 → O. 첫 Shelf Pickup 뒤 Spill·당황 표정, 이어지는 쇼핑/Scan/Pay를 확인한다.
2. 마른/젖은 바닥에서 직진 후 놓기, 좌우 전환을 비교한다. 상품을 발로 차고 빈/적재 Cart의 제동·조향도 비교한다.
3. K 취객을 Spill로 유도하여 흔들림을 비교한다. L 미아 Carry/매칭과 가족 퇴장도 병행한다.
4. 뒤편 Mop을 잡아 물웅덩이를 내려다본다. 정지/공중에서는 그대로, 실제 좌우 문지르기에서 축소·삭제·CLEANED 증가를 확인한다. 머리가 작은 잔여 영역을 벗어나면 다시 중앙으로 가져간다.
5. Mop Drop/Charge Throw, 상품 밀기, NPC/Cart 접촉, 벽 옆 빠른 시점 회전을 확인한다. 일반 계산·입고는 계속 가능해야 한다.

- **Cart Contact Repeated Damage 유지:** 카트를 대상에 밀착해 비비면 반복 피해가 발생할 수 있다. 이번 작업에서 변경하지 않았다.
- 미끄러움/젖은 카트 조작감은 수동 조율 대상이다. 큰 장애물에 끼임, 기존 NPC 경로 정체, 물리 적재 이탈은 여전히 가능하다. 군중 회피/유체 합치기를 추가하지 않았다.
- Spill은 감지 영역 방식으로, 복잡한 요철/완전히 겹친 물체의 실제 접촉면까지 해석하지 않는다. 현 Graybox 평면 바닥을 대상으로 한다. 영역에 부분적으로 닿은 바디는 전체 마찰이 바뀐다.
- Mop은 자동 자세 정렬/IK 없이 기존 Hold를 쓴다. 바닥을 내려다봐야 머리가 닿으며, 작은 잔여 Spill을 계속 지나치면 청소가 오래 걸린다. 실제 조작감 수동 확인은 필요하다.
- 다음 단계 Dangerous Customer / Fire / Fire Extinguisher는 기존 Customer 생성 경로와 공통 물리 도구 기반을 재사용할 준비만 되어 있다. 해당 콘텐츠/시스템은 아직 구현하지 않았다.

## Prompt 6.2 — Held Object / Character Rapid Turn Stability Fix (구현·자동 검증 완료)

이 절은 이전 단계의 즉시 자동 Drop 규칙을 대체한다. Prompt 6/6.1의 기존 uncommitted 작업(tracked 7개/untracked 12개)을 보존했고 새 콘텐츠는 추가하지 않았다. 아래 최종 검증 상태를 확인하고 이 작업을 다시 구현하지 않는다.

### 실제 원인과 재현

- `player_interaction.gd._update_hold_target()`에는 이미 카메라 원점에서 carry_radius Sphere Sweep이 있었다. 그러나 카메라 위치의 검사 구가 어떤 물리 물체와 겹치면 즉시 `drop_held()`했다. 플레이어 캡슐이 설 수 있는 벽 옆에서도 상품 0.49m/취객 0.82m/미아 0.55m 검사 구는 벽과 겹칠 수 있다.
- 별도로 `_physics_process()`는 카메라–바디 거리 >4m이면 한 프레임 만에 해제했다. 순수 제자리 yaw만으로 이 거리가 반드시 커지는 것은 아니다. 이동·충돌·물리 지연과 함께 발생하면 복구 기회가 없다는 문제다.
- 기존 카메라 목표는 1.7m 앞이었다. 한 tick 180도 회전 시 목표가 최대 3.4m 이동하지만 바디는 상품 8m/s, Character 7m/s 및 가속 상한으로 추종한다. 카메라→목표만 검사하고 바디의 현재 위치→새 목표 사이 모서리 경로는 검사하지 않았다.
- 수정 전 `.godot/p62_baseline.log`: 상품/취객/미아 모두 벽 옆 90/180도 회전에서 Hold 상실(실패 3개). 해제 후 카메라와 거리는 약 1.81m로, 이 재현의 직접 원인은 거리 4m 초과가 아니라 카메라 구의 초기 겹침이었다. 두 바디 스크립트에는 별도 자동 Drop 조건이 없고 공통 PlayerInteraction이 해제를 결정한다.

### 공통 Safe Hold / 거리 복귀

- 실제 수정은 `PlayerInteraction`에 집중했다. `GrabbableBody`, `CarryableCharacter`, Drunk/LostChild 및 Family Exit 로직은 이번 단계에서 변경하지 않았다.
- 기본 경로: 카메라→원래 Hold 지점에 기존 보수적 Sphere Sweep + margin을 적용해 가능한 거리를 구한다. 카메라 검사 구의 초기 겹침은 더 이상 해제하지 않는다. 이때는 전방 ray로 중심이 장애물 뒤로 가지 않게 범위를 제한하고, 아래 실제 바디 Sweep을 사용한다.
- 원하는 거리는 장애물에서 즉시 축소하고, 공간이 열리면 초당 6m로 원래 거리까지 복귀한다. 목표 좌표는 초당 12m의 이동 상한을 둔다. 카메라 입력에는 제한/지연을 추가하지 않는다.
- 이어서 대상의 **실제 CollisionShape3D(상품 Box / 캐릭터 Capsule)** 현재 월드 Transform에서 후보 목표까지 Shape Sweep한다. 급회전 시 진열대 모서리를 가로지르는 경로도 여기서 제한한다. 최종 좌표를 기존 `hold_target`에 전달하며 기존 물리 속도·가속/CCD/월드 충돌은 유지한다. 바디 위치를 snap하거나 freeze하지 않는다.
- 디버그용 공개 상태는 `desired_hold_position`, `safe_hold_position`, `hold_obstructed`, `break_timer`다. 게임 화면에 새 Debug UI는 없다. 현재 공통 씬의 단일 `CollisionShape3D`를 사용하며 복잡한 복합 Collider 지원은 추가하지 않았다.

### Safety Drop / Inspector 기본값

| 변수 | 기본값 | 의미 |
| --- | ---: | --- |
| hold_distance | 1.7m | 기존 기본 운반 거리 |
| hold_strength | 12 | 상품 추종 계수, 기존 유지 |
| max_carry_speed / max_carry_acceleration | 8 / 45 | 상품 물리 상한, 기존 유지 |
| break_distance | 4m | 경고/복구 거리, 즉시 해제하지 않음 |
| hard_break_distance | 6m | 심한 이격 판정 |
| break_grace_time | 0.5초 | 심한 이격 해제 유예 |
| stalled_release_time | 3초 | 복구 진행이 없는 정체의 해제 시간 |
| hold_obstruction_margin | 0.03m | Hold 경로 충돌 여유 |
| hold_target_speed | 12m/s | 목표 좌표 이동 상한 |
| hold_distance_return_speed | 6m/s | 장애물 해소 후 거리 복귀 속도 |

- >6m에서 유예 시간을 누적하고 <4m로 회복하면 0으로 초기화한다. 4~6m 구간은 누적을 멈추고 기존 타이머를 보존하는 hysteresis다. 0.5초 도달 시 Safety Drop한다. 심한 이격 중 Charge를 취소하여 유예 중 멀리 있는 상품을 원격 발사하지 않는다.
- 4m 밖, 또는 장애물에 막혀 카메라와 `hold_distance + carry_radius`보다 멀고 원래 목표와 1m 이상 떨어진 상태에서, 실제 이동량으로 측정한 속도가 0.25m/s 미만인 상태가 3초 이어지면 해제한다. 단순 정상 벽 접촉만으로 정체 타이머를 올리지 않는다. 속도 속성은 접촉/고정 시 남을 수 있으므로 실제 위치 변화량을 쓴다.
- 직접 좌클릭 Drop은 즉시, 상품 Charge Throw는 기존 방식, Character Throw는 계속 차단한다. 소유권 상실/바디 삭제 시 Hold·Charge·타이머를 정리한다. Player 충돌 예외를 유지하며 Shelf/Wall 충돌은 제거하지 않는다. Cart는 기존 제어·emergency break 경로를 그대로 사용한다.
- 취객 85%, 미아 98% 이동 배율과 Drop 인계/Family Exit/Drunk Removal은 그대로다.

### 파일 / 검사 이력

- 수정: `scripts/interaction/player_interaction.gd`, `tests/prompt1_1_smoke.gd`, `tests/prompt5_smoke.gd`, 이 문서. 신규: `tests/prompt6_2_smoke.gd` 및 UID. README/Agent/Skill은 새 입력이나 일반 원칙 변화가 없어 이번 단계에서 수정하지 않았다.
- 기존 Prompt 1.1의 “멀리 이격된 상태의 대기 중 Throw보다 Safety Drop 우선” 검사는 그대로 유지한다. 새 유예 정책에 맞게 바디를 원격 위치에 고정하고 `break_grace_time` 이후 동일한 held=null/charge=0/damage=0을 검사한다. 즉시 해제를 요구하던 2 tick 대기를 변경했고 검사 삭제/피해 기준 완화는 하지 않았다.
- `.godot/p62_first.log`: GDScript가 동적 바디 속성으로 만든 `stuck` 타입을 추론하지 못해 파싱 실패. 명시적 bool로 수정하고 오류 실행을 종료했다. `.godot/p62_second.log`: 최초 재현 전부 통과.
- `.godot/p62_extended.log`: 보강 검사 중 장시간 고정 바디 정체 해제 1건 실패. freeze된 테스트 바디가 기존 linear_velocity를 남겼고 속도 속성만으로는 정체를 확인하지 못했다. 게임 코드의 정체 감지를 실제 위치 변화량으로 변경했다. 실패 로그는 보존한다.
- 첫 전체 회귀 Prompt 5에서 Carry/벽/Drop/직접 제거/카트 제거/계산은 통과했으나 진열대 충돌 테스트의 “안정된 상품 준비” 1건이 실패했다(`.godot/p62_regression_first_prompt5.log`). 이 구간은 풀어놓은 취객의 랜덤 배회 중 상품을 진열하고 있었다. 당시 접촉/위치를 기록하지 않았으므로 원인을 단정하지 않는다. 별도 `.godot/p62_stock_probe.log`에서는 취객이 가까울 때 준비 상품이 (-5,1,5.5)에서 (-5.23,0.80,5.93)으로 이동하고, 멀 때는 (-5.00,0.80,5.50)에 유지되는 간섭을 확인했다. 두 진단(`p62_stock_late_contact.log` 포함)에서는 Stock 검사가 최종 통과해 최초 실패 자체가 동일하게 재현된 것은 아니다.
- 초기 조건을 분리하기 위해 **Prompt 5의 이 준비 구간에서만** 취객을 (7,0.8,2)에 두었다. AI는 끄지 않고 진열 준비 뒤 기존 (-5,0.76,3.9) 위치에서 실제 Shelf 충돌을 그대로 시작한다. 앞선 배회/Drop 후 AI 재개와 뒤의 상품 흔들림·파손·Carry/Cart 제거·계산 검사는 모두 유지한다. Shelf 판정 기준/대기 시간/게임 취객 코드는 수정하지 않았다. 이 fixture 수정 후 해당 단계와 아직 실행하지 않은 회귀를 이어서 실행한다.
- 최종 전체 결과는 `.godot/final62_*.log`에 기록했다. 신규 48개 검사는 상품/큰 Appliance/취객/미아의 급회전, 실제 Shelf/Wall, 정상 위치 복귀, 이동 중 회전, 월드/Player 충돌 규칙, 수동 Drop, Character Throw 차단, 일시적/지속 이격, 장기 정체, 노드 삭제를 포함한다.

### 최종 자동 검사 — 2026-09-29

**총 543개 통과, 최종 실패 0개**(기존 495 + 신규 48). 각 단계 완료 문구와 종료 코드 0을 확인했으며 최종 import/회귀/Main 로그의 SCRIPT ERROR/ERROR:/FAIL:는 0건이다. 최초 실패 로그는 위 별도 파일로 보존했다.

| Prompt | 통과 | 실패 |
| --- | ---: | ---: |
| 0 | 22 | 0 |
| 1 | 48 | 0 |
| 1.1 | 40 | 0 |
| 2 | 41 | 0 |
| 2.1 | 28 | 0 |
| 3 | 32 | 0 |
| 3.1 | 29 | 0 |
| 4 | 54 | 0 |
| 5 | 33 | 0 |
| 5.1 | 36 | 0 |
| 5.2 | 57 | 0 |
| 6 | 40 | 0 |
| 6.1 | 35 | 0 |
| 6.2 | 48 | 0 |

- 실제 물리 검사에서 작은 상품/Appliance/취객/미아 모두 벽 옆 급회전 후 held=true였다. 장애물 제거 후 정상 Hold 목표 0.25m 이내 복귀, 실제 Shelf 반대편으로 관통하지 않음, 이동하면서 90/180도 회전 유지, 좌클릭 Drop 및 Character 투척 차단을 확인했다. 6.5m 단기 이격은 유지/복귀하고 0.5초 지속 시 해제, 4.5m 장기 정체는 3초 후 해제됐다.
- 기존 상품 가격/무게/피해/넉백, Cart Bomb, 배송/진열/계산, 취객 운반·카트 제거, 미아 인계·카트 운반, 6.1 가족 교차/퇴장 검사를 모두 통과했다. 사람이 직접 장시간 플레이한 수동 확인으로 해석하지 않는다.
- Godot 4.7.2 임포트 성공. Main은 headless fixed-fps=60, 7,200프레임(시뮬레이션 120초)으로 실행했고 배송 6개 도착/출발까지 확인했다. 신규/회귀 smoke는 창 모드에서 하나씩 순차 실행했다.
- `git diff --check` 오류 없음. 이전 Prompt 변경 포함 tracked 수정 9개/untracked 14개이며 전부 uncommitted다. Git의 사용자 전역 ignore 권한 경고/CRLF 안내는 남지만 status/diff 종료 코드는 0이다. commit/amend/reset/push를 실행하지 않았다.
- 재실행은 기존 실행 파일 `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`에 `--path . --script res://tests/prompt6_2_smoke.gd`를 사용한다. 전체 검사 목록은 `0, 1, 1_1, 2, 2_1, 3, 3_1, 4, 5, 5_1, 5_2, 6, 6_1, 6_2`다. import/Main headless와 창 모드 회귀 절차는 아래 기존 실행 예시를 따른다.

### 수동 확인 / Known Issues / 다음 작업

1. 작은 상품과 Appliance를 각각 Grab하고 중앙에서 빠르게 좌우 90/180도 회전한다.
2. Shelf/Wall 옆에서 회전·이동한다. 잠깐 닿아도 유지되고 관통하지 않으며 공간을 확보하면 정상 위치로 복귀하는지 확인한다.
3. K 취객 Carry로 반복한다. 85% 이동·우클릭 투척 차단·카트 운반/출구 제거를 확인한다.
4. L 미아 Carry로 반복한다. 98% 이동·투척 차단·올바른 부모 Drop·6.1 가족 퇴장을 확인한다.
5. 테스트 환경에서 대상을 6m 이상 고정하여 0.5초 후 Safety Drop, 잠깐 초과 후 복귀는 유지되는지 확인한다.

- 아주 좁은 공간이나 양쪽이 막힌 모서리에서 물리 접촉/지연은 남을 수 있다. 장애물 우회 경로 탐색이나 완전한 관절 시스템은 없으며 복구 불가능한 지속 정체는 의도적으로 해제한다. 자동 검사로 장시간 수동 조작감을 확정하지 않는다.
- **Cart Contact Repeated Damage는 계속 유지**한다. 이전 Family Exit의 물리 장애물 봉쇄 제한도 유지한다.
- 수동 확인 후 요청 시 Prompt 7 Accident Customer / Spill / Slippery Floor로 이어갈 수 있다. 이번 작업에서는 새 콘텐츠를 구현하지 않았다. 모든 변경은 uncommitted로 두며 commit/amend/reset/push하지 않는다.

## Prompt 6.1 — Lost Family Exit / NPC Deadlock Fix (구현·자동 검증 완료)

현재 구현은 아래 Prompt 6의 퇴장 설명을 대체한다. 새 콘텐츠는 추가하지 않았다. 시작 시 Prompt 6의 tracked 수정 7개와 신규 10개가 이미 uncommitted였으며 그대로 보존했다.

### 원인과 수정 구조

- 기존 Child는 부모 중심을 목표로 하고 거리 0.9m 안에서 멈췄다. 실제 뒤/옆 위치가 아니었고 Parent/Child 직접 충돌도 유지되어 정면 Drop 시 서로 막혔다. 퇴장 가족과 새 Basic Customer의 직접 충돌 역시 계속 활성화되어 반대 방향 이동이 정체되었다.
- `LostChild.follow_position()`은 Parent의 현재 퇴장 waypoint 방향 기준 **뒤 0.9m + 오른쪽 0.35m**다. Inspector 변수 `follow_distance=0.9`, `lateral_offset=0.35`, `walk_speed=2.3`, `follow_correction=3`, `follow_acceleration=16`, `recovery_start_distance=2`, `recovery_speed=4.5`를 사용한다. 간격 증가 시 최대 속도를 점진적으로 높이고 매 물리 구간 수평 속도만 보정한다. 매 프레임 Transform 복사/순간이동/바디 부착은 없다. 재회 후에는 카트 지지 상태도 바닥 접촉 추종을 허용한다. 재회 전 Carry/카트 동작은 기존 그대로다.
- `LostParent`는 퇴장 waypoint의 수평 방향을 `exit_direction`으로 제공하고 해당 방향을 바라본다. 기존 BasicCustomer 이동을 그대로 호출한다. `uses_customer_separation()` 기본값 true, 재회 Parent만 false로 재정의하여 일반 손님 거리 벌리기 보정이 부모를 다시 밀어 멈추지 않게 한다. 일반 손님끼리의 쇼핑/Queue/충돌 규칙은 바꾸지 않았다.
- `LostFamilies.try_reunion()`은 기존 Drop ownership 해제 이후 ID/거리/차폐 검증을 통과하면 reunited/수면 해제, 상호 충돌 예외, 성공 카운트와 하트 대기 상태를 설정한다. 0.8초 후 Parent EXIT, Child는 물리 추종한다. reunited 가드가 중복 성공을 방지하고 재Grab은 계속 차단한다.
- 충돌 예외는 **양쪽 바디**에 적용한다: 재회한 자기 가족 Parent↔Child, 재회한 가족↔기존 Basic Customer, 재회한 가족↔다른 재회한 가족. SceneTree `node_added`에서 재회 후 들어오는 새 Basic Customer에도 첫 이동 전에 적용한다. 미해결 다른 가족 및 일반 Customer↔Customer는 그대로다. Drunk, Player, Cart, 상품, 벽/진열대/지형에 대한 충돌 Layer/Mask는 바꾸지 않는다.
- `_npc_exceptions`는 이 Manager가 추가한 방향별 예외만 WeakRef로 기록한다. 가족 완료/비정상 한쪽 소멸/Manager 종료 시 생존 바디의 예외를 해제한다. 기존 다른 소유자의 예외는 지우지 않는다.
- **Parent가 정상 출구에 도착하면 두 바디와 이벤트를 함께 정리**한다. Child 자체의 출구 Trigger나 부모와 2m 이내 여부를 더 이상 기다리지 않는다. 아이가 뒤에 남아 출구를 점유하는 문제가 가족 완료를 막지 않는다. 통계는 재회 시에만 증가한다.

### 변경 파일과 검사 이력

- 이번 재개에서 수정: `scripts/systems/lost_child.gd`, `lost_parent.gd`, `lost_family_manager.gd`, `basic_customer.gd`, `PROJECT_NOTES.md`, `README.md`. 신규: `tests/prompt6_1_smoke.gd`와 UID. 기존 Prompt 0~6 검사, 공통 Carry, Drunk, Cart, 판매/예약은 수정하지 않았다. Agent/Skill도 변경하지 않았다.
- 수정 전 `.godot/p61_baseline.log`: 실제 재회 성공 후에도 상호 충돌 예외 없음/offset 추종 API 없음 두 검사가 실패했다. `.godot/p61_first.log`: 신규 Child 코드 들여쓰기 오류로 파싱 실패, 즉시 수정했다. `.godot/p61_second.log`: 신규 검사가 실패 0으로 완료됐다. 실패 로그를 보존한다.
- 보강한 벽 검사에서 벽을 치운 뒤 퇴장/예외 정리 2건이 실패했다(`.godot/p61_wall_fixture_failure.log`). 진단 실행 `.godot/p61_wall_diagnostic.log`에서 부모 위치 (6,0.000292,9.254052), 속도 0, 실제 접촉 바디 `/root/Main/MartGraybox/Customers/Checkout/Counter`를 확인했다. 검사 전용 직선이 기존 계산대(x=5,z=10)를 가로지른 배치 오류였다. 해당 신규 fixture만 x=7.5의 빈 동선으로 옮겼다. “벽에는 막힘 → 벽 제거 후 퇴장 → 임시 예외 정리” 계약은 유지하고 게임의 계산대/충돌/경로 코드는 변경하지 않았다. 기존 회귀 파일도 변경하지 않았다.
- 최종 전체 회귀/임포트/Main 결과는 `.godot/final61_*.log`에 보존했다. 기존 회귀 460개 + 신규 35개 = **495개 통과, 최종 실패 0개**. 아래는 2026-09-29 실제 실행 결과다.

| Prompt | 통과 | 실패 |
| --- | ---: | ---: |
| 0 | 22 | 0 |
| 1 | 48 | 0 |
| 1.1 | 40 | 0 |
| 2 | 41 | 0 |
| 2.1 | 28 | 0 |
| 3 | 32 | 0 |
| 3.1 | 29 | 0 |
| 4 | 54 | 0 |
| 5 | 33 | 0 |
| 5.1 | 36 | 0 |
| 5.2 | 57 | 0 |
| 6 | 40 | 0 |
| 6.1 | 35 | 0 |

- Godot 4.7.2 임포트 성공. Main headless fixed-fps=60/7,200프레임(120초 시뮬레이션), 배송 도착·출발 확인, 종료 코드 0. 모든 최종 로그에 SCRIPT ERROR/ERROR:/FAIL: 0건. 입력 smoke는 창 모드 순차 실행했다.
- 신규 검사는 정면/몸 겹침 Drop, 실제 부모·아이 이동, 뒤/옆 offset, 새 손님과 실제 정면 교차, 기존 손님 예외, 정상 손님끼리 충돌 유지, 미해결 가족 충돌 유지, 두 가족 퇴장, 비순간이동·회복 속도 상한, 실제 벽 정지/장애물 제거 후 재출발, 이벤트/예외 정리를 확인한다. 기존 미아 40개 검사가 잘못된 부모·Carry·카트 운반·통계·Drunk/Checkout/Delivery 병행을 확인한다.
- 이번 Cart Bomb 회귀 실측: 적재 5개 중 4개 이탈, 차체와 개별 상품 모두 타깃 타격. 물리 산포가 있으므로 이탈 개수를 고정 계약으로 만들지 않는다.
- `git diff --check` 오류 없음. 최종 상태는 이전 Prompt 6 변경을 포함해 tracked 수정 7개 + untracked 12개다. 이번 신규 파일은 Prompt 6.1 검사/UID 2개이며 자동 커밋하지 않았다. Git은 사용자 전역 ignore 읽기 권한 경고 및 CRLF 정규화 안내를 출력했으나 status/diff 검사는 종료 코드 0이다.

재실행은 위에 기록한 기존 절대 경로로 import → `tests/prompt6_1_smoke.gd` → 기존 Prompt 0~6 smoke → Main 순서다. 아래 Prompt 6 PowerShell 반복 목록에 `'6_1'`을 추가하면 전체 검사에 포함된다. 게임 코드에 추가 변경 없이 신규 벽 fixture만 교정했으므로 통과한 기존 회귀 460개는 불필요하게 반복하지 않았다.

### 수동 확인과 남은 제한

1. L → 아이를 올바른 부모 정면 진행 경로에 Drop: 하트/found 1회, 부모 출발, 아이가 뒤/옆으로 추종.
2. 부모 몸에 거의 겹치게 Drop: 폭주/서로 막힘 없이 퇴장. 재회 후 재Grab 불가 확인.
3. 입구에서 새 일반 손님과 퇴장 가족이 정면 교차: 일시적 겹침은 허용하지만 영구 정체는 없어야 한다.
4. L로 두 가족을 생성해 비슷한 시점에 인계: 각각 성공/퇴장, 총 found=2. 잘못된 부모에게는 성공하지 않아야 한다.
5. Queue/배송/K 취객/카트 운반을 함께 실행: 가족 퇴장이 업무를 잠그지 않아야 한다. 카트/Player/벽 충돌은 계속 유지된다.

- NPC 예외 통과 중 시각적 겹침은 의도적으로 허용한다. 군중 회피나 새 경로 탐색은 없다. 실제 카트/상품/Player/취객이 출구 전체를 막으면 부모는 여전히 물리적으로 막힐 수 있다. 아이가 벽/상품에 걸리면 bounded recovery만 적용하며, 부모 출구 도착 시 위치와 무관하게 정리된다. 장애물을 순간이동으로 뚫는 복구는 넣지 않았다.
- **Cart Contact Repeated Damage**: 카트를 대상에 밀착해 비빌 때 반복 피해가 발생하는 기존 Known Issue는 그대로 유지한다. 전투 시스템 이후 재평가한다.
- 자동 검사는 사람의 수동 조작감 검증을 대체하지 않는다. 다음은 위 수동 시나리오 확인이며, 그 뒤 사용자 요청 시 Accident Customer / Spill / Slippery Floor를 검토한다. 이번 작업에서 해당 기능은 구현하지 않았다.
- 모든 변경은 uncommitted 유지. commit/amend/reset/push를 실행하지 않는다.

## Prompt 6 — Lost Child + Parent Matching (구현·자동 검증 완료)

- 이번 구현은 미아/부모 쌍만 추가한다. 아래 단계별 “Lost Child 미구현” 문장은 과거 이력이다. 다음 후보는 Accident Customer + 물/음료 미끄러운 바닥이며 아직 구현하지 않았다.
- `LostChild extends CarryableCharacter`: 높이 1m, 반지름 0.24m 캡슐 RigidBody, mass=2kg, carry_radius=0.55m, carrier_speed_multiplier=0.98. 울음/물음표와 Family Symbol을 표시하고 제자리에서 기다린다. 타이머·쇼핑·Queue·피해·사망·ragdoll은 없다. 취객은 기존 mass=6kg/이동 배율 0.85를 유지한다.
- `LostParent extends BasicCustomer`: 기존 캡슐 외형, 카트 접촉 반응, gravity/move_and_slide, 고정 퇴장 경로를 재사용한다. enum 끝에 EVENT_WAIT를 추가해 기존 상태 번호를 보존했다. Parent는 CustomerManager.customers/queue/예약 목록에 등록하지 않으며 EVENT_WAIT 동안 재고 검증/Patience를 실행하지 않는다. 퇴장 도착 콜백 `finish_exit()`만 가족 이벤트용으로 재정의한다.
- `LostFamilies`는 Mart 초기화 때 추가되는 작은 Node3D Manager다. `enable_lost_child_test_spawn=true`, `max_events=2`(Inspector 1~2), `handoff_distance=1.8m`, `reunion_time=0.8초`. L 개발용 Action `debug_spawn_lost_child`로 생성하며 K 취객 입력과 분리한다. 자동 Event Director는 없다.
- 쌍마다 증가하는 family_id와 정확한 Parent 참조를 사용한다. 활성 슬롯 0은 노란 원(●), 1은 청록 마름모(◆)이며 두 Actor에 동일 색·도형을 표시한다. 빈 슬롯은 재사용하지만 family_id는 재사용하지 않는다. Child 위치 (-6,0.55,2)/(4,0.55,2), Parent 위치 (6,0.01,8)/(-6,0.01,8.3). 두 생성 공간 중 하나라도 막히면 쌍 전체 생성을 건너뛴다.
- 공통 Carry의 새 기본 no-op `on_player_drop()`를 미아가 재정의한다. 좌클릭 토글만 `drop_held(true)`를 호출하고, 끼임/거리/종료 등의 안전 Drop은 기존 기본 false다. 해제할 바디를 지역 변수로 보관하고 held_object를 먼저 비운 뒤 end_carry와 선택적 Drop hook을 실행한다. 상품·카트·취객의 기존 해제/Charge 동작은 유지한다. Character Throw 차단은 기존 CarryableCharacter 타입 판정을 그대로 쓴다.
- 인계는 자발적 Drop 직후 판정한다. family_id와 Parent 참조 일치, 거리 1.8m, 부모 눈높이→아이 사이 벽/진열대 차폐 없음이 필요하다. 운반 중 올바른 부모는 체크를 표시한다. 잘못된 부모/일반 바닥 Drop/강제 안전 해제는 성공하지 않으며 아이도 유지한다. 카트 이동 자체에 전용 인계 트릭은 없다. 카트 운반 후 다시 Carry/Drop하여 인계할 수 있다.
- 성공은 reunited를 먼저 설정해 중복을 막고 `lost_children_found += 1`, 하트를 0.8초 표시한다. 그 뒤 Parent는 기존 출구 경로로 걷고 Child는 바닥 접촉 중 부모를 약 0.9m 뒤에서 물리 속도/가속으로 따라간다(walk_speed=2.3m/s, Parent=1.5m/s). 순간이동/바디 부착/좌석은 없다. 추종 중 sleep을 끈다. Parent가 실제 출구에 도착하고 아이도 2m 안이면 두 바디를 제거하고 이벤트 슬롯을 반환한다. 재회 후 아이의 재Grab은 허용하지 않는다.
- Drunk ExitRemovalZone은 계속 DrunkCustomer만 제거한다. 미아를 밖에 놓아도 found가 증가하거나 삭제되지 않는다. 판매·손실 카운터도 수정하지 않는다. 일반 Checkout/Delivery/Drunk는 이벤트 중 계속 동작한다.
- 신규 씬: `scenes/interactables/lost_child.tscn`, `lost_parent.tscn`. 신규 스크립트: `scripts/systems/lost_child.gd`, `lost_parent.gd`, `lost_family_manager.gd` 및 UID. 신규 `tests/prompt6_smoke.gd`/UID. 수정: project.godot, carryable_character.gd, player_interaction.gd, basic_customer.gd, mart_graybox.gd, README, 이 문서. Agent/Skill과 기존 Prompt 0~5.2 검사 파일은 수정하지 않는다.
- 초기 신규 검사에서 퇴장/카트/계산 병행 실패가 있었다. `.godot/p6_first.log`, `p6_second.log`, `p6_third.log` 보존. 카트와 플레이어가 겹친 fixture를 분리했고, 정지 취객이 출구(-3,11)를 막아 Parent가 z≈10.35에서 정체되는 좌표를 확인했다. 취객은 별도 구역에 두었으며 카트 탑승 검사 후 카트를 Backroom에 주차해 일반 고객 통로도 비웠다. 재회 시 물리 수면 해제와 Parent 대기 위치 경계 여유도 적용했다. 실제 장애물 봉쇄 시 정체는 알려진 제한으로 유지하며 자동 순간이동/통과를 넣지 않았다.
- 수동 확인: L 한 번 → 같은 Symbol 확인 → Carry/일반 Drop → L 두 번의 다른 부모 인계 거부 → 올바른 부모 체크/좌클릭/하트/퇴장 → 카트 탑승·운반 → K 취객/계산/배송 병행. 미아 운반은 취객보다 덜 느려야 한다. 막힌 동선은 직접 비워 본다.
- Known Issues: 카트 밀착 반복 Damage는 의도적으로 그대로다. 기존 고정 waypoint에 장애물이 놓이면 Parent/Customer가 정체될 수 있다. 재회한 아이가 카트 안에 계속 남거나 길이 막히면 퇴장이 지연될 수 있다. 물리 캡슐/도형 라벨은 임시 표현이며 시점에 따라 겹친다. 자동 검사와 사람이 장시간 체감한 수동 테스트는 구분한다.
- Git: 시작 시 작업 트리는 clean이었다. 요청대로 모든 변경을 uncommitted 상태로 남기며 commit/amend/reset/push는 하지 않는다.

### Prompt 6 최종 검사 — 2026-09-29

**총 460개 통과, 실패 0개.** 기존 Prompt 0~5.2의 420개를 수정 없이 유지했고 신규 6의 40개를 추가했다. `.godot/final6_*.log`에 최종 결과가 있으며 모든 최종 검사/임포트/Main 로그의 SCRIPT ERROR/ERROR:/FAIL:는 0건이다.

| Prompt | 통과 | 실패 |
| --- | ---: | ---: |
| 0 | 22 | 0 |
| 1 | 48 | 0 |
| 1.1 | 40 | 0 |
| 2 | 41 | 0 |
| 2.1 | 28 | 0 |
| 3 | 32 | 0 |
| 3.1 | 29 | 0 |
| 4 | 54 | 0 |
| 5 | 33 | 0 |
| 5.1 | 36 | 0 |
| 5.2 | 57 | 0 |
| 6 | 40 | 0 |

- 신규 검사는 L 생성·2쌍 제한·고유 ID/색/도형·쇼핑/Queue 제외·실제 좌클릭 Carry/Drop·이동/벽 안정성·캐릭터 투척 차단·잘못된 부모/벽/강제 Drop 거부·부모 체크·두 번의 인계 성공·중복 차단·실제 퇴장·다른 쌍 유지·취객 제거 구역 예외·실제 카트 운반·일반 매출 $5·배송을 확인했다. found=2이며 카트 위 아이 중심은 약 y=0.907m, 별도 좌석/부착 없이 supported_by_cart=true였다.
- Godot 4.7.2 임포트와 Main fixed-fps 60/7,200프레임(시뮬레이션 120초) 실행에서 배송 도착/출발까지 확인했다. 입력 검사는 실제 창을 하나씩 순차 실행했다. `.godot/p6_reunion.png`를 열어 노란 원/청록 마름모, 작은 아이, 재회 하트와 FOUND 표시를 확인했다. 부모가 Shelf 뒤에서 가려질 수 있는 실제 배치도 확인했으며 장시간 사람이 직접 플레이한 결과로 해석하지 않는다.
- `git diff --check` 오류 없음. 최종 Git은 tracked 수정 7개, 신규 10개(씬 2, 스크립트 3+UID 3, 검사 1+UID 1)이며 모두 uncommitted다. 기존 Agent/Skill 파일과 기존 테스트 파일은 변경하지 않았다.
- 다음 세션은 Prompt 6을 다시 만들지 않는다. 사용자 수동 피드백에서 Carry·인계 거리·기호 가독성·막힌 퇴장 경로 문제를 먼저 확인한다. Accident Customer/물/음료/미끄러운 바닥은 다음 요청 때 설계하며 이번 단계에 선구현하지 않았다.

재실행(프로젝트 루트 PowerShell, 기존 절대 경로 사용):

```powershell
$martGodot = 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe'
& $martGodot --headless --path . --editor --import --quit 2>&1 | Tee-Object .godot/check6_import.log
foreach ($stage in @('6','0','1','1_1','2','2_1','3','3_1','4','5','5_1','5_2')) {
    & $martGodot --path . --script "res://tests/prompt${stage}_smoke.gd" 2>&1 | Tee-Object ".godot/check6_prompt${stage}.log"
}
& $martGodot --headless --path . --fixed-fps 60 --quit-after 7200 2>&1 | Tee-Object .godot/check6_main.log
```

## Prompt 5.2 — Customer Pickup Feedback + 자동 Godot 검사 (구현·자동 검증 완료)

- 현재 데이터 흐름은 **Shelf 실물 예약 → SHOP에서 실물 제거/논리 Basket 기록 → Checkout에서 Basket 결제**다. 아래 Prompt 5.1까지의 “결제할 때 실물 제거” 기록은 과거 동작이며 이번 변경으로 대체한다. 손님은 여전히 실제 상품을 손에 들거나 몸에 붙이지 않는다.
- `BasicCustomer.goods`에는 아직 Shelf에 남은 예약 물체만 있고, `picked_items: Array[Dictionary]`는 픽업한 개별 수량당 `{product_type, price, source_id}` 한 건이다. price는 해당 물체의 픽업 당시 가격이며 별도 가격표/인벤토리 시스템은 없다. source_id는 예약 원본 식별용 값이며 살아 있는 Node 참조가 아니다.
- SHOP 완료 시 `CustomerManager.pickup_from_shelf()`가 모든 예약의 현재 재고/소유를 재검증하고 해당 종류의 정확한 수량을 원자적으로 이동한다. 한 개라도 없으면 이번 종류는 하나도 제거하지 않는다. 다른 손님의 상품이나 새 재고를 검색해 대신 지우지 않는다. 중복 픽업 요청은 아무 효과가 없다.
- 정상 픽업은 예약 ID 해제 → Basket 기록 → goods 참조 제거 → 실물 숨김/queue_free 순서다. 기존 Shelf 제외 메타 `sold`를 내부적으로 재사용하지만 이 시점에는 sales를 올리지 않는다. `StockShelf.refresh_stock(0)`로 기존 재고 판정/라벨을 즉시 재계산하며 별도 수량을 수동 차감하지 않는다.
- `valid_goods()`는 남은 실제 예약과 Basket의 상품 종류·수량을 함께 확인한다. `finish()`는 전량 픽업·Scan 완료 후 Basket 가격만 sales에 한 번 더하고 비운다. 이미 제거된 상품을 재삭제하지 않는다. 표시 purchase_total도 픽업 가격 스냅샷에 맞춘다.
- Patience 탈출은 이미 챙긴 Basket 가격만 unpaid_loss에 더하고 비운다. 상품은 복원하지 않는다. 전혀 챙기기 전 품절은 손실 0. 여러 종류 중 앞 Shelf에서 챙긴 뒤 뒤 Shelf가 품절되는 경우도 이미 챙긴 부분만 손실 처리한다. resolved와 Basket clear로 중복 집계를 막는다.
- 상품 아이콘별 초록 `✓`는 해당 종류 픽업 시 표시된다. 수량별 기존 아이콘을 그대로 사용하며 텍스트 대사/3D 소지품/효과 Manager는 없다. 체크가 표정과 겹치지 않도록 표정 높이를 2.4m, 체크를 아이콘 위 0.23m로 조정했다. 단순 즉시 제거를 사용하며 별도 Tween은 없다.
- Player Grab/Throw 또는 취객 물리 접촉으로 상품의 정상 재고 조건이 깨지면 같은 품절 경로를 탄다. 구매 예약이 실제 상호작용을 잠그지 않는다. Cart/Drunk/Carry/Delivery 물리 코드는 변경하지 않았다. 카트 밀착 반복 Damage는 계속 Known Issue로 유지한다.
- `AGENTS.md`와 `.agents/skills/godot-testing/SKILL.md`에 사용자 Godot 테스트 사전 허가를 추가했다. 임포트, headless/창 모드 smoke, 회귀, Main, 테스트 씬, 로그 검사를 재확인 질문 없이 자동 실행한다. 정상 검증 범위 밖 작업이나 실행 환경의 명시적 승인 요구만 예외이며 샌드박스 권한/검사 기준을 우회하지 않는다.
- 변경 파일: `basic_customer.gd`, `customer_manager.gd`, `stock_shelf.gd`, Agent/검사 Skill, README, 이 문서. 신규 `tests/prompt5_2_smoke.gd` 및 UID. 기존 Prompt 4의 실물 간섭 검증을 SHOP 직전으로 옮겼고 Prompt 5.1의 실물 유지 검증을 Basket 전환 검증으로 갱신했다. 기존 입력/Queue/금전/품절/분산 검사는 유지한다. Prompt 0~3.1 테스트는 수정하지 않았다. Prompt 5의 마지막 계산 병행 fixture는 아래 이유로 초기 조건만 안정화했다.
- 첫 신규 검사 `.godot/p52_first.log`는 마지막 테스트에서 CharacterBody형 Queue에 RigidBody 취객을 `has()`로 조회해 타입 오류가 났다. 신규 테스트의 조회를 Queue 비어 있음/일반 손님 수 검사로 수정했다. 게임 코드 오류로 숨기거나 실패 로그를 삭제하지 않는다. 수정한 Skill 형식 검증은 통과했다.
- 첫 전체 회귀의 Prompt 5는 Carry 이동 1개와 최종 계산 입력/매출 3개가 실패했다(`.godot/p52_regression_first_prompt5.log`). 초기 실패는 포커스 상태를 기록하지 않아 원인을 단정하지 않는다. 상태만 기록하는 `.godot/p52_focus_probe.gd` 진단 재실행에서는 포커스가 유지됐고 Carry는 통과했지만 계산 고객이 먼저 퇴장해 기존 wait_checkout의 freed 참조 오류와 매출 실패가 발생했다. 랜덤 취객이 정상 예약 재고를 방해할 수 있는 fixture였다. 마지막 계산 병행 구간에서만 취객 `wander_speed=0`, 속도 0으로 두고 실제 취객 존재도 확인하도록 했다. 앞선 실제 배회/상품 충돌/파손/Carry/카트 제거 검사는 그대로이며 신규 5.2에서 취객 접촉→품절을 별도로 검증한다. 게임 취객 로직은 바꾸지 않았고 이 진단 실패 로그도 보존했다.
- 수동 확인: Can×2 픽업에서 정확히 두 실물/Count 감소와 두 체크 → 여러 종류 각각 픽업 → Scan/Pay 때 새로 진열한 상품 보존 → Patience 탈출 손실 → SHOP 직전 Grab/취객 간섭 품절. 정해진 목록은 기존 `Customers.spawn_customer([&"can", &"can", &"watermelon"])`로 재현한다. 별도 새 입력/콘텐츠는 없다.
- 다음 단계: 사용자 수동 확인 뒤 Lost Child 요청 시 기존 Character Carry 재사용을 검토한다. Lost Child/부모/인계 및 다른 특수 손님/라운드/정산/멀티플레이는 아직 구현하지 않았다.

### Prompt 5.2 최종 검사 — 2026-09-29

**총 420개 통과, 최종 실패 0개.** Godot 4.7.2 임포트 성공. Main은 headless, fixed-fps 60, 7,200프레임(시뮬레이션 120초) 동안 배송 도착/출발까지 정상 실행했다. 최종 `.godot/final52_*.log`의 SCRIPT ERROR/ERROR:/FAIL:는 0건이다. 이전 실패 이력은 위 항목과 별도 로그에 보존했다.

| Prompt | 통과 | 실패 |
| --- | ---: | ---: |
| 0 | 22 | 0 |
| 1 | 48 | 0 |
| 1.1 | 40 | 0 |
| 2 | 41 | 0 |
| 2.1 | 28 | 0 |
| 3 | 32 | 0 |
| 3.1 | 29 | 0 |
| 4 | 54 | 0 |
| 5 | 33 | 0 |
| 5.1 | 36 | 0 |
| 5.2 | 57 | 0 |

- 신규 실측: Can×2+Watermelon×1은 두 Shelf에서 순차 픽업 후 $60 결제, 결제 직전 추가한 Can은 살아 있는 Stock 1개로 유지. Can×3 중 실제 물체 하나를 $7로 바꾼 경우 Basket/표시 금액 $17 유지. 미결제 Can 손실 $5, 일부 픽업 후 품절도 실제 챙긴 Can $5만 한 번 기록했다.
- Cart Bomb 회귀는 적재 5개 중 2개 이탈, 차체/개별 상품 각각 타격을 확인했다. 취객 회귀는 직접 Carry 및 카트 발사 제거 총 2회, 취객 존재 중 정상 매출 $5를 확인했다.
- `.godot/p52_pickup.png`를 열어 빈 Can Shelf(0/8), Can 아이콘 위 초록 체크 두 개, 아직 픽업하지 않은 Watermelon 실물(1/5)과 미완료 아이콘을 확인했다. 체크를 키우고 표정을 올린 최종 화면도 확인했다. 장시간 사람 수동 플레이 검증을 대신한다고 해석하지 않는다.
- 수정한 godot-testing Skill은 quick_validate.py 통과, `git diff --check` 오류 없음. `project.godot`의 이전 K키 직렬화 변경은 이번 작업에서 수정하지 않았다. 커밋하지 않았다.
- 남은 제한: 현재 마트 배치에 맞춘 waypoint, 통로 봉쇄 시 정체, 아이콘이 시점/다른 라벨에 따라 겹칠 수 있음, 초기 물리 테스트 산포 및 창 포커스 영향. 카트 밀착 반복 Damage는 요청대로 보존. 새 gameplay 오류가 최종 자동 검사에서 확인되지는 않았지만 사용자 수동 확인은 필요하다.

전체 재실행 시 아래 명령을 사용한다. 테스트 실행 자체에 사용자 확인을 다시 받지 않으며, 실행 환경이 요구하는 권한 절차만 따른다. 테스트 중 다른 창 클릭/Alt+Tab은 입력 fixture에 영향을 줄 수 있다.

```powershell
$martGodot = 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe'
& $martGodot --headless --path . --editor --import --quit 2>&1 | Tee-Object .godot/check52_import.log
foreach ($stage in @('5_2','0','1','1_1','2','2_1','3','3_1','4','5','5_1')) {
    & $martGodot --path . --script "res://tests/prompt${stage}_smoke.gd" 2>&1 | Tee-Object ".godot/check52_prompt${stage}.log"
}
& $martGodot --headless --path . --fixed-fps 60 --quit-after 7200 2>&1 | Tee-Object .godot/check52_main.log
```

## Prompt 5.1 — Agent 지침 + 실제 구매 Shelf 방문 (구현·자동 검증 완료)

- 사용자 수동 피드백: Prompt 5의 Drunk Customer/Character Carry에는 큰 문제가 없었으나 일반 손님이 실제 상품 앞을 방문하지 않았다. 이번 범위는 그 쇼핑 표현 수정과 Agent 문서 구조 추가다. Lost Child 및 다른 콘텐츠는 추가하지 않았다.
- 새 최상위 지침 `AGENTS.md`와 `.agents/skills/gameplay-development/SKILL.md`, `godot-testing/SKILL.md`, `bug-fix/SKILL.md`를 생성했다. 세 Skill은 YAML name/description을 포함한다. 각각 조작감/시스템 상호작용, 기존 Godot·회귀 절차, 원인 확인·최소 수정·emergent behavior 보존을 담당한다. 이번 구현에서도 세 문서를 읽고 적용했다.
- 실제 원인: `CustomerManager.spawn_customer()`가 모든 구매 목록에 동일한 왼쪽 통로 waypoint를 주었고, `BasicCustomer`는 STORE waypoint가 비면 곧바로 `join_queue()`를 호출했다. 기존 예약/실제 판매는 이미 결제 시 처리했지만, 해당 상품의 Shelf 방문 검증과 쇼핑 행동이 없었다.
- `StockShelf`에 실제 앞면(local +Z) 기준 Shopping Point를 추가했다. 기본 3개, Inspector `shopping_point_count` 2~4, `shopping_front_distance=1.35m`, 가로 위치 -0.95~+0.95m. 현재 마트의 180도 회전 Shelf에서도 앞면은 월드 Z≈4.65가 된다. 표시용 디버그 오브젝트/Release UI는 추가하지 않았다.
- Shelf의 `_shopping_users`는 공간 사용 예약만 담당한다. 실제 상품 예약 `_claims`와 분리한다. 해당 손님의 실제 예약 상품에 가장 가까운 빈 Point를 고르고, 모두 차면 앞 통로의 분산된 대기 위치에서 재시도한다. 정상 쇼핑 후 포인트에서 벗어날 때 반환하며 품절/퇴장/노드 삭제 때도 반환한다.
- 손님 `shopping_types`는 구매 목록에서 중복을 제거한 종류 순서이며, `visited_types`는 완료한 종류다. Can×2+Watermelon×1은 Can 한 번/Watermelon 한 번을 방문한다. 실제 상품 참조와 수량은 그대로 유지한다.
- 상태는 STORE(진입/실제 Shelf 접근) → SHOP → 다음 STORE/SHOP → Queue 접근 → QUEUE → CHECKOUT → EXIT다. 기존 enum 값은 유지하고 SHOP만 뒤에 추가했다. `shopping_time=0.8초`(Inspector 0.5~1.5), Point 근처에서만 시간을 줄이며 Shelf 방향으로 회전하고 몸통을 약간 기울인다. 구매 아이콘과 앞쪽 작은 방향 표시를 사용한다. 상품을 들고 가지 않는다.
- 현 마트 배치용 간단한 waypoint로 진열대 앞 통로와 오른쪽 끝을 돌아 Queue에 진입한다. 좌우 이동 경로 높이(Z)를 구분하며 본격 Navigation/Crowd AI는 없다. Shelf 앞 품절 손님은 앞 통로→왼쪽 측면→출구로 돌아가 진열대 내부를 가로지르지 않는다.
- 이동/SHOP 중에도 기존 `valid_goods()`를 사용한다. 상품 이동/Grab/파손이면 기존 DISAPPOINTED/Exit 및 예약 해제를 실행한다. `finish()`의 원자적 재검증·매출/손실·실물 제거 코드는 변경하지 않았다. Patience는 기존처럼 Queue 진입 후에만 감소한다.
- 변경 코드: `scripts/systems/stock_shelf.gd`, `customer_manager.gd`, `basic_customer.gd`. 신규 검사: `tests/prompt5_1_smoke.gd`. Grab/Throw/Cart/Delivery/Drunk 코드와 기존 테스트는 이번 변경에서 그대로 유지한다. README는 사용자 실행/조작법 변경이 없어 수정하지 않는다.
- 알려진 제한: 현재 마트 좌표에 맞춘 통로이므로 Shelf를 옮길 때 동선도 검토해야 한다. 상품/카트가 막으면 손님은 정체될 수 있으며 복잡한 회피는 없다. 쇼핑 중 카트에 밀려 Point를 벗어나면 복귀할 때까지 쇼핑 시간이 멈춘다. Queue 순서는 실제 도착 순서이며 서로 다른 쇼핑 경로에서 생성 순서와 달라질 수 있다. 카트 접촉 반복 피해는 요청대로 보존한다.
- 수동 확인: Can만 진열→해당 손님이 앞면 Point에서 멈추는지, 2종 구매→두 Shelf 방문, 생성 간격 축소→Point 분산, 이동 중 예약 상품 Grab→품절·공간 예약 해제, 취객/카트/진열/계산 병행을 확인한다. 특정 구매 목록은 기존 `Customers.spawn_customer([&"can", &"watermelon"])` API로 재현할 수 있고 새 디버그 키/UI는 만들지 않았다.
- 다음 후보는 Lost Child다. Character Carry 기반은 유지되며 미아/부모/인계는 아직 구현하지 않았다. 아래 Prompt 0~5 기록은 이전 단계의 이력으로 보존한다.

### 연결 복구 후 확인 — 2026-09-29

- 재개 시 `git status` 및 실제 diff부터 확인했다. Agent 문서 4개, 쇼핑 수정 3개 스크립트, `tests/prompt5_1_smoke.gd`와 UID는 이미 존재했다. 신규 검사 36개 통과 로그도 남아 있어 중복 구현하지 않았다. 미완료 작업은 전체 회귀 검증과 최종 기록이었다.
- 재개 시 tracked 수정은 PROJECT_NOTES.md, project.godot, basic_customer.gd, customer_manager.gd, stock_shelf.gd였고 Agent 문서/새 검사는 untracked였다. 아래 Prompt 5 당시의 Git 상태와 구분한다. 이번 작업에서 commit/reset/clean은 하지 않는다.
- `project.godot`에는 기존 `debug_spawn_drunk` K키 입력의 확장된 직렬화와 빈 줄 변경이 있었다. 재개 전에 존재한 변경을 그대로 보존했으며 새 입력 기능은 추가하지 않았다.
- 이전 `final51_*` 검사에서 일부 입력 검사가 실패했다. `.godot/p51_charge_probe.log`에 우클릭 Charge 도중 `mouse_mode=2, focus=true`에서 `mouse_mode=0, focus=false`로 바뀌고 속도가 거의 0이 된 증거가 있다. 게임의 정상 포커스 해제/Charge 취소를 우회하거나 기존 검사를 약화하지 않고 실제 창을 하나씩 열어 전체를 재검사한다. 이전 실패 로그는 보존한다.
- 재개 검사 로그는 `.godot/resumed51_import.log`, `resumed51_prompt{0,1,1_1,2,2_1,3,3_1,4,5,5_1}.log`, `resumed51_main.log`에 기록한다. `.godot`는 Git 제외이므로 다른 체크아웃에서는 아래 명령으로 재생성한다.

### Prompt 5.1 최종 검증과 다음 세션 시작점

재개 후 게임 코드/기존 테스트를 다시 수정하지 않고, 임포트 → 신규 5.1 → 기존 0~5 → Main 순서로 전체 검사를 완료했다. **363개 통과, 실패 0개. 최종 로그 SCRIPT ERROR/ERROR:/FAIL: 0건.** 이전 실패 기록을 삭제하거나 최종 결과로 덮지 않았다.

| Prompt | 통과 | 실패 |
| --- | ---: | ---: |
| 0 | 22 | 0 |
| 1 | 48 | 0 |
| 1.1 | 40 | 0 |
| 2 | 41 | 0 |
| 2.1 | 28 | 0 |
| 3 | 32 | 0 |
| 3.1 | 29 | 0 |
| 4 | 54 | 0 |
| 5 | 33 | 0 |
| 5.1 | 36 | 0 |

- Godot 4.7.2 프로젝트 임포트 성공. Main은 headless/fixed-fps 60/7,200프레임(시뮬레이션 120초) 동안 배송 도착·출발까지 오류 없이 실행했다. 입력 회귀는 headless가 아닌 실제 창으로 순차 실행했다.
- 신규 검사: Can×2+Watermelon×1이 두 Shelf를 각각 한 번 방문하고 실제 앞면 도착/바라보기/쇼핑 정지를 확인했다. 3회 Scan+Payment로 $60 매출 및 실제 상품 3개 제거를 검증했다. 다중 Point 점유·반환, 실제 상품 가까운 Point 선호, 이동 중 예약 상품 Grab→품절→실제 퇴장도 통과했다.
- 기존 검사: 6명 모두 Queue 도착, 최소 간격 약 0.981m. Cart Bomb은 적재 5개 중 2개 이탈, 상품 타격 3회/차체 타격 1회. 취객은 직접 Carry/카트 Launch로 각각 제거되어 drunks_removed=2, 취객 존재 중 정상 계산 $5 성공. 수치는 한 번의 물리 실행 측정이며 결정적 결과를 보장하지 않는다.
- `.godot/p51_shopping.png`를 실제로 열어 Can Shelf 앞 세 손님의 분산 배치를 확인했다. 자동 스크린샷 확인이며 장시간 사람이 직접 플레이한 손맛 검증을 대체하지 않는다.
- Agent 문서 4개 내용 확인 및 세 Skill의 `quick_validate.py` 검사 모두 통과. `git diff --check` 오류 없음. README는 조작법 변경이 없어 그대로다.

재실행 예시(프로젝트 루트 PowerShell, 입력 검사 중 다른 창 클릭/Alt+Tab 금지):

```powershell
$martGodot = 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe'
& $martGodot --headless --path . --editor --import --quit 2>&1 | Tee-Object .godot/check51_import.log
foreach ($stage in @('5_1','0','1','1_1','2','2_1','3','3_1','4','5')) {
    & $martGodot --path . --script "res://tests/prompt${stage}_smoke.gd" 2>&1 | Tee-Object ".godot/check51_prompt${stage}.log"
}
& $martGodot --headless --path . --fixed-fps 60 --quit-after 7200 2>&1 | Tee-Object .godot/check51_main.log
```

다음 세션은 이 Prompt를 재구현하지 않는다. 먼저 사용자 수동 테스트 결과를 확인한다: (1) 단일 종류 Shelf 앞 도착, (2) 2종 Shelf 방문, (3) 손님 증가 시 분산, (4) 예약 상품 제거 시 품절, (5) 카트/진열/취객/계산 병행. 고정 waypoint·막힌 통로 정체·Point 수 제한은 남아 있다. **카트 밀착 반복 Damage는 의도적으로 수정하지 않았다.** 그 외 새로 확인된 자동 검사 실패는 없다. 이후 Lost Child 요청이 오면 기존 Character Carry를 재사용할 수 있으나 미아/부모/인계 로직은 아직 구현하지 않았다.

## 다음 세션을 위한 인수인계 — 2026-09-29 (Prompt 5 당시 기록)

**아래 인수인계는 Prompt 5 완료 당시 기준이다. 최신 상태는 위 Prompt 5.1 항목을 먼저 확인한다. 다음 기능 후보는 Lost Child이며 아직 구현하지 않았다.** 이 문서는 현재 구현 사실, 이전 검증 기록, 다음 작업 제안을 구분한다. 아래 과거 단계의 수치는 당시 기록이며 Prompt 5 당시 전체 결과는 **327개 통과**다.

이번 인수인계 작업에서는 실제 파일과 보관된 최종 로그를 읽어 문서만 보완했다. 게임 코드를 변경하거나 Godot 검사를 새로 실행하지 않았다. 아래 통과 결과는 직전 Prompt 5 구현 종료 시 실행한 기록이다. 자동 검사의 입력·물리 검증과 화면 확인을 사람이 장시간 직접 플레이한 결과로 해석하지 않는다.

### 1. 현재 작업 위치와 즉시 재개 순서

- 프로젝트 루트: `C:\Users\user\orca\workspaces\ProjectA\develop`.
- Windows PowerShell 환경. 실행 파일은 아래 Godot 경로를 그대로 사용한다. 새 엔진 설치/이름 변경/PATH 검색은 하지 않는다.
- 기본 실행: `project.godot` → `scenes/main/main.tscn` → `MartGraybox`. Main Inspector의 `start_in_prototype=false`가 기본이다.
- 물리 전용 룸: `scenes/test/prototype_test_room.tscn`을 F6로 실행하거나 Main에 `-- --prototype` 인수를 전달한다. 기본 F5 마트에 A~E 테스트 큐브/피해 더미가 모두 있는 것은 아니다.
- 첫 확인: F5 → 5초 뒤 배송 → 상품을 같은 색 Shelf에 진열 → 일반 손님 계산 → K로 취객 생성 → Carry/카트로 출구 제거. 기존 시스템을 다시 만들지 않는다.
- 다음 수정 전에는 해당 책임 파일과 상속받는 테스트를 확인한다. 특히 `prompt5_smoke.gd`는 Prompt 4 헬퍼, Prompt 4는 Prompt 1 헬퍼를 재사용한다. 공통 테스트 헬퍼를 바꾸면 다른 단계에도 영향을 준다.
- 인수인계 시 Git에는 README 수정과 `.gitignore`, `PROJECT_NOTES.md`, `project.godot`, `scenes/`, `scripts/`, `tests/`의 untracked 상태가 남아 있다. 구현물이 모두 커밋되었다고 가정하지 않는다. `git clean`, reset 또는 프로젝트 재생성으로 지우지 않는다. 이 작업에서 커밋하지 않았다.
- `.gitignore`는 `.godot/`, `*.tmp`를 제외한다. `.godot` 안의 로그·스크린샷은 로컬 증거이며 다른 체크아웃에는 없을 수 있다. 없으면 테스트를 다시 실행한다. 스크립트의 `.gd.uid`는 Godot가 생성한 식별 파일이다.
- 이 환경에서 `rg`는 사용 불가했던 이력이 있어 PowerShell `Get-ChildItem`/`Select-String`을 사용했다. 한글 문서는 `Get-Content -Encoding UTF8`로 읽는다. Godot 텍스트 씬은 UTF-8 BOM 때문에 `Expected '['` 임포트 오류가 났던 이력이 있으므로 UTF-8 **BOM 없이** 저장한다.
- Git 소유권 경고가 나면 명령별 `git -c safe.directory=C:/Users/user/orca/workspaces/ProjectA/develop ...`를 사용했던 환경이다. 전역 설정 변경이나 파일 소유권 변경은 하지 않았다.

### 2. 구현 단계 요약

| 단계 | 현재 유지되는 결과 |
| --- | --- |
| Prompt 0 | Godot 기반, Main/테스트 룸, 1인칭 WASD·마우스·중력·점프·충돌·Esc, Action 입력 |
| Prompt 1 | 공통 물리 상품 Grab/Carry/Drop/Throw, price/weight, 충돌 피해·넉백, A~E 및 테스트 타깃 |
| Prompt 1.1 | 우클릭 Press/Hold/Release Charge Throw, 작은 게이지, 무게·가격·충전량 결합 |
| Prompt 2 | 실제 카트, 물리 적재·탑승·밀기/당기기·Charge Launch·Cart Bomb·경사로·전도 |
| Prompt 2.1 | 이동 의도 직접 전달, 보유 카트 충돌 예외, 비상 거리, 플레이어의 RigidBody 밀기 |
| Prompt 3 | Mart Graybox, 배송 트럭/팔레트, 3종 물리 상품, 올바른 진열/품절/재Grab 기반 |
| Prompt 3.1 | 빠른 카트 조향·가속, 완만한 적재 패널티, Loading/Backroom→넓은 후면문→Store 직선 동선 |
| Prompt 4 | 일반 손님, FIFO Queue, 아이콘 구매 목록, Scan/Payment, Patience, Sales/Unpaid Loss |
| Prompt 5 | 취객, 공통 Character Carry/Drop, 상품 흔들림/파손, 카트 운반, 외부 제거와 통계 |

최종 목표는 2~4인 협동이지만 **현재 실행은 로컬 1인 프로토타입**이다. 네트워크, 역할 배정, 실제 라운드 및 저장 기능은 없다. 현재 금전 수치는 개별 시스템의 세션 누적값이며 통합 자금/Profit이 아니다.

### 3. 파일 지도와 변경 이력

경로는 프로젝트 루트 기준이다. 책임을 찾을 때 이 표부터 확인한다.

| 파일/경로 | 책임 및 현재 상태 |
| --- | --- |
| `project.godot` | 실행 씬·렌더러·Input Map. Prompt 5에서 `debug_spawn_drunk`(K) 추가 |
| `scripts/main.gd`, `scenes/main/main.tscn` | Mart/Prototype 선택·인스턴스 생성 |
| `scripts/player/player_controller.gd`, `scenes/player/player.tscn` | CharacterBody 플레이어·카메라·중력·몸 밀기. Prompt 5에서 캐릭터 운반 속도 배율과 보유 대상 중복 밀기 예외 추가 |
| `scripts/interaction/player_interaction.gd` | ray 후보 선택·한 대상 소유·Grab/Drop·Charge/UI·목표 sweep. Prompt 5에서 CarryableCharacter 판별/투척 금지 추가 |
| `scripts/interaction/grabbable_body.gd` | RigidBody 상품 데이터·운반·첫 충돌 피해. Prompt 5에서 변경하지 않음 |
| `scenes/interactables/test_object.tscn` | 테스트 큐브 공통 씬. A~E 인스턴스 데이터는 Prototype 룸에서 지정 |
| `scenes/interactables/products/can.tscn`, `watermelon.tscn`, `appliance.tscn` | 실제 업무용 3종 상품 형태·price·weight·product_type |
| `scripts/interaction/shopping_cart.gd`, `scenes/interactables/shopping_cart.tscn` | 카트 물리·손잡이·제어·적재·발사·충돌. Prompt 5에서 게임 로직/씬 변경하지 않음 |
| `scripts/interaction/test_damage_target.gd`, `scenes/test/test_damage_target.tscn` | HP·넉백·로그를 가진 물리 검증 더미. 실제 적/보스 시스템이 아님 |
| `scenes/test/prototype_test_room.tscn`, `scenes/test/cart_test_zone.tscn` | 기존 물리 테스트 공간·A~E·카트·타깃·경사로 유지 |
| `scripts/systems/graybox.gd` | primitive 박스/표지 생성 공통 도우미 |
| `scripts/systems/mart_graybox.gd`, `scenes/mart/mart_graybox.tscn` | 마트 정적 공간과 Player/Cart/Shelves/Delivery/Customers 배치. Prompt 5에서 Drunks 노드·실제 전면 출입구·외부 바닥 추가, 문 표시는 바닥 띠로 변경 |
| `scripts/systems/delivery_manager.gd` | 배송 시간·트럭·팔레트·실물 생성·하역/잔류 판정 |
| `scripts/systems/stock_shelf.gd`, `scenes/interactables/stock_shelf.tscn` | StockZone·안정화 대기·정상 재고·현재 상태 재검증 |
| `scripts/systems/basic_customer.gd`, `scenes/interactables/basic_customer.tscn` | 일반 손님 CharacterBody의 매장 방문·대기·표정·퇴장·카트 반응 |
| `scripts/systems/customer_manager.gd` | 일반 생성 주기·구매 참조 예약·Queue·판매/미결제 거래·제거 |
| `scripts/systems/checkout.gd`, `scenes/interactables/checkout.tscn` | 실제 SCAN/PAY 버튼·ray/E·상품별 스캔 진행·간단한 UI |
| `scripts/systems/purchase_icons.gd` | 외부 에셋 없이 상품별 모양/색상과 스캔 체크 표시 |
| **`scripts/interaction/carryable_character.gd`** | **Prompt 5 신규:** 공통 물리 캐릭터 Carry/Drop, 운반자 충돌 예외, 접지/카트 지지 판정 |
| **`scripts/systems/drunk_customer.gd`**, **`scenes/interactables/drunk_customer.tscn`** | **Prompt 5 신규:** 취객 고유 배회·흔들림·상품 방해/파손, 보라색 캡슐/표정 |
| **`scripts/systems/drunk_test_manager.gd`** | **Prompt 5 신규:** K 생성 제한·외부 제거 구역·drunks_removed/broken_product_value·간단한 표시 |
| **`tests/prompt5_smoke.gd`** | **Prompt 5 신규:** 실제 입력/물리 Carry·Drop·벽·투척 차단·파손·카트 운반/제거·계산 병행 |
| `tests/prompt0_smoke.gd` ～ `tests/prompt4_smoke.gd` | 기존 단계 회귀. Prompt 5에서 `prompt2_smoke.gd`의 Cart Bomb 수신 타깃만 stationary로 변경; 차체 넉백 검사는 유지 |
| `README.md` | 실행·현재 키 조작·수동 시나리오·검사 실행 안내. Prompt 5 조작 반영 |
| `PROJECT_NOTES.md` | 이 인수인계와 설계·기본값·검증 기록. 이번 문서 정리 요청에서 수정한 유일한 파일 |

### 4. 시스템 연결부 — 다음 변경 시 지킬 계약

- `Player/Interaction.held_object`는 `RigidBody3D` 하나다. `GrabbableBody`, `ShoppingCart`, `CarryableCharacter`가 `holder`, `begin_carry(controller, player)`, `end_carry()`를 공유한다. 일반 손님은 CharacterBody3D라 이 후보에 들어가지 않는다.
- 상품과 캐릭터는 `carry_radius`/`hold_target`을 사용하고, 카트는 `update_control()`로 분기한다. 상품 Carry 튜닝과 캐릭터 Carry 튜닝은 별도 변수다. 새 캐릭터는 자신 크기에 맞는 충돌체와 carry_radius가 필요하다.
- CharacterCarry는 입력 단계와 `throw_held()` 내부 모두에서 Charge/Throw를 거부한다. 대상만 추가하면서 실수로 상품 `price/weight/launch()` 경로에 보내지 않는다. 한 플레이어가 상품+캐릭터를 동시에 들 수 없다.
- `CarryableCharacter._integrate_forces()`가 보유 중 추종/자유 상태 `_free_motion()`을 나눈다. `_physics_process()`는 Drop 후 충돌 복구를 맡는다. 파생 캐릭터가 `_ready()`/`_physics_process()`를 override하면 필요한 `super` 호출을 유지한다. `_exit_tree()` 충돌 정리도 보존한다.
- Character Drop은 중력 복구와 잔여 속도 최대 2m/s 제한을 적용한다. 운반자 충돌은 수평 간격 >0.8m 또는 수직 간격 >1.8m로 분리된 후 복구한다. 카트 Drop의 즉시 충돌 복구 방식과 혼동하지 않는다.
- 상품 진열의 권위는 `StockShelf`다. 구매나 취객 로직에서 stock_count를 직접 증감하지 않는다. `stocked_objects`와 `has_stock()`로 실제 물체/현재 위치/보유/삭제 상태를 확인한다.
- `CustomerManager._claims`는 같은 물체의 중복 구매 배정 방지용이며 플레이어 상호작용 잠금이 아니다. 재고가 이동/파손되면 기존 요청을 다른 물체로 자동 대체하지 않고 품절 종료한다. 판매와 미결제 모두 `finish()`가 유효 물체 전부를 검증한 뒤 한 번만 제거/집계한다.
- 일반 손님 `sales`/`unpaid_loss`는 `Customers`, 취객 `drunks_removed`/`broken_product_value`는 `Drunks` 노드 소유다. Delivery의 Delivered/Unloaded/Left Behind는 별도 로그/last_result다. 세션 종료 시 모두 초기화된다.
- 취객 `product_broken(value)` 신호는 테스트 매니저의 `_record_breakage()`에 연결된다. 독립적으로 취객 씬을 배치하면 이 신호를 연결해야 금전 누적도 된다. Broken Products는 모든 충돌의 공통 파손 시스템이 아니라 현재 취객 파손만 기록한다.
- 카트 `cargo`는 `Array[GrabbableBody]`다. NPC를 강제로 append하면 라벨/price/투척 피해 코드와 충돌한다. 캐릭터는 실제 6kg 바디로 접촉하지만 effective_mass 및 상품 Load UI 합계에는 포함되지 않는 현재 한계를 유지/명시한다.
- 고객 동선·Drunk 목표·생성·외부 제거에는 현재 마트 좌표가 하드코딩되어 있다. Drunks/Customers는 원점 배치 기준이다. 마트 레이아웃이나 노드 위치를 바꾸면 여러 좌표와 테스트를 함께 검토해야 한다.
- 일반 손님은 Entrance **안쪽**의 기존 exit_position(-3,0.01,10.8)에 도착하면 제거된다. 취객 제거는 문 **밖** 별도 Area다. 일반 손님을 취객 제거 카운트에 넣지 않는다.

### 5. 현재 조작과 작업 동선

| 입력 | 동작 |
| --- | --- |
| WASD / 마우스 / Space | 이동 / 시점 / 점프 |
| 좌클릭 (`grab`) | 바라보는 상품·카트 손잡이·취객 잡기 / 보유 대상 놓기 |
| 우클릭 (`throw`) | 상품·카트만 누르기 시작→충전→Release 투척/발사. 취객에는 효과 없음 |
| E (`interact`) | 계산대 안쪽에서 SCAN/PAY를 바라보고 처리 |
| K (`debug_spawn_drunk`) | 마트 입구에 테스트 취객 생성. 자동 이벤트 확률은 없음 |
| Esc | 마우스 잠금 해제/복귀; 충전 취소 |
| F8 → F5 | Godot 에디터에서 실행 종료/새 세션 시작. 게임 자체 리셋 키가 아님 |

후면 배송/Backroom → 폭 5m 중앙문 → Store의 기본 배송 경로는 직선이다. 전면 왼쪽 Entrance는 폭 4m 출입구, 계산대는 전면 오른쪽 (5,0,10), 조작자는 +Z 쪽에 선다. 진열하지 않은 초기에는 정상 구매 재고가 없으므로 일반 손님이 품절 퇴장하는 것이 정상이다.

### 6. 실행·회귀 검사 재현 명령

프로젝트 루트 PowerShell에서 실행한다. Godot 실행은 현재 도구 환경의 권한 정책에 따라 승인 실행이 필요할 수 있다. 다음 스크립트의 실행 파일 경로를 바꾸지 않는다.

```powershell
$martGodot = 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe'
& $martGodot --headless --version
& $martGodot --headless --path . --editor --import --quit 2>&1 | Tee-Object -FilePath .godot/check_import.log | Out-String
& $martGodot --path .
# 별도 물리 테스트 룸:
# & $martGodot --path . -- --prototype
```

자동 검사는 게임/에디터의 다른 실행을 종료한 후 **창 모드, 순차 실행**한다. 여러 Godot 테스트 창을 동시에 띄우거나 검사 중 마우스/키보드/Alt+Tab을 조작하면 포커스·입력 결과가 달라질 수 있다. 전체 검사는 수 분 이상 걸릴 수 있으며 모든 검사가 20초 안에 끝나는 것은 아니다.

```powershell
$martGodot = 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe'
$martSuites = @('0','1','1_1','2','2_1','3','3_1','4','5')
foreach ($suite in $martSuites) {
    & $martGodot --path . --script "res://tests/prompt${suite}_smoke.gd" 2>&1 |
        Tee-Object -FilePath ".godot/check_prompt${suite}.log" | Out-String
    Write-Output "Prompt $suite exit=$LASTEXITCODE"
}
# Main: 실제 120초 대기가 아니라 고정 프레임 시간으로 120초 시뮬레이션.
& $martGodot --headless --path . --fixed-fps 60 --quit-after 7200 2>&1 |
    Tee-Object -FilePath .godot/check_main.log | Out-String
Get-ChildItem .godot/check_*.log | Select-String -Pattern 'SCRIPT ERROR|ERROR:|FAIL:'
```

GUI exe 출력을 파이프로 받아 실행 완료를 기다리는 방식이다. 헤드리스는 임포트/Main 로딩·시간 흐름 확인에만 사용한다. 입력 검사에 `--headless`를 붙이지 않는다. `error_after_0.5s`는 정상 측정 로그이므로 단순히 `error`라는 단어만 검색해 실패로 오인하지 않는다.

| 검사 스크립트 | 최근 최종 PASS | 핵심 검사 |
| --- | ---: | --- |
| `tests/prompt0_smoke.gd` | 22 | 입력·이동·점프·카메라·바닥/벽·마우스 잠금 |
| `tests/prompt1_smoke.gd` | 48 | 생성/데이터·거리·Grab/Drop·Carry·실제 투척·가격/중량 피해 |
| `tests/prompt1_1_smoke.gd` | 40 | 충전/Release·취소·UI·비행·피해/넉백 |
| `tests/prompt2_smoke.gd` | 41 | 카트·실제 적재·Launch·피해/넉백·Cart Bomb·탑승·전도/복원 |
| `tests/prompt2_1_smoke.gd` | 28 | 직접 구동·충돌 예외·거리·몸 밀기·기존 Launch |
| `tests/prompt3_smoke.gd` | 32 | 배송·실물·하역/잔류·진열/제거/오진열/초과 진열 |
| `tests/prompt3_1_smoke.gd` | 29 | 빠른 카트·적재 패널티·직선 후면 동선 |
| `tests/prompt4_smoke.gd` | 54 | 고객·재고 예약·Queue·Scan/Pay·품절·손실·6명 스트레스 |
| `tests/prompt5_smoke.gd` | 33 | 취객·Carry/Drop·벽·파손·직접/카트 제거·계산 병행 |
| **총계** | **327** | 최종 로그의 SCRIPT ERROR / ERROR / FAIL = 0 |

증거: `.godot/final5_prompt*.log`, `final5_import.log`, `final5_main.log`, `final5_preview.log`. 시각 확인: `.godot/p5_drunk.png`, `.godot/p5_checkout.png`. `.godot/p5_preview.gd`는 로컬 화면 확인 도우미일 뿐 정식 게임/회귀 테스트 진입점이 아니다.

### 7. 남은 문제와 의도된 제한

| 항목 | 관찰/현재 처리 | 다음 세션의 주의점 |
| --- | --- | --- |
| 카트 밀착 반복 피해 | 사용자 지시로 보존 | 전투 시스템 완성 후 재검토. 지금 임의로 쿨다운/피해 규칙을 수정하지 않는다 |
| 물리 검사 변동 | Prompt 3.1 가속/제동 최초 실패→동일 코드 재실행 통과 | 원인 확정 아님. 실패 로그를 보존하고 초기 적재 상태·입력·접촉을 조사한다. 성공할 때까지 무조건 반복하지 않는다 |
| Cart Bomb 검사 범위 | 움직이는 더미의 상품 명중 두 번 실패; 검사 수신 타깃만 넉백 OFF로 분리 | 차체 넉백은 같은 파일의 별도 실제 충돌 검사로 유지. 고정 수신기 통과가 모든 이동 타깃 명중을 보장하지 않음 |
| NPC 길찾기 | 일반 손님 고정 waypoint, 취객 랜덤 목표 | 상품/카트로 막으면 정체 가능. 내비게이션/막힘 복구는 미구현 |
| 생성 입구 혼잡 | 취객은 물리 겹침 검사, 일반 손님 생성은 기존 일반 손님 간 근접 확인 | 모든 장애물에 대한 공통 생성 회피가 구현된 것으로 간주하지 않는다 |
| Carry/적재 안정성 | 좁은 곳 안전 해제, 과적·급회전·뒤집힘 때 이탈 가능 | Carry 반지름/형상을 함께 튜닝. 캐릭터는 upright 캡슐이며 ragdoll이 아님 |
| 캐릭터 카트 중량 | 바디 질량만 실제 접촉에 작용, 상품 합계에서 제외 | NPC 중량을 cargo 배열에 바로 넣지 않는다. 별도 요구가 생기면 기존 상품 인터페이스와 분리 검토 |
| 외부 공간 | 제거용 작은 바닥만 있음 | 완성된 외부 맵/추락 복구 시스템이 아님 |
| 시각/손맛 | 캡슐·primitive·디버그 라벨, 복잡한 적재 시 겹칠 수 있음 | 장시간 수동 안정성·2~4초 계산 체감은 추가 확인 대상 |
| 금전/파손 | 개별 세션 카운터, 취객 강한 접촉 상품 제거 | 통합 회계·모든 원인의 파손·저장·최종 정산 미구현 |

수동 확인 우선순위: **실제 플레이어 Carry 벽 접근 → 카트 안 Drop/저속 운반/출구 Launch → 계산 도중 취객 처리 후 복귀 → 상품 파손 시 Stock/예약 고객의 품절 처리 → 빈/적재 카트 기존 조작감**. 테스트마다 F8→F5로 초기 조건을 복원한다. K가 반응하지 않으면 마우스 잠금, 생성 enable, 활성 2명 제한, 입구 장애물부터 확인한다.

### 8. 다음 작업: Lost Child 준비와 작업 경계

아래는 다음 기능 요청을 받았을 때의 확장 제안이다. 이번 문서 정리로 Lost Child 구현을 시작하거나 세부 규칙을 확정하지 않는다.

1. 사용자 수동 테스트에서 Prompt 5 문제가 보고되면 먼저 재현하고 영향 범위만 수정한다. 특히 Carry/카트 동작은 이후 특수 손님의 공통 기반이다.
2. Lost Child가 요청되면 `CarryableCharacter`를 상속하는 별도 NPC를 만들 수 있다. 취객의 배회/상품 파손 로직을 복사하거나 일반 Checkout Queue에 넣지 않는다.
3. `holder`가 있으면 자율 행동을 멈추고, Drop하면 요구된 미아 행동을 재개하도록 구현한다. 몸 크기·질량·carry_radius·시각 표현을 함께 정한다. 기존 좌클릭과 한 대상 소유 구조를 재사용한다.
4. 부모 위치/식별 방식·올바른 인계 조건·손에 든 상태와 카트 운반 허용 여부·재Grab·성공 카운터는 **아직 미정**이다. 다음 사용자 프롬프트를 기준으로 결정한다.
5. 현재 `Drunks/ExitRemovalZone`은 `DrunkCustomer`만 받도록 되어 있다. 미아를 밖에 버리면 성공하도록 일반화하지 않는다. 부모 인계 판정은 별도 책임으로 추가한다.
6. 새 기능 검사는 생성·고유 행동·Carry/Drop·잘못된 인계 거부·성공 한 번 집계·카트 운반(요구 시)·일반 손님/취객 동시 동작을 포함하는 방향으로 준비한다. 기존 Prompt 0~5 검사는 유지한다.
7. 완료 후 이 문서의 현재 단계/기본값/변경 파일/최종 테스트 수/남은 문제와 README 조작법을 함께 갱신한다.

아직 구현하지 않을 것: Character Throw, 플레이어/일반 손님 Carry, 다른 특수 손님, 관광버스, 물/화재, Cart Rocket/소화기, 무기·보스, 복권, Round Director, 통합 정산, 세이브, 멀티플레이. 향후 기획은 아래 참고 목록이며 즉시 구현 지시가 아니다.

---

## 상세 구현 참고와 단계별 기록

## 이 환경의 Godot 실행 경로
- ZIP을 압축 해제한 Godot를 사용한다. `godot` 명령/PATH 검색, 파일명 변경, 다른 버전 설치를 하지 않는다.
- `D:\Godot_v4.7.2-stable_win64.exe`는 폴더다. 실제 실행 파일의 절대 경로는 `D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe`다.
- 확인한 버전: `4.7.2.stable.official.ed1daf0bf`.
- PowerShell 버전 확인: `& 'D:\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe' --headless --version`
- 자동 검증: 같은 실행 파일에 `--path . --script res://tests/prompt0_smoke.gd`를 전달한다. 프로젝트 루트에서 실행한다. 마우스 잠금이 필요한 테스트이므로 창 모드로 실행하며 검사 완료까지 입력하지 않는다. 헤드리스 모드는 마우스 잠금을 지원하지 않으므로 임포트/씬 로딩 검사에만 사용한다.

## 한 줄 설명 / Core Gameplay
단순한 야간 마트 업무가 물리 장난과 예상하지 못한 사건으로 뒤엉키는 2~4인 3D 협동 코미디 게임.

- 기본 업무는 정확히 **입고·진열·계산**이다. 고정 직업 없이 모든 플레이어가 모든 업무를 수행한다.
- 복잡한 경영 시뮬레이션보다 단순한 규칙에서 생기는 즉흥적인 협동 상황을 우선한다.
- Toy-like Interaction: 원래 용도·장난 용도·위기 상황의 용도를 검토하되 세 용도를 억지로 강제하지 않는다.
- 주요 물건은 실제 물리 오브젝트다. 보기 → 집기 → 옮기기 → 내려놓기/던지기가 기본이며 가상 인벤토리로 대체하지 않는다.
- `price`는 가치와 기본 투척 피해에, `weight`는 운반 느낌·거리·충격량·향후 카트 중량에 관여한다. 비싼 상품 파손은 향후 정산 손실이다. 현재 공식은 프로토타입용이며 최종 밸런스는 미정이다.
- 계산 손님은 실물 상품 대신 아이콘/말풍선/계산서로 구매 목록을 표현한다. 바코드 스캔·결제로 처리하며 오래 기다리면 상품을 가지고 도주하여 손실을 낸다.
- NPC는 긴 대사 대신 애니메이션·아이콘·이모티콘·효과로 상태를 표현한다.

## 현재 단계: Prompt 5 완료 — 취객 + Character Carry

- `CarryableCharacter`는 RigidBody3D 기반 공통 운반 바디다. 회전 잠금 캡슐이며 ragdoll이 아니다. 좌클릭 Grab/Drop, 한 번에 대상 하나, 우클릭 Charge/Throw는 입력과 직접 호출 모두 차단한다. 상품·카트 로직은 별도 타입으로 유지한다.
- 들고 있을 때 중력을 잠시 끄고 제한된 속도/가속으로 기존 충돌 sweep의 목표를 따라간다. 벽/바닥/다른 물체 충돌은 유지한다. 운반자와만 양방향 충돌 예외를 설정하고 Drop 뒤 겹침이 해소되면 복구한다. 취객 제거 시 held 참조도 해제한다.
- 기본 Carry 값: carry_radius=0.82m, carry_follow_strength=10, carry_speed=7m/s, carry_acceleration=35m/s², carrier_speed_multiplier=0.85. 플레이어 기본 5m/s → 취객 운반 시 4.25m/s. 별도 인벤토리, 손 IK, Character Throw는 없다.
- `DrunkCustomer`는 일반 손님/Checkout Queue와 독립이다. 매장 안 목표를 2초마다 고르고 흔들리는 방향으로 걷는다. 보라색 캡슐과 `~_~`/`@_@` 표정, 몸통 기울기로 표현한다. 시간 경과에 따른 자동 퇴장은 없다. 기본 wander_speed=1.8, wander_acceleration=14. 보행 힘이 바닥 마찰을 이기도록 했으며 보행 중 sleeping은 사용하지 않는다.
- 취객은 실제 바디 접촉으로 상품을 밀고, Shelf 충돌 시 가까운 실제 상품에 작은 impulse를 준다. 별도 Stock Count 처리는 없으며 기존 Shelf 판정을 그대로 사용한다. product_push_impulse=2.5, contact_cooldown=1초. 질량이 작은 상품이 같은 impulse에서 더 크게 움직인다.
- 충돌 직전 수평 속도가 break_min_speed=2.7m/s 이상이면 접촉 상품을 한 번만 파손/제거하고 실제 price를 `broken_product_value`에 더한다. 평상시 보행은 이 임계값보다 느리다. 들고 있거나 이미 판매/파손 처리한 상품은 제외한다. 전체 정산·파편 시스템은 없다.
- 카트 위 Drop 후 바닥 접촉 대상이 ShoppingCart이면 자율 보행만 중단한다. 좌석/부모 연결/위치 고정/속도 복사는 없다. 실제 바구니 충돌로 함께 이동하며 바닥으로 내려오면 보행한다. 상품 전용 카트 cargo/무게 계산에는 NPC를 넣지 않았다. NPC 실제 6kg 질량은 물리 접촉에 작용한다.
- Entrance의 기존 벽 표시를 실제 폭 4m 출입구로 열고 작은 외부 바닥을 추가했다. `Drunks/ExitRemovalZone`은 중심 (-3,1.5,14), 크기 (4,3,2)다. 취객이 어떤 방식으로 들어오든 한 번만 drunks_removed 증가/Despawn. 들고 진입해도 즉시 인정한다. 일반 손님은 해당 제거 대상이 아니다.
- 테스트 생성: Input Map `debug_spawn_drunk` = K. Mart의 `Drunks` Inspector enable_drunk_test_spawn=true, max_test_drunks=2. 자동 확률/타이머/Director는 없다. 입구가 막혀 있거나 두 명이 남아 있으면 생성을 건너뛴다. 일반 손님 생성기는 변경하지 않았다.
- 수동: F5 → K → 진열 상품과 취객 충돌 관찰 → 좌클릭 Carry/WASD/우클릭 차단/Drop → 출입구 밖 운반 → 다시 K → 카트 위 Drop → 밀기 또는 Charge Launch로 외부 제거. 일반 손님 Scan/Payment와 배송은 계속 작동한다.
- 알려진 제한: 보행은 단순 랜덤 목표여서 장애물 우회/복구 AI가 없다. 좁은 곳에서는 기존 Carry 안전 해제가 작동할 수 있다. 캐릭터는 항상 선 캡슐이며 카트가 뒤집히거나 과적하면 이탈할 수 있다. 카트 위에서 아주 짧게 공중에 뜨는 동안에는 보행하지 않는다. 외부 바닥은 작은 테스트 구역이다.
- 기존 카트 접촉 반복 피해는 수정하지 않았다. 특수 손님 중 취객만 구현했다. Lost Child/Character Throw/멀티플레이/전체 정산은 미구현이다. 다음 단계는 공통 Carry 바디를 재사용하는 Lost Child이며, 부모 찾기·인계 판정은 아직 없다.

### Prompt 5 최종 검증

- Godot 4.7.2: Prompt 0 / 1 / 1.1 / 2 / 2.1 / 3 / 3.1 / 4 / 5 = 22 / 48 / 40 / 41 / 28 / 32 / 29 / 54 / 33개, 총 327개 통과. 최종 9개 검사·임포트·Main·화면 확인 로그 오류 0건. `.godot/final5_*.log`.
- Main은 fixed-fps 60, 7,200프레임(시뮬레이션 120초)으로 배송 도착/출발까지 실행했다. 실제 창 입력으로 취객 Carry/Drop/벽 충돌/투척 차단/이동 패널티를 확인했고 `.godot/p5_drunk.png`에서 보라색 캐릭터·표정·열린 출입구·간단한 카운터를 확인했다.
- 신규 검사: 직접 Carry 제거 1명 + 실제 카트 발사 제거 1명 = drunks_removed 2. 물리 카트 운반 시 약 0.80m 이동. Shelf 접촉 상품 약 0.62m 이동. 강한 충돌 파손 금액 $500 한 번 기록. 취객이 있는 동안 일반 손님 판매 $5 성공. 물리 산포 수치는 실행별로 달라질 수 있다.
- 첫 회귀에서 Prompt 3.1 적재 가속/제동 검사가 실패했으나 같은 코드 재실행에서 29개 통과했다. Cart Bomb의 움직이는 타깃에 대한 개별 상품 명중은 두 번 실패했다. Prompt 2 검사 안에서만 해당 타깃의 넉백을 끄고, 앞의 별도 실제 차체 피해/넉백 검사는 그대로 유지해 원인을 분리했다. 게임 씬/카트 로직은 변경하지 않았다. 최종 Cart Bomb은 적재 5개, 이탈 2개, 차체 1회/상품 1회 타격. 초기 실패 로그 `.godot/p5_first_*`, `.godot/p5_second_prompt2.log`를 보존했다.
- 현재 물리 검사는 모든 실행의 결정성을 보장하지 않는다. 자동 검사는 통과했지만 복잡한 과적·막힌 동선·사용자 조작감은 수동 확인이 필요하다.
### Prompt 4에서 유지한 기반 — 일반 손님 + 계산

- `Customers` 노드의 CustomerManager가 Entrance 안쪽에서 일반 손님을 생성한다. 기본 6~10초 간격, 활성 최대 6명이며 입구가 막히면 이번 생성을 건너뛴다. 별도 라운드/난이도 시스템은 없다.
- 상태는 STORE → QUEUE → CHECKOUT → EXIT. STORE는 왼쪽 통로의 짧은 waypoint 방문이며 왕복 경로를 분리해 손님끼리 마주 서는 교착을 방지한다. 재고가 없거나 구매 대상이 옮겨졌으면 DISAPPOINTED(2초, X/슬픈 표정) → EXIT. 대기 중 시간 만료는 미결제 EXIT([!])다. 퇴장 위치까지 실제로 걸은 뒤 제거한다.
- 손님은 CharacterBody3D 캡슐과 색상 상품 모양 아이콘만 가진다. 상품 Grab/운반, 피해/사망/체력/ragdoll/Character Carry는 없다. 가벼운 걷기 bob과 표정 색상으로 상태를 나타낸다.
- 구매 목록은 정상 진열 상품 중 1~3개를 고른다. 같은 상품 중복 수량은 개별 아이콘으로 표시한다. 재고가 전혀 없으면 3종 중 한 종류를 원하지만 품절 퇴장한다. 테스트의 `spawn_customer([상품 종류...])`로 특정 품목 부족도 검증할 수 있다.
- 구매 예약은 실제 진열 물체 참조를 중복 배정하지 않는 용도다. 상품을 고정/숨김/이동하지 않고 플레이어의 Grab/Throw를 허용한다. 유효 재고가 없는 예약을 다른 상품으로 자동 치환하지 않는다. 결제 직전 모든 대상의 현재 위치·소유·진열 상태를 다시 검사한다.
- `StockShelf.has_stock`은 오래된 count만 믿지 않고 현재 상품 상태를 검사한다. 거래는 중간 대기 없는 전체 성공/전체 취소 방식이다. 성공 시 실제 `product.price` 합계만 기록하고 해당 상품을 제거한다. 중복 결제·중복 손실은 resolved 상태로 차단한다.
- 대기열은 진입 순서 FIFO, 기본 1.25m 간격. 계산 위치에 실제 도착한 맨 앞 손님만 계산 가능하다. 앞 손님이 떠나면 다음 손님이 앞으로 이동한다. NPC 간 근거리 분리 보조와 실제 충돌을 사용한다.
- 계산 위치는 기존 매장 전면 우측 (5,0,10). 안쪽(+Z, 계산대 뒤)에서 파란 SCAN을 보고 E → 상품 한 개, 최소 0.5초 간격. 모두 스캔하고 마지막 처리 시간이 지나면 초록 PAY를 보고 E. UI 아이콘의 체크와 진행 수량을 표시한다. 마우스/이동/기존 물리 입력을 잠그지 않으며 자리를 떠나도 해당 손님의 진행은 유지한다.
- Patience 기본 25초는 Queue에 등록될 때부터 감소한다. 남은 비율 >60%는 :), >30%는 노란 :|, 이하 주황 :!이다. 판매 전에 상품이 없어지면 품절로 종료해 허위 손실을 만들지 않는다.
- 미결제 탈출은 유효한 구매 상품을 Shelf에서 제거하고 `unpaid_loss += 실제 상품 가격 합`을 한 번 기록한다. NPC가 실제 물체를 들지는 않는다. 품절 퇴장은 매출/손실 모두 0이다. `sales`와 `unpaid_loss`는 세션 합계와 Output 로그만 제공하며 최종 정산/세이브는 없다.
- 카트 접촉은 손님의 근접 물리 감지에서 카트의 접근 속도를 받아 최대 3.5m/s 반응, 초당 6m/s 감쇠로 처리한다. NPC에는 receive_impact 피해 핸들러를 만들지 않았다. 기존 카트 접촉 반복 피해 로직은 수정하지 않았다.
- Inspector: Customers의 spawn_interval_min=6, spawn_interval_max=10, max_active_customers=6, patience_time=25, queue_spacing=1.25, max_purchase_units=3, spawning_enabled=true. Customer 씬 move_speed=2.2, disappointment_time=2, max_push_speed=3.5, push_decay=6. Checkout 씬 interact_distance=2.8, scan_interval=0.5.
- 수동: 상품 진열 → 입장/매장 방문/대기 관찰 → 계산대 뒤 SCAN E 반복 → 초록 PAY E → 매출·진열 수 감소 확인. 손님을 방치해 표정/손실을 확인하고, 예약 상품을 직접 집어 품절 취소를 확인한다. Spawn Interval을 줄여 Queue 압박을 확인한다. 계산 도중 이동/Grab/Cart 후 복귀 가능하다.
- 제한: 고정 waypoint 기반이며 임의로 쌓은 상품/카트에 대한 전역 우회 경로 탐색은 없다. 통로를 완전히 막으면 손님이 막힐 수 있다. 최소형 캡슐/아이콘 UI이고 손맛 2~4초 목표는 수동 확인 대상이다. Scanner 장난 BEEP, 취객 외 특수 손님, 관광버스는 미구현이다.
- Prompt 5에서 일반 손님 기반을 유지하면서 별도 취객/Character Carry를 추가했다. 다음은 Lost Child다.


### Prompt 4 최종 검증

- Godot 4.7.2: Prompt 0 22개 / 1 48개 / 1.1 40개 / 2 41개 / 2.1 28개 / 3 32개 / 3.1 29개 / 4 54개, 총 294개 통과. 최종 임포트·8개 검사·Main 로그에 오류 없음. 로그: `.godot/final4_*.log`.
- Main은 fixed-fps 60으로 7,200프레임(시뮬레이션 120초) 실행해 첫 배송 도착/출발까지 확인했다. 별도 창 모드 검사에서 실제 E 입력/버튼 ray, 상품 판매, 손님 이동/퇴장, 계산 UI 화면을 확인했다.
- 실측: Can+Watermelon 결제 매출 $55, 미결제 Can 손실 $5. 각각 실제 상품 제거 및 중복 거래 차단 확인. 6명 모두 대기열에 도착했고 최소 중심 간격 약 1.25m였다.
- Prompt 3의 물리 Grab 관련 검사는 첫 실행에서 실패했으나 코드 변경 없이 재실행해 32개 통과했다. 입력/물리 결과 변동 가능성이 있어 최종 통과가 모든 실행의 결정성을 보장하지는 않는다.
- 계산 2~4초의 체감, 상품/카트로 통로를 막았을 때의 동작은 아래 수동 절차로 추가 확인한다. 카트의 기존 접촉 반복 피해는 변경하지 않았다.

### Prompt 3.1에서 유지한 기반

- 최종 회귀: Prompt 0/1/1.1/2/2.1/3/3.1 = 22/48/40/41/28/32/29개, 총 240개 통과. 최종 임포트·Main(첫 배송 6개)·검사 로그 오류 0건. `.godot/final31_*.log`를 참고한다. 중간 상품 충전 검사는 포커스 영향 의심 실패 후 창 작업 없이 재실행하여 40개 모두 통과했다.
- 새 조작감 실측(빈/16kg 적재): 0.3초 속도 5.08/5.21m/s, 90도 전환 0.5초 뒤 방향 오차 4.86/6.17도, 연속 회전 후 정지 입력 1초 뒤 잔여 속도 0.11/0.43m/s. 물리 접촉에 따른 예시 수치이며 적재가 더 빠르다는 의미는 아니다. Full Launch는 17.90/11.17m/s로 유지됐다. Cart Bomb은 차체 1회·상품 1회 피해와 5개 이탈을 확인했다.
- 방향: 실제 카트의 노동감보다 빠른 업무 전환을 우선한다. 일반 주행만 보조하며 Launch/Cart Bomb/충돌 피해 계산은 그대로 유지한다. 알려진 밀착 접촉 반복 피해는 이번에도 수정하지 않는다.
- 기존 질량 반비례 제어 대신 `r = loaded_weight × load_mass_multiplier / cart_base_mass`, `penalty = 1 + amount × r / (1 + r)`의 포화 곡선을 사용한다. 주행·조향 amount=0.35, 제동 amount=0.7. 적재가 커져도 조작 성능이 계속 반감되지 않는다. 실제 질량과 impact_power는 줄이지 않는다.
- `push_strength` 288→576, `follow_strength` 12→18, `steering_strength` 96→432, `max_push_speed` 5.5→6.0. `steering_gain=10`, `max_steering_speed=5rad/s`(기존 4/1.8), `max_follow_correction=6m/s`, `stopped_follow_strength=6`, `braking_strength=360`.
- 플레이어 최고 속도 5m/s는 유지한다. 잡은 카트의 가속도는 기존 Player acceleration=24 제한에 묶지 않는다. 빈 카트 가속 상한 48m/s², 16kg 적재 40m/s²(기존 24/10.29). 조향 가속 36/30rad/s²(기존 8/3.43). 제동 상한 30/21.43m/s²로 적재 시 관성을 남긴다.
- 이동 속도 직접 전달 + 제한된 위치 보정을 유지한다. 정지 후에는 더 낮은 위치 보정 이득을 사용한다. Transform 회전/위치 변경, 충돌 비활성화, 상품 고정은 추가하지 않았다.
- 입고 경로: Loading/Backroom → 중앙 폭 5m 후면문 → Store. 후면 깊이 14→6m, 전체 바닥 18×26→18×18m. 기본 카트 위치는 (0,-3), 매장 주요 통로 (0,3)까지 직선 6m(이전 꺾인 검증 경로 약 18m). 문까지는 3m다. 매장 진열대 배치와 사이 통로 2.2m는 유지한다.
- 배송·상품·진열 규칙과 기존 Prototype Cart Test Zone은 유지한다. Prompt 3 검사에서 구형 위치/경로만 새 배치에 맞췄다.
- 수동 확인: 빈 카트 직진 → 이동 중 좌/우 및 90도 회전 → 16~22kg 적재 반복 → 문을 직진 통과 → 진열/재Grab → Tap/Full/Cart Bomb. 손맛과 과적 산포는 사람의 확인이 필요하다.
- Prompt 3.1의 빠른 카트와 직선 입고 동선은 Prompt 4에서도 유지한다.

### Prompt 3에서 유지한 업무 기반

- 최종 검사: Prompt 0/1/1.1/2/2.1 = 22/48/40/41/28개, Prompt 3 = 32개, 총 211개 통과. 임포트·기본 Main(고정 60fps, 420프레임, 첫 배송 6개 생성)·모든 최종 검사 로그 오류 0건. `.godot/final3_*.log`에 기록한다.
- 실제 검사: 캔+가전 9kg 카트 적재, 엇갈린 출입구와 직각 코너 통과, 상품 3종 각 1개 정상 진열, 재Grab/Charge Throw, 잘못된 진열, 캔 9개 물리 배치 시 8개 집계, 주기적 도착/출발, 손에 든 상품과 하역한 상품 보존을 확인했다. 수동 조작감은 아래 절차로 별도 확인한다.
- 기본 실행은 `Main → MartGraybox`. 기존 PrototypeTestRoom은 별도 씬/F6, Main Inspector의 `start_in_prototype`, 또는 `-- --prototype`으로 유지한다. 기존 회귀 검사는 Main의 prototype 설정을 사용한다.
- 현재 Graybox: 후면 Loading Area(z=-6~-3)와 Backroom(-3~0)은 막힘 없는 하나의 공간이며 Store Floor(0~12)와 중앙 폭 5m 문으로 연결한다. 진열대 사이는 2.2m로 카트 폭 1.8m보다 약간 넓다. 입구는 손님 생성/퇴장 기준점이며 기존 계산대 공간에는 Prompt 4의 SCAN/PAY 계산대가 있다.
- `mart_graybox.gd`는 실행 시 primitive 바닥/벽/표지판을 만든다. 정적 구조를 조정할 때 이 스크립트의 좌표를 수정한다. 플레이어·카트·상품·진열대 인스턴스와 배송 설정은 마트 씬에 있다.
- `DeliveryManager`: 첫 배송 5초, 도착 간격 120초, 체류 60초. 트럭은 도착/출발 시 표시와 충돌을 전환한다. `DELIVERY` 표시와 남은 시간으로 알린다. 운전·차량 이동 애니메이션·사운드는 없다.
- 배송 방식 B: 트럭 옆 전용 팔레트에 Can/Watermelon/Appliance를 각 2개, 총 6개 실제 RigidBody로 생성한다. 공통 GrabbableBody에 `product_type`만 추가했으며 Grab/Throw 코드는 공유한다. 데이터는 각 상품 씬 Inspector에서 수정한다.
- Can: price=5, weight=1, 파란 원통 / Watermelon: 50, 4, 초록 구 / Appliance: 500, 8, 주황 상자. 원통·구는 실제로 구르거나 넘어질 수 있다.
- 출발 시 이번 배송분 중 팔레트 영역에 남은 물체만 Left Behind로 기록하고 회수한다. 밖으로 옮겼거나 손에 든 상품은 유지한다. Delivered/Unloaded/Left Behind 로그와 `last_result`만 있고 금전 정산은 없다. UI의 하역 수는 현재 팔레트 밖/손에 든 수량이다.
- 팔레트 생성 위치가 막혀 있으면 해당 위치는 건너뛴다. `max_active_products=36`은 장시간 프로토타입의 무한 생성 방지용이며 카트 적재 제한이 아니다. 한도 도달 시 다음 배송까지 기다린다. 120초 간격은 도착→다음 도착 기준이며 체류 시간을 더 길게 설정하면 이전 차량 출발 후 최소 0.1초를 둔다.
- `StockShelf`: Can 8 / Watermelon 5 / Appliance 3. StockZone 안의 올바른 종류, 비소유 상태, 선속도≤0.35m/s·각속도≤1rad/s가 0.4초 유지되면 등록한다. `stocked_objects`와 `stock_count`만 추적하고 위치/회전/물리/상호작용은 변경하지 않는다.
- 영역 밖으로 이동하거나 다시 집으면 수량이 줄어든다. 잘못된 상품과 초과 수량은 그대로 물리적으로 놓을 수 있다. 자동 정렬·고정·슬롯 인벤토리는 없다.
- 중요: 카트를 비벼 반복 피해가 나는 기존 동작은 사용자 지시대로 변경하지 않는다. 전투 방향 결정 이후 검토한다.
- 수동 검증: F5 → 5초 후 우측 팔레트 상품 확인 → 직접 Carry 또는 카트에 Drop → 넓은 후면문 직진 통과 → 같은 색 Shelf에 놓고 수량 확인 → 다시 Grab → 다른 색 Shelf/과적/투척 시도. 60초 뒤 트럭 출발과 남긴 상품 회수를 확인한다. F8→F5 초기화.
- 제한: 상품 라벨은 디버그용이라 과적 시 겹칠 수 있다. 적재물 산포/구르기는 의도된 물리 결과이며 수동 동선/과적 조작감 확인이 필요하다. 진열대는 정적인 충돌체다. 박스 개봉·라운드·전체 금전 정산·세이브는 없다.

### 이전 단계에서 유지한 기반
- Godot 4.x / GDScript / 3D PC / Compatibility 렌더러. 로컬 단일 플레이어 기반이다.
- `Main → PrototypeTestRoom → PlayerStart → Player`로 진입한다.
- 기존 20×20 테스트 방에 북쪽 6×24m 카트 통로를 연결했다. 기존 상품 5개·타깃 2개를 유지하고 카트 1개, 카트 타깃, 9도 경사로를 추가했다.
- Player는 CharacterBody3D, 캡슐 충돌, 1인칭 카메라다. 몸체 메시는 시야를 가리지 않도록 그림자 전용이다.
- Prompt 0의 Action 기반 WASD, 마우스 시점, 중력, 충돌, Space 점프를 유지한다.
- Esc로 마우스 잠금을 전환한다. 포커스 상실 시 잠금을 해제하며 Esc로 재개한다. 해제 중 이동 입력은 멈추고 중력·충돌은 유지한다.
- 이동 속도·가속·점프·감도는 Inspector에서 조절한다.
- `Player/Interaction`이 입력·카메라 ray 선택·거리 제한·한 물체 소유·조절 변수를 담당한다. 좌클릭은 Grab/Drop, 우클릭은 누르면 충전/떼면 Throw, E는 계산대 SCAN/PAY 상호작용에 사용한다. Crosshair는 흰색(기본), 초록색(잡기 가능), 주황색(들고 있음)이다.
- `GrabbableBody`는 공통 RigidBody3D 스크립트다. 물체별 `price`, `weight`, 색상, 이름만 설정하며 `weight`를 실제 `mass`에 반영한다. 개별 상품 스크립트나 DB/Inventory는 없다.
- Carry 중에도 물리 시뮬레이션/CCD/환경 충돌을 유지한다. 중력을 일시 해제하고 `_integrate_forces`에서 제한된 가속도로 목표 속도를 따라간다. Transform 고정/순간 이동/카메라 자식화는 하지 않는다.
- Hold 목표는 카메라에서 구체 sweep으로 여유 공간을 검사한다. 카메라 주변이 끼면 Drop, 물체가 4m 이상 뒤처지면 Drop한다. 플레이어와의 충돌만 잠시 제외하고 Drop/Throw 후 서로 분리되면 복원한다.
- Charge는 우클릭 Press로 시작하고 물리 시간에 따라 `q = clamp(held_time / max_charge_time, 0, 1)`로 증가한다. 최대 충전 후에도 계속 들고 있으며 Release 시에만 던진다. 빈손 Press는 무시한다.
- Drop, 소유권 상실, 물체 삭제, 벽/거리 때문에 강제로 놓기, Esc, 포커스 상실 시 충전과 예약된 Release를 취소한다. 취소 후 다시 눌러야 충전된다. Release와 강제 놓기가 같은 프레임이면 놓기가 우선한다.
- Release 시 즉시 소유를 해제하고 전방 impulse를 적용한다. `M = lerp(0.35, 1.5, q)`, `speed = base_throw_force × M / (1 + weight_throw_penalty × max(weight - 1, 0))`, `impulse = mass × speed`. 이름의 force는 기준 속도(m/s)를 뜻한다.
- 피해는 `(base_damage + price × price_damage_multiplier) × lerp(0.5, 1.5, q)`. 가격의 역할은 유지하고 충전만 보정한다. 투척 후 4초 이내 첫 충돌에서만 판정하며 속도 2m/s 미만은 제외한다. 바닥/벽에 먼저 닿으면 해당 투척의 피해 판정은 끝난다.
- 넉백은 충돌 직전 속도 × weight × knockback_multiplier × M이며 최대 impulse를 제한한다. 충전은 실제 속도와 반응 배율 모두에 반영되어 최대 충전의 밀림이 뚜렷하다. 가격은 넉백에 영향을 주지 않는다.
- CCD가 접촉 신호보다 먼저 속도를 줄이는 경우를 위해 최근 3개 물리 틱의 속도 중 가장 큰 값을 충돌 속도로 사용한다. 투척 전체의 최고 속도를 계속 보존하지 않는다.
- Crosshair 24px 아래에 80×8px Charge Bar가 나타난다. 어두운 배경 위 주황색으로 채워지고, 투척/취소 시 값 0과 숨김으로 돌아간다. 숫자·사운드·카메라 흔들림은 없다.
- 빨간 DAMAGE 타깃은 고정 위치에서 피해를 비교한다. 보라색 KNOCKBACK 더미는 피해와 물리 반응을 함께 표시한다. HP 0이면 회색이 되고 추가 피해를 받지 않는다. 플레이어 HP/NPC가 아닌 테스트 장치다.

## 조절 값
`scenes/player/player.tscn`의 **Interaction** 노드 Inspector에서 조정한다.

| 변수 | 기본값 |
| --- | --- |
| grab_distance / hold_distance | 2.8m / 1.7m |
| hold_strength | 12 |
| max_carry_speed / max_carry_acceleration | 8 / 45 |
| break_distance | 4m |
| base_throw_force / weight_throw_penalty | 18 / 0.25 |
| max_charge_time | 1.2초 |
| min_throw_multiplier / max_throw_multiplier | 0.35 / 1.5 |
| min_charge_damage_multiplier / max_charge_damage_multiplier | 0.5 / 1.5 |
| base_damage / price_damage_multiplier | 2 / 0.04 |
| impact_min_speed | 2m/s |
| knockback_multiplier / max_knockback_impulse | 0.15 / 18 |

물체별 `carry_radius=0.49m`는 0.55m 큐브를 감싸는 보수적인 검사 반지름이다.
타깃별 `max_hp=100`, `target_mass=3`, `knockback_drag=4`를 조절할 수 있다.
테스트 데이터: A(5,1), B(5,8), C(50,4), D(500,1), E(500,8), 순서는 (price, weight).

## 현재 알려진 제한
- 좁은 공간에서 자동으로 놓는 것은 안정성을 위한 동작이다. 모서리/여러 물체 사이의 작은 흔들림까지 완전히 제거한 제약 솔버는 아니다.
- 초기 큐브 외 Prompt 3 상품 3종과 Prompt 5 캐릭터 캡슐까지 검증했다. 더 큰 물체나 다른 형상을 만들 때 `carry_radius`도 맞춰야 한다. 일반 상품의 회전은 감쇠만 적용하며, CarryableCharacter의 회전 잠금과 구분한다.
- 무거운 물체는 수평 속도가 낮아 가까이에 떨어진다. 약한 투척은 타깃에 더 가까이 접근해 직격시킨다. 바닥을 먼저 맞히면 피해가 없다.
- 충전량은 물리 틱 단위라 아주 짧은 입력은 같은 최소 세기로 처리될 수 있다. 넉백의 최종 이동량은 접촉 지속 시간과 각도에도 영향을 받는다.
- 타깃 사망/물체 위치를 초기화하려면 F8로 종료 후 F5로 재실행한다. 별도 리셋/세이브 시스템은 없다.
- 테스트는 실제 물리와 입력 Action을 사용하지만 손으로 느끼는 조작감 및 복잡한 끼임 상황은 추가 플레이 테스트가 필요하다.

## Shopping Cart 구조
- `ShoppingCart`는 독립 RigidBody3D다. 바닥·낮은 벽·손잡이·구형 바퀴 충돌체로 구성한다. 질량 중심을 낮추고 각 감쇠를 적용하며 축은 잠그지 않는다. 개별 바퀴 조인트/서스펜션은 없다.
- 주황색 손잡이의 작은 Area만 `cart_handle`로 선택한다. 상품 ray와 같은 첫 충돌 판정을 쓰므로 상품을 보면 상품, 손잡이를 보면 카트가 선택된다. 카트를 들고 있는 동안 좌클릭은 놓기다.
- PlayerInteraction의 `held_object`는 공통 RigidBody3D이며 상품/카트/CarryableCharacter로 동작을 분기한다. 상품·카트의 충전 상태·입력·취소·게이지는 하나를 공유하고 캐릭터 충전은 차단한다. 카트에 일반 물체 Carry를 복사하지 않는다.
- 카트 제어는 PlayerController가 같은 물리 틱에 전달하는 이동 속도 + 목표 거리 오차 보정을 사용한다. 플레이어 가속도도 카트 가속 상한에 맞추며, 막힌 차체를 향하거나 멀어지는 플레이어의 방사 방향 속도를 제한한다(중심 거리 1.75~2.65m). Transform 순간 이동/고정은 하지 않는다.
- Grab 중 현재 플레이어/카트 쌍에만 양방향 collision exception을 적용한다. Drop/Launch/씬 제거 시 복구한다. 상품·벽·타깃 충돌과 비탑승 플레이어의 충돌은 그대로다. 카트만 별도 비상 해제 거리 6m를 쓰며 상품은 기존 4m다.
- 바구니 Area 안에 있고, 로컬 중심점이 내부 범위에 있으며, 현재 잡히지 않은 GrabbableBody의 `weight`를 매 물리 프레임 합산한다. 슬롯·상품 생성/소멸·부모 변경은 없다. 적재 중 라벨은 숨겨 시야를 확보하고 꺼내면 복원한다.
- `effective_mass = cart_base_mass + loaded_weight × load_mass_multiplier`. RigidBody의 mass는 차체 기본 무게만 유지하여 독립된 상품의 물리 질량을 다시 더하지 않는다. effective_mass는 제어·발사·피해에 사용한다.
- Grab 중 가속/조향 상한은 `strength / (cart_base_mass × control_penalty)`다. 포화 중량 패널티는 Prompt 3.1 항목을 참고한다. 자유 상태의 구름 저항과 발사·충돌 중량 계산은 유지한다.
- Launch 속도는 `launch_force × 기존 Charge 배율 / (1 + launch_load_penalty × loaded_weight / cart_base_mass)`다. 수평 시선 방향으로 손을 놓고 한 번의 임펄스를 준다. 현재 적재물에도 같은 속도 변화에 해당하는 임펄스를 한 번만 전달하며 이후 속도를 맞추거나 고정하지 않는다.
- 카트 충돌 피해는 `speed × effective_mass × impact_damage_multiplier`, 넉백은 속도 벡터 × effective_mass × impact_knockback_multiplier로 계산하고 각각 상한을 둔다. 같은 발사의 같은 대상은 한 번만 판정하고 일반 재접촉에도 cooldown을 둔다.
- Cart Bomb: 발사한 상품을 기존 GrabbableBody의 첫 외부 충돌 피해 경로로 활성화한다. 바구니/적재물끼리의 접촉은 물리적으로 유지하되 피해 기회를 소모하지 않는다. Grab하면 해제된다. 바닥 등 첫 외부 접촉에서 종료되어 지속 피해를 막는다.
- 강한 타깃 충돌에서는 적재물에 제한된 상승/전방 임펄스를 전달한다. 이는 충돌 충격을 강조하는 프로토타입 보정이며, 실제 충돌체를 넘어 튀어나와야 한다. 상품 위치를 옮기거나 자동으로 타깃을 맞히지 않는다.
- 탑승은 점프해서 바구니 바닥에 서는 방식이다. CharacterBody3D의 기존 이동 발판 처리를 활용하며 별도 탑승 모드/인벤토리는 없다. NPC 운반은 Prompt 5의 별도 CarryableCharacter를 사용한다. 안에서 자신의 카트 손잡이를 잡는 것은 막는다.
- 고속 사고에서 제한된 회전 임펄스로 뒤집힐 수 있다. 추가 회전 충격은 잡기/발사 후 한 번만 허용하고 각속도를 제한해 연속 충격으로 날아가는 것을 막는다. 접근 가능한 손잡이를 다시 잡으면 실제 복원 토크를 준다. 회전값 재설정이나 Reset Cart 버튼은 없다.

### 카트 Inspector 주요 값
`scenes/interactables/shopping_cart.tscn`의 루트에서 조절한다.

| 변수 | 기본값 |
| --- | --- |
| cart_base_mass / load_mass_multiplier | 12kg / 1 |
| push_strength / follow_strength | 576 / 18 |
| stopped_follow_strength / max_follow_correction | 6 / 6m/s |
| steering_strength / max_push_speed | 432 / 6m/s |
| steering_gain / max_steering_speed | 10 / 5rad/s |
| load_control_penalty / load_braking_penalty | 0.35 / 0.7 |
| braking_strength | 360 |
| handle_distance / emergency_break_distance | 2.1m / 6m |
| rolling_resistance | 0.6 |
| launch_force / launch_load_penalty | 12 / 0.45 |
| impact_min_speed / impact_cooldown | 2m/s / 0.8초 |
| impact_damage_multiplier / max_impact_damage | 0.12 / 60 |
| impact_knockback_multiplier / max_knockback_impulse | 0.08 / 18 |
| spill_min_speed / spill_lift_multiplier | 5m/s / 0.75 |
| spill_forward_multiplier / max_spill_lift | 0.35 / 6m/s |
| crash_flip_speed / crash_torque_multiplier | 12m/s / 2 |
| max_crash_torque_impulse / max_spin_speed | 120 / 6rad/s |
| righting_torque | 120 |

### 카트 제한 / 수동 테스트
- 상품은 거친 조향·충돌에서 빠질 수 있다. 꽉 채우거나 높이 쌓으면 흔들림이 커진다. 바구니 부피 검사는 현재 큐브 크기를 기준으로 한다.
- 급격한 180도 시점 회전, 여러 물체 사이의 끼임, 높게 쌓은 화물은 추가 수동 튜닝 대상이다. 일반 전후진·회전과 벽에 막힌 상황은 자동 검사하며, 6m 이상 비정상 분리에서는 손을 놓는다.
- 뒤집힌 상태는 손잡이 쪽으로 접근해 잡는다. 벽과 바닥 사이에 완전히 끼면 먼저 공간을 확보해야 할 수 있다.
- 플레이어는 점프로 옆 벽을 넘어 탑승한다. 싱글 플레이에서 함께 움직이는 것을 확인하려면 카트가 경사로에서 구를 때 올라타거나 테스트의 외력 검사를 사용한다. 두 번째 플레이어는 없다.
- F5 → 오른쪽 카트의 주황 손잡이를 보고 좌클릭 → WASD/시점으로 밀기·당기기·조향 → 다시 좌클릭으로 놓기.
- 기존 A~E를 집어 열린 바구니 위에서 Drop한다. 카트 라벨의 총 kg와 빈/적재 조작감을 비교한다.
- 같은 위치에서 Tap/Full Charge 발사 후 보라색 카트 타깃의 HP·넉백을 확인한다. 여러 상품을 싣고 Full Charge하면 Cart Bomb을 검증할 수 있다.
- 왼쪽 RAMP에서 천천히 밀기/자유 구르기와 Full Charge 사고를 비교하고, 뒤집힌 뒤 손잡이를 잡아 세운다. 테스트 전체 초기화는 기존 F8 → F5다.

### Prompt 2 검증 결과
- 최종 자동 검사 41개 통과. 손잡이/상품 선택, 밀기/당기기, 중량 합산/제어 차이, 발사, 실제 타깃 피해/넉백, Cart Bomb, 점프 탑승/이동 발판, 경사로, 고속 사고 뒤집힘, 뒤집힌 상태에서 실제 Grab 복구를 검사했다.
- 초기 속도: 빈 카트 Tap 4.15m/s / Full 17.90m/s, B+E(16kg) 적재 Tap 2.57m/s / Full 11.17m/s.
- 비슷한 실제 충돌 속도 7.05 / 7.08m/s에서 빈 카트 피해 10.15 / 적재 카트 피해 23.80, 넉백 impulse 6.77 / 15.87.
- Cart Bomb: A~E 5개, 총 22kg 적재 → Full Charge → 차체 피해 33.66(1회), 상품 4개 이탈, 개별 상품 피해 33(1회)을 확인했다. 이탈 개수와 충돌 순서는 달라질 수 있다.
- 별도 관성 확인에서 같은 초기 속도로 1.5초 자유 주행 시 빈 카트 약 9.76m, 16kg 적재 약 9.85m였다. 관성 차이는 작으므로 수동 조작감 튜닝 여지가 있다.

## Prompt 2.1 구조 / 검증

- 최종 Godot 4.7.2 검사: Prompt 0 22개 / 1 48개 / 1.1 40개 / 2 41개 / 2.1 28개 통과(총 179개). 최종 로그와 임포트·Main 180프레임 실행 오류 0건. 로그: `.godot/final21_*.log`.
- 첫 회귀 실행은 창 포커스 상실로 입력 검사가 실패하여 재실행했다. Cart Bomb 산포로 좁은 타깃에 상품이 빗나가는 비결정성을 줄이기 위해 Prompt 2 자동 검사에서만 타깃 폭을 3.6m로 확대했다. 상품 이탈·개별 피해 판정은 그대로 검증하며 실제 씬은 변경하지 않았다. 최종 결과는 적재 5개/이탈 4개/차체 1회/상품 1회 타격이다.
- 변경 파일: `player_controller.gd`(이동 의도 전달·몸 밀기), `shopping_cart.gd`(직접 구동·거리 유지·충돌 예외), `player_interaction.gd`(카트 비상 거리), `tests/prompt2_1_smoke.gd`.
- 구동 속도 목표 = 플레이어 이동 속도 + 수평 위치 오차 × `follow_strength`. 힘/가속 상한과 실제 RigidBody 충돌은 유지한다. 입력 대기 타이머는 없다.
- Player 몸 밀기: `min(max_player_push_impulse, closing_speed × player_push_strength × delta / (1 + push_weight_penalty × max(weight - 1, 0)))`. 접촉 법선의 수평 방향으로 중앙 임펄스를 준다. 같은 몸체에 틱당 한 번만 적용하고, 바닥 접촉과 현재 소유 물체는 제외한다.
- 접촉으로 실제 이동 속도가 0이 되어도 이동 의도에 따른 제한된 힘을 유지한다. 상대 물체가 이미 더 빠르게 멀어지면 밀지 않는다. 카트는 effective_mass, 상품/기타 RigidBody는 실제 mass를 사용한다.
- Player Inspector 기본값: `player_push_strength=36`, `max_player_push_impulse=3`, `push_weight_penalty=0.12`, `minimum_push_speed=0.2m/s`.
- 입력 시작 검사에서 빈/16kg 적재 카트 모두 첫 틱에 이동 의도를 전달했다. 다음 물리 결과의 전진 속도는 약 0.36/0.17m/s였다. 동일 65틱 걷기 시험에서 1kg 상품 약 1.94m, 8kg 약 0.11m, 자유 카트 약 0.40m 이동했다. 접촉 조건에 따른 예시 수치다.
- 테스트에는 전후진·연속 회전 중 Grab 유지, 양방향 충돌 예외/복구, 막힌 벽과 플레이어 거리 유지, 실제 몸 밀기 변위, Charge Launch 복구, 들고 있는 상품의 충돌 제외가 포함된다.
- 수동 확인: 빈/16~22kg 적재 전후진·회전·정지, 벽에 밀기와 Drop, 1kg/8kg 몸 밀기, 자유 카트 몸 밀기, Full Charge/Cart Bomb, 점프 탑승을 비교한다. F8→F5로 초기화한다.
- 한계: 자동 입력은 실제 사람이 느끼는 떨림·응답 만족도를 보장하지 않는다. 급격한 180도 회전/비정상 끼임/높이 쌓은 화물은 수동 확인이 필요하다. 몸 밀기 기본값은 기본 60Hz 기준이며 물리 tick rate 변경 시 재튜닝한다.

## 향후 예정 / 현재 미구현
- **다음 작업: Lost Child.** 취객에서 검증한 Character Carry를 재사용하되 부모 찾기/인계는 후속 단계에서 구현한다.
- Cart Rocket, 소화기 가속, 카트 업그레이드, 멀티플레이는 미구현이다.
- 배송 박스 개봉·전체 금전 손실 정산, 플레이어/일반 손님 Carry.
- 취객의 들어서/카트로 퇴장은 Prompt 5에서 구현했다. 미아(부모에게 운반), 사고 손님(미끄러운 바닥), 위험 손님(화재), 도둑(추격)은 아직 기획 단계다.
- 관광버스는 새로운 규칙 대신 기존 업무에 짧은 과부하를 준다.
- 주변 물건 전투 → 근접 무기 → 도검/총기 등 강한 장비. 장비는 주문 → 배송 → 트럭 → 박스 운반 → 개봉으로 얻는다.
- 괴물은 랜덤 점프스케어 대신 미니/중간/강한/최종 보스 progression으로 등장한다. 보스마다 직관적인 특징 하나를 갖고 기존 업무는 가능하면 계속된다.
- 보스 예: KING RAT(먹은 식품 가격만큼 손실), CART DEMON(카트 돌진), FREEZER THING(바닥 결빙).
- 복권은 마트 자금을 사용하며 대부분 손실, 극히 드문 큰 보상을 준다.
- 야간 영업 22:00~06:00, 실제 18~22분 목표. 정상 영업·사건·압박·회복·큰 혼란·보스·마감의 강약을 둔다. Round Director는 핵심 시스템 검증 후 만든다.
- 영수증 정산 항목: Sales, Stolen Goods, Broken Products, Fire Damage, Weapon Expense, Lottery Expense, Lottery Winnings, Profit.
- 회고 통계: Customers, Drunks Removed, Lost Children Found, Thieves Caught, Items Thrown, Cart Collisions, Boss Defeated, Most Expensive Throw.
- 플레이어 체력, 취객 외 특수 NPC, 본격 애니메이션 시스템, 물/화재, 본격 전투, 무기, 보스, 복권, 정산, 멀티플레이, 세이브, 상세 UI/그래픽 모두 미구현. 외부 에셋은 사용하지 않는다.

## Toy Interaction 참고
| 대상 | 향후 검토할 조합 |
| --- | --- |
| 카트 | 적재·밀기/당기기·탑승·속도 축적·던지기 입력 발사·중량별 충돌·상품 튀어나감. Cart Bomb / 소화기 Cart Rocket |
| 상품 | 운반·내려놓기·투척·친구 휘청임/넉백·적 피해·가격별 피해 차이 |
| 대걸레 / 소화기 | 청소/진화 외 플레이어·NPC·적 밀기, 소화기로 카트 움직임에 영향 |
| 박스 | 운반·투척·쌓기·등반·길막. Box Tower |
| 냉동고 | 보관 외 플레이어/NPC/가능한 괴물 진입과 문 닫기. Freezer Prison |
| 캐릭터 운반 | 다른 플레이어·미아·취객·일부 NPC. 취객을 카트로 내보내는 Drunk Delivery |
| 진열대 | 실제 상품 올리기·충돌로 상품 낙하·강한 충격으로 전도 |
| 스캐너 | 정상 계산 외 친구 스캔 시 beep/$0.99 같은 보상 없는 장난 반응 |

## 개발 원칙 / 다음 작업
1. 최신 우선순위는 AGENTS.md를 따른다: Gameplay feel → Toy-like interaction → 빠른 템포 → 단순 규칙의 예상 밖 상황 → 시스템 상호작용 → 테스트 안정성 → 코드 구조. 실행 오류는 해결하되 현실성 때문에 조작감을 희생하지 않는다.
2. Prototype first. 데이터·입력·상호작용·물리·UI를 필요에 따라 분리하되 추상 계층이나 미래 기능을 미리 만들지 않는다.
3. `scripts/player`의 이동과 `scripts/interaction`의 상호작용/물리 책임을 구분한다. 상품별로 Grab/Throw 로직을 복사하지 않는다.
4. 마트 Graybox에서는 공통 상품·카트를 재사용하되 입고/진열 규칙을 물리/입력 스크립트에 섞지 않는다.
5. 네트워크 권한/동기화 방식과 밸런스는 추후 결정한다. 지금 네트워크 추상 계층을 만들지 않는다.

## 검증 / 수동 테스트
최신 전체 결과는 문서 상단 인수인계 및 Prompt 5 최종 검증(총 327개)을 참고한다. 아래는 초기 물리 프로토타입 룸의 검사 내용과 수동 확인 사항이다. 기본 F5의 Mart 씬과 혼동하지 않는다.
프로젝트 임포트와 렌더링 화면 확인도 완료했다. 물체 생성/데이터, 거리 제한/벽 뒤 Grab 차단,
Grab/Carry/Drop/Throw, 이동/회전 중 Carry, 중력 복원, 바닥/벽 충돌, 가격별 실제 피해,
무게별 실제 속도/거리/넉백, 중복 피해 방지, HP 0 색상 반응을 검사한다.
위의 Prompt 1 검사는 충전 도입 후 Throw 입력만 절반 충전 후 Release로 갱신하며 기존 검사 항목은 유지한다.
추가 검사 `tests/prompt1_1_smoke.gd`는 Press/Hold/Release, 0~1 제한, 각 취소 경로,
탭/절반/최대 거리와 실제 속도, 가격 피해, 넉백 증가와 상한, 게이지를 검증한다.
동일 높이 수평 투척, 첫 바닥 접촉 직전 거리: 1kg Tap 2.99m / Half 7.91m / Full 12.82m;
8kg Tap 1.09m / Full 4.66m. 1kg 실측 초기 속도: 6.28 / 16.60 / 26.91m/s.
price 5 실제 피해: Tap 1.1 / Full 3.3, price 500 Full 피해 33.
동일 1kg 물체의 테스트 충돌 impulse는 Tap 0.36 / Full 6.00이며 실제 더미 이동량도 Full이 컸다.
물리 수치는 프레임과 접촉에 따라 달라지므로 상대적인 차이만 판정한다.
Prompt 0 회귀 검사는 새 물체를 테스트 씬에서만 제거해 기존 빈 방의 이동 조건을 유지한다.
Prompt 1/1.1은 카트/경사로를 테스트에서만 제거하여 기존 상품 투척 경로를 유지한다. Main에는 모든 테스트 시설이 존재한다.

1. F5 실행. 물체 가까이 이동해 아래를 보고 Crosshair가 초록색일 때 좌클릭한다.
2. A~E를 각각 들고 WASD 이동/마우스 회전한다. 한 번에 하나만 따라와야 한다.
3. 다시 좌클릭해 자연스럽게 떨어지는지 확인한다.
4. A를 잡고 우클릭을 짧게 눌렀다 떼기 / 약 0.6초 / 1.2초 이상 충전 후 떼기를 비교한다.
5. 같은 위치/각도/Full Charge에서 A(1kg)와 B(8kg)의 속도와 거리를 비교한다.
6. 빨간 DAMAGE 타깃에 A와 D를 Full Charge로 직격시켜 라벨/Output의 Hit 3.3과 33을 비교한다.
7. 보라색 KNOCKBACK 타깃에 같은 물체를 Tap/Full Charge로 직격시켜 강한 투척의 밀림을 확인한다.
8. 들고 벽/모서리에 접근하고 아래를 보며 바닥 및 다른 물체와 접촉시킨다. 심한 떨림/관통이 없는지 확인한다.
9. 기존 점프·Esc·Alt+Tab 복귀를 확인한다. 초기화는 F8 → F5다.
10. 충전 중 좌클릭 Drop/Esc/벽에 접근하여 강제 놓기를 시도한다. 게이지가 초기화되고 뒤늦게 우클릭을 떼어도 투척되지 않아야 한다.
