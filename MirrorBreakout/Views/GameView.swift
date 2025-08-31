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
                
                // Touch Control Area
                GeometryReader { controlGeometry in
                    let touchAreaWidth = controlGeometry.size.width * 0.3  // 30% of total width
                    let touchAreaHeight: CGFloat = 50
                    let touchAreaX = (controlGeometry.size.width - touchAreaWidth) / 2
                    let touchAreaY = (controlGeometry.size.height - touchAreaHeight) / 2
                    
                    ZStack {
                        // Background
                        Rectangle()
                            .fill(Color.gray.opacity(0.2))
                        
                        // Touch control area (rounded rectangle border)
                        RoundedRectangle(cornerRadius: 25)
                            .stroke(Color.white.opacity(0.6), lineWidth: 2)
                            .fill(Color.gray.opacity(0.1))
                            .frame(width: touchAreaWidth, height: touchAreaHeight)
                            .position(x: controlGeometry.size.width / 2, y: controlGeometry.size.height / 2)
                        
                        // Touch position indicator (starts at center)
                        Circle()
                            .fill(Color.cyan)
                            .frame(width: 20, height: 20)
                            .position(
                                x: isTouching ? currentTouchLocation.x : controlGeometry.size.width / 2,
                                y: controlGeometry.size.height / 2
                            )
                            .animation(.easeOut(duration: 0.2), value: isTouching)
                        
                        // Acceleration intensity indicator
                        if isTouching && accelerationIntensity > 0 {
                            Text(String(format: "%.0f%%", accelerationIntensity * 100))
                                .font(.system(size: 14, weight: .bold))
                                .foregroundColor(.white)
                                .position(x: controlGeometry.size.width / 2, y: 15)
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
    
    // MARK: - Touch Control Methods
    private func handleJoystickInput(touchLocation: CGPoint, controlSize: CGSize) {
        let center = CGPoint(x: controlSize.width / 2, y: controlSize.height / 2)
        
        // Touch area dimensions (30% width, 50px height)
        let touchAreaWidth = controlSize.width * 0.3
        let touchAreaHeight: CGFloat = 50
        let touchAreaLeft = center.x - touchAreaWidth / 2
        let touchAreaRight = center.x + touchAreaWidth / 2
        let touchAreaTop = center.y - touchAreaHeight / 2
        let touchAreaBottom = center.y + touchAreaHeight / 2
        
        // Check if touch is within the touch area
        let isWithinTouchArea = touchLocation.x >= touchAreaLeft && 
                               touchLocation.x <= touchAreaRight &&
                               touchLocation.y >= touchAreaTop && 
                               touchLocation.y <= touchAreaBottom
        
        if isWithinTouchArea {
            // Store touch state
            isTouching = true
            touchCenter = center
            currentTouchLocation = touchLocation
            
            // Calculate direction and intensity based on horizontal position within touch area
            let relativeX = touchLocation.x - center.x  // Distance from center
            let maxHorizontalDistance = touchAreaWidth / 2
            
            // Calculate direction (-1.0 to 1.0, left to right)
            direction = relativeX / maxHorizontalDistance
            direction = max(-1.0, min(1.0, direction))
            
            // Calculate acceleration intensity with faster square root curve
            // 80% touch position = 100% acceleration
            let distance = abs(relativeX)
            let normalizedDistance = distance / maxHorizontalDistance
            let scaledDistance = normalizedDistance / 0.8  // Scale so 80% position = 1.0
            accelerationIntensity = sqrt(scaledDistance)
            accelerationIntensity = max(0.0, min(1.0, accelerationIntensity))
            
            // Send to game scene with analog values
            gameScene?.updatePaddleMovement(direction: direction, intensity: accelerationIntensity)
        }
    }
    
    private func stopJoystickInput() {
        isTouching = false
        direction = 0.0
        accelerationIntensity = 0.0
        
        // Reset touch location to center (will animate back)
        // currentTouchLocation will be ignored when isTouching is false
        
        // Stop paddle movement
        gameScene?.stopPaddleMovement()
    }
}

#Preview {
    GameView { won in
        print("Game ended. Player won: \(won)")
    }
}