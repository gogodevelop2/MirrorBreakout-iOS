import SwiftUI
import Foundation

// MARK: - Game Phase
enum GamePhase {
    case countdown
    case playing
    case paused
    case gameOver
}

// MARK: - Collision Results
struct CollisionResult {
    let collisionPoint: CGPoint?
    let newVelocity: CGPoint
    let collisionNormal: CGPoint?
    
    init(collisionPoint: CGPoint? = nil, newVelocity: CGPoint, collisionNormal: CGPoint? = nil) {
        self.collisionPoint = collisionPoint
        self.newVelocity = newVelocity
        self.collisionNormal = collisionNormal
    }
}

// MARK: - Game Events
enum GameEvent {
    case brickDestroyed(isPlayerBrick: Bool, points: Int)
    case ballOutOfBounds(ballIndex: Int)
    case paddleHit(isPlayerPaddle: Bool)
    case gameWon(playerWon: Bool)
}

// MARK: - AI Difficulty
enum AIDifficulty {
    case easy
    case medium
    case hard
    
    var speed: CGFloat {
        switch self {
        case .easy: return 0.6
        case .medium: return 0.8
        case .hard: return 1.0
        }
    }
}