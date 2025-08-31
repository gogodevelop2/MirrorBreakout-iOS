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
    
    // Menu states
    @State private var showingMenu: Bool = false
    
    let onGameEnd: (Bool) -> Void
    
    // Game area aspect ratio (10:15 for portrait mobile games - width:height)
    private let gameAspectRatio: CGFloat = 10.0 / 15.0
    
    var body: some View {
        GeometryReader { geometry in
            VStack(spacing: 0) {
                // Reduced top spacer (slightly less than default safe area)
                Spacer(minLength: 2)
                
                // Score and Info Area - minimum height
                HStack {
                    VStack {
                        Text("플레이어 1")
                            .font(.caption)
                            .scaleEffect(0.8)
                            .foregroundColor(.white)
                        Text("\(gameManager.player1Score)")
                            .font(.title2)
                            .scaleEffect(0.8)
                            .bold()
                            .foregroundColor(.cyan)
                    }
                    
                    Spacer()
                    
                    VStack(spacing: 2) {
                        // Game Time
                        Text(String(format: "%.0f", gameManager.gameTime))
                            .font(.title3)
                            .scaleEffect(0.8)
                            .foregroundColor(.white)
                        
                        // Menu Button
                        Button(action: {
                            if gameManager.gamePhase == .playing {
                                gameManager.pauseGame()
                                gameScene?.pauseGame()
                            }
                            showingMenu = true
                        }) {
                            Image(systemName: "line.3.horizontal.circle")
                                .foregroundColor(.white)
                                .font(.system(size: 20))
                        }
                    }
                    
                    Spacer()
                    
                    VStack {
                        Text("플레이어 2")
                            .font(.caption)
                            .scaleEffect(0.8)
                            .foregroundColor(.white)
                        Text("\(gameManager.player2Score)")
                            .font(.title2)
                            .scaleEffect(0.8)
                            .bold()
                            .foregroundColor(.pink)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .frame(minHeight: 20)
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
                    let touchAreaHeight: CGFloat = 70
                    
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
                .frame(minHeight: 90)
                .background(Color.black)
                
                // Flexible bottom spacer (more space for iPhone home indicator)
                Spacer(minLength: 40)
            }
        }
        .sheet(isPresented: $showingMenu) {
            GamePauseMenuView(
                onContinue: {
                    showingMenu = false
                    if gameManager.gamePhase == .paused {
                        gameManager.resumeGame()
                        gameScene?.startGame()
                    }
                },
                onQuit: {
                    showingMenu = false
                    onGameEnd(false)
                }
            )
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
                    onGameEnd(gameManager.player1Won)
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
        
        // Touch area dimensions (30% width, 70px height)
        let touchAreaWidth = controlSize.width * 0.3
        let touchAreaHeight: CGFloat = 70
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
            
            // Simplified: always 100% acceleration when touching
            accelerationIntensity = 1.0
            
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

// MARK: - Game Pause Menu View
struct GamePauseMenuView: View {
    let onContinue: () -> Void
    let onQuit: () -> Void
    
    var body: some View {
        VStack(spacing: 30) {
            Text("게임 메뉴")
                .font(.title)
                .foregroundColor(.white)
                .padding(.top, 50)
            
            Spacer()
            
            VStack(spacing: 20) {
                // Continue Button
                Button(action: onContinue) {
                    HStack {
                        Image(systemName: "play.fill")
                        Text("계속하기")
                    }
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green.opacity(0.8))
                    .cornerRadius(10)
                }
                
                // Quit Button
                Button(action: onQuit) {
                    HStack {
                        Image(systemName: "xmark.circle")
                        Text("게임 종료")
                    }
                    .font(.title2)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.red.opacity(0.8))
                    .cornerRadius(10)
                }
            }
            .padding(.horizontal, 40)
            
            Spacer()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.black.opacity(0.9))
    }
}

#Preview {
    GameView { player1Won in
        print("Game ended. Player1 won: \(player1Won)")
    }
}