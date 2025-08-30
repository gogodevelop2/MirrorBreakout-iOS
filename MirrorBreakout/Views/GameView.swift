import SwiftUI
import SpriteKit

struct GameView: View {
    @StateObject private var gameManager = SimpleGameManager()
    @State private var gameScene: GameScene?
    
    // Touch control states
    @State private var isMovingLeft = false
    @State private var isMovingRight = false
    
    let onGameEnd: (Bool) -> Void
    
    var body: some View {
        GeometryReader { geometry in
            let gameAreaHeight = geometry.size.height - 140 // 60px score + 80px controls
            
            VStack(spacing: 0) {
                // Score and Info Area
                HStack {
                    VStack {
                        Text("플레이어")
                            .font(.caption)
                            .foregroundColor(.white)
                        Text("\(gameManager.playerScore)")
                            .font(.title2)
                            .bold()
                            .foregroundColor(.cyan)
                    }
                    
                    Spacer()
                    
                    // Game Time
                    Text(String(format: "%.0f", gameManager.gameTime))
                        .font(.title3)
                        .foregroundColor(.white)
                    
                    Spacer()
                    
                    VStack {
                        Text("AI")
                            .font(.caption)
                            .foregroundColor(.white)
                        Text("\(gameManager.aiScore)")
                            .font(.title2)
                            .bold()
                            .foregroundColor(.pink)
                    }
                }
                .padding()
                .frame(height: 60)
                .background(Color.black)
                
                // Game Area - SpriteKit Scene
                ZStack {
                    // Gradient Background
                    LinearGradient(
                        colors: [
                            Color(red: 0/255, green: 17/255, blue: 51/255),
                            Color(red: 0/255, green: 5/255, blue: 17/255),
                            Color(red: 17/255, green: 0/255, blue: 17/255)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    
                    // SpriteKit View
                    SpriteView(scene: gameScene ?? SKScene())
                        .frame(height: gameAreaHeight)
                        .onAppear {
                            setupGameScene(size: CGSize(width: geometry.size.width, height: gameAreaHeight))
                        }
                    
                    // Countdown overlay
                    if gameManager.gamePhase == .countdown {
                        Text("\(gameManager.countdownValue)")
                            .font(.system(size: 80, weight: .bold))
                            .foregroundColor(.white)
                            .animation(.easeInOut(duration: 0.3), value: gameManager.countdownValue)
                    }
                }
                .frame(height: gameAreaHeight)
                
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
            gameManager.startGame()
        }
        .onChange(of: gameManager.gamePhase) { _, phase in
            switch phase {
            case .countdown:
                // Game scene already created but not started
                break
            case .playing:
                // Start full game when countdown finishes
                gameScene?.startGame()
            case .paused:
                // Pause the game
                gameScene?.pauseGame()
            case .gameOver:
                // Stop the game and navigate after delay
                gameScene?.stopGame()
                DispatchQueue.main.asyncAfter(deadline: .now() + 1) {
                    onGameEnd(gameManager.playerWon)
                }
            }
        }
    }
    
    // MARK: - Game Scene Setup
    private func setupGameScene(size: CGSize) {
        let scene = GameScene()
        scene.size = size
        scene.scaleMode = .aspectFill
        scene.gameDelegate = gameManager
        gameScene = scene
    }
    
    // MARK: - Touch Control Methods  
    private func startMovingLeft() {
        guard !isMovingLeft else { return }
        isMovingLeft = true
        // Allow paddle movement even during countdown
        gameScene?.startMovingLeft()
    }
    
    private func stopMovingLeft() {
        isMovingLeft = false
        gameScene?.stopMovingLeft()
    }
    
    private func startMovingRight() {
        guard !isMovingRight else { return }
        isMovingRight = true
        gameScene?.startMovingRight()
    }
    
    private func stopMovingRight() {
        isMovingRight = false
        gameScene?.stopMovingRight()
    }
}

#Preview {
    GameView { won in
        print("Game ended. Player won: \(won)")
    }
}