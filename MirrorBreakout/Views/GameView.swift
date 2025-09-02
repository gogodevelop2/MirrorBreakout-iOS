import SwiftUI
import SpriteKit

struct GameView: View {
    @StateObject private var gameManager = SimpleGameManager()
    @State private var gameScene: GameScene?
    @State private var gameAreaSize: CGSize = .zero
    
    // Button control states
    @State private var leftPressed: Bool = false
    @State private var rightPressed: Bool = false
    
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
                    }
                }
                .aspectRatio(gameAspectRatio, contentMode: .fill)
                .frame(maxWidth: .infinity)
                
                // Left/Right Button Control Area
                HStack(spacing: 10) {
                    Spacer()
                    
                    // Left Button
                    Button(action: {}) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 15)
                                .fill(leftPressed ? Color.cyan.opacity(0.8) : Color.gray.opacity(0.3))
                                .stroke(Color.white.opacity(0.6), lineWidth: 2)
                            
                            Image(systemName: "arrowtriangle.left.fill")
                                .foregroundColor(.white)
                                .font(.system(size: 24))
                        }
                        .frame(width: 80, height: 70)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .scaleEffect(leftPressed ? 0.95 : 1.0)
                    .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, perform: {}, onPressingChanged: { pressing in
                        leftPressed = pressing
                        updateButtonInput()
                    })
                    
                    Spacer()
                    
                    // Right Button  
                    Button(action: {}) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 15)
                                .fill(rightPressed ? Color.cyan.opacity(0.8) : Color.gray.opacity(0.3))
                                .stroke(Color.white.opacity(0.6), lineWidth: 2)
                            
                            Image(systemName: "arrowtriangle.right.fill")
                                .foregroundColor(.white)
                                .font(.system(size: 24))
                        }
                        .frame(width: 80, height: 70)
                    }
                    .buttonStyle(PlainButtonStyle())
                    .scaleEffect(rightPressed ? 0.95 : 1.0)
                    .onLongPressGesture(minimumDuration: 0, maximumDistance: .infinity, perform: {}, onPressingChanged: { pressing in
                        rightPressed = pressing
                        updateButtonInput()
                    })
                    
                    Spacer()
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
    
    // MARK: - Button Control Methods
    private func updateButtonInput() {
        if leftPressed && rightPressed {
            // Both pressed - no movement
            gameScene?.stopPaddleMovement()
        } else if leftPressed {
            // Left pressed - move left
            gameScene?.updatePaddleMovement(direction: -1.0, intensity: 1.0)
        } else if rightPressed {
            // Right pressed - move right
            gameScene?.updatePaddleMovement(direction: 1.0, intensity: 1.0)
        } else {
            // Neither pressed - stop
            gameScene?.stopPaddleMovement()
        }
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