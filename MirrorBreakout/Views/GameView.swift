import SwiftUI

struct GameView: View {
    @StateObject private var gameState = GameStateManager()
    @State private var gameTimer: Timer?
    @State private var isGameInitialized: Bool = false
    
    // Touch control states
    @State private var isMovingLeft = false
    @State private var isMovingRight = false
    @State private var controlTimer: Timer?
    
    let onGameEnd: (Bool) -> Void
    
    var body: some View {
        GeometryReader { geometry in
            let gameAreaHeight = geometry.size.height - 140 // 60px score + 80px controls
            
            VStack(spacing: 0) {
                // Score and Info Area (separate from game)
                HStack {
                    VStack {
                        Text("플레이어")
                            .font(.caption)
                            .foregroundColor(.white)
                        Text("\(gameState.playerScore)")
                            .font(.title2)
                            .bold()
                            .foregroundColor(.cyan)
                    }
                    
                    Spacer()
                    
                    // Game Time
                    Text(String(format: "%.0f", gameState.gameTime))
                        .font(.title3)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    VStack {
                        Text("AI")
                            .font(.caption)
                            .foregroundColor(.white)
                        Text("\(gameState.aiScore)")
                            .font(.title2)
                            .bold()
                            .foregroundColor(.pink)
                    }
                }
                .padding()
                .frame(height: 60)
                .background(Color.black)
                
                // Game Canvas Area (pure game space)
                ZStack {
                    // Background
                    GameConfig.Colors.background
                    
                    // Game Canvas - pure rendering only
                    Canvas { context, size in
                        drawGame(context: context, size: size)
                    }
                    
                    // Countdown overlay (center only)
                    if gameState.phase == .countdown {
                        Text("\(gameState.countdownValue)")
                            .font(.system(size: 80, weight: .bold))
                            .foregroundColor(.white)
                            .animation(.easeInOut(duration: 0.3), value: gameState.countdownValue)
                    }
                }
                .frame(height: gameAreaHeight)
                .onAppear {
                    initializeGameIfNeeded(gameSize: CGSize(width: geometry.size.width, height: gameAreaHeight))
                }
                
                // Touch Control Area
                HStack(spacing: 0) {
                    // Left touch area
                    Rectangle()
                        .fill(Color.blue.opacity(isMovingLeft ? 0.6 : 0.3))
                        .overlay(
                            Image(systemName: "arrow.left")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white)
                                .scaleEffect(isMovingLeft ? 1.2 : 1.0)
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { _ in
                                    startMovingLeft()
                                }
                                .onEnded { _ in
                                    stopMovingLeft()
                                }
                        )
                    
                    // Right touch area
                    Rectangle()
                        .fill(Color.red.opacity(isMovingRight ? 0.6 : 0.3))
                        .overlay(
                            Image(systemName: "arrow.right")
                                .font(.system(size: 24, weight: .bold))
                                .foregroundColor(.white)
                                .scaleEffect(isMovingRight ? 1.2 : 1.0)
                        )
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .simultaneousGesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { _ in
                                    startMovingRight()
                                }
                                .onEnded { _ in
                                    stopMovingRight()
                                }
                        )
                }
                .frame(height: 80)
                .background(Color.black)
            }
        }
        .onAppear {
            // Game loop will be started after initialization
        }
        .onDisappear {
            stopGameLoop()
            stopControlTimer()
        }
        .onChange(of: gameState.phase) { _, phase in
            if phase == .gameOver {
                stopGameLoop()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    onGameEnd(gameState.playerWon)
                }
            }
        }
    }
    
    // MARK: - Game Initialization
    private func initializeGameIfNeeded(gameSize: CGSize) {
        guard !isGameInitialized else { return }
        
        print("Initializing game with size: \(gameSize)")
        GameConfig.updateScreenSize(width: gameSize.width, height: gameSize.height)
        gameState.updateForScreenSize()
        startGameLoop()
        isGameInitialized = true
    }
    
    private func drawGame(context: GraphicsContext, size: CGSize) {
        // Draw balls
        drawBalls(context: context)
        
        // Draw paddles
        drawPaddles(context: context)
        
        // Draw bricks
        drawBricks(context: context)
    }
    
    
    private func drawBalls(context: GraphicsContext) {
        for ball in gameState.balls {
            RenderUtils.drawCircle(
                context: context,
                center: ball.position,
                radius: ball.radius,
                color: GameConfig.Colors.ball
            )
        }
    }
    
    private func drawPaddles(context: GraphicsContext) {
        // Player paddle
        RenderUtils.drawRoundedRect(
            context: context,
            rect: gameState.playerPaddle.rect,
            color: GameConfig.Colors.player,
            cornerRadius: 6
        )
        
        // AI paddle
        RenderUtils.drawRoundedRect(
            context: context,
            rect: gameState.aiPaddle.rect,
            color: GameConfig.Colors.ai,
            cornerRadius: 6
        )
    }
    
    private func drawBricks(context: GraphicsContext) {
        // Player bricks
        for brick in gameState.playerBricks {
            RenderUtils.drawRoundedRect(
                context: context,
                rect: brick.rect,
                color: brick.color,
                cornerRadius: 3
            )
        }
        
        // AI bricks
        for brick in gameState.aiBricks {
            RenderUtils.drawRoundedRect(
                context: context,
                rect: brick.rect,
                color: brick.color,
                cornerRadius: 3
            )
        }
    }
    
    
    private func startGameLoop() {
        gameTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / GameConfig.Game.targetFPS, repeats: true) { _ in
            gameState.update()
        }
    }
    
    private func stopGameLoop() {
        gameTimer?.invalidate()
        gameTimer = nil
    }
    
    // MARK: - Touch Control Methods
    private func startMovingLeft() {
        guard !isMovingLeft else { return }
        isMovingLeft = true
        startControlTimer()
    }
    
    private func stopMovingLeft() {
        isMovingLeft = false
        stopControlTimerIfNeeded()
    }
    
    private func startMovingRight() {
        guard !isMovingRight else { return }
        isMovingRight = true
        startControlTimer()
    }
    
    private func stopMovingRight() {
        isMovingRight = false
        stopControlTimerIfNeeded()
    }
    
    private func startControlTimer() {
        // Only start timer if not already running
        guard controlTimer == nil else { return }
        
        controlTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 60.0, repeats: true) { _ in
            updatePaddleMovement()
        }
    }
    
    private func stopControlTimer() {
        controlTimer?.invalidate()
        controlTimer = nil
    }
    
    private func stopControlTimerIfNeeded() {
        // Only stop timer if no buttons are pressed
        if !isMovingLeft && !isMovingRight {
            stopControlTimer()
        }
    }
    
    private func updatePaddleMovement() {
        guard gameState.phase == .playing else { return }
        
        let moveSpeed: CGFloat = 5.0 // pixels per frame
        let currentX = gameState.playerPaddle.center.x
        var newX = currentX
        
        if isMovingLeft {
            newX -= moveSpeed
        }
        if isMovingRight {
            newX += moveSpeed
        }
        
        // Only move if there's a change
        if newX != currentX {
            gameState.movePlayerPaddle(to: newX)
        }
    }
}

#Preview {
    GameView { won in
        print("Game ended. Player won: \(won)")
    }
}