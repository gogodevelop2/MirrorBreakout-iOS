# Mirror Breakout iOS - 종합 개발 문서

## 📖 목차
1. [게임 개요](#게임-개요)
2. [게임 규칙 및 특징](#게임-규칙-및-특징)
3. [기술 구조](#기술-구조)
4. [핵심 구현 내용](#핵심-구현-내용)
5. [개발 과정](#개발-과정)
6. [현재 상태](#현재-상태)
7. [향후 과제](#향후-과제)

---

## 게임 개요

### 🎮 Mirror Breakout이란?
Mirror Breakout은 전통적인 브레이크아웃 게임을 혁신적으로 재해석한 대칭형 경쟁 게임입니다. 두 명의 플레이어가 화면을 상하로 나누어 각자의 영역에서 동시에 플레이하며, **자신의 벽돌을 먼저 모두 깨는 것**이 목표입니다.

### 🌐 프로젝트 배경
- **원본**: JavaScript/Canvas 기반 웹 버전 (https://github.com/gogodevelop2/mirror-breakout)
- **현재**: Swift/SpriteKit 기반 iOS 네이티브 앱
- **저장소**: https://github.com/gogodevelop2/MirrorBreakout-iOS

---

## 게임 규칙 및 특징

### 🎯 핵심 게임 규칙

#### **영역 구분**
```
┌─────────────────────────┐
│     플레이어 1 영역      │ ← 상단 (사용자 제어)
│   🧱🧱🧱🧱🧱🧱🧱    │
│       패들 1           │
├─────────────────────────┤ ← 중앙선
│       패들 2           │
│   🧱🧱🧱🧱🧱🧱🧱    │ 
│     플레이어 2 영역      │ ← 하단 (AI 제어)
└─────────────────────────┘
```

#### **게임 진행 방식**
1. **공 분열 시스템**: 게임 시작 10초 후 첫 번째 공 분열 발생
2. **지속적 분열**: 공이 화면 밖으로 나간 후 1초 뒤 자동 분열
3. **3개 공 유지**: 항상 3개의 공이 화면에 존재하도록 관리
4. **벽돌 재생성**: 20초 후 첫 재생성, 이후 5초마다 랜덤 벽돌 생성

#### **승리 조건**
- **플레이어 1**: 상단 영역의 모든 벽돌을 먼저 파괴
- **플레이어 2**: 하단 영역의 모든 벽돌을 먼저 파괴
- 점수는 자신의 벽돌을 깰 때마다 10점씩 획득

### 🔥 독특한 특징

#### **Mirror 규칙의 혁신**
전통적인 브레이크아웃과 달리 **자신의 벽돌을 깨는 것**이 목표입니다:
- **일반 브레이크아웃**: 적의 벽돌 파괴 → 제거 → 승리
- **Mirror Breakout**: 자신의 벽돌 파괴 → 점수 → 승리

#### **공의 자유로운 이동**
- 공에는 소유권이 없어 양쪽 영역을 자유롭게 넘나듦
- 어느 공이든 어느 벽돌이든 파괴 가능
- 전략적 사고 요구: 상대 공을 활용한 자신 벽돌 파괴

#### **동적 게임플레이**
- 공 분열로 인한 점진적 복잡성 증가
- 벽돌 재생성으로 무한 플레이 가능
- 실시간 전략 변화 필요

---

## 기술 구조

### 🏗 전체 아키텍처

```
SwiftUI App (MirrorBreakoutApp.swift)
├── ContentView.swift                    # 메인 네비게이션
│   ├── MenuView.swift                   # 시작 메뉴
│   ├── GameView.swift                   # 게임 UI + SpriteKit 통합
│   └── GameOverView.swift               # 결과 화면
│
└── Game Layer (SpriteKit)
    ├── GameScene.swift                  # 물리 엔진 + 렌더링
    ├── BallManager.swift                # 공 관리 시스템
    └── SimpleGameManager.swift          # 게임 상태 관리
```

### 🎨 SwiftUI + SpriteKit 하이브리드 구조

#### **SwiftUI 담당 영역**
- **UI 레이어**: 점수 표시, 카운트다운, 메뉴 시스템
- **컨트롤**: 좌/우 버튼 입력 처리
- **네비게이션**: 화면 전환 관리

#### **SpriteKit 담당 영역**
- **게임 렌더링**: 패들, 공, 벽돌 그래픽
- **물리 시뮬레이션**: 충돌 감지, 반사 계산
- **게임 로직**: 객체 이동, 상태 업데이트

### 🔧 핵심 컴포넌트 설계

#### **GameScene.swift (주요 게임 엔진)**
```swift
class GameScene: SKScene, SKPhysicsContactDelegate {
    // 물리 카테고리 정의
    struct PhysicsCategory {
        static let ball: UInt32 = 0x1 << 0
        static let paddle: UInt32 = 0x1 << 1  
        static let brick: UInt32 = 0x1 << 2
        static let wall: UInt32 = 0x1 << 3
    }
    
    // 핵심 노드들
    private var player1Paddle: SKSpriteNode!
    private var player2Paddle: SKSpriteNode!
    private var ballManager: BallManager!
    
    // 게임 상태 통신
    weak var gameDelegate: GameSceneDelegate?
}
```

#### **BallManager.swift (공 시스템 전담)**
```swift
class BallManager {
    // 공 컬렉션 관리
    private var balls: [SKSpriteNode] = []
    private var gameScene: GameScene?
    
    // 분열 시스템 제어
    private var initialSplitTriggered = false
    private var isSplitScheduled = false
    
    // 핵심 메서드
    func maintainBallCount()        # 3개 공 유지 로직
    func performBallSplit()         # 90도 각도 분열
    func scheduleDelayedSplit()     # 1초 지연 분열
}
```

---

## 핵심 구현 내용

### ⚡ 공 분열 시스템 (BallManager 핵심 기능)

#### **분열 타이밍 제어**
```swift
// 1. 게임 시작 9초 후 첫 분열 (원래 10초에서 조정)
func startInitialSplitCountdown() {
    DispatchQueue.main.asyncAfter(deadline: .now() + 9.0) {
        if !self.initialSplitTriggered {
            self.initialSplitTriggered = true
            self.maintainBallCount()
        }
    }
}

// 2. 공이 화면 밖으로 나간 후 1초 지연 분열
func scheduleDelayedSplit() {
    guard !isSplitScheduled else { return }
    isSplitScheduled = true
    
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
        self.isSplitScheduled = false
        self.maintainBallCount()
    }
}
```

#### **90도 각도 분열 로직**
```swift
private func performBallSplit() {
    guard let ballToSplit = balls.randomElement(),
          let originalVelocity = ballToSplit.physicsBody?.velocity else { return }
    
    // 기존 공의 운동 에너지 계산
    let angle = atan2(originalVelocity.dy, originalVelocity.dx)
    let speed = sqrt(originalVelocity.dx * originalVelocity.dx + originalVelocity.dy * originalVelocity.dy)
    let angleOffset: CGFloat = CGFloat.pi / 4  // 45도씩 벌어짐 (총 90도)
    
    // 두 공의 새로운 방향 설정
    ballToSplit.physicsBody?.velocity = CGVector(
        dx: cos(angle + angleOffset) * speed,
        dy: sin(angle + angleOffset) * speed
    )
    
    newBall.physicsBody?.velocity = CGVector(
        dx: cos(angle - angleOffset) * speed,
        dy: sin(angle - angleOffset) * speed
    )
}
```

### 🎮 입력 제어 시스템

#### **연속 버튼 입력 처리**
```swift
// GameView.swift - 버튼 상태 추적
@State private var leftPressed: Bool = false
@State private var rightPressed: Bool = false

// 실시간 입력 업데이트
private func updateButtonInput() {
    if leftPressed && rightPressed {
        gameScene?.stopPaddleMovement()           # 양쪽 동시 누름
    } else if leftPressed {
        gameScene?.updatePaddleMovement(direction: -1.0, intensity: 1.0)  # 왼쪽
    } else if rightPressed {
        gameScene?.updatePaddleMovement(direction: 1.0, intensity: 1.0)   # 오른쪽
    } else {
        gameScene?.stopPaddleMovement()           # 아무것도 누르지 않음
    }
}
```

### 🧱 벽돌 재생성 시스템

#### **시간 기반 자동 생성**
```swift
// GameScene.swift
private func startBrickRegeneration() {
    // 20초 후 첫 재생성
    DispatchQueue.main.asyncAfter(deadline: .now() + 20.0) {
        self.addRandomBrick()
        
        // 이후 5초마다 계속 재생성
        Timer.scheduledTimer(withTimeInterval: 5.0, repeats: true) { _ in
            self.addRandomBrick()
        }
    }
}

private func addRandomBrick() {
    // 랜덤 위치 선택 (빈 그리드 셀)
    let randomRow = Int.random(in: 0..<6)
    let randomCol = Int.random(in: 0..<7)
    
    // 상단/하단 무작위 선택
    let isPlayer1Area = Bool.random()
    createBrick(at: randomRow, col: randomCol, isPlayer1: isPlayer1Area)
}
```

### 🏓 물리 시뮬레이션 최적화

#### **패들-공 충돌 처리**
```swift
// GameScene.swift - 물리 접촉 감지
func didBegin(_ contact: SKPhysicsContact) {
    let bodyA = contact.bodyA
    let bodyB = contact.bodyB
    
    // 패들과 공 충돌 감지
    if (bodyA.categoryBitMask == PhysicsCategory.paddle && bodyB.categoryBitMask == PhysicsCategory.ball) ||
       (bodyA.categoryBitMask == PhysicsCategory.ball && bodyB.categoryBitMask == PhysicsCategory.paddle) {
        
        // 충돌 시 최소 속도 보장 (게임 정체 방지)
        let ball = bodyA.categoryBitMask == PhysicsCategory.ball ? bodyA.node : bodyB.node
        ensureMinimumBallSpeed(ball: ball as! SKSpriteNode)
    }
}

private func ensureMinimumBallSpeed(ball: SKSpriteNode) {
    guard let velocity = ball.physicsBody?.velocity else { return }
    let currentSpeed = sqrt(velocity.dx * velocity.dx + velocity.dy * velocity.dy)
    
    if currentSpeed < 200 {  // 최소 속도 미달시
        let normalizedVel = CGVector(dx: velocity.dx / currentSpeed, dy: velocity.dy / currentSpeed)
        ball.physicsBody?.velocity = CGVector(
            dx: normalizedVel.dx * 250,  // 강제 속도 조정
            dy: normalizedVel.dy * 250
        )
    }
}
```

---

## 개발 과정

### 🔄 주요 개발 단계

#### **Phase 1: Canvas 기반 프로토타입 (완료)**
- JavaScript 웹 버전 분석 및 SwiftUI Canvas로 초기 구현
- 커스텀 물리 엔진 개발
- **문제점**: 무한 루프, 부정확한 충돌 감지, 복잡한 유지보수

#### **Phase 2: SpriteKit 마이그레이션 (완료)**
- Apple의 공식 2D 게임 엔진 도입
- Box2D 물리 엔진 활용으로 정확도 향상
- **성과**: 안정적인 물리 시뮬레이션, 간소화된 코드 구조

#### **Phase 3: 고급 기능 구현 (완료)**
- 공 분열 시스템 완성
- 벽돌 재생성 자동화
- 입력 시스템 최적화

### 🐛 주요 해결 과제들

#### **공 분열 타이밍 이슈**
- **문제**: 공 분열이 5-30초까지 불규칙하게 지연
- **원인**: Y축만 검사하여 좌우로 나가는 공 미감지
- **해결**: X축 경계 검사 추가, 1초 지연 분열 도입

#### **공 개수 관리 문제**  
- **문제**: 공이 사라져도 분열되지 않아 게임 정체
- **원인**: `balls.count` 체크 타이밍 오류
- **해결**: `previousCount` 변수로 필터링 전 개수 저장

#### **중복 분열 스케줄링**
- **문제**: 여러 분열 타이머가 동시에 실행
- **원인**: `scheduleInitialBallSplit`이 매 프레임 호출
- **해결**: `initialSplitTriggered`, `isSplitScheduled` 플래그 도입

#### **AnimatablePair 콘솔 오류**
- **문제**: SwiftUI 애니메이션 타이밍 경고 메시지
- **해결**: 불필요한 `.animation()` 모디파이어 제거

### 📊 코드 품질 개선

#### **리팩토링 성과**
- **이전**: GameScene.swift 800+ 줄의 거대 파일
- **이후**: 역할별 분리된 3개 핵심 파일
  - GameScene.swift (320줄): 렌더링 + 물리
  - BallManager.swift (320줄): 공 시스템 전담  
  - SimpleGameManager.swift (113줄): 상태 관리

#### **유지보수성 향상**
- 명확한 책임 분리: 각 클래스의 단일 책임 원칙 준수
- 의존성 역전: Protocol 기반 통신으로 결합도 감소
- 상세한 주석: 모든 개발 의도와 해결 과정 문서화

---

## 현재 상태

### ✅ 완성된 기능들

#### **핵심 게임플레이**
- [x] **대칭 레이아웃**: 상하 Mirror 구조 완벽 구현
- [x] **공 분열 시스템**: 3개 공 유지, 90도 각도 분열
- [x] **입력 제어**: 부드러운 좌/우 버튼 조작
- [x] **물리 시뮬레이션**: 정확한 충돌 감지 및 반사
- [x] **점수 시스템**: 자신의 벽돌 파괴시 점수 획득
- [x] **벽돌 재생성**: 시간 기반 자동 생성

#### **UI/UX**
- [x] **반응형 레이아웃**: 다양한 iOS 기기 대응
- [x] **실시간 점수**: 게임 상단에 플레이어별 점수 표시
- [x] **게임 타이머**: 경기 시간 실시간 표시
- [x] **일시정지**: 게임 중 메뉴 버튼으로 일시정지 가능
- [x] **카운트다운**: 게임 시작 전 3-2-1 카운트

#### **게임 생명주기**
- [x] **메뉴 시스템**: 시작 → 게임 → 결과 화면 순환
- [x] **게임 재시작**: 매끄러운 게임 리셋 기능
- [x] **상태 관리**: 카운트다운 → 플레이 → 일시정지 → 게임오버

### 🎯 게임 밸런스 파라미터

#### **물리 설정**
```swift
공 초기 속도: 250 points/sec
공 최소 속도: 200 points/sec  
공 최대 속도: 600 points/sec
패들 이동 속도: 300 points/sec
충돌 반발계수: 1.0 (완전 탄성)
```

#### **타이밍 설정**
```swift
카운트다운: 3초
첫 공 분열: 9초 후 (원래 10초에서 조정)
분열 지연: 1초 (시각적 혼란 방지)
벽돌 재생성: 20초 후 시작, 이후 5초마다
```

### 📱 플랫폼 최적화

#### **iOS 특화 기능**
- **네이티브 성능**: SpriteKit 하드웨어 가속 활용
- **터치 반응성**: 60fps 실시간 입력 처리
- **메모리 관리**: ARC 기반 자동 메모리 관리
- **배터리 효율**: Metal 렌더링으로 전력 소모 최소화

#### **디바이스 호환성**
- iPhone (iOS 14+): 완전 지원
- iPad: 레이아웃 자동 조정
- 다양한 화면비: AspectRatio 기반 적응형 UI

---

## 향후 과제

### 🚀 단기 개선 과제 (1-2주)

#### **게임플레이 개선**
- [ ] **AI 플레이어 구현**: 현재 플레이어 vs 플레이어를 플레이어 vs AI로 변경
- [ ] **난이도 조절**: AI 반응 속도 및 정확도 설정 옵션
- [ ] **효과음 추가**: 충돌음, 벽돌 파괴음, 점수 획득음
- [ ] **진동 피드백**: 중요한 이벤트 발생시 햅틱 피드백

#### **UI/UX 개선**
- [ ] **파티클 이펙트**: 벽돌 파괴시 화려한 파티클 효과
- [ ] **애니메이션 개선**: 점수 증가, 공 분열 시각 효과
- [ ] **테마 시스템**: 다양한 색상 테마 선택 옵션
- [ ] **게임 통계**: 최고 점수, 플레이 시간 등 기록

### 🎮 중기 기능 확장 (1-2개월)

#### **고급 게임 모드**
- [ ] **타임어택 모드**: 제한 시간 내 최대한 많은 점수
- [ ] **서바이벌 모드**: 점점 빨라지는 공 속도
- [ ] **멀티 레벨**: 단계별 난이도 증가
- [ ] **파워업 시스템**: 특수 능력 아이템 (큰 패들, 느린 공 등)

#### **소셜 기능**
- [ ] **GameCenter 연동**: 리더보드, 업적 시스템
- [ ] **로컬 멀티플레이**: 실제 2인 대전 모드
- [ ] **온라인 대전**: 실시간 온라인 매칭 (고급)
- [ ] **리플레이 시스템**: 명장면 저장 및 공유

### 🛠 기술적 개선 과제

#### **성능 최적화**
- [ ] **메모리 프로파일링**: Instruments를 통한 메모리 누수 검사
- [ ] **배터리 최적화**: 불필요한 연산 제거, 절전 모드 지원
- [ ] **로딩 최적화**: 게임 시작 시간 단축
- [ ] **GPU 사용률 최적화**: 렌더링 성능 개선

#### **코드 품질 향상**
- [ ] **유닛 테스트**: 핵심 로직에 대한 자동화 테스트
- [ ] **UI 테스트**: 화면 전환, 버튼 동작 자동 검증
- [ ] **에러 핸들링**: 예외 상황에 대한 안정성 개선
- [ ] **로깅 시스템**: 디버깅을 위한 체계적 로그 관리

### 🌟 장기 비전 (3-6개월)

#### **크로스 플랫폼 확장**
- [ ] **macOS 버전**: Mac Catalyst 활용
- [ ] **tvOS 버전**: Apple TV용 리모컨 조작
- [ ] **watchOS 미니게임**: 간소화된 Apple Watch 버전
- [ ] **웹 버전 동기화**: 기존 웹 버전과 기능 통일

#### **비즈니스 모델**
- [ ] **광고 통합**: 보상형 광고로 파워업 제공
- [ ] **인앱 구매**: 프리미엄 테마, 특수 효과
- [ ] **구독 모델**: 무제한 게임, 광고 제거
- [ ] **앱스토어 출시**: 정식 배포 준비

### 🔧 기술 부채 해결

#### **아키텍처 개선**
- [ ] **MVVM 패턴 적용**: 더 명확한 책임 분리
- [ ] **Combine 프레임워크**: 반응형 프로그래밍 도입
- [ ] **SwiftUI 전면 채택**: UIKit 의존성 제거
- [ ] **모듈화**: 기능별 독립적인 Swift Package

#### **보안 및 안정성**
- [ ] **데이터 암호화**: 게임 기록 보안 저장
- [ ] **치팅 방지**: 점수 조작 방지 메커니즘
- [ ] **크래시 리포팅**: Firebase Crashlytics 연동
- [ ] **A/B 테스팅**: 게임 밸런스 실험 플랫폼

---

## 📚 부록

### 🛠 개발 환경
- **IDE**: Xcode 15+
- **언어**: Swift 5.9+
- **프레임워크**: SwiftUI, SpriteKit
- **최소 지원**: iOS 14.0+
- **물리 엔진**: Box2D (SpriteKit 내장)

### 📖 주요 참조 문서
- [SpriteKit Programming Guide](https://developer.apple.com/documentation/spritekit)
- [SwiftUI Tutorials](https://developer.apple.com/tutorials/swiftui)
- [Box2D Physics Manual](https://box2d.org/documentation/)
- [iOS Human Interface Guidelines](https://developer.apple.com/design/human-interface-guidelines/ios)

### 🔗 관련 링크
- **GitHub 저장소**: https://github.com/gogodevelop2/MirrorBreakout-iOS
- **웹 버전**: https://github.com/gogodevelop2/mirror-breakout
- **개발 문서**: 현재 파일 (DEVELOPMENT_DOCUMENTATION.md)

---

*문서 작성일: 2025-09-02*  
*최종 업데이트: 공 분열 시스템 및 BallManager 분리 완료*

이 문서는 Mirror Breakout iOS 프로젝트의 종합적인 기술 문서로, 게임의 모든 측면을 상세히 다루고 있습니다. 향후 개발 과정에서 지속적으로 업데이트될 예정입니다.