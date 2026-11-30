# 🛒 NIGHT SHIFT MART

> **야간 마트에서 일하고, 사고를 수습하고, 살아남으세요.**  
> 물리 상호작용을 중심으로 한 1인칭 협동 마트 코미디 게임 프로토타입.

**NIGHT SHIFT MART**는 야간 마트 직원이 되어 배송 상품을 나르고, 진열대를 채우고, 손님을 계산하면서 예상치 못한 사건을 처리하는 게임입니다.

당신은 평범한 마트 직원으로 물건을 진열하거나 손님의 결제를 돕지만, 시간이 지나며 취객을 내쫓고, 도둑을 잡고, 화재를 진압하는 등 여러 업무를 수행하게 됩니다.

상품, 카트, 소화기, 대걸레, 근접 무기 등을 자유롭게 사용하며 상황을 돌파하거나 친구와 협동하며 코옵 게임의 재미를 느껴보세요!

---

## 🎮 Game Overview

| 항목 | 내용 |
| --- | --- |
| Engine | Godot 4.7.2 |
| Genre | First-person Physics / Co-op Comedy |
| Current Build | Single-player Prototype |
| Target | 2–8 Player Co-op |
| Boss Prototype | KING RAT |

---

## 🌙 Core Gameplay Loop

영업 시간은 **22:00부터 다음 날 06:00까지**, 실제 시간으로는 20분입니다. 우측 상단 UI로 일차와 현재 시간을 확인할 수 있습니다.

첫날(Day 1)은 선반 약 40%가 진열된 상태로 시작합니다. 22:00 ~ 23:00에는 손님과 배송 업무를 익히고, 이후 취객 → 길 잃은 아이 → 도둑 순서로 사건을 전개합니다. 취객은 직접 출구로 내보내야 하고, 길 잃은 아이는 부모를 찾아주어야 합니다. 도둑이 나타나면 빠르게 잡아야 합니다. 사건이 시작되면 화면 상단에 이름과 짧은 행동 안내가 표시됩니다.

둘째 날(Day 2)부터는 기본 조작을 익혔다는 가정 하에 여러 이벤트가 적용됩니다. 시작 재고는 첫날에만 제공되며, 추가 상품은 택배 배송을 통해 플레이어가 직접 진열해야 합니다.

또한, 당일 매출과 손실을 확인할 수 있습니다. 손실에는 미결제 되거나 도난된 상품, 화재, 몬스터 공격으로 파손된 상품, 플레이어가 섭취한 음식값이 포함됩니다.

06:00가 되거나 또는 전원 기절 시에 영업을 마치고 매출, 손실, 처리한 사건을 결과 화면에서 확인할 수 있습니다.

### 1. 배송을 받는다

도착한 상품을 손이나 카트에 담아 플레이어가 직접 운반합니다.

### 2. 진열대를 채운다

상품 종류와 진열 위치에 맞춰 매대를 채웁니다.

### 3. 손님을 응대한다

손님이 상품을 골라 계산대로 향하면, 직원이 계산을 도와야합니다.

### 4. 돌발 상황을 해결한다

영업 중 다양한 사건이 발생합니다.

- 🍺 Drunk Customer
- 🧒 Lost Child & Parent
- 💦 Spill Accident
- 🔥 Fire
- 🥷 Thief
- 🚌 Tourist Rush
- 🐀 KING RAT

취객은 여러 통로와 매대 앞을 비틀거리며 돌아다닙니다. 실제로 매대를 건드리면 상품이 흐트러지거나 떨어질 수 있으니, 직접 들거나 카트에 태워 Exit로 데려가세요. 무거운 상품의 물리 저항과 Spill에서 넘어지는 상호작용도 유지됩니다.
도둑은 처음에는 일반 손님처럼 들어와 매장 안을 둘러봅니다. 실제로 상품을 훔쳐 달아날 때 알림이 표시되므로, 도주 전에 붙잡아 상품을 회수하세요.

### 5. 마트에 있는 모든 것을 활용한다

상품을 던지고, 카트를 들이받고, 소화기로 밀어내고, 무기를 배송받아 싸우며 마트를 지킵니다.

---

# 🧸 Physics Playground

NIGHT SHIFT MART의 핵심은 물건이 단순 장식이 아니라 실제 게임에서 다양하게 사용되는 도구라는 것입니다.

## Grab / Throw

대부분의 상품은 직접 들고 던질 수 있습니다.

- 가격이 높을수록 공격력 증가
- 무게가 무거울수록 투척 속도와 거리 감소
- 우클릭을 길게 눌러 차징하거나 투척 가능

---

## 🛒 Shopping Cart

- 상품을 적재하여 진열대 정렬
- 플레이어 탑승
- 물건을 쌓아 무게를 늘리고, 이를 차징하여 공격 가능

---

## 🧯 Tools

### Fire Extinguisher

화재를 진압할 수 있고, 다른 물체나 NPC를 밀어낼 수도 있음

### Mop

엎어진 물을 닦거나 밀어내는 등 상호작용 가능

---

# 🏪 Supermarket

현재 Graybox 마트는 약 72 × 36m 규모입니다.

매장은 여러 구역으로 구성되어 있습니다.

- Produce
- Drinks / Dairy
- Pantry
- Snacks
- Household
- Cookware
- Electronics
- Checkout
- Rear Delivery

중앙 통로, 횡단 통로, 후면 서비스 통로가 연결되어 있어 손님 업무와 카트 이동, 전투가 동시에 발생할 수 있도록 설계했습니다.

---

## 📦 Products

현재 18종의 실제 물리 상품을 지원합니다.

| Product | Price | Weight |
| --- | ---: | ---: |
| Can | $5 | 1.0 kg |
| Instant Noodles | $6 | 0.4 kg |
| Chips | $8 | 0.3 kg |
| Bread | $10 | 0.5 kg |
| Milk | $15 | 1.5 kg |
| Cereal | $18 | 0.8 kg |
| Juice | $20 | 1.5 kg |
| Toilet Paper | $22 | 1.8 kg |
| Glass Drink | $25 | 1.2 kg |
| Shampoo | $25 | 1.0 kg |
| Detergent | $30 | 2.5 kg |
| Cooking Oil | $35 | 2.0 kg |
| Rice Bag | $45 | 5.0 kg |
| Watermelon | $50 | 4.0 kg |
| Frying Pan | $120 | 3.0 kg |
| Vacuum Cleaner | $250 | 6.0 kg |
| Microwave | $300 | 7.0 kg |
| TV | $800 | 10.0 kg |

---

# 👥 Customers & Events

## Regular Customers

손님은 진열대를 직접 방문하고 실제 상품을 가져갑니다.

이후 계산대에 줄을 서며 플레이어가 상품 스캔과 결제를 처리합니다.

---

## 🚌 Tourist Rush

관광버스가 도착하면 여러 손님이 한꺼번에 마트로 들어옵니다.

평소에는 여유 있던 재고나 계산대 줄, 통로가 한 번에 혼잡해질 수 있습니다.


---

## 🥷 Thief

도둑은 실제 진열 상품을 훔쳐 출구로 달아납니다.

가까이 접근해 붙잡으면 상품을 회수할 수 있으며, 놓치면 상품 가격이 손실로 기록됩니다.

---

## 🔥 Fire

일부 손님은 상품을 가져간 뒤 화재를 발생시킬 수 있습니다.

불은 주변 가연성 상품으로 제한적으로 번지며 상품이 완전히 타면 실제 손실로 기록됩니다.

소화기를 가져와 직접 진압해야 합니다.

---

# 🐀 KING RAT

KING RAT은 현재 전투 시스템을 검증하기 위한 첫 번째 보스 몬스터입니다.

처음 만났다면 가까운 상품을 집어 던져 공격해 보세요.

평상시에는 플레이어를 무조건 공격하지 않고 마트를 돌아다니며 상품을 먹습니다.

플레이어가 공격하거나 지속적으로 방해하면 공격 상태로 전환됩니다.

### Combat Flow

`Roam → Aggro → Approach → Telegraph → Charge → Recovery`

KING RAT은 공격 전 명확한 Telegraph를 보여주며, Charge가 시작되면 방향이 고정되기 때문에 옆으로 피할 수 있습니다.

플레이어 공격에 따라 상황이 달라집니다.

- Approach 중 Hit → 한 번 밀려난 뒤 공격을 위해 다시 접근
- Telegraph 중 Hit → 공격 준비 유지
- Charge 중 Hit → 돌진 중단 후 전투 판단 재시작

일반 몸 접촉도 피해를 주지만, 보스 몬스터의 Charge는 더 큰 피해량을 주고, 플레이어를 잠시 기절하게 합니다.

---

# 🔨 Weapons

무기는 Inventory에 들어가는 장비가 대신 실제 World Physics Object로 작동합니다.

상점 후면의 배송 구역으로 무기를 주문하여 사용할 수 있습니다.

| Weapon | Damage | Range | Cooldown | Durability | Role |
| --- | ---: | ---: | ---: | ---: | --- |
| Baseball Bat | 22 | 2.2m | 0.65s | 14 | 빠르고 안정적인 기본 무기 |
| Sledgehammer | 48 | 2.0m | 1.35s | 10 | 느리지만 강한 Heavy Hit |
| Heavy Broom | 12 | 2.8m | 0.55s | 18 | 긴 사거리와 강한 Push |

무기도 잡기, 놓기, 던지기, 카트에 적재하는 행동이 가능합니다.

---

# ❤️ Player Health

Player 기본 HP는 100입니다.

음식은 실제 상품이면서 회복 아이템 역할도 합니다. HP가 100이어도 먹을 수 있으며, 섭취한 상품 가격은 Food Consumed 손실로 집계됩니다.

| Food | Self Heal | Revive Heal |
| --- | ---: | ---: |
| Bread | +15 | +30 |
| Milk | +20 | +40 |
| Watermelon | +30 | +60 |

Downed 상태에서는 혼자 일어날 수 없습니다.

향후 멀티플레이에서는 살아 있는 동료가 음식을 먹여 부활시킬 수 있도록 구조화되어 있습니다.

현재 싱글플레이에서는 마지막 Player가 Downed되면 `영업 실패` 후 결과 화면으로 이동합니다. E / Enter로 다음 날을 시작하면 HP와 위치가 복구됩니다.

---

# ⌨️ 조작법

## 기본 조작

시선 대상과 들고 있는 물건에 맞춰 조준점 아래에 핵심 행동을 최대 두 개 표시합니다. 상품을 보면 이름·가격·무게·회복량도 확인할 수 있습니다.

| 입력 | 행동 |
| --- | --- |
| `WASD` | 이동 |
| `Space` | 점프 |
| `Left Ctrl` (누르고 있기) | 앉기 |
| `E` | 상황별 상호작용: 스캔 / 계산 / 무기 상자 열기 / 음식으로 쓰러진 동료 회복 |
| `LMB` | 들기 / 배치 / 무기 휘두르기 |
| `RMB` 누르기 → 놓기 | 힘을 모아 던지기 |
| `Q` | 내려놓기 |
| `F` | 소화기 분사 / 들고 있는 음식 먹기(HP 100에서도 가능) |
| `Esc` | 마우스 고정 전환 |

## 개발용 / 프로토타입

아래 키는 개발용이며 기본 플레이에서 외울 필요가 없습니다. 기존 `G` 음식 사용은 호환 입력으로 남아 있지만, 기본 안내는 자기 회복 `F` / 동료 회복 `E`입니다.

| 입력 | 행동 |
| --- | --- |
| `I` | 자동 진열 |
| `U` | 손님 자동 등장 켜기/끄기 |
| `R` | KING RAT 생성 |
| `N` | 무기 주문 |
| `B` | 관광버스 |
| `T` | 도둑 입장 |
| `K` | 취객 |
| `L` | 미아 |
| `O` | 물기를 만드는 손님 |
| `P` | 화재를 일으키는 손님 |
| `H` | 플레이어 피해 |
| `J` | 영업 시간 +1시간 |
| `[` | 영업 시간 −1시간 (22:00 이전 불가, World 상태 유지) |

`J` / `[`는 시계만 조절합니다. 상품·체력·경제·해결된 사건은 되돌리지 않습니다. 첫날 예정 시각을 건너뛰어도 미발생 사건은 순서대로 진행하며, 이미 등장한 사건은 중복 생성하지 않습니다. `J`로 06:00에 도달했을 때 남은 소개가 있으면 시계는 06:00에 머물고 기존 해결 유예·등장 간격을 기다린 뒤 결과 화면으로 넘어갑니다. 결과 화면에서는 시간 키가 동작하지 않습니다.

---

# 🚀 Getting Started

## Requirements

- **Godot 4.7.2**
- Windows recommended for the current development environment

Clone the repository:

```bash
git clone https://github.com/bomzae/night-shift-mart.git
cd night-shift-mart
git switch develop
```

Open `project.godot` with Godot 4.7.2.

Run the project with:

```text
F5
```

Main scene:

```text
scenes/main/main.tscn
```

Mart scene:

```text
scenes/mart/mart_graybox.tscn
```

---

# ⚡ Quick Prototype Setup

게임 시스템을 빠르게 확인하려면:

```text
F5
→ I
→ U OFF
→ R
```

- `I` — 모든 정상 Shelf에 상품 보충
- `U OFF` — 자동 Customer 생성 정지
- `R` — KING RAT 생성

Weapon까지 테스트하려면:

```text
N
→ Rear Delivery Area
→ Weapon Crate에 E
→ Weapon Grab
```

---

# 🧪 Testing

프로젝트에는 Gameplay regression을 위한 자동 테스트가 포함되어 있습니다.

주요 검증 영역:

- Player movement / interaction
- Product physics
- Cart
- Stocking
- Customer / Checkout
- NPC recovery
- Tourist Rush
- Fire / Spill
- Thief
- Player HP / Revive
- KING RAT combat
- Weapon combat
- Delivery
- HUD

Godot 실행 및 회귀 테스트에 대한 세부 정보는 다음 문서를 참고하세요.

```text
PROJECT_NOTES.md
AGENTS.md
.agents/skills/godot-testing/SKILL.md
```

---

# 🧭 Development Status

현재는 **Gameplay Prototype** 단계입니다.

### Implemented

- ✅ First-person interaction
- ✅ Physical Grab / Throw
- ✅ Shopping Cart
- ✅ Delivery
- ✅ Multi-tier Stocking
- ✅ Customer Shopping / Checkout
- ✅ Customer Events
- ✅ Fire / Spill
- ✅ Thief
- ✅ Tourist Rush
- ✅ Player HP / Downed / Food
- ✅ KING RAT
- ✅ Melee Weapons
- ✅ NPC stuck recovery
- ✅ Gameplay QA workflow
- ✅ 22:00–06:00 Shift / Day Result / Next Day

### Planned

- ⏳ Shift pacing / Result UX refinement
- ⏳ Settlement / Economy
- ⏳ Additional Monsters / Bosses
- ⏳ Multiplayer 2–4 Players
- ⏳ Audio / VFX / Final Combat Feedback
- ⏳ Final Art & Level Polish

---

자세한 구현 기록과 테스트 결과는 [`PROJECT_NOTES.md`](PROJECT_NOTES.md)를 참고하세요.

---

# 🛠 Tech

- **Godot 4.7.2**
- **GDScript**
- RigidBody-based physics interactions
- Data-driven Product / Weapon definitions
- Automated gameplay regression tests
- Agent-assisted implementation & gameplay QA
