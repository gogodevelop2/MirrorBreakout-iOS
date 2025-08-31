import SwiftUI
import SpriteKit

struct GameView: View {
    @StateObject private var gameManager = SimpleGameManager()
    @State private var gameScene: GameScene?
    @State private var gameAreaSize: CGSize = .zero
    
    // Joystick control states
    @State private var touchCenter: CGPoint = .zero
    @State private var currentTouchLocation: CGPoint = .zero
    @State private var isTouching: Bool = false
    @State private var accelerationIntensity: CGFloat = 0.0  // 0.0 to 1.0
    @State private var direction: CGFloat = 0.0  // -1.0 (left) to 1.0 (right)
    
    let onGameEnd: (Bool) -> Void
    
    // Game area aspect ratio (10:16 for portrait mobile games - width:height)
    private let gameAspectRatio: CGFloat = 10.0 / 16.0
    
    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                // Flexible top spacer
                Spacer(minLength: 10)
                
                // Score and Info Area - minimum height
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
                .frame(minHeight: 50)
                .background(Color.black)
                
                // Game Area - Fixed aspect ratio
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
                        .background(
                            GeometryReader { gameGeometry in
                                Color.clear
                                    .onAppear {
                                        let newSize = gameGeometry.size
                                        if gameAreaSize != newSize {
                                            gameAreaSize = newSize
                                            setupGameScene(size: newSize)
                                        }
                                    }
                                    .onChange(of: gameGeometry.size) { _, newSize in
                                        if gameAreaSize != newSize {
                                            gameAreaSize = newSize
                                            setupGameScene(size: newSize)
                                        }
                                    }
                            }
                        )
                    
                    // Countdown overlay
                    if gameManager.gamePhase == .countdown {
                        Text("\(gameManager.countdownValue)")
                            .font(.system(size: gameAreaSize.width * 0.15, weight: .bold))
                            .foregroundColor(.white)
                            .animation(.easeInOut(duration: 0.3), value: gameManager.countdownValue)
                    }
                }
                .aspectRatio(gameAspectRatio, contentMode: .fill)
                .frame(maxWidth: .infinity)
                
                // Joystick Control Area
                GeometryReader { controlGeometry in
                    ZStack {
                        // Background
                        Rectangle()
                            .fill(Color.gray.opacity(0.3))
                        
                        // Center indicator
                        Circle()
                            .fill(Color.white.opacity(0.8))
                            .frame(width: 20, height: 20)
                            .position(x: controlGeometry.size.width / 2, y: controlGeometry.size.height / 2)
                        
                        // Touch position indicator
                        if isTouching {
                            Circle()
                                .fill(Color.cyan)
                                .frame(width: 16, height: 16)
                                .position(currentTouchLocation)
                            
                            // Connection line
                            Path { path in
                                path.move(to: CGPoint(x: controlGeometry.size.width / 2, y: controlGeometry.size.height / 2))
                                path.addLine(to: currentTouchLocation)
                            }
                            .stroke(Color.white.opacity(0.6), lineWidth: 2)
                        }
                        
                        // Acceleration intensity indicator
                        if isTouching && accelerationIntensity > 0 {
                            Text(String(format: "%.0f%%", accelerationIntensity * 100))
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .position(x: controlGeometry.size.width / 2, y: 20)
                        }
                    }
                    .simultaneousGesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                handleJoystickInput(
                                    touchLocation: value.location,
                                    controlSize: controlGeometry.size
                                )
                            }
                            .onEnded { _ in
                                stopJoystickInput()
                            }
                    )
                }
                .frame(minHeight: 70)
                .background(Color.black)
                
                // Flexible bottom spacer
                Spacer(minLength: 10)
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
    
    // MARK: - Joystick Control Methods
    private func handleJoystickInput(touchLocation: CGPoint, controlSize: CGSize) {
        let center = CGPoint(x: controlSize.width / 2, y: controlSize.height / 2)
        
        // Store touch state
        isTouching = true
        currentTouchLocation = touchLocation
        touchCenter = center
        
        // Calculate distance and direction
        let deltaX = touchLocation.x - center.x
        let deltaY = touchLocation.y - center.y
        let distance = sqrt(deltaX * deltaX + deltaY * deltaY)
        
        // Maximum effective distance (radius of control area)
        let maxDistance = min(controlSize.width, controlSize.height) / 2
        
        // Calculate direction (-1.0 to 1.0, left to right)
        direction = deltaX / maxDistance
        direction = max(-1.0, min(1.0, direction)) // Clamp to [-1, 1]
        
        // Calculate acceleration intensity (0.0 to 1.0)
        accelerationIntensity = min(distance / maxDistance, 1.0)
        
        // Send to game scene with analog values
        gameScene?.updatePaddleMovement(direction: direction, intensity: accelerationIntensity)
    }
    
    private func stopJoystickInput() {
        isTouching = false
        direction = 0.0
        accelerationIntensity = 0.0
        
        // Stop paddle movement
        gameScene?.stopPaddleMovement()
    }
}

#Preview {
    GameView { won in
        print("Game ended. Player won: \(won)")
    }
}