# MirrorBreakout iOS - 개선된 개발 계획

## 📚 **참조 자료**

### 🌐 **오리지널 웹버전**
- **로컬 경로**: `/Users/joejeon/Documents/develop/game-test01/`
- **GitHub 저장소**: https://github.com/gogodevelop2/mirror-breakout.git
- **주요 파일 구조**:
  ```
  game-test01/
  ├── index.html          # 메인 HTML 파일
  ├── js/
  │   ├── config.js       # 게임 설정 (물리 상수, 색상 등)
  │   ├── physics.js      # Planck.js 물리 엔진 래퍼
  │   ├── game.js         # 게임 로직 및 AI 시스템
  │   ├── renderer.js     # Canvas 렌더링
  │   └── main.js         # 게임 루프 및 초기화
  └── css/styles.css      # 스타일링
  ```

### 🔍 **웹버전 핵심 참조 포인트**
- **물리 계산**: `js/physics.js` - Planck.js 기반 정확한 충돌감지
- **AI 로직**: `js/game.js:310-393` - 동적 난이도 조절 시스템
- **패들 충돌**: `js/physics.js:260-332` - 육각형 패들 + 모멘텀 전달
- **벽돌 충돌**: `js/physics.js:395-414` - 충돌 후 정확한 반사 계산
- **게임 설정**: `js/config.js` - 모든 물리 상수와 게임 밸런스

## 웹버전 분석 결과

### 기존 게임의 핵심 특징
- **Mirror Breakout**: 상하 대칭 구조의 브레이크아웃
- **플레이어 vs AI**: 상단(플레이어) vs 하단(AI) 대결
- **물리 엔진**: Planck.js 기반 정확한 충돌 감지
- **복잡한 AI**: 난이도 자동 조절 시스템
- **정교한 그래픽**: Canvas 기반 고급 렌더링

### iOS 포팅을 위한 단순화 전략

1. **게임 모드 변경**: AI 대결 → 단순 브레이크아웃
2. **물리 엔진**: Planck.js → 기본 충돌 감지
3. **렌더링**: Canvas → SwiftUI Canvas
4. **복잡성 감소**: 고급 기능들을 점진적 추가 옵션으로

---

## 개선된 개발 계획

### Phase 1: 기본 브레이크아웃 (MVP) - 2일

#### 1일차: 프로젝트 설정 및 기본 UI
```
오전 (3시간):
- [ ] Xcode 프로젝트 생성
- [ ] 기본 파일 구조 생성
- [ ] GameView 기본 Canvas 구현
- [ ] 고정된 게임 오브젝트 그리기

오후 (4시간):
- [ ] Ball, Paddle, Brick 모델 생성
- [ ] GameState 상태 관리 구현
- [ ] 기본 타이머 게임 루프 구현
```

#### 2일차: 물리 및 게임 로직
```
오전 (4시간):
- [ ] 공 움직임 및 벽 충돌
- [ ] 패들 터치 컨트롤 구현
- [ ] 공-패들 충돌 감지

오후 (3시간):
- [ ] 공-브릭 충돌 및 제거
- [ ] 점수 시스템 구현
- [ ] 게임 오버/클리어 조건
```

### Phase 2: Mirror 모드 추가 (옵션) - 1일

```
- [ ] AI 패들 추가
- [ ] 상하 대칭 브릭 배치
- [ ] 공 영역별 추적 로직
- [ ] 간단한 AI 움직임
```

### Phase 3: 고급 기능 (옵션) - 2일

```
- [ ] 레벨 시스템
- [ ] 파워업 아이템
- [ ] 사운드 효과
- [ ] 파티클 효과
- [ ] 설정 화면
```

---

## 개선된 기술 스택

### 핵심 기술
- **SwiftUI**: UI 및 게임 화면
- **Canvas**: 60fps 게임 렌더링
- **Timer**: 게임 루프 구현
- **Gesture**: 터치 입력 처리

### 물리 시스템 (단순화)
```swift
// 웹버전의 복잡한 Planck.js 대신 기본 충돌 감지
struct CollisionDetector {
    static func ballPaddleCollision(ball: Ball, paddle: Paddle) -> Bool
    static func ballBrickCollision(ball: Ball, brick: Brick) -> Bool
    static func ballWallCollision(ball: Ball, screenSize: CGSize) -> Collision?
}
```

### 상태 관리 (단순화)
```swift
// 웹버전의 복잡한 상태 대신 단순한 열거형
enum GamePhase {
    case menu, countdown, playing, paused, gameOver
}

class GameState: ObservableObject {
    @Published var phase: GamePhase = .menu
    @Published var score: Int = 0
    @Published var lives: Int = 3
}
```

---

## 파일 구조

```
MirrorBreakout/
├── MirrorBreakoutApp.swift      # 앱 진입점
├── ContentView.swift            # 메인 화면
├── Views/
│   ├── GameView.swift           # 게임 화면 (Canvas)
│   ├── MenuView.swift           # 메뉴 화면
│   └── GameOverView.swift       # 게임오버 화면
├── Models/
│   ├── GameState.swift          # 게임 상태
│   ├── Ball.swift               # 공 모델
│   ├── Paddle.swift             # 패들 모델
│   ├── Brick.swift              # 브릭 모델
│   └── GameConfig.swift         # 게임 설정
├── Game/
│   ├── GameEngine.swift         # 게임 로직
│   ├── PhysicsEngine.swift      # 물리 계산
│   └── CollisionDetector.swift  # 충돌 감지
└── Utils/
    ├── Extensions.swift         # Swift 확장
    └── Constants.swift          # 상수 정의
```

---

## 구현 우선순위

### 높음 (필수) - ✅ **완료 (2025.08.29)**
1. ✅ 기본 게임 화면 렌더링
2. ✅ 공 움직임 및 벽 충돌 **[수정 완료]**
3. ✅ 패들 터치 컨트롤
4. ✅ 공-패들 충돌 **[수정 완료]**
5. ✅ 브릭 배치 및 충돌 **[수정 완료]**
6. ✅ 점수 및 게임오버

### 중간 (개선)
7. 📱 다양한 화면 크기 대응
8. 🎨 시각적 효과 개선
9. 🔊 사운드 효과
10. ⚙️ 설정 화면

### 낮음 (확장)
11. 🤖 AI 대결 모드 (Mirror 모드)
12. 🏆 레벨 시스템
13. ⚡ 파워업 아이템
14. 🌟 파티클 효과

---

## 성능 목표

- **60fps** 안정적 유지
- **부드러운 터치 반응** (16ms 이하)
- **메모리 사용량 최적화**
- **배터리 효율성 고려**

---

## 테스트 계획

### 기능 테스트
- [x] **기본 빌드 및 실행** - iPhone 16 시뮬레이터 성공 ✅
- [ ] iPhone SE ~ iPhone 15 Pro Max 대응
- [ ] 세로/가로 모드 지원 여부 결정
- [ ] 터치 반응성 테스트

### 성능 테스트
- [ ] 프레임 드롭 모니터링
- [ ] 메모리 누수 확인
- [ ] 배터리 소모량 측정

---

## 배포 전략

### 1단계: TestFlight
- 기본 브레이크아웃 완성 후
- 친구/가족 테스트

### 2단계: App Store
- Mirror 모드 추가 후
- 정식 출시

---

## 시간 예상

- **MVP (기본 브레이크아웃)**: 2일
- **Mirror 모드 추가**: +1일  
- **고급 기능들**: +2일

**총 예상 시간: 3-5일**

---

## 개발 진행 상황 - 2025.08.30 업데이트

### ✅ **Phase 1 완료: MVP 기본 브레이크아웃**

#### 🔧 **주요 수정 사항**

**1. 물리 계산 오류 수정 (Ball.swift)**
- ❌ 기존: `sin(angle) * speed`, `-cos(angle) * speed` 
- ✅ 수정: `cos(angle) * speed`, `-sin(angle) * speed` (올바른 벡터 계산)
- 초기 공 속도 및 방향 정확성 개선
- deltaTime 타입 불일치 해결

**2. 게임 로직 개선 (GameState.swift)**
- 초기 공 위치 수정: Player 공은 패들 위에서 위로, AI 공은 패들 아래에서 아래로
- 공 생존 범위 확대: -50px → -100px (더 자연스러운 게임플레이)
- 중복 벽 충돌 처리 제거 (Ball.update()에서 자동 처리)

**3. 물리 엔진 구현 (PhysicsEngine.swift - 신규 생성)**
- 정확한 패들-공 반사 각도 계산 (최대 ±60도)
- 벽돌 충돌 시 정교한 방향 판단 (상하좌우 구분)
- 속도 제한 및 화면 경계 처리 통합

**4. 유틸리티 확장 (Extensions.swift - 신규 생성)**
- CGPoint 연산자 오버로딩 (+, -, *)
- 각도 변환 함수 (degrees ↔ radians)
- 수학 유틸리티 (lerp, clamp, 정규화)

#### 🚀 **테스트 결과**
- ✅ **컴파일**: iPhone 16 시뮬레이터 빌드 성공
- ✅ **실행**: 앱 정상 설치 및 구동 (Process ID: 55077)
- ✅ **기본 기능**: 게임 화면, 공 움직임, 충돌 감지 동작 확인

#### 📁 **파일 구조 업데이트**
```
MirrorBreakout/
├── Models/ (대폭 리팩토링)
│   ├── Core/
│   │   └── GameTypes.swift 🆕
│   ├── Entities/
│   │   ├── Ball.swift ✏️
│   │   ├── Paddle.swift ✏️
│   │   ├── Brick.swift ➡️
│   │   └── GameConfig.swift ➡️
│   └── Managers/
│       ├── GameStateManager.swift 🆕 (기존 GameState.swift 대체)
│       ├── CollisionManager.swift 🆕
│       ├── AIManager.swift 🆕
│       └── ObjectFactory.swift 🆕
├── Game/
│   └── PhysicsEngine.swift ✏️
├── Utils/
│   └── Extensions.swift ✏️
└── Views/
    └── GameView.swift ✏️
```

#### 🔄 **웹버전 대비 포팅 상황**
| 기능 | 웹버전 | iOS 버전 | 상태 |
|------|--------|----------|------|
| 물리 엔진 | Planck.js (복잡) | 기본 충돌감지 (단순화) | ✅ 완료 |
| 공 움직임 | 정교한 벡터 계산 | 기본 벡터 계산 | ✅ 완료 |
| 패들 충돌 | 육각형 모양 | 사각형 모양 | ✅ 완료 |
| AI 대결 | 상하 대칭 경쟁 | 단순 브레이크아웃 | 📋 계획됨 |
| 동적 요소 | 공 분할, 벽돌 생성 | 정적 게임 | 📋 향후 확장 |

#### 🔄 **속도 감속 문제 해결 (2025.08.29 추가)**

**문제**: 공이 벽에 부딪힐 때마다 계속 느려져서 게임이 지루해짐

**해결책**:
- ❌ 기존: 벽 충돌시 `velocity * 0.95` (5% 감속)
- ✅ 수정: 벽 충돌시 `velocity * 1.0` (완전한 탄성 충돌)
- 초기 속도: 250 → **350** px/s
- 최소 속도: 150 → **300** px/s (강화된 최소 속도 보장)
- 최대 속도: 500 → **600** px/s

**결과**: 공이 항상 최소 300px/s 이상의 속도 유지, 게임 템포 개선

#### 🔄 **웹버전 참조 물리 엔진 개선 (2025.08.29 추가)**

**개선사항**: 웹버전의 정교한 물리 로직을 참조하여 iOS 버전 충돌 감지 대폭 개선

**웹버전에서 도입한 핵심 기술**:
- ✅ **연속 충돌 감지 (CCD)**: 빠른 움직임에서 객체 관통 방지
- ✅ **패들 모멘텀 전달**: 패들 움직임이 공에 20% 전달 (웹버전 동일)
- ✅ **각도 보정 시스템**: 너무 수평/수직 움직임 자동 교정 (최소 8.5도 각도)
- ✅ **강화된 수직 속도**: 패들 충돌시 최소 200px/s 수직 속도 보장

**구현 파일**:
- `PhysicsEngine.swift`: 웹버전 알고리즘 이식 (연속충돌, 각도보정)
- `Paddle.swift`: 모멘텀 추적 시스템 (`previousX`, `momentum` 프로퍼티)
- `Ball.swift`: 개선된 충돌 감지 및 반사 로직
- `GameState.swift`: 이전 위치 추적으로 연속 충돌 지원

#### 🔄 **공 초기 위치 대칭 문제 해결 (2025.08.29 완료)**

**문제**: 첫 게임 시작시 공 2개가 비대칭으로 배치, 재시작하면 정상

**원인**: 화면 크기 확정 전에 공이 생성되어 중앙값(`GameConfig.centerX()`) 부정확

**해결책**:
- 화면 크기 확정 후 공 위치 재계산 (`updateForScreenSize()` 개선)
- 디버그 정보 추가로 대칭성 검증 (콘솔 출력)
- 초기화 순서 최적화

**결과**: 항상 정확히 중앙에서 ±30px 대칭 배치 보장

#### 🔄 **Models 디렉토리 대규모 리팩토링 (2025.08.30 완료)**

**배경**: 기존 292줄의 거대한 `GameState.swift` 파일과 중복된 코드들이 유지보수를 어렵게 만듦

**리팩토링 결과**:
- **Models/Core/**: 공통 타입 정의 (`GameTypes.swift`)
- **Models/Entities/**: 순수 데이터 모델 (`Ball.swift`, `Paddle.swift`, `Brick.swift`, `GameConfig.swift`)
- **Models/Managers/**: 비즈니스 로직 (`GameStateManager.swift`, `CollisionManager.swift`, `AIManager.swift`, `ObjectFactory.swift`)

**주요 개선사항**:
```
이전: GameState.swift (292줄) + 중복 코드들
이후: 8개 파일로 역할별 분리 + 유틸리티 통합
- GameStateManager.swift (213줄) - 상태 관리만 담당
- CollisionManager.swift (84줄) - 충돌 처리 전담
- 기타 매니저들 - 각각 특화된 역할
```

**코드 중복 제거**:
- ✅ 물리 계산: `PhysicsUtils` 유틸리티로 통합
- ✅ 렌더링 로직: `RenderUtils` 유틸리티로 통합
- ✅ 수학 연산: `MathUtils` 확장으로 일원화

#### 🔄 **화면 초기화 타이밍 버그 수정 (2025.08.30 완료)**

**문제**: 처음 시작과 재시작 시 모든 게임 객체 위치가 달라지는 문제

**원인**: Canvas 크기 확정 전에 객체들이 생성되어 잘못된 화면 크기 기준으로 초기화

**해결책**:
- 초기화 시 객체들을 빈 상태로 생성
- Canvas 크기 확정 후 `updateForScreenSize()`에서 정확한 위치 계산
- 순서: 빈 객체 → 화면 크기 업데이트 → 올바른 위치 설정

#### 🔄 **터치 컨트롤 시스템 완전 구현 (2025.08.30 완료)**

**기존**: 직접 터치로 패들 조작 (부정확하고 어려움)

**신규 구현**: 키보드 스타일 버튼 컨트롤
- **좌측 버튼**: 누르고 있으면 계속 왼쪽으로 이동
- **우측 버튼**: 누르고 있으면 계속 오른쪽으로 이동
- **Timer 기반**: 60fps 연속 움직임 제공
- **시각적 피드백**: 버튼 누를 때 투명도 변화 + 크기 애니메이션

**최종 단순화**: 패들 직접 터치 제거
- Canvas 영역은 순수 게임 디스플레이 용도
- 하단 버튼 영역만으로 모든 조작 처리
- 더 직관적이고 일관된 UX 제공

### 📋 **현재 상태: 완전한 게임 구현 완료** ✅

#### ✅ **해결된 이슈들**
- ~~패들 가장자리 충돌 버그~~: PhysicsEngine 개선으로 해결
- ~~터치 컨트롤 미완성~~: 키보드 스타일 버튼 컨트롤 완성
- ~~초기화 타이밍 버그~~: 순서 조정으로 해결
- ~~코드 중복 및 복잡성~~: 대규모 리팩토링으로 해결

#### 🚀 **현재 구현된 기능**
- ✅ **완전한 물리 시스템**: 충돌 감지, 반사 계산, 속도 제한
- ✅ **부드러운 컨트롤**: 연속 이동 버튼 조작
- ✅ **안정적인 렌더링**: 60fps Canvas 그래픽
- ✅ **점수 시스템**: 벽돌 파괴시 점수 획득  
- ✅ **게임 상태 관리**: 카운트다운 → 플레이 → 게임오버
- ✅ **자동 공 재생성**: 공이 사라지면 새 공 생성

### 📋 **다음 단계 (Mirror 모드 구현 준비)** 
1. 🎮 **현재 게임 테스트**: 실제 디바이스에서 플레이 테스트
2. 🔍 **성능 최적화**: 메모리 사용량 및 배터리 효율성 확인  
3. 🤖 **AI 시스템 추가**: Mirror 모드를 위한 AI 패들 구현
4. 🏗️ **상하 대칭 구조**: 플레이어 vs AI 대결 시스템
5. 📱 **화면 크기 대응**: 다양한 iPhone 모델 지원

---

## 성공 기준

✅ **완성도**: 끝까지 플레이 가능한 게임  
✅ **안정성**: 크래시 없는 부드러운 경험  
✅ **재미**: 단순하지만 중독성 있는 게임플레이  
✅ **확장성**: 추후 기능 추가가 용이한 구조

이 계획을 통해 웹버전의 복잡성을 제거하고 iOS에 최적화된 게임을 만들 수 있을 것입니다.

---

## 📖 **추가 참조 자료**

### 🛠 **개발 참조**
- **웹버전 소스코드**: 물리 엔진과 게임 로직 참조용
- **Planck.js 문서**: https://piqnt.com/planck.js/ (웹버전 물리 엔진)
- **SwiftUI Canvas 문서**: https://developer.apple.com/documentation/swiftui/canvas (iOS 렌더링)

### 🔗 **프로젝트 링크**
- **GitHub 저장소**: https://github.com/gogodevelop2/mirror-breakout.git
- **개발 문서**: 현재 파일 (`DEVELOPMENT_PLAN.md`)
- **진행 상황**: 실시간 업데이트