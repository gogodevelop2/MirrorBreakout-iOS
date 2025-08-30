import SwiftUI
import Foundation

struct Paddle {
    var center: CGPoint
    let width: CGFloat
    let height: CGFloat
    let isPlayer: Bool
    
    private var previousX: CGFloat
    
    init(isPlayer: Bool, center: CGPoint = .zero) {
        self.isPlayer = isPlayer
        self.width = GameConfig.Paddle.width
        self.height = GameConfig.Paddle.height
        self.center = center
        self.previousX = center.x
    }
    
    mutating func moveTo(x: CGFloat) {
        previousX = center.x
        let halfWidth = width / 2
        let constrainedX = max(halfWidth, min(GameConfig.screenWidth - halfWidth, x))
        center.x = constrainedX
    }
    
    var momentum: CGFloat {
        center.x - previousX
    }
    
    var rect: CGRect {
        CGRect(
            x: center.x - width / 2,
            y: center.y - height / 2,
            width: width,
            height: height
        )
    }
    
    var left: CGFloat { center.x - width / 2 }
    var right: CGFloat { center.x + width / 2 }
    var top: CGFloat { center.y - height / 2 }
    var bottom: CGFloat { center.y + height / 2 }
}