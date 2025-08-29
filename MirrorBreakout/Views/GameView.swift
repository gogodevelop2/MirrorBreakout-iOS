import SwiftUI

struct GameView: View {
    @StateObject private var gameState = GameState()
    @State private var gameTimer: Timer?
    
    let onGameEnd: (Bool) -> Void
    
    var body: some View {
        GeometryReader { geometry in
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
                    
                    // Game Canvas
                    Canvas { context, size in
                        // Update screen size in config
                        GameConfig.updateScreenSize(width: size.width, height: size.height)
                        
                        // Ensure bricks are created with correct screen size
                        gameState.updateForScreenSize()
                        
                        drawGame(context: context, size: size)
                    }
                    .onTapGesture { location in
                        handleTap(at: location)
                    }
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                gameState.movePlayerPaddle(to: value.location.x)
                            }
                    )
                    
                    // Countdown overlay (center only)
                    if gameState.phase == .countdown {
                        Text("\(gameState.countdownValue)")
                            .font(.system(size: 80, weight: .bold))
                            .foregroundColor(.white)
                            .animation(.easeInOut(duration: 0.3), value: gameState.countdownValue)
                    }
                }
                .frame(height: geometry.size.height - 140) // Reserve 60px for score + 80px for controls
                
                // Touch Control Area
                HStack(spacing: 0) {
                    // Left touch area
                    Button(action: {
                        movePlayerPaddleLeft()
                    }) {
                        Rectangle()
                            .fill(Color.blue.opacity(0.3))
                            .overlay(
                                Image(systemName: "arrow.left")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                            )
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    
                    // Right touch area
                    Button(action: {
                        movePlayerPaddleRight()
                    }) {
                        Rectangle()
                            .fill(Color.red.opacity(0.3))
                            .overlay(
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 24, weight: .bold))
                                    .foregroundColor(.white)
                            )
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
                .frame(height: 80)
                .background(Color.black)
            }
        }
        .onAppear {
            startGameLoop()
        }
        .onDisappear {
            stopGameLoop()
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
    
    private func drawGame(context: GraphicsContext, size: CGSize) {
        // Draw game area border (for debugging)
        drawGameAreaBorder(context: context, size: size)
        
        // Draw balls
        drawBalls(context: context)
        
        // Draw paddles
        drawPaddles(context: context)
        
        // Draw bricks
        drawBricks(context: context)
    }
    
    private func drawGameAreaBorder(context: GraphicsContext, size: CGSize) {
        // Draw red border around entire game area
        let borderRect = CGRect(x: 0, y: 0, width: size.width, height: size.height)
        context.stroke(
            Path(borderRect),
            with: .color(.red),
            lineWidth: 3
        )
        
        // Draw center line (dividing player and AI areas)
        let centerY = size.height / 2
        context.stroke(
            Path { path in
                path.move(to: CGPoint(x: 0, y: centerY))
                path.addLine(to: CGPoint(x: size.width, y: centerY))
            },
            with: .color(.red),
            style: StrokeStyle(lineWidth: 2, dash: [10, 5])
        )
        
        // Add area labels for debugging
        context.draw(
            Text("PLAYER AREA")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.red),
            at: CGPoint(x: size.width / 2, y: 30)
        )
        
        // Show paddle positions for debugging
        let playerY = GameConfig.Paddle.playerY()
        let aiY = GameConfig.Paddle.aiY()
        let midY = size.height / 2
        
        context.draw(
            Text("P:\(Int(playerY)) C:\(Int(midY)) A:\(Int(aiY))")
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(.yellow),
            at: CGPoint(x: size.width / 2, y: midY - 20)
        )
        
        // Show ball positions for debugging
        if !gameState.balls.isEmpty {
            let firstBall = gameState.balls[0]
            context.draw(
                Text("Ball: (\(Int(firstBall.position.x)), \(Int(firstBall.position.y)))")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.green),
                at: CGPoint(x: size.width / 2, y: 50)
            )
        }
        
        context.draw(
            Text("AI AREA")
                .font(.system(size: 16, weight: .bold))
                .foregroundColor(.red),
            at: CGPoint(x: size.width / 2, y: size.height - 30)
        )
    }
    
    private func drawBalls(context: GraphicsContext) {
        for ball in gameState.balls {
            let ballRect = CGRect(
                x: ball.position.x - ball.radius,
                y: ball.position.y - ball.radius,
                width: ball.radius * 2,
                height: ball.radius * 2
            )
            
            context.fill(
                Path(ellipseIn: ballRect),
                with: .color(GameConfig.Colors.ball)
            )
        }
    }
    
    private func drawPaddles(context: GraphicsContext) {
        // Player paddle
        let playerPaddle = gameState.playerPaddle
        let playerRect = CGRect(
            x: playerPaddle.left,
            y: playerPaddle.top,
            width: playerPaddle.width,
            height: playerPaddle.height
        )
        
        context.fill(
            Path(roundedRect: playerRect, cornerRadius: 6),
            with: .color(GameConfig.Colors.player)
        )
        
        // AI paddle
        let aiPaddle = gameState.aiPaddle
        let aiRect = CGRect(
            x: aiPaddle.left,
            y: aiPaddle.top,
            width: aiPaddle.width,
            height: aiPaddle.height
        )
        
        context.fill(
            Path(roundedRect: aiRect, cornerRadius: 6),
            with: .color(GameConfig.Colors.ai)
        )
    }
    
    private func drawBricks(context: GraphicsContext) {
        // Player bricks
        for brick in gameState.playerBricks {
            let brickRect = CGRect(
                x: brick.position.x,
                y: brick.position.y,
                width: brick.width,
                height: brick.height
            )
            
            context.fill(
                Path(roundedRect: brickRect, cornerRadius: 3),
                with: .color(brick.color)
            )
        }
        
        // AI bricks
        for brick in gameState.aiBricks {
            let brickRect = CGRect(
                x: brick.position.x,
                y: brick.position.y,
                width: brick.width,
                height: brick.height
            )
            
            context.fill(
                Path(roundedRect: brickRect, cornerRadius: 3),
                with: .color(brick.color)
            )
        }
    }
    
    private func handleTap(at location: CGPoint) {
        gameState.movePlayerPaddle(to: location.x)
    }
    
    private func movePlayerPaddleLeft() {
        let currentX = gameState.playerPaddle.center.x
        let newX = currentX - 30 // Move 30 pixels left
        gameState.movePlayerPaddle(to: newX)
    }
    
    private func movePlayerPaddleRight() {
        let currentX = gameState.playerPaddle.center.x
        let newX = currentX + 30 // Move 30 pixels right
        gameState.movePlayerPaddle(to: newX)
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
}

#Preview {
    GameView { won in
        print("Game ended. Player won: \(won)")
    }
}