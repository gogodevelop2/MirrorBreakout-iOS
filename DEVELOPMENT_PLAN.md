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

## 📋 **SpriteKit 버전 완료: 2025.08.30** ✅

### **Phase 3: SpriteKit Migration 완료**

#### ✅ **Step 1-2: 기본 구조 및 이중 공 시스템 완료**
- **게임 구조**: Mirror Breakout 올바른 구현 완료
- **이중 공 시스템**: 소유권 없는 자유로운 공 이동
- **영역 구분**: 상단(플레이어) vs 하단(AI) 정확한 배치

#### ✅ **Step 3-4: 색상 및 점수 시스템 완료**
- **색상 일관성**: 플레이어(cyan), AI(systemPink) 통일
- **점수 로직**: 자신의 브릭을 깨서 점수 획득하는 Mirror Breakout 규칙

#### ✅ **Step 5: 고급 AI 시스템 완료**
**AI 개선사항**:
- **예측적 움직임**: 공의 속도와 방향을 고려한 미래 위치 예측
- **우선순위 시스템**: 거리 + 위험도를 계산한 스마트 볼 선택
- **동적 속도 조절**: 긴급상황에서 최대 1.5배 속도 증가
- **인간적 불완전성**: ±15px 랜덤 오프셋으로 완벽하지 않은 AI
- **정밀 컨트롤**: 타겟 근처에서 속도 감소로 정확성 향상

#### ✅ **물리 시스템 최적화 완료**
**패들 물리 개선**:
- **isDynamic = true**: 관성과 모멘텀을 위한 기반 구조
- **완전 제어**: 회전 금지, 중력 무시, 고질량(1000.0) 설정
- **Velocity 기반**: 부드러운 움직임과 Y축 위치 고정
- **충돌 최적화**: 모든 physics 카테고리와 올바른 상호작용

### **최종 게임 밸런스 파라미터**

#### 🏃‍♂️ **움직임 속도**
```swift
- 플레이어 패들: 300 points/sec (responsive)
- AI 기본 속도: 180 points/sec (balanced)  
- AI 최대 속도: 270 points/sec (1.5x multiplier)
- 공 초기 속도: 250 points/sec (optimal gameplay)
```

#### 🤖 **AI 행동 특성**
```swift
- 반응 거리: 40px (tight response zone)
- 예측 계수: 0.3 (30% future position weight)
- 불완전 오프셋: ±15px (human-like errors)
- 중앙 복귀 속도: 72 points/sec (40% of base speed)
```

#### 🎯 **게임플레이 밸런스**
- **공 각도**: ±30° 랜덤 발사로 예측 불가능성 확보
- **물리 복원력**: 1.0 (완벽한 탄성 충돌)
- **패들 질량**: 1000.0 (공 충격에 안정적)
- **AI 난이도**: 도전적이지만 이길 수 있는 수준

### 📋 **현재 상태: SpriteKit 완전 마이그레이션 완료** ✅

#### ✅ **해결된 이슈들**
- ~~게임 구조 오해~~: Mirror Breakout 규칙 정확히 구현
- ~~패들 움직임 문제~~: isDynamic + velocity 기반으로 해결
- ~~AI 단순함~~: 예측적이고 적응적인 고급 AI 시스템 완성
- ~~물리 엔진 이슈~~: 모든 충돌과 반사 완벽 동작
- ~~초기화 타이밍 버그~~: 순서 조정으로 해결
- ~~코드 중복 및 복잡성~~: 대규모 리팩토링으로 해결

#### 🚀 **현재 구현된 기능**
- ✅ **완전한 물리 시스템**: 충돌 감지, 반사 계산, 속도 제한
- ✅ **부드러운 컨트롤**: 연속 이동 버튼 조작
- ✅ **안정적인 렌더링**: 60fps Canvas 그래픽
- ✅ **점수 시스템**: 벽돌 파괴시 점수 획득  
- ✅ **게임 상태 관리**: 카운트다운 → 플레이 → 게임오버
- ✅ **자동 공 재생성**: 공이 사라지면 새 공 생성

### 🚀 **2025.08.30 SpriteKit 마이그레이션 완료**

#### ✅ **Step 1: SpriteKit 기본 구조 구현 완료**

**마이그레이션 이유**: Canvas 기반 커스텀 물리엔진의 한계
- 무한 루프 문제 (Canvas 상태 변경 → 재렌더링 → 상태 변경 반복)
- 부정확한 충돌 감지로 인한 어색한 물리 반응
- 복잡해지는 물리 계산과 유지보수 어려움

**SpriteKit 선택 이유**:
- Apple의 공식 2D 게임 엔진, Box2D 물리엔진 내장
- 정교한 충돌 감지와 물리 시뮬레이션 자동 제공  
- SwiftUI와 완벽 호환 (하이브리드 아키텍처)
- 고성능 렌더링과 메모리 최적화

#### 🔧 **구현된 SpriteKit 아키텍처**

**1. 핵심 파일 구조**:
```
MirrorBreakout/
├── Game/
│   ├── GameScene.swift          # SpriteKit 게임 씬 (물리 + 렌더링)
│   └── SimpleGameManager.swift  # 간소화된 게임 상태 관리
└── Views/
    └── GameView.swift          # SwiftUI + SpriteKit 통합뷰
```

**2. SwiftUI + SpriteKit 하이브리드**:
- **SwiftUI**: UI 요소 (점수, 컨트롤, 메뉴)
- **SpriteKit**: 게임 렌더링 + 물리 시뮬레이션
- **통합**: `SpriteView`로 완벽한 연동

**3. Mirror Breakout 레이아웃 복원**:
- ✅ **대칭 패들 배치**: 중앙선 기준 ±20px
- ✅ **대칭 벽돌 배치**: 상단(AI)/하단(플레이어) 6x7 그리드
- ✅ **원본 색상 유지**: Cyan(플레이어) / Pink(AI)
- ✅ **물리 카테고리**: 정확한 충돌 마스크 설정

#### 🎯 **Step 1 달성 목표**
- [x] **기본 게임 씬 생성**: GameScene.swift with SpriteKit physics
- [x] **Mirror 레이아웃 구현**: 중앙선 기준 대칭 배치  
- [x] **기본 물리 설정**: 벽/패들/볼/브릭 충돌 감지
- [x] **SwiftUI 통합**: 점수/컨트롤 UI 유지
- [x] **터치 컨트롤**: 기존 버튼 시스템 연동

#### 📋 **다음 단계: Step 2-5 구현 계획**

### **Step 2: 듀얼 볼 시스템 (1-2시간)**

**목표**: Mirror Breakout의 핵심인 2개 볼 동시 플레이
```swift
// 구현 예정
private var playerBall: SKSpriteNode!  // 플레이어 영역 시작
private var aiBall: SKSpriteNode!      // AI 영역 시작

func createDualBalls() {
    // 플레이어 볼: 하단에서 위쪽으로
    playerBall.position = CGPoint(x: size.width/2, y: size.height/2 - 30)
    playerBall.physicsBody?.velocity = CGVector(dx: 0, dy: 250)
    
    // AI 볼: 상단에서 아래쪽으로
    aiBall.position = CGPoint(x: size.width/2, y: size.height/2 + 30) 
    aiBall.physicsBody?.velocity = CGVector(dx: 0, dy: -250)
}
```

### **Step 3: Mirror 대칭성 완성 (30분)**

**목표**: 완벽한 상하 대칭 게임 필드
- 브릭 색상 검증: 플레이어(하단)=Cyan, AI(상단)=Pink
- 패들 간격 정확성: 중앙선 기준 정확히 ±20px
- 볼 충돌 영역 구분: 각 볼이 맞은편 브릭만 파괴

### **Step 4: 점수 시스템 로직 수정 (30분)**  

**핵심**: Mirror Breakout의 독특한 점수 규칙
```swift
func didDestroyBrick(isPlayerBrick: Bool) {
    if isPlayerBrick {
        aiScore += 10      // AI가 플레이어 브릭 파괴시 AI 점수++
    } else {
        playerScore += 10  // 플레이어가 AI 브릭 파괴시 플레이어 점수++
    }
}
```

### **Step 5: AI 패들 시스템 (1-2시간)**

**목표**: 적절한 난이도의 AI 움직임
```swift
private func updateAI() {
    let targetX = aiBall.position.x  // AI 볼 위치 추적
    let aiSpeed: CGFloat = 150       // 플레이어보다 약간 느리게
    
    // 부드러운 이동 (즉시 반응하지 않음)
    let distanceThreshold: CGFloat = 50
    if abs(targetX - aiPaddle.position.x) > distanceThreshold {
        let direction = targetX > aiPaddle.position.x ? 1 : -1
        aiPaddle.physicsBody?.velocity = CGVector(dx: CGFloat(direction) * aiSpeed, dy: 0)
    }
}
```

#### 🔄 **기술적 개선사항 (Step 1에서 달성)**

**1. 성능 최적화**:
- Canvas 60fps → SpriteKit 최적화된 렌더링
- 커스텀 물리 계산 → Box2D 하드웨어 가속
- 메모리 누수 방지: `weak var` delegate 패턴

**2. 코드 구조 개선**:
- 292줄 GameState.swift → 105줄 SimpleGameManager.swift
- 복잡한 충돌 로직 → SpriteKit contactDelegate 자동 처리
- 단순화된 상태 관리: 4개 GamePhase enum

**3. 물리 정확성**:
- 부정확한 AABB → 정확한 Circle/Rectangle 물리 바디
- 커스텀 반사 계산 → Box2D 정교한 물리 시뮬레이션
- restitution: 1.0 (완전 탄성 충돌)

#### 🧪 **테스트 상황**
- ✅ **빌드**: Xcode 성공적 빌드
- ✅ **실행**: iPhone 시뮬레이터 정상 구동
- ✅ **기본 기능**: 볼 움직임, 패들 조작, 브릭 파괴
- ✅ **물리**: 자연스러운 충돌과 반사

#### 📈 **예상 개발 시간 (남은 작업)**
- **Step 2 (듀얼 볼)**: 1-2시간
- **Step 3 (대칭성)**: 30분  
- **Step 4 (점수 로직)**: 30분
- **Step 5 (AI 시스템)**: 1-2시간
- **총 예상**: 3-5시간 (완전한 Mirror Breakout 게임)

#### 🎯 **최종 목표: 웹버전 완전 복원**
SpriteKit으로 웹버전의 모든 핵심 기능 구현:
- [x] **Step 1**: 기본 레이아웃 + 물리 엔진 ✅
- [ ] **Step 2**: 듀얼 볼 시스템
- [ ] **Step 3**: 완벽한 Mirror 대칭  
- [ ] **Step 4**: 올바른 점수 시스템
- [ ] **Step 5**: AI vs 플레이어 대결

**성공 시**: 웹버전과 동일한 게임플레이 + iOS 네이티브 성능

---

## 성공 기준

✅ **완성도**: 끝까지 플레이 가능한 게임  
✅ **안정성**: 크래시 없는 부드러운 경험  
✅ **재미**: 단순하지만 중독성 있는 게임플레이  
✅ **확장성**: 추후 기능 추가가 용이한 구조

이 계획을 통해 웹버전의 복잡성을 제거하고 iOS에 최적화된 게임을 만들 수 있을 것입니다.

---

## 🎮 **Mirror Breakout 게임 규칙 (중요!)**

### **핵심 게임 구조**
Mirror Breakout은 일반적인 브레이크아웃과 다른 독특한 규칙을 가집니다:

#### **영역 구분**
- **상단 영역**: 플레이어 영역 (플레이어 패들 + 플레이어 브릭)
- **하단 영역**: AI 영역 (AI 패들 + AI 브릭)
- **중앙선**: 두 영역을 구분하는 경계

#### **게임 규칙**
1. **자신의 브릭을 깨는 게임**: 플레이어는 자신의 브릭(상단)을, AI는 자신의 브릭(하단)을 깬다
2. **공의 자유로운 이동**: 2개의 공이 소유권 없이 두 영역을 자유롭게 넘나든다
3. **점수 획득**: 자신의 브릭을 깰 때마다 점수 획득
4. **승리 조건**: 자신의 브릭을 먼저 모두 깨는 사람이 승리

#### **오리지널 브레이크아웃과의 차이점**
- **일반 브레이크아웃**: 적의 브릭을 깨서 제거 → 승리
- **Mirror Breakout**: 자신의 브릭을 깨서 점수 획득 → 승리

#### **이 규칙의 의미**
각자 자신의 영역에서 자신의 브릭을 최대한 빨리 깨는 **속도 경쟁 게임**입니다. 브릭을 깨는 것이 승리를 향한 진전을 의미하며, 상대방을 방해하는 것보다는 자신의 효율성이 중요합니다.

**⚠️ 개발 시 주의사항**: 이 독특한 규칙을 잊고 일반적인 브레이크아웃 로직으로 혼동하지 않도록 주의해야 합니다.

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