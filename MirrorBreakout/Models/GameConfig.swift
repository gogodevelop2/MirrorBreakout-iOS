import SwiftUI

struct GameConfig {
    // Screen dimensions will be set dynamically based on device
    static var screenWidth: CGFloat = 400
    static var screenHeight: CGFloat = 700
    
    // Game objects dimensions (relative to screen)
    struct Ball {
        static let radius: CGFloat = 8
        static let initialSpeed: CGFloat = 350  // pixels per second
        static let maxSpeed: CGFloat = 600      // 최대 속도 제한
        static let minSpeed: CGFloat = 300      // 최소 속도 보장 (더 빠르게)
    }
    
    struct Paddle {
        static let width: CGFloat = 80
        static let height: CGFloat = 12
        // Paddle positioning - at the "bottom" of each area (near center)
        static let paddleDistanceFromCenterLine: CGFloat = 20  // Distance from center line
        
        // Player paddle: near center line (bottom of player area)
        static func playerY() -> CGFloat {
            let centerY = screenHeight / 2
            return centerY - paddleDistanceFromCenterLine
        }
        
        // AI paddle: near center line (bottom of AI area) 
        static func aiY() -> CGFloat {
            let centerY = screenHeight / 2
            return centerY + paddleDistanceFromCenterLine
        }
        
        static let maxSpeed: CGFloat = 400
    }
    
    struct Brick {
        static let width: CGFloat = 55
        static let height: CGFloat = 18
        static let rows: Int = 6
        static let cols: Int = 7
        static let gapX: CGFloat = 3
        static let gapY: CGFloat = 3
        
        // Simple brick positioning - distance from edges
        static let edgeMargin: CGFloat = 30  // Distance from game area edges
        
        // Player bricks: start from top edge + margin
        static let playerStartY: CGFloat = edgeMargin
        
        // AI bricks: start from bottom edge - margin - brick height
        static func aiStartY() -> CGFloat {
            let brickHeight = CGFloat(rows) * height + CGFloat(rows - 1) * gapY
            return screenHeight - edgeMargin - brickHeight
        }
    }
    
    struct Game {
        static let targetFPS: Double = 60
        static let splitTime: Double = 10 // seconds
        static let countdownDuration: Double = 3
    }
    
    struct Colors {
        static let player = Color.blue
        static let ai = Color.red
        static let ball = Color.white
        static let playerBricks = Color.cyan
        static let aiBricks = Color.pink
        static let background = LinearGradient(
            colors: [
                Color(red: 0/255, green: 17/255, blue: 51/255),
                Color(red: 0/255, green: 5/255, blue: 17/255),
                Color(red: 17/255, green: 0/255, blue: 17/255)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
    }
    
    // Update screen dimensions based on actual game canvas size
    static func updateScreenSize(width: CGFloat, height: CGFloat) {
        screenWidth = width
        screenHeight = height
        
        // Debug output
        print("Canvas: \(Int(width)) x \(Int(height))")
        print("Player: \(Int(Paddle.playerY())), AI: \(Int(Paddle.aiY()))")
    }
}

// Utility functions
extension GameConfig {
    static func centerX() -> CGFloat {
        screenWidth / 2
    }
    
    static func centerY() -> CGFloat {
        screenHeight / 2
    }
    
    static func brickGridWidth() -> CGFloat {
        CGFloat(Brick.cols) * Brick.width + CGFloat(Brick.cols - 1) * Brick.gapX
    }
    
    static func brickGridStartX() -> CGFloat {
        (screenWidth - brickGridWidth()) / 2
    }
    
}