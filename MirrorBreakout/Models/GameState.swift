import SwiftUI
import Foundation

// Game phases
enum GamePhase {
    case countdown
    case playing
    case paused
    case gameOver
}

// Game state management
class GameState: ObservableObject {
    @Published var phase: GamePhase = .countdown
    @Published var countdownValue: Int = 3
    @Published var gameTime: Double = 0
    @Published var playerScore: Int = 0
    @Published var aiScore: Int = 0
    @Published var playerWon: Bool = false
    
    // Game objects
    @Published var balls: [Ball] = []  // Multiple balls for Mirror Breakout
    @Published var playerPaddle: Paddle = Paddle(isPlayer: true)
    @Published var aiPaddle: Paddle = Paddle(isPlayer: false)
    @Published var playerBricks: [Brick] = []
    @Published var aiBricks: [Brick] = []
    
    // Game timing
    private var lastUpdateTime: Date = Date()
    private var countdownStartTime: Date = Date()
    private var gameStartTime: Date = Date()
    
    init() {
        reset()
    }
    
    func reset() {
        phase = .countdown
        countdownValue = Int(GameConfig.Game.countdownDuration)
        gameTime = 0
        playerScore = 0
        aiScore = 0
        playerWon = false
        
        // Reset game objects
        createInitialBalls()
        playerPaddle = Paddle(isPlayer: true)
        aiPaddle = Paddle(isPlayer: false)
        
        // Create bricks (will be recreated when screen size is known)
        
        // Reset timing
        countdownStartTime = Date()
        lastUpdateTime = Date()
    }
    
    func startCountdown() {
        phase = .countdown
        countdownStartTime = Date()
    }
    
    func startGame() {
        phase = .playing
        gameStartTime = Date()
        lastUpdateTime = Date()
    }
    
    func endGame(playerWon: Bool) {
        self.playerWon = playerWon
        phase = .gameOver
    }
    
    func update() {
        let currentTime = Date()
        let deltaTime = currentTime.timeIntervalSince(lastUpdateTime)
        lastUpdateTime = currentTime
        
        switch phase {
        case .countdown:
            updateCountdown(currentTime: currentTime)
        case .playing:
            updateGame(deltaTime: deltaTime)
        case .paused, .gameOver:
            break
        }
    }
    
    private func updateCountdown(currentTime: Date) {
        let elapsed = currentTime.timeIntervalSince(countdownStartTime)
        let remaining = GameConfig.Game.countdownDuration - elapsed
        
        if remaining <= 0 {
            startGame()
        } else {
            countdownValue = Int(ceil(remaining))
        }
    }
    
    private func updateGame(deltaTime: Double) {
        gameTime = Date().timeIntervalSince(gameStartTime)
        
        // Update balls with old position tracking for continuous collision
        var ballOldPositions: [CGPoint] = []
        for i in 0..<balls.count {
            ballOldPositions.append(balls[i].position)
            balls[i].update(deltaTime: deltaTime)
        }
        
        // Update AI paddle (follow closest ball)
        if let closestBall = getClosestBallToAI() {
            aiPaddle.updateAI(ballPosition: closestBall.position, deltaTime: deltaTime)
        }
        
        // Check collisions
        checkCollisions()
        
        // Check win conditions
        if playerBricks.isEmpty {
            endGame(playerWon: true)
        } else if aiBricks.isEmpty {
            endGame(playerWon: false)
        }
        
        // Remove balls that are out of bounds (but give some margin)
        balls.removeAll { ball in
            ball.position.y < -100 || ball.position.y > GameConfig.screenHeight + 100
        }
        
        // If no balls left, create new ones
        if balls.isEmpty {
            createInitialBalls()
        }
    }
    
    private func checkCollisions() {
        for i in 0..<balls.count {
            // Ball vs Player Paddle (연속 충돌 감지 적용)
            if balls[i].intersects(with: playerPaddle) {
                balls[i].bounceOffPaddle(paddle: playerPaddle)
            }
            
            // Ball vs AI Paddle (연속 충돌 감지 적용)
            if balls[i].intersects(with: aiPaddle) {
                balls[i].bounceOffPaddle(paddle: aiPaddle)
            }
            
            // Ball vs Player Bricks
            for (index, brick) in playerBricks.enumerated() {
                if balls[i].intersects(with: brick) {
                    balls[i].bounceOffBrick(brick: brick)
                    playerBricks.remove(at: index)
                    playerScore += 10
                    break
                }
            }
            
            // Ball vs AI Bricks
            for (index, brick) in aiBricks.enumerated() {
                if balls[i].intersects(with: brick) {
                    balls[i].bounceOffBrick(brick: brick)
                    aiBricks.remove(at: index)
                    aiScore += 10
                    break
                }
            }
            
            // Note: Wall bouncing is now handled in Ball.update() method
        }
    }
    
    private func createBricks() {
        playerBricks.removeAll()
        aiBricks.removeAll()
        
        let startX = GameConfig.brickGridStartX()
        
        // Create player bricks (from top edge)
        for row in 0..<GameConfig.Brick.rows {
            for col in 0..<GameConfig.Brick.cols {
                let x = startX + CGFloat(col) * (GameConfig.Brick.width + GameConfig.Brick.gapX)
                let y = GameConfig.Brick.playerStartY + CGFloat(row) * (GameConfig.Brick.height + GameConfig.Brick.gapY)
                
                let brick = Brick(
                    position: CGPoint(x: x, y: y),
                    isPlayerBrick: true
                )
                playerBricks.append(brick)
            }
        }
        
        // Create AI bricks (from bottom edge)
        let aiStartY = GameConfig.Brick.aiStartY()
        for row in 0..<GameConfig.Brick.rows {
            for col in 0..<GameConfig.Brick.cols {
                let x = startX + CGFloat(col) * (GameConfig.Brick.width + GameConfig.Brick.gapX)
                let y = aiStartY + CGFloat(row) * (GameConfig.Brick.height + GameConfig.Brick.gapY)
                
                let brick = Brick(
                    position: CGPoint(x: x, y: y),
                    isPlayerBrick: false
                )
                aiBricks.append(brick)
            }
        }
    }
    
    // Called when screen size is updated
    func updateForScreenSize() {
        // Update paddle positions
        playerPaddle.updatePosition()
        aiPaddle.updatePosition()
        
        // Create bricks if needed
        if playerBricks.isEmpty && aiBricks.isEmpty {
            createBricks()
        }
        
        // 처음 실행시에만 공 위치를 다시 계산 (화면 크기가 확정된 후)
        if balls.isEmpty || phase == .countdown {
            createInitialBalls()
        }
    }
    
    // Create initial balls (2 balls for Mirror Breakout) - 대칭 위치 수정
    private func createInitialBalls() {
        balls.removeAll()
        
        // 화면 크기가 업데이트된 후에 정확한 중앙값 확인
        let centerX = GameConfig.centerX()
        let centerY = GameConfig.centerY()
        
        print("Creating balls - Screen: \(GameConfig.screenWidth) x \(GameConfig.screenHeight)")
        print("Center: (\(centerX), \(centerY))")
        
        // Ball 1: Player area - 중앙에서 좌측으로 대칭
        var playerBall = Ball()
        let playerPaddleY = GameConfig.Paddle.playerY()
        playerBall.position = CGPoint(
            x: centerX - 30,  // 중앙에서 왼쪽으로 30px
            y: playerPaddleY - 40  // 플레이어 패들 위쪽
        )
        
        let playerAngle = -Double.pi/6  // -30 degrees (upward left)
        let speed = GameConfig.Ball.initialSpeed
        playerBall.velocity = CGPoint(
            x: CGFloat(sin(playerAngle)) * speed,   
            y: CGFloat(cos(playerAngle)) * speed    
        )
        if playerBall.velocity.y > 0 {
            playerBall.velocity.y = -playerBall.velocity.y // 확실히 위로
        }
        balls.append(playerBall)
        
        // Ball 2: AI area - 중앙에서 우측으로 대칭
        var aiBall = Ball()
        let aiPaddleY = GameConfig.Paddle.aiY()
        aiBall.position = CGPoint(
            x: centerX + 30,  // 중앙에서 오른쪽으로 30px (대칭)
            y: aiPaddleY + 40  // AI 패들 아래쪽
        )
        
        let aiAngle = Double.pi/6  // 30 degrees (downward right)
        aiBall.velocity = CGPoint(
            x: CGFloat(sin(aiAngle)) * speed,   
            y: CGFloat(cos(aiAngle)) * speed    
        )
        if aiBall.velocity.y < 0 {
            aiBall.velocity.y = -aiBall.velocity.y // 확실히 아래로
        }
        balls.append(aiBall)
        
        print("Player ball: (\(playerBall.position.x), \(playerBall.position.y))")
        print("AI ball: (\(aiBall.position.x), \(aiBall.position.y))")
        print("Symmetry check: \(centerX - playerBall.position.x) vs \(aiBall.position.x - centerX)")
    }
    
    // Find closest ball to AI paddle for tracking
    private func getClosestBallToAI() -> Ball? {
        guard !balls.isEmpty else { return nil }
        
        return balls.min { ball1, ball2 in
            let dist1 = abs(ball1.position.x - aiPaddle.center.x)
            let dist2 = abs(ball2.position.x - aiPaddle.center.x)
            return dist1 < dist2
        }
    }
    
    // Player input handling
    func movePlayerPaddle(to x: CGFloat) {
        playerPaddle.moveTo(x: x)
    }
}