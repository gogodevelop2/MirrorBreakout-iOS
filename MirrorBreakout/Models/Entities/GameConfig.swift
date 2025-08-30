import SwiftUI

struct GameConfig {
    static var screenWidth: CGFloat = 400
    static var screenHeight: CGFloat = 700
    
    struct Ball {
        static let radius: CGFloat = 8
        static let initialSpeed: CGFloat = 350
        static let maxSpeed: CGFloat = 600
        static let minSpeed: CGFloat = 300
    }
    
    struct Paddle {
        static let width: CGFloat = 80
        static let height: CGFloat = 12
        static let paddleDistanceFromCenterLine: CGFloat = 20
        static let maxSpeed: CGFloat = 400
        
        static func playerY() -> CGFloat {
            screenHeight / 2 - paddleDistanceFromCenterLine
        }
        
        static func aiY() -> CGFloat {
            screenHeight / 2 + paddleDistanceFromCenterLine
        }
    }
    
    struct Brick {
        static let width: CGFloat = 55
        static let height: CGFloat = 18
        static let rows: Int = 6
        static let cols: Int = 7
        static let gapX: CGFloat = 3
        static let gapY: CGFloat = 3
        static let edgeMargin: CGFloat = 30
        static let playerStartY: CGFloat = edgeMargin
        
        static func aiStartY() -> CGFloat {
            let brickHeight = CGFloat(rows) * height + CGFloat(rows - 1) * gapY
            return screenHeight - edgeMargin - brickHeight
        }
    }
    
    struct Game {
        static let targetFPS: Double = 60
        static let splitTime: Double = 10
        static let countdownDuration: Double = 3
        static let pointsPerBrick: Int = 10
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
    
    static func updateScreenSize(width: CGFloat, height: CGFloat) {
        screenWidth = width
        screenHeight = height
        
        print("Canvas: \(Int(width)) x \(Int(height))")
        print("Player: \(Int(Paddle.playerY())), AI: \(Int(Paddle.aiY()))")
    }
    
    static func centerX() -> CGFloat { screenWidth / 2 }
    static func centerY() -> CGFloat { screenHeight / 2 }
    
    static func brickGridWidth() -> CGFloat {
        CGFloat(Brick.cols) * Brick.width + CGFloat(Brick.cols - 1) * Brick.gapX
    }
    
    static func brickGridStartX() -> CGFloat {
        (screenWidth - brickGridWidth()) / 2
    }
}