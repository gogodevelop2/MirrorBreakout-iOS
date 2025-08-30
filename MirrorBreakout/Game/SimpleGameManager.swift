import SwiftUI
import Foundation

class SimpleGameManager: ObservableObject, GameSceneDelegate {
    // MARK: - Published Properties
    @Published var gamePhase: GamePhase = .countdown
    @Published var countdownValue: Int = 3
    @Published var playerScore: Int = 0
    @Published var aiScore: Int = 0
    @Published var gameTime: Double = 0
    @Published var playerWon: Bool = false
    
    // MARK: - Private Properties
    private var countdownTimer: Timer?
    private var gameTimer: Timer?
    private var gameStartTime: Date = Date()
    
    // MARK: - Game Lifecycle
    func startGame() {
        resetGame()
        startCountdown()
    }
    
    private func resetGame() {
        gamePhase = .countdown
        countdownValue = 3
        playerScore = 0
        aiScore = 0
        gameTime = 0
        playerWon = false
    }
    
    private func startCountdown() {
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateCountdown()
        }
    }
    
    private func updateCountdown() {
        countdownValue -= 1
        
        if countdownValue <= 0 {
            countdownTimer?.invalidate()
            countdownTimer = nil
            startPlaying()
        }
    }
    
    private func startPlaying() {
        gamePhase = .playing
        gameStartTime = Date()
        startGameTimer()
    }
    
    private func startGameTimer() {
        gameTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.updateGameTime()
        }
    }
    
    private func updateGameTime() {
        gameTime = Date().timeIntervalSince(gameStartTime)
    }
    
    private func endGame(playerWon: Bool) {
        self.playerWon = playerWon
        gamePhase = .gameOver
        gameTimer?.invalidate()
        gameTimer = nil
    }
    
    func pauseGame() {
        if gamePhase == .playing {
            gamePhase = .paused
            gameTimer?.invalidate()
            gameTimer = nil
        }
    }
    
    func resumeGame() {
        if gamePhase == .paused {
            gamePhase = .playing
            gameStartTime = Date().addingTimeInterval(-gameTime)
            startGameTimer()
        }
    }
    
    // MARK: - GameSceneDelegate
    func didDestroyBrick(playerScored: Bool) {
        if playerScored {
            playerScore += 10  // Player scores when they break their own bricks
        } else {
            aiScore += 10      // AI scores when they break their own bricks
        }
    }
    
    func gameDidEnd(playerWon: Bool) {
        endGame(playerWon: playerWon)
    }
    
    // MARK: - Cleanup
    deinit {
        countdownTimer?.invalidate()
        gameTimer?.invalidate()
    }
}

enum GamePhase {
    case countdown
    case playing
    case paused
    case gameOver
}