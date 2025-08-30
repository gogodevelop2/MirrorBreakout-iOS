import SwiftUI
import Foundation

class GameStateManager: ObservableObject {
    // MARK: - Published Properties
    @Published var phase: GamePhase = .countdown
    @Published var countdownValue: Int = 3
    @Published var gameTime: Double = 0
    @Published var playerScore: Int = 0
    @Published var aiScore: Int = 0
    @Published var playerWon: Bool = false
    
    // MARK: - Game Objects
    @Published var balls: [Ball] = []
    @Published var playerPaddle: Paddle = Paddle(isPlayer: true)
    @Published var aiPaddle: Paddle = Paddle(isPlayer: false)
    @Published var playerBricks: [Brick] = []
    @Published var aiBricks: [Brick] = []
    
    // MARK: - Managers
    private let collisionManager = CollisionManager()
    private let aiManager = AIManager()
    
    // MARK: - Timing
    private var lastUpdateTime: Date = Date()
    private var countdownStartTime: Date = Date()
    private var gameStartTime: Date = Date()
    
    init() {
        reset()
    }
    
    // MARK: - Game Lifecycle
    func reset() {
        phase = .countdown
        countdownValue = Int(GameConfig.Game.countdownDuration)
        gameTime = 0
        playerScore = 0
        aiScore = 0
        playerWon = false
        
        // Reset game objects
        resetGameObjects()
        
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
    
    func pauseGame() {
        if phase == .playing {
            phase = .paused
        }
    }
    
    func resumeGame() {
        if phase == .paused {
            phase = .playing
            lastUpdateTime = Date()
        }
    }
    
    // MARK: - Main Update Loop
    func update() {
        let currentTime = Date()
        let deltaTime = currentTime.timeIntervalSince(lastUpdateTime)
        lastUpdateTime = currentTime
        
        switch phase {
        case .countdown:
            updateCountdown(currentTime: currentTime)
        case .playing:
            updateGameplay(deltaTime: deltaTime)
        case .paused, .gameOver:
            break
        }
    }
    
    // MARK: - Screen Size Updates
    func updateForScreenSize() {
        // Always update paddle positions (화면 크기에 따라)
        playerPaddle = ObjectFactory.createPlayerPaddle()
        aiPaddle = ObjectFactory.createAIPaddle()
        
        // Always recreate bricks if empty (첫 실행 또는 리셋 후)
        if playerBricks.isEmpty && aiBricks.isEmpty {
            let bricks = ObjectFactory.createBricks()
            playerBricks = bricks.playerBricks
            aiBricks = bricks.aiBricks
        }
        
        // Always recreate balls if empty or in countdown (올바른 위치 보장)
        if balls.isEmpty || phase == .countdown {
            balls = ObjectFactory.createInitialBalls()
        }
    }
    
    // MARK: - Input Handling
    func movePlayerPaddle(to x: CGFloat) {
        playerPaddle.moveTo(x: x)
    }
    
    // MARK: - Private Methods
    private func updateCountdown(currentTime: Date) {
        let elapsed = currentTime.timeIntervalSince(countdownStartTime)
        let remaining = GameConfig.Game.countdownDuration - elapsed
        
        if remaining <= 0 {
            startGame()
        } else {
            countdownValue = Int(ceil(remaining))
        }
    }
    
    private func updateGameplay(deltaTime: Double) {
        gameTime = Date().timeIntervalSince(gameStartTime)
        
        // Update balls
        for i in 0..<balls.count {
            collisionManager.updateBall(&balls[i], deltaTime: deltaTime)
        }
        
        // Update AI paddle
        aiManager.updateAIPaddle(&aiPaddle, balls: balls, deltaTime: deltaTime)
        
        // Process collisions and handle events
        let events = collisionManager.processCollisions(
            balls: &balls,
            playerPaddle: playerPaddle,
            aiPaddle: aiPaddle,
            playerBricks: &playerBricks,
            aiBricks: &aiBricks
        )
        
        handleGameEvents(events)
        
        // Check win conditions
        checkWinConditions()
        
        // Remove out-of-bounds balls and respawn if needed
        manageOutOfBoundsBalls()
    }
    
    private func handleGameEvents(_ events: [GameEvent]) {
        for event in events {
            switch event {
            case .brickDestroyed(let isPlayerBrick, let points):
                if isPlayerBrick {
                    aiScore += points  // AI scores when player bricks are destroyed
                } else {
                    playerScore += points  // Player scores when AI bricks are destroyed
                }
                
            case .ballOutOfBounds(let ballIndex):
                if ballIndex < balls.count {
                    balls.remove(at: ballIndex)
                }
                
            case .paddleHit(_):
                // Could add sound effects or visual feedback here
                break
                
            case .gameWon(let playerWon):
                endGame(playerWon: playerWon)
            }
        }
    }
    
    private func checkWinConditions() {
        if playerBricks.isEmpty {
            endGame(playerWon: false)  // AI wins when all player bricks are gone
        } else if aiBricks.isEmpty {
            endGame(playerWon: true)   // Player wins when all AI bricks are gone
        }
    }
    
    private func manageOutOfBoundsBalls() {
        // Remove out-of-bounds balls
        balls.removeAll { ball in
            ball.isOutOfBounds(screenHeight: GameConfig.screenHeight)
        }
        
        // If no balls left, create new ones
        if balls.isEmpty {
            balls = ObjectFactory.createInitialBalls()
        }
    }
    
    private func resetGameObjects() {
        // 객체들을 빈 상태로 초기화 (화면 크기 확정 후 updateForScreenSize에서 생성)
        balls = []
        playerPaddle = Paddle(isPlayer: true, center: .zero)
        aiPaddle = Paddle(isPlayer: false, center: .zero)
        playerBricks = []
        aiBricks = []
    }
}