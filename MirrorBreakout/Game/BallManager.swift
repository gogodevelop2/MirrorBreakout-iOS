import SpriteKit
import Foundation

/*
 * BallManager - 공 관리 전담 클래스
 * 
 * 개발 배경:
 * - GameScene이 1,200줄 이상으로 비대해져서 코드 분리 필요
 * - 공 관련 로직이 복잡해져서 별도 관리 필요 (분열, 경계 체크, 속도 관리)
 * - 리팩토링을 통해 BallManager로 분리하여 유지보수성 향상
 */

// Forward declaration - GameScene과의 의존성을 최소화하기 위한 프로토콜
protocol GameSceneProtocol: AnyObject {
    var size: CGSize { get }
    func addChild(_ node: SKNode)
}

class BallManager {
    // MARK: - Properties
    
    /// 게임 내 모든 공들을 관리하는 배열
    /// 개발 의도: 개별 ball1, ball2, ball3 변수 대신 배열로 통합 관리
    private var balls: [SKSpriteNode] = []
    
    /// 공 분열 스케줄링 중복 방지 플래그
    /// 개발 배경: 매 프레임마다 분열이 호출되는 것을 방지하기 위해 추가
    /// 리팩토링 시 논리적 오류를 수정하면서 더욱 중요해짐
    private var isSplitScheduled: Bool = false
    
    /// GameScene에 대한 약한 참조 (메모리 누수 방지)
    private weak var gameScene: GameSceneProtocol?
    
    // MARK: - Game Constants
    
    /// 최소 공 속도 - 공이 너무 느려지는 것 방지
    private let minBallSpeed: CGFloat = 250
    /// 최대 공 속도 - 터널링 현상 방지 (공이 벽을 뚫고 지나가는 현상)
    private let maxBallSpeed: CGFloat = 500
    /// 초기 공 속도 - 게임 시작 시 일관된 속도 제공
    private let initialBallSpeed: CGFloat = 250
    /// 공 반지름 - 물리 충돌 계산용
    private let ballRadius: CGFloat = 6.0
    
    init(gameScene: GameSceneProtocol) {
        self.gameScene = gameScene
    }
    
    // MARK: - Public Interface
    
    /// 현재 게임 내 공의 개수 반환
    /// GameScene에서 공 개수 체크용으로 사용
    var ballCount: Int {
        return balls.count
    }
    
    /// 모든 공의 배열 반환 (읽기 전용)
    /// AI 컨트롤러나 속도 관리에서 사용
    var allBalls: [SKSpriteNode] {
        return balls
    }
    
    /// 기존 공을 배열에 추가 (초기 게임 설정용)
    func addBall(_ ball: SKSpriteNode) {
        balls.append(ball)
    }
    
    /// 새로운 공을 생성하고 게임에 추가
    /// 개발 의도: 공 생성과 배열 관리를 한 곳에서 처리
    /// @param position: 공의 초기 위치
    /// @param velocity: 공의 초기 속도
    /// @return: 생성된 공 노드 (실패 시 nil)
    func createAndAddBall(at position: CGPoint, velocity: CGVector) -> SKSpriteNode? {
        guard let scene = gameScene else { return nil }
        
        let ball = createBall()
        ball.position = position
        ball.name = "ball_\(balls.count)"  // 고유한 이름 부여
        scene.addChild(ball)
        balls.append(ball)
        
        ball.physicsBody?.velocity = velocity
        
        return ball
    }
    
    /*
     * 게임창 밖으로 나간 공들을 감지하고 제거하는 핵심 메서드
     * 
     * 개발 배경:
     * - 공이 게임창 밖으로 튀어나가는 현상이 발생함 (특히 좌우로)
     * - 공의 개수가 줄어들면 게임이 정체되므로 즉시 보충 필요
     * - 원래는 Y축만 체크했으나 X축도 추가하여 완전한 경계 검사 구현
     * 
     * 중요한 타이밍 이슈 해결:
     * - 리팩토링 중 발견된 버그: balls.filter 도중에 balls.count를 체크하면 
     *   아직 업데이트되지 않은 값을 참조하여 분열이 제대로 작동하지 않음
     * - 해결책: previousCount를 미리 저장하여 정확한 변화량 감지
     */
    func checkAndRemoveOutOfBoundsBalls() {
        guard let scene = gameScene else { return }
        
        let margin: CGFloat = 50  // 화면 경계로부터 50px 여유 공간
        let previousCount = balls.count  // 🔥 중요: 필터링 전 개수 저장 (리팩토링 버그 수정)
        
        // 경계를 벗어난 공들을 찾아서 제거
        balls = balls.filter { ball in
            // Y축과 X축 모두 체크 (원래는 Y축만 체크했으나 좌우 이탈 문제로 X축 추가)
            let isOutOfBounds = ball.position.y < -margin || 
                               ball.position.y > scene.size.height + margin ||
                               ball.position.x < -margin ||  // 좌측 경계 체크
                               ball.position.x > scene.size.width + margin  // 우측 경계 체크
            
            if isOutOfBounds {
                ball.removeFromParent()  // Scene에서 시각적으로 제거
                return false  // 배열에서도 제거
            }
            return true  // 배열에 유지
        }
        
        /*
         * 공이 실제로 제거되었고, 2개 이하가 되면 즉시 분열 스케줄링
         * 
         * 게임 규칙:
         * - 공은 최소 3개를 유지해야 함
         * - 공이 게임창을 벗어나면 1초 후 분열로 보충
         * - 분열 중복 방지를 위해 isSplitScheduled 체크
         */
        if previousCount > balls.count && balls.count <= 2 && !isSplitScheduled {
            scheduleBallSplit()
        }
    }
    
    /*
     * 게임 시작 후 최초 공 분열을 스케줄링하는 메서드
     * 
     * 타이밍 설계 배경:
     * - 원래 계획: 게임 시작 10초 후 첫 번째 분열
     * - 문제 발생: 분열 시 1초 지연이 추가되어 실제로는 11초 후 분열됨
     * - 해결책: GameScene에서 9초 후 호출하도록 변경 → 9초 + 1초 = 정확히 10초 후 분열
     * 
     * 1초 지연의 필요성:
     * - 분열이 너무 빨라서 시각적으로 혼란스러움
     * - 플레이어가 상황을 인지할 시간 필요
     * - 모든 분열(초기/보충)에서 일관된 1초 지연 적용
     */
    func scheduleInitialBallSplit() {
        guard !isSplitScheduled && balls.count < 3 else { return }
        
        isSplitScheduled = true  // 중복 스케줄링 방지
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.performBallSplit()
            self?.isSplitScheduled = false  // 다음 분열 허용
        }
    }
    
    // MARK: - Private Methods
    
    /*
     * 모든 공의 속도를 적정 범위 내로 유지하는 메서드
     * 
     * 개발 의도:
     * - 물리 시뮬레이션에서 공이 너무 느려지거나 빨라지는 현상 방지
     * - 게임 플레이의 일관성 유지
     * 
     * 속도 제한 이유:
     * - 최소 속도 (250): 공이 멈추거나 너무 느려져서 지루해지는 것 방지
     * - 최대 속도 (500): 터널링 현상 방지 (공이 벽이나 패들을 뚫고 지나가는 버그)
     */
    func maintainMinimumSpeed(balls: [SKSpriteNode]) {
        for ball in balls {
            guard let ballBody = ball.physicsBody else { continue }
            
            // 현재 속도 계산 (벡터 크기)
            let currentSpeed = sqrt(ballBody.velocity.dx * ballBody.velocity.dx + ballBody.velocity.dy * ballBody.velocity.dy)
            
            if currentSpeed < minBallSpeed && currentSpeed > 0 {
                // 방향은 유지하되 속도를 최소값으로 증가
                let scaleFactor = minBallSpeed / currentSpeed
                ballBody.velocity = CGVector(
                    dx: ballBody.velocity.dx * scaleFactor,
                    dy: ballBody.velocity.dy * scaleFactor
                )
            } else if currentSpeed > maxBallSpeed {
                // 방향은 유지하되 속도를 최대값으로 제한
                let scaleFactor = maxBallSpeed / currentSpeed
                ballBody.velocity = CGVector(
                    dx: ballBody.velocity.dx * scaleFactor,
                    dy: ballBody.velocity.dy * scaleFactor
                )
            }
        }
    }
    
    /*
     * 게임 시작 시 공에 초기 속도를 설정하는 메서드
     * 
     * 개발 의도:
     * - 게임 시작 시 예측 가능하면서도 다양한 각도로 공이 움직이도록 함
     * - 상하 방향을 명확히 구분하여 각 플레이어 영역으로 향하게 함
     * 
     * 각도 설정:
     * - ±30도 범위의 랜덤 각도로 단조로움 방지
     * - movingUp 파라미터로 상향/하향 방향 결정
     */
    func setInitialVelocity(ball: SKSpriteNode, movingUp: Bool) {
        let initialSpeed = self.initialBallSpeed
        let angle = Double.random(in: -Double.pi/6...Double.pi/6) // ±30도 랜덤 각도
        
        let dx = sin(angle) * initialSpeed      // 좌우 움직임 (각도에 따라)
        let dy = movingUp ? abs(cos(angle) * initialSpeed) : -abs(cos(angle) * initialSpeed)  // 상하 방향 결정
        
        ball.physicsBody?.velocity = CGVector(dx: dx, dy: dy)
    }
    
    /*
     * 새로운 공 노드를 생성하는 메서드
     * 
     * 시각적 설계:
     * - SKShapeNode로 완벽한 원형 생성 (정사각형 텍스처 대신)
     * - 흰색으로 명확한 시인성 확보
     * 
     * 물리 설정:
     * - restitution = 1.0: 완전 탄성 충돌 (에너지 손실 없음)
     * - 감쇠 없음: 영구 운동으로 게임 지속성 보장
     * - 정밀 충돌 감지: 고속 이동 시에도 정확한 충돌 계산
     * - 질량 200: 적절한 관성으로 자연스러운 물리 반응
     */
    private func createBall() -> SKSpriteNode {
        let ballRadius = self.ballRadius
        
        // 완벽한 원형 시각 요소 생성
        let ball = SKShapeNode(circleOfRadius: ballRadius)
        ball.fillColor = SKColor.white
        ball.strokeColor = SKColor.white
        ball.lineWidth = 0  // 테두리 없음
        
        // SKSpriteNode 컨테이너로 래핑 (기존 코드와의 일관성 유지)
        let ballSprite = SKSpriteNode(texture: nil, size: CGSize(width: ballRadius * 2, height: ballRadius * 2))
        ballSprite.addChild(ball)
        
        // 물리 속성 설정 - 브레이크아웃 게임에 최적화
        ballSprite.physicsBody = SKPhysicsBody(circleOfRadius: ballRadius)
        ballSprite.physicsBody?.isDynamic = true
        ballSprite.physicsBody?.categoryBitMask = PhysicsCategory.ball
        ballSprite.physicsBody?.contactTestBitMask = PhysicsCategory.player1Paddle | PhysicsCategory.player2Paddle | PhysicsCategory.player1Brick | PhysicsCategory.player2Brick
        ballSprite.physicsBody?.collisionBitMask = PhysicsCategory.player1Paddle | PhysicsCategory.player2Paddle | PhysicsCategory.player1Brick | PhysicsCategory.player2Brick | PhysicsCategory.wall | PhysicsCategory.ball
        ballSprite.physicsBody?.mass = 200.0        // 적절한 관성
        ballSprite.physicsBody?.restitution = 1.0   // 완전 탄성 충돌
        ballSprite.physicsBody?.linearDamping = 0.0 // 선형 감쇠 없음
        ballSprite.physicsBody?.angularDamping = 0.0 // 회전 감쇠 없음
        ballSprite.physicsBody?.friction = 0.0      // 마찰 없음
        ballSprite.physicsBody?.usesPreciseCollisionDetection = true  // 고속 이동 시 정밀 충돌
        
        return ballSprite
    }
    
    /*
     * 공이 부족할 때 분열을 스케줄링하는 내부 메서드
     * 
     * 동일한 1초 지연 적용:
     * - 초기 분열과 동일한 시각적 일관성 유지
     * - 급작스러운 분열로 인한 혼란 방지
     */
    private func scheduleBallSplit() {
        guard !isSplitScheduled else { return }
        
        isSplitScheduled = true  // 중복 방지
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.performBallSplit()
            self?.isSplitScheduled = false
        }
    }
    
    /*
     * 실제 공 분열을 수행하는 핵심 메서드
     * 
     * 분열 메커니즘:
     * - 기존 공 중 하나를 랜덤 선택하여 분열 대상으로 지정
     * - 동일한 위치에서 새로운 공 생성
     * - 90도 각도 분열 (각각 45도씩 벌어짐)
     * 
     * 각도 계산 개선:
     * - 원래: 0.3 라디안 (약 17도) → 총 34도 분열
     * - 현재: π/4 라디안 (45도) → 총 90도 분열 (더 극적이고 명확한 시각 효과)
     * 
     * 속도 보존:
     * - 원래 공의 속도를 그대로 유지
     * - 방향만 45도씩 각각 다르게 설정
     */
    private func performBallSplit() {
        guard let ballToSplit = balls.randomElement(),
              let originalVelocity = ballToSplit.physicsBody?.velocity,
              let scene = gameScene else { return }
        
        // 새 공을 기존 공과 같은 위치에 생성
        let newBall = createBall()
        newBall.position = ballToSplit.position
        newBall.name = "ball_\(balls.count)"  // 고유 식별자
        scene.addChild(newBall)
        balls.append(newBall)
        
        // 원래 속도의 방향과 크기 계산
        let angle = atan2(originalVelocity.dy, originalVelocity.dx)
        let speed = sqrt(originalVelocity.dx * originalVelocity.dx + originalVelocity.dy * originalVelocity.dy)
        let angleOffset: CGFloat = CGFloat.pi / 4  // 45도 (총 90도 완전 분열)
        
        // 기존 공: +45도 방향
        ballToSplit.physicsBody?.velocity = CGVector(
            dx: cos(angle + angleOffset) * speed,
            dy: sin(angle + angleOffset) * speed
        )
        
        // 새로운 공: -45도 방향
        newBall.physicsBody?.velocity = CGVector(
            dx: cos(angle - angleOffset) * speed,
            dy: sin(angle - angleOffset) * speed
        )
    }
}