import SpriteKit
import SwiftUI

/*
 MIRROR BREAKOUT - GAME RULES
 
 This is an extended version of the classic Breakout game, adapted for 2 players.
 
 BASE CONCEPT:
 - Extended from classic Breakout where players use paddles to break bricks
 - 2-player version with mirror layout structure facing each other
 - Players share the same game space and balls, but have separate objectives
 
 OBJECTIVE:
 - Each player must break all bricks in THEIR OWN area to win
 - Player1 (top): Break all cyan bricks in the top area
 - Player2 (bottom/AI): Break all pink bricks in the bottom area
 
 LAYOUT:
 - Player1 paddle: Top (cyan), controls top area bricks
 - Player2 paddle: Bottom (pink), controls bottom area bricks  
 - Shared game space with 2 free balls moving between both areas
 
 WIN CONDITION:
 - First player to destroy all their own bricks wins
 - NOT about destroying opponent's bricks - focus on your own area
 
 SPECIAL BALL SPLIT RULE:
 - After 10 seconds of gameplay, check which player has higher score
 - One ball in the leading player's area will split into 2 balls (total becomes 3)
 - If both balls are in same area, only one of them splits
 - This adds strategic pressure and dynamic gameplay changes
 
 BRICK REGENERATION RULE:
 - 10 seconds after ball split (20 seconds total), brick regeneration begins
 - Every 5 seconds, one new brick spawns randomly in empty brick positions
 - Regenerated bricks appear in both player areas to maintain balance
 - This prevents games from becoming too easy and extends gameplay
 */

// MARK: - Physics Categories
struct PhysicsCategory {
    static let ball: UInt32 = 1
    static let player1Paddle: UInt32 = 2
    static let player2Paddle: UInt32 = 4
    static let player1Brick: UInt32 = 8
    static let player2Brick: UInt32 = 16
    static let wall: UInt32 = 32
}

// MARK: - Game Entity Protocol
protocol GameEntity {
    var node: SKSpriteNode { get }
    var entityType: GameEntityType { get }
    func setupPhysics()
    func update()
}

enum GameEntityType {
    case player1Paddle
    case player2Paddle
    case ball
    case player1Brick
    case player2Brick
}

// MARK: - Game Entity Implementations
class BallEntity: GameEntity {
    let node: SKSpriteNode
    let entityType: GameEntityType = .ball
    
    init() {
        let ballRadius = GameConfig.Layout.ballRadius
        let ball = SKShapeNode(circleOfRadius: ballRadius)
        ball.fillColor = .white
        ball.strokeColor = .white
        ball.lineWidth = 0
        
        node = SKSpriteNode(texture: nil, size: CGSize(width: ballRadius * 2, height: ballRadius * 2))
        node.addChild(ball)
        setupPhysics()
    }
    
    func setupPhysics() {
        PhysicsManager.setupBall(node)
    }
    
    func update() {
        // Ball-specific update logic can be added here
    }
    
    func setInitialVelocity(movingUp: Bool) {
        let initialSpeed = GameConfig.Movement.initialBallSpeed
        let angle = Double.random(in: -Double.pi/6...Double.pi/6)
        
        let dx = sin(angle) * initialSpeed
        let dy = movingUp ? abs(cos(angle) * initialSpeed) : -abs(cos(angle) * initialSpeed)
        
        node.physicsBody?.velocity = CGVector(dx: dx, dy: dy)
    }
}

class PaddleEntity: GameEntity {
    let node: SKSpriteNode
    let entityType: GameEntityType
    private let isPlayer: Bool
    
    init(isPlayer: Bool) {
        self.isPlayer = isPlayer
        self.entityType = isPlayer ? .player1Paddle : .player2Paddle
        
        let paddleWidth = GameConfig.Layout.paddleSize.width
        let paddleHeight = GameConfig.Layout.paddleSize.height
        let cornerRadius = GameConfig.Visual.paddleCornerRadius
        
        let paddleShape = SKShapeNode(rect: CGRect(x: -paddleWidth/2, y: -paddleHeight/2, width: paddleWidth, height: paddleHeight), cornerRadius: cornerRadius)
        paddleShape.fillColor = isPlayer ? .cyan : .systemPink
        paddleShape.strokeColor = paddleShape.fillColor
        paddleShape.lineWidth = 0
        
        node = SKSpriteNode(texture: nil, size: CGSize(width: paddleWidth, height: paddleHeight))
        node.addChild(paddleShape)
        setupPhysics()
    }
    
    func setupPhysics() {
        PhysicsManager.setupPaddle(node, isPlayer: isPlayer)
    }
    
    func update() {
        // Paddle-specific update logic can be added here
    }
}

class BrickEntity: GameEntity {
    let node: SKSpriteNode
    let entityType: GameEntityType
    private let isPlayerTarget: Bool
    
    init(isPlayerTarget: Bool) {
        self.isPlayerTarget = isPlayerTarget
        self.entityType = isPlayerTarget ? .player1Brick : .player2Brick
        
        let brickSize = GameConfig.Layout.brickSize
        node = SKSpriteNode(color: isPlayerTarget ? .cyan : .systemPink, size: brickSize)
        setupPhysics()
    }
    
    func setupPhysics() {
        PhysicsManager.setupBrick(node, isPlayerTarget: isPlayerTarget)
    }
    
    func update() {
        // Brick-specific update logic can be added here
    }
    
    func startDestroySequence() {
        node.alpha = GameConfig.Visual.brickDestroyAlpha
        DispatchQueue.main.asyncAfter(deadline: .now() + GameConfig.Visual.brickDestroyDelay) {
            self.node.removeFromParent()
        }
    }
}

// MARK: - Layout Manager
class LayoutManager {
    let sceneSize: CGSize
    
    init(sceneSize: CGSize) {
        self.sceneSize = sceneSize
        updateLayoutCalculations()
    }
    
    // Update all calculated layout values based on current scene size
    private func updateLayoutCalculations() {
        // Layout calculations
        GameConfig.Layout.brickSize = CGSize(
            width: sceneSize.width * GameConfig.Layout.brickWidthRatio,
            height: sceneSize.height * GameConfig.Layout.brickHeightRatio
        )
        GameConfig.Layout.brickGap = sceneSize.width * GameConfig.Layout.brickGapRatio
        GameConfig.Layout.edgeMargin = sceneSize.width * GameConfig.Layout.edgeMarginRatio
        GameConfig.Layout.paddleSize = CGSize(
            width: sceneSize.width * GameConfig.Layout.paddleWidthRatio,
            height: sceneSize.height * GameConfig.Layout.paddleHeightRatio
        )
        GameConfig.Layout.paddleDistanceFromCenter = sceneSize.height * GameConfig.Layout.paddleDistanceRatio
        GameConfig.Layout.ballRadius = sceneSize.width * GameConfig.Layout.ballRadiusRatio
        
        // Movement calculations (based on screen width for consistent relative speed)
        GameConfig.Movement.maxPaddleSpeed = sceneSize.width * GameConfig.Movement.maxPaddleSpeedRatio
        GameConfig.Movement.paddleAcceleration = sceneSize.width * GameConfig.Movement.paddleAccelerationRatio
        GameConfig.Movement.paddleDeceleration = sceneSize.width * GameConfig.Movement.paddleDecelerationRatio
        GameConfig.Movement.minBallSpeed = sceneSize.width * GameConfig.Movement.minBallSpeedRatio
        GameConfig.Movement.maxBallSpeed = sceneSize.width * GameConfig.Movement.maxBallSpeedRatio
        GameConfig.Movement.initialBallSpeed = sceneSize.width * GameConfig.Movement.initialBallSpeedRatio
    }
    
    // MARK: - Paddle Positions
    func getPlayer1PaddlePosition() -> CGPoint {
        let visualCenterY = getVisualCenterY()
        return CGPoint(
            x: sceneSize.width / 2, 
            y: visualCenterY + GameConfig.Layout.paddleDistanceFromCenter
        )
    }
    
    func getPlayer2PaddlePosition() -> CGPoint {
        let visualCenterY = getVisualCenterY()
        return CGPoint(
            x: sceneSize.width / 2, 
            y: visualCenterY - GameConfig.Layout.paddleDistanceFromCenter
        )
    }
    
    // Perfect center for ratio-based layout
    func getVisualCenterY() -> CGFloat {
        return sceneSize.height / 2
    }
    
    // MARK: - Ball Positions
    func getBallPositions() -> (ball1: CGPoint, ball2: CGPoint) {
        let visualCenterY = getVisualCenterY()
        let paddleDistanceFromCenter = GameConfig.Layout.paddleDistanceFromCenter
        let brickRows = GameConfig.Layout.brickRows
        let brickHeight = GameConfig.Layout.brickSize.height
        let brickGap = GameConfig.Layout.brickGap
        let brickAreaHeight = CGFloat(brickRows) * brickHeight + CGFloat(brickRows - 1) * brickGap
        
        // Calculate brick boundaries using corrected layout
        let endMargin: CGFloat = 25
        let halfGameHeight = sceneSize.height / 2
        let player1BrickStartY = halfGameHeight + (halfGameHeight - endMargin - brickAreaHeight)
        let player2BrickEndY = endMargin + brickAreaHeight
        
        // Calculate paddle positions using visual center
        let player1PaddleY = visualCenterY + paddleDistanceFromCenter
        let player2PaddleY = visualCenterY - paddleDistanceFromCenter
        
        // Position balls between bricks and paddles for optimal gameplay
        let player1SideBallY = (player1BrickStartY + player1PaddleY) / 2  // Between player1 bricks and player1 paddle
        let player2SideBallY = (player2BrickEndY + player2PaddleY) / 2  // Between player2 bricks and player2 paddle
        
        let ball1Position = CGPoint(x: sceneSize.width / 2 - 40, y: player2SideBallY)
        let ball2Position = CGPoint(x: sceneSize.width / 2 + 40, y: player1SideBallY)
        
        return (ball1: ball1Position, ball2: ball2Position)
    }
    
    // MARK: - Brick Layout
    func getBrickPositions(isPlayer1Target: Bool) -> [CGPoint] {
        var positions: [CGPoint] = []
        
        let brickSize = GameConfig.Layout.brickSize
        let gap = GameConfig.Layout.brickGap
        let rows = GameConfig.Layout.brickRows
        let cols = GameConfig.Layout.brickCols
        
        // Calculate horizontal positioning (centered)
        let totalWidth = CGFloat(cols) * brickSize.width + CGFloat(cols - 1) * gap
        let startX = (sceneSize.width - totalWidth) / 2
        
        // Calculate vertical positioning based on paddle positions with proper spacing
        let brickAreaHeight = CGFloat(rows) * brickSize.height + CGFloat(rows - 1) * gap
        
        // Place bricks near the edges, leaving space for gameplay in center
        let brickToEdgeMargin = sceneSize.height * 0.04  // 4% of screen height from edge
        
        let startY = isPlayer1Target ? 
            sceneSize.height - brickToEdgeMargin - brickAreaHeight :  // Player1 bricks: near top edge
            brickToEdgeMargin  // Player2 bricks: near bottom edge
        
        for row in 0..<rows {
            for col in 0..<cols {
                let position = CGPoint(
                    x: startX + CGFloat(col) * (brickSize.width + gap) + brickSize.width / 2,
                    y: startY + CGFloat(row) * (brickSize.height + gap) + brickSize.height / 2
                )
                positions.append(position)
            }
        }
        
        return positions
    }
    
    // MARK: - Wall Setup
    func getWallConfigurations() -> [(position: CGPoint, size: CGSize)] {
        return [
            // Left Wall
            (position: CGPoint(x: 0, y: sceneSize.height / 2), 
             size: CGSize(width: 1, height: sceneSize.height)),
            // Right Wall
            (position: CGPoint(x: sceneSize.width, y: sceneSize.height / 2), 
             size: CGSize(width: 1, height: sceneSize.height)),
            // Top Wall
            (position: CGPoint(x: sceneSize.width / 2, y: sceneSize.height), 
             size: CGSize(width: sceneSize.width, height: 1)),
            // Bottom Wall
            (position: CGPoint(x: sceneSize.width / 2, y: 0), 
             size: CGSize(width: sceneSize.width, height: 1))
        ]
    }
    
    // MARK: - Boundary Checking
    func isWithinBounds(position: CGPoint, nodeSize: CGSize) -> Bool {
        let halfWidth = nodeSize.width / 2
        let halfHeight = nodeSize.height / 2
        
        return position.x >= halfWidth && 
               position.x <= sceneSize.width - halfWidth &&
               position.y >= halfHeight && 
               position.y <= sceneSize.height - halfHeight
    }
    
    func clampToBounds(position: CGPoint, nodeSize: CGSize) -> CGPoint {
        let halfWidth = nodeSize.width / 2
        let halfHeight = nodeSize.height / 2
        
        let clampedX = max(halfWidth, min(sceneSize.width - halfWidth, position.x))
        let clampedY = max(halfHeight, min(sceneSize.height - halfHeight, position.y))
        
        return CGPoint(x: clampedX, y: clampedY)
    }
}

// MARK: - Input Manager
class InputManager {
    // Legacy button input
    private var isMovingLeft = false
    private var isMovingRight = false
    
    // New analog joystick input
    private var analogDirection: CGFloat = 0.0  // -1.0 to 1.0
    private var analogIntensity: CGFloat = 0.0  // 0.0 to 1.0
    private var isUsingAnalogInput = false
    
    // MARK: - Analog Input (Joystick)
    func updateAnalogInput(direction: CGFloat, intensity: CGFloat) {
        analogDirection = direction
        analogIntensity = intensity
        isUsingAnalogInput = true
    }
    
    func stopAnalogInput() {
        analogDirection = 0.0
        analogIntensity = 0.0
        isUsingAnalogInput = false
    }
    
    func getAnalogInput() -> (direction: CGFloat, intensity: CGFloat) {
        return (direction: analogDirection, intensity: analogIntensity)
    }
    
    // MARK: - Legacy Button Input
    func startMovingLeft() {
        isMovingLeft = true
        isUsingAnalogInput = false
    }
    
    func stopMovingLeft() {
        isMovingLeft = false
    }
    
    func startMovingRight() {
        isMovingRight = true
        isUsingAnalogInput = false
    }
    
    func stopMovingRight() {
        isMovingRight = false
    }
    
    func getCurrentDirection() -> (left: Bool, right: Bool) {
        return (left: isMovingLeft, right: isMovingRight)
    }
    
    func isUsingAnalog() -> Bool {
        return isUsingAnalogInput
    }
}

// MARK: - Paddle Controller
class PaddleController {
    private let layoutManager: LayoutManager
    private var currentVelocity: CGFloat = 0
    
    init(layoutManager: LayoutManager) {
        self.layoutManager = layoutManager
    }
    
    func updatePaddle(_ paddle: SKSpriteNode, inputDirection: (left: Bool, right: Bool), inputManager: InputManager, isPlayer: Bool) {
        guard let paddleBody = paddle.physicsBody else { return }
        
        // Calculate target velocity based on input type
        var targetVelocity: CGFloat = 0
        var accelerationMultiplier: CGFloat = 1.0
        
        if inputManager.isUsingAnalog() {
            // Analog joystick input
            let analogInput = inputManager.getAnalogInput()
            targetVelocity = analogInput.direction * GameConfig.Movement.maxPaddleSpeed
            accelerationMultiplier = analogInput.intensity // Variable acceleration based on distance from center
        } else {
            // Legacy button input
            if inputDirection.left && inputDirection.right {
                targetVelocity = 0 // Both pressed: no movement
            } else if inputDirection.left {
                targetVelocity = -GameConfig.Movement.maxPaddleSpeed
            } else if inputDirection.right {
                targetVelocity = GameConfig.Movement.maxPaddleSpeed
            } else {
                targetVelocity = 0 // No input: decelerate to stop
            }
        }
        
        // Apply acceleration/deceleration physics
        let deltaTime: CGFloat = 1.0 / 60.0 // Assuming 60 FPS
        
        if targetVelocity == 0 {
            // Decelerate to stop
            if currentVelocity > 0 {
                currentVelocity = max(0, currentVelocity - GameConfig.Movement.paddleDeceleration * deltaTime)
            } else if currentVelocity < 0 {
                currentVelocity = min(0, currentVelocity + GameConfig.Movement.paddleDeceleration * deltaTime)
            }
        } else {
            // Accelerate toward target velocity with variable intensity
            let velocityDifference = targetVelocity - currentVelocity
            let baseAccelerationStep = GameConfig.Movement.paddleAcceleration * deltaTime
            let effectiveAccelerationStep = baseAccelerationStep * accelerationMultiplier
            
            if abs(velocityDifference) <= effectiveAccelerationStep {
                currentVelocity = targetVelocity
            } else {
                let direction: CGFloat = velocityDifference > 0 ? 1 : -1
                currentVelocity += direction * effectiveAccelerationStep
            }
        }
        
        // Apply the calculated velocity
        paddleBody.velocity = CGVector(dx: currentVelocity, dy: 0)
        
        // Maintain correct Y position
        let targetPosition = isPlayer ? layoutManager.getPlayer1PaddlePosition() : layoutManager.getPlayer2PaddlePosition()
        if abs(paddle.position.y - targetPosition.y) > 1.0 {
            paddle.position.y = targetPosition.y
            paddleBody.velocity.dy = 0
        }
        
        // Constrain to screen bounds
        let clampedPosition = layoutManager.clampToBounds(position: paddle.position, nodeSize: paddle.size)
        if paddle.position.x != clampedPosition.x {
            paddle.position.x = clampedPosition.x
            if clampedPosition.x <= paddle.size.width / 2 {
                currentVelocity = max(0, currentVelocity) // Only allow rightward movement
            } else if clampedPosition.x >= layoutManager.sceneSize.width - paddle.size.width / 2 {
                currentVelocity = min(0, currentVelocity) // Only allow leftward movement
            }
            paddleBody.velocity.dx = currentVelocity
        }
    }
}

// MARK: - AI Controller
// AI that controls Player2's paddle (bottom paddle)
class AIController {
    private let layoutManager: LayoutManager
    
    init(layoutManager: LayoutManager) {
        self.layoutManager = layoutManager
    }
    
    func updateAI(paddle: SKSpriteNode, balls: [SKSpriteNode]) {
        guard let aiBody = paddle.physicsBody else { return }
        
        let centerY = layoutManager.getVisualCenterY()
        
        // AI Configuration - tuned for balanced gameplay
        let baseAISpeed: CGFloat = 180
        let reactionDistance: CGFloat = 40
        let predictionFactor: CGFloat = 0.3
        let imperfectionFactor: CGFloat = 15
        
        var targetBall: SKSpriteNode?
        var targetPriority: CGFloat = 0
        
        // Enhanced ball selection logic with priority system
        for ball in balls {
            guard ball.position.y < centerY else { continue } // Only balls in AI's area (Player2 side)
            guard let ballVelocity = ball.physicsBody?.velocity else { continue }
            
            // Calculate priority based on proximity and threat level
            let distance = abs(ball.position.x - paddle.position.x)
            let approachingSpeed = ballVelocity.dy < 0 ? abs(ballVelocity.dy) : 0
            let urgency = max(0, 400 - distance) + approachingSpeed * 0.5
            
            if urgency > targetPriority {
                targetPriority = urgency
                targetBall = ball
            }
        }
        
        if let ball = targetBall, let ballVelocity = ball.physicsBody?.velocity {
            let aiX = paddle.position.x
            
            // Predictive targeting
            let predictedX = ball.position.x + (ballVelocity.dx * predictionFactor)
            let randomOffset = CGFloat.random(in: -imperfectionFactor...imperfectionFactor)
            let targetX = predictedX + randomOffset
            
            let distance = targetX - aiX
            
            // Dynamic speed based on urgency and distance
            let urgencyMultiplier = min(1.5, targetPriority / 300)
            let dynamicSpeed = baseAISpeed * urgencyMultiplier
            
            if abs(distance) > reactionDistance {
                let direction: CGFloat = distance > 0 ? 1 : -1
                aiBody.velocity = CGVector(dx: direction * dynamicSpeed, dy: 0)
            } else {
                // Slow down when near target for precision
                let precision = distance * 0.1
                aiBody.velocity = CGVector(dx: precision * dynamicSpeed * 0.3, dy: 0)
            }
        } else {
            // No balls in AI's area - return to center position slowly
            let centerX = layoutManager.sceneSize.width / 2
            let returnDistance = centerX - paddle.position.x
            
            if abs(returnDistance) > 20 {
                let returnSpeed = baseAISpeed * 0.4
                let direction: CGFloat = returnDistance > 0 ? 1 : -1
                aiBody.velocity = CGVector(dx: direction * returnSpeed, dy: 0)
            } else {
                aiBody.velocity = CGVector(dx: 0, dy: 0)
            }
        }
        
        // Maintain correct position using LayoutManager
        let targetPlayer2PaddlePosition = layoutManager.getPlayer2PaddlePosition()
        if abs(paddle.position.y - targetPlayer2PaddlePosition.y) > 1.0 {
            paddle.position.y = targetPlayer2PaddlePosition.y
            aiBody.velocity.dy = 0
        }
        
        // Constrain AI paddle to screen bounds
        let clampedPosition = layoutManager.clampToBounds(position: paddle.position, nodeSize: paddle.size)
        if paddle.position.x != clampedPosition.x {
            paddle.position.x = clampedPosition.x
            aiBody.velocity.dx = 0
        }
    }
}

// MARK: - Ball Manager
class BallManager {
    func maintainMinimumSpeed(balls: [SKSpriteNode]) {
        for ball in balls {
            guard let ballBody = ball.physicsBody else { continue }
            
            let currentSpeed = sqrt(ballBody.velocity.dx * ballBody.velocity.dx + ballBody.velocity.dy * ballBody.velocity.dy)
            
            if currentSpeed < GameConfig.Movement.minBallSpeed && currentSpeed > 0 {
                // Maintain direction but boost speed to minimum
                let scaleFactor = GameConfig.Movement.minBallSpeed / currentSpeed
                ballBody.velocity = CGVector(
                    dx: ballBody.velocity.dx * scaleFactor,
                    dy: ballBody.velocity.dy * scaleFactor
                )
            } else if currentSpeed > GameConfig.Movement.maxBallSpeed {
                // Cap speed to maximum to prevent tunneling
                let scaleFactor = GameConfig.Movement.maxBallSpeed / currentSpeed
                ballBody.velocity = CGVector(
                    dx: ballBody.velocity.dx * scaleFactor,
                    dy: ballBody.velocity.dy * scaleFactor
                )
            }
        }
    }
    
    func setInitialVelocity(ball: SKSpriteNode, movingUp: Bool) {
        let initialSpeed = GameConfig.Movement.initialBallSpeed
        let angle = Double.random(in: -Double.pi/6...Double.pi/6) // ±30 degrees
        
        let dx = sin(angle) * initialSpeed
        let dy = movingUp ? abs(cos(angle) * initialSpeed) : -abs(cos(angle) * initialSpeed)
        
        ball.physicsBody?.velocity = CGVector(dx: dx, dy: dy)
    }
}

// MARK: - Physics Manager
class PhysicsManager {
    static func setupBall(_ ball: SKSpriteNode) {
        let ballRadius = GameConfig.Layout.ballRadius
        ball.physicsBody = SKPhysicsBody(circleOfRadius: ballRadius)
        ball.physicsBody?.categoryBitMask = PhysicsCategory.ball
        ball.physicsBody?.contactTestBitMask = PhysicsCategory.player1Paddle | PhysicsCategory.player2Paddle | PhysicsCategory.player1Brick | PhysicsCategory.player2Brick
        ball.physicsBody?.collisionBitMask = PhysicsCategory.player1Paddle | PhysicsCategory.player2Paddle | PhysicsCategory.player1Brick | PhysicsCategory.player2Brick | PhysicsCategory.wall | PhysicsCategory.ball
        
        ball.physicsBody?.mass = GameConfig.Physics.ballMass
        ball.physicsBody?.restitution = GameConfig.Physics.restitution
        ball.physicsBody?.linearDamping = GameConfig.Physics.linearDamping
        ball.physicsBody?.angularDamping = GameConfig.Physics.angularDamping
        ball.physicsBody?.friction = GameConfig.Physics.friction
        
        // Prevent tunneling at high speeds
        ball.physicsBody?.usesPreciseCollisionDetection = true
    }
    
    static func setupPaddle(_ paddle: SKSpriteNode, isPlayer: Bool) {
        let paddleSize = GameConfig.Layout.paddleSize
        paddle.physicsBody = SKPhysicsBody(rectangleOf: paddleSize)
        paddle.physicsBody?.isDynamic = true
        paddle.physicsBody?.allowsRotation = false
        paddle.physicsBody?.affectedByGravity = false
        paddle.physicsBody?.mass = GameConfig.Physics.paddleMass
        
        paddle.physicsBody?.categoryBitMask = isPlayer ? PhysicsCategory.player1Paddle : PhysicsCategory.player2Paddle
        paddle.physicsBody?.contactTestBitMask = PhysicsCategory.ball
        paddle.physicsBody?.collisionBitMask = PhysicsCategory.ball
        paddle.physicsBody?.restitution = GameConfig.Physics.restitution
    }
    
    static func setupBrick(_ brick: SKSpriteNode, isPlayerTarget: Bool) {
        brick.physicsBody = SKPhysicsBody(rectangleOf: brick.size)
        brick.physicsBody?.isDynamic = true
        brick.physicsBody?.affectedByGravity = false
        brick.physicsBody?.mass = GameConfig.Physics.brickMass
        
        brick.physicsBody?.categoryBitMask = isPlayerTarget ? PhysicsCategory.player1Brick : PhysicsCategory.player2Brick
        brick.physicsBody?.contactTestBitMask = PhysicsCategory.ball
        brick.physicsBody?.collisionBitMask = PhysicsCategory.ball | PhysicsCategory.player1Brick | PhysicsCategory.player2Brick | PhysicsCategory.wall
        brick.physicsBody?.restitution = GameConfig.Physics.brickRestitution
    }
    
    static func setupWall(_ wall: SKSpriteNode) {
        wall.physicsBody?.isDynamic = false
        wall.physicsBody?.categoryBitMask = PhysicsCategory.wall
        wall.physicsBody?.restitution = GameConfig.Physics.restitution
    }
}

// MARK: - Game Configuration
struct GameConfig {
    // MARK: - Physics Settings
    struct Physics {
        static let ballMass: CGFloat = 200.0
        static let paddleMass: CGFloat = 1000.0
        static let brickMass: CGFloat = 5000.0
        static let restitution: CGFloat = 1.0
        static let brickRestitution: CGFloat = 0.9  // Brick-specific elasticity
        static let linearDamping: CGFloat = 0.0
        static let angularDamping: CGFloat = 0.0
        static let friction: CGFloat = 0.0
    }
    
    // MARK: - Movement Settings (Ratio-based)
    struct Movement {
        // Speed ratios relative to screen dimensions
        static let maxPaddleSpeedRatio: CGFloat = 1.152  // 115.2% of screen width per second (20% increase from 0.96)
        static let paddleAccelerationRatio: CGFloat = 11.52  // 1152% of screen width per second² (0.1s to max speed)
        static let paddleDecelerationRatio: CGFloat = 11.52  // 1152% of screen width per second² (same as acceleration)
        static let minBallSpeedRatio: CGFloat = 0.585    // 58.5% of screen width per second (10% slower)
        static let maxBallSpeedRatio: CGFloat = 1.2      // 120% of screen width per second (prevent tunneling)
        static let initialBallSpeedRatio: CGFloat = 0.585 // 58.5% of screen width per second (10% slower)
        
        // Calculated absolute values (updated by LayoutManager)
        static var maxPaddleSpeed: CGFloat = 300
        static var paddleAcceleration: CGFloat = 1200
        static var paddleDeceleration: CGFloat = 800
        static var minBallSpeed: CGFloat = 250
        static var maxBallSpeed: CGFloat = 500
        static var initialBallSpeed: CGFloat = 250
    }
    
    // MARK: - Layout Settings (Ratio-based)
    struct Layout {
        // Brick layout (relative to game area)
        static let brickWidthRatio: CGFloat = 0.138   // 13.8% of game width
        static let brickHeightRatio: CGFloat = 0.025  // 2.5% of game height
        static let brickGapRatio: CGFloat = 0.006     // 0.6% of game width
        static let brickRows: Int = 6
        static let brickCols: Int = 7
        static let edgeMarginRatio: CGFloat = 0.05    // 5% of game width
        
        // Paddle settings (relative to game area)
        static let paddleWidthRatio: CGFloat = 0.15   // 15% of game width
        static let paddleHeightRatio: CGFloat = 0.016 // 1.6% of game height
        static let paddleDistanceRatio: CGFloat = 0.04 // 4% of game height from center
        
        // Ball settings (relative to game area)
        static let ballRadiusRatio: CGFloat = 0.015   // 1.5% of game width
        
        // Calculated absolute values (updated by LayoutManager)
        static var brickSize = CGSize.zero
        static var brickGap: CGFloat = 0
        static var edgeMargin: CGFloat = 0
        static var paddleSize = CGSize.zero
        static var paddleDistanceFromCenter: CGFloat = 0
        static var ballRadius: CGFloat = 0
        static let ballOffset: CGFloat = 30
    }
    
    // MARK: - Visual Settings
    struct Visual {
        static let brickDestroyDelay: TimeInterval = 0.15
        static let brickDestroyAlpha: CGFloat = 0.5
        static let paddleCornerRadius: CGFloat = 6
    }
    
    // MARK: - Ball Split Settings
    struct BallSplit {
        static let triggerTimeSeconds: TimeInterval = 10.0  // 10 seconds after game start
        static let splitAngleOffset: CGFloat = 20.0         // Degrees offset for new ball
        static let maxBallCount: Int = 3                    // Maximum balls allowed
    }
    
    // MARK: - Brick Regeneration Settings
    struct BrickRegen {
        static let startDelayAfterSplit: TimeInterval = 10.0  // 10 seconds after ball split
        static let regenerationInterval: TimeInterval = 5.0   // Every 5 seconds
        static let maxBricksPerArea: Int = 42                 // 6 rows × 7 cols = 42 per area
    }
    
    // UI settings removed - now handled by SwiftUI with flexible layout
}

class GameScene: SKScene {
    
    // MARK: - Managers
    private var layoutManager: LayoutManager!
    private var inputManager: InputManager!
    private var paddleController: PaddleController!
    private var aiController: AIController!  // AI that controls Player2
    private var ballManager: BallManager!
    
    // MARK: - Game Objects
    private var player1Paddle: SKSpriteNode!  // Player1 paddle (top)
    private var player2Paddle: SKSpriteNode!  // Player2 paddle (bottom)
    private var ball1: SKSpriteNode!          // Free ball (no ownership)
    private var ball2: SKSpriteNode!          // Free ball (no ownership)
    private var ball3: SKSpriteNode?          // Additional ball from split
    private var player1Bricks: [SKSpriteNode] = []  // Player1's target bricks (top area)
    private var player2Bricks: [SKSpriteNode] = []  // Player2's target bricks (bottom area)
    
    // MARK: - Brick Grid Tracking
    private var player1BrickGrid: [[Bool]] = []  // Track occupied positions in Player1 area
    private var player2BrickGrid: [[Bool]] = []  // Track occupied positions in Player2 area
    
    // MARK: - Ball Split System
    private var gameStartTime: TimeInterval = 0
    private var ballSplitTriggered: Bool = false
    private var ballSplitTime: TimeInterval = 0
    
    // MARK: - Brick Regeneration System
    private var brickRegenStarted: Bool = false
    private var lastBrickRegenTime: TimeInterval = 0
    
    // MARK: - Game State Communication
    weak var gameDelegate: GameSceneDelegate?
    private var isGamePlaying: Bool = false
    
    override func didMove(to view: SKView) {
        // Initialize all managers
        layoutManager = LayoutManager(sceneSize: size)
        inputManager = InputManager()
        paddleController = PaddleController(layoutManager: layoutManager)
        aiController = AIController(layoutManager: layoutManager)
        ballManager = BallManager()
        
        setupPhysics()
        setupGameObjects()
        setupWalls()
    }
    
    // MARK: - Physics Setup
    private func setupPhysics() {
        physicsWorld.gravity = CGVector.zero
        physicsWorld.contactDelegate = self
    }
    
    // MARK: - Game Objects Setup
    private func setupGameObjects() {
        // Player1 Paddle (top)
        player1Paddle = createPaddle(isPlayer1: true)
        player1Paddle.position = layoutManager.getPlayer1PaddlePosition()
        addChild(player1Paddle)
        
        // Player2 Paddle (bottom)
        player2Paddle = createPaddle(isPlayer1: false) 
        player2Paddle.position = layoutManager.getPlayer2PaddlePosition()
        addChild(player2Paddle)
        
        // Two free balls - no ownership
        createFreeBalls()
        
        // Bricks: Player1 targets = top area, Player2 (AI) targets = bottom area
        createBricks()
    }
    
    private func createPaddle(isPlayer1: Bool) -> SKSpriteNode {
        let paddleWidth = GameConfig.Layout.paddleSize.width
        let paddleHeight = GameConfig.Layout.paddleSize.height
        let cornerRadius = GameConfig.Visual.paddleCornerRadius
        
        // Create rounded rectangle paddle
        let paddleShape = SKShapeNode(rect: CGRect(x: -paddleWidth/2, y: -paddleHeight/2, width: paddleWidth, height: paddleHeight), cornerRadius: cornerRadius)
        paddleShape.fillColor = isPlayer1 ? .cyan : .systemPink
        paddleShape.strokeColor = paddleShape.fillColor
        paddleShape.lineWidth = 0
        
        // Convert to SKSpriteNode for consistency
        let paddle = SKSpriteNode(texture: nil, size: CGSize(width: paddleWidth, height: paddleHeight))
        paddle.addChild(paddleShape)
        
        // Use PhysicsManager for physics setup  
        PhysicsManager.setupPaddle(paddle, isPlayer: isPlayer1)
        
        return paddle
    }
    
    
    private func createFreeBalls() {
        let ballPositions = layoutManager.getBallPositions()
        
        // Ball 1 (starts in Player2/AI side, will move toward Player1 area)
        ball1 = createBall()
        ball1.position = ballPositions.ball1
        ball1.name = "ball1"
        addChild(ball1)
        
        // Ball 2 (starts in Player1 side, will move toward Player2/AI area)
        ball2 = createBall()
        ball2.position = ballPositions.ball2
        ball2.name = "ball2"
        addChild(ball2)
        
        // Don't set velocity yet - wait for countdown to finish
    }
    
    private func createBall() -> SKSpriteNode {
        // Create a perfect circle instead of square
        let ballRadius = GameConfig.Layout.ballRadius
        let ball = SKShapeNode(circleOfRadius: ballRadius)
        ball.fillColor = .white
        ball.strokeColor = .white
        ball.lineWidth = 0
        
        // Convert to SKSpriteNode for consistency with existing code
        let ballSprite = SKSpriteNode(texture: nil, size: CGSize(width: ballRadius * 2, height: ballRadius * 2))
        ballSprite.addChild(ball)
        
        // Use PhysicsManager for physics setup
        PhysicsManager.setupBall(ballSprite)
        
        return ballSprite
    }
    
    
    private func createBricks() {
        // Initialize brick grids (rows x cols)
        let rows = GameConfig.Layout.brickRows
        let cols = GameConfig.Layout.brickCols
        player1BrickGrid = Array(repeating: Array(repeating: true, count: cols), count: rows)
        player2BrickGrid = Array(repeating: Array(repeating: true, count: cols), count: rows)
        
        // Player1 Target Bricks (top area - player1 needs to destroy these)
        let player1BrickPositions = layoutManager.getBrickPositions(isPlayer1Target: true)
        for position in player1BrickPositions {
            let brick = createBrick(isPlayer1Target: true)
            brick.position = position
            addChild(brick)
            player1Bricks.append(brick)
        }
        
        // Player2 Target Bricks (bottom area - player2 needs to destroy these)
        let player2BrickPositions = layoutManager.getBrickPositions(isPlayer1Target: false)
        for position in player2BrickPositions {
            let brick = createBrick(isPlayer1Target: false)
            brick.position = position
            addChild(brick)
            player2Bricks.append(brick)
        }
    }
    
    private func createBrick(isPlayer1Target: Bool) -> SKSpriteNode {
        let brickSize = GameConfig.Layout.brickSize
        let brick = SKSpriteNode(color: isPlayer1Target ? .cyan : .systemPink, size: brickSize)
        
        // Use PhysicsManager for physics setup
        PhysicsManager.setupBrick(brick, isPlayerTarget: isPlayer1Target)
        
        return brick
    }
    
    private func setupWalls() {
        let wallConfigurations = layoutManager.getWallConfigurations()
        
        for config in wallConfigurations {
            let wall = SKSpriteNode(color: .clear, size: config.size)
            wall.position = config.position
            wall.physicsBody = SKPhysicsBody(rectangleOf: config.size)
            PhysicsManager.setupWall(wall)
            addChild(wall)
        }
    }
    
    // MARK: - Game Control
    func startGame() {
        isGamePlaying = true
        gameStartTime = CACurrentMediaTime()  // Record game start time
        ballSplitTriggered = false
        ballSplitTime = 0
        brickRegenStarted = false
        lastBrickRegenTime = 0
        ballManager.setInitialVelocity(ball: ball1, movingUp: false)  // Ball 1 (Player2/AI side) moves toward Player2 bricks (down)
        ballManager.setInitialVelocity(ball: ball2, movingUp: true)   // Ball 2 (player side) moves toward player bricks (up)
    }
    
    func pauseGame() {
        isGamePlaying = false
        // Stop all ball movement
        ball1.physicsBody?.velocity = CGVector.zero
        ball2.physicsBody?.velocity = CGVector.zero
        // Stop AI movement (Player2 paddle)
        player2Paddle.physicsBody?.velocity = CGVector.zero
    }
    
    func stopGame() {
        isGamePlaying = false
        ball1.physicsBody?.velocity = CGVector.zero
        ball2.physicsBody?.velocity = CGVector.zero
        ball3?.physicsBody?.velocity = CGVector.zero
        player2Paddle.physicsBody?.velocity = CGVector.zero
        player1Paddle.physicsBody?.velocity = CGVector.zero
    }
    
    // MARK: - Ball Split System
    private func checkBallSplitCondition() {
        // Only trigger once after 10 seconds
        guard !ballSplitTriggered,
              CACurrentMediaTime() - gameStartTime >= GameConfig.BallSplit.triggerTimeSeconds,
              ball3 == nil else { return }
        
        // Get current scores from delegate
        guard let scores = getCurrentScores() else { return }
        
        // Determine leading player
        let leadingPlayer: Int
        if scores.player1 > scores.player2 {
            leadingPlayer = 1
        } else if scores.player2 > scores.player1 {
            leadingPlayer = 2
        } else {
            // Tie - no split yet, keep checking until score difference appears
            return
        }
        
        // Find balls in leading player's area
        let centerY = size.height / 2
        var ballsInLeadingArea: [SKSpriteNode] = []
        
        if leadingPlayer == 1 {
            // Player1 area is top half
            if ball1.position.y > centerY { ballsInLeadingArea.append(ball1) }
            if ball2.position.y > centerY { ballsInLeadingArea.append(ball2) }
        } else {
            // Player2 area is bottom half
            if ball1.position.y < centerY { ballsInLeadingArea.append(ball1) }
            if ball2.position.y < centerY { ballsInLeadingArea.append(ball2) }
        }
        
        // Split one ball if any found in leading area
        if let ballToSplit = ballsInLeadingArea.first {
            splitBall(ballToSplit)
            ballSplitTriggered = true
            ballSplitTime = CACurrentMediaTime()  // Record ball split time
        }
    }
    
    private func splitBall(_ originalBall: SKSpriteNode) {
        guard let originalVelocity = originalBall.physicsBody?.velocity else { return }
        
        // Create new ball (ball3)
        ball3 = createBall()
        ball3!.position = originalBall.position
        ball3!.name = "ball3"
        addChild(ball3!)
        
        // Calculate split velocities with angle offset
        let angle = atan2(originalVelocity.dy, originalVelocity.dx)
        let speed = sqrt(originalVelocity.dx * originalVelocity.dx + originalVelocity.dy * originalVelocity.dy)
        let angleOffset = GameConfig.BallSplit.splitAngleOffset * .pi / 180  // Convert to radians
        
        // Modify original ball velocity
        let newAngle1 = angle + angleOffset
        originalBall.physicsBody?.velocity = CGVector(
            dx: cos(newAngle1) * speed,
            dy: sin(newAngle1) * speed
        )
        
        // Set new ball velocity
        let newAngle2 = angle - angleOffset
        ball3!.physicsBody?.velocity = CGVector(
            dx: cos(newAngle2) * speed,
            dy: sin(newAngle2) * speed
        )
    }
    
    private func getCurrentScores() -> (player1: Int, player2: Int)? {
        // Get scores from SimpleGameManager via delegate
        // Since we don't have direct access, we'll use brick count as proxy
        let totalBricks = GameConfig.Layout.brickRows * GameConfig.Layout.brickCols
        let player1Score = (totalBricks - player1Bricks.count) * 10
        let player2Score = (totalBricks - player2Bricks.count) * 10
        return (player1: player1Score, player2: player2Score)
    }
    
    // MARK: - Brick Grid Management
    private func getBrickGridIndex(from position: CGPoint, isPlayer1Target: Bool) -> (row: Int, col: Int)? {
        let allPositions = layoutManager.getBrickPositions(isPlayer1Target: isPlayer1Target)
        
        // Find the closest grid position
        for (index, gridPos) in allPositions.enumerated() {
            if abs(gridPos.x - position.x) < 5 && abs(gridPos.y - position.y) < 5 {
                let row = index / GameConfig.Layout.brickCols
                let col = index % GameConfig.Layout.brickCols
                return (row: row, col: col)
            }
        }
        return nil
    }
    
    private func markBrickDestroyed(at position: CGPoint, isPlayer1Target: Bool) {
        guard let gridIndex = getBrickGridIndex(from: position, isPlayer1Target: isPlayer1Target) else { return }
        
        if isPlayer1Target {
            player1BrickGrid[gridIndex.row][gridIndex.col] = false
        } else {
            player2BrickGrid[gridIndex.row][gridIndex.col] = false
        }
    }
    
    // MARK: - Brick Regeneration System
    private func checkBrickRegenCondition() {
        guard ballSplitTriggered else { return }
        
        let currentTime = CACurrentMediaTime()
        
        // Start brick regeneration 10 seconds after ball split
        if !brickRegenStarted {
            if currentTime - ballSplitTime >= GameConfig.BrickRegen.startDelayAfterSplit {
                brickRegenStarted = true
                lastBrickRegenTime = currentTime
            }
            return
        }
        
        // Regenerate bricks every 5 seconds (one in each area)
        if currentTime - lastBrickRegenTime >= GameConfig.BrickRegen.regenerationInterval {
            regenerateRandomBricks()  // Generate in both areas simultaneously
            lastBrickRegenTime = currentTime
        }
    }
    
    private func regenerateRandomBricks() {
        let rows = GameConfig.Layout.brickRows
        let cols = GameConfig.Layout.brickCols
        
        // Generate one brick in Player1 area if possible
        regenerateBrickInArea(isPlayer1Target: true, rows: rows, cols: cols)
        
        // Generate one brick in Player2 area if possible
        regenerateBrickInArea(isPlayer1Target: false, rows: rows, cols: cols)
    }
    
    private func regenerateBrickInArea(isPlayer1Target: Bool, rows: Int, cols: Int) {
        let targetGrid = isPlayer1Target ? player1BrickGrid : player2BrickGrid
        
        // Find empty positions in this area
        var emptyPositions: [(row: Int, col: Int)] = []
        for row in 0..<rows {
            for col in 0..<cols {
                if !targetGrid[row][col] {
                    emptyPositions.append((row: row, col: col))
                }
            }
        }
        
        // If no empty positions, return
        guard !emptyPositions.isEmpty else { return }
        
        // Randomly select one empty position
        let randomIndex = Int.random(in: 0..<emptyPositions.count)
        let selectedGrid = emptyPositions[randomIndex]
        
        // Convert grid position to world position
        let allPositions = layoutManager.getBrickPositions(isPlayer1Target: isPlayer1Target)
        let linearIndex = selectedGrid.row * cols + selectedGrid.col
        guard linearIndex < allPositions.count else { return }
        let worldPosition = allPositions[linearIndex]
        
        // Create new brick at selected position
        let newBrick = createBrick(isPlayer1Target: isPlayer1Target)
        newBrick.position = worldPosition
        addChild(newBrick)
        
        // Mark grid position as occupied and add to array
        if isPlayer1Target {
            player1BrickGrid[selectedGrid.row][selectedGrid.col] = true
            player1Bricks.append(newBrick)
        } else {
            player2BrickGrid[selectedGrid.row][selectedGrid.col] = true
            player2Bricks.append(newBrick)
        }
    }
    
    // MARK: - Input Handling
    // MARK: - Joystick Input (New)
    func updatePaddleMovement(direction: CGFloat, intensity: CGFloat) {
        inputManager.updateAnalogInput(direction: direction, intensity: intensity)
    }
    
    func stopPaddleMovement() {
        inputManager.stopAnalogInput()
    }
    
    // MARK: - Legacy Button Input (Keep for compatibility)
    func startMovingLeft() {
        inputManager.startMovingLeft()
    }
    
    func stopMovingLeft() {
        inputManager.stopMovingLeft()
    }
    
    func startMovingRight() {
        inputManager.startMovingRight()
    }
    
    func stopMovingRight() {
        inputManager.stopMovingRight()
    }
    
    override func update(_ currentTime: TimeInterval) {
        // Always allow player1 paddle movement (even during countdown)
        let inputDirection = inputManager.getCurrentDirection()
        paddleController.updatePaddle(player1Paddle, inputDirection: inputDirection, inputManager: inputManager, isPlayer: true)
        
        // Only update Player2 (computer) and ball management when game is actually playing
        if isGamePlaying {
            // Check ball split condition
            checkBallSplitCondition()
            
            // Check brick regeneration condition
            checkBrickRegenCondition()
            
            // Create balls array for AI and ball management
            var activeBalls: [SKSpriteNode] = [ball1, ball2]
            if let ball3 = ball3 { activeBalls.append(ball3) }
            
            aiController.updateAI(paddle: player2Paddle, balls: activeBalls)  // AI controls Player2 paddle
            ballManager.maintainMinimumSpeed(balls: activeBalls)
        }
    }
    
    
}

// MARK: - Contact Delegate
extension GameScene: SKPhysicsContactDelegate {
    func didBegin(_ contact: SKPhysicsContact) {
        let contactMask = contact.bodyA.categoryBitMask | contact.bodyB.categoryBitMask
        
        // Ball hit player1 target brick (top area - cyan)
        if contactMask == PhysicsCategory.ball | PhysicsCategory.player1Brick {
            let brick = contact.bodyA.categoryBitMask == PhysicsCategory.player1Brick ? contact.bodyA.node : contact.bodyB.node
            if let brickNode = brick as? SKSpriteNode, let index = player1Bricks.firstIndex(of: brickNode) {
                player1Bricks.remove(at: index)
                
                // Mark grid position as empty
                markBrickDestroyed(at: brickNode.position, isPlayer1Target: true)
                
                // Visual feedback - fade out
                brickNode.alpha = GameConfig.Visual.brickDestroyAlpha
                
                // Delayed removal for physics interaction
                DispatchQueue.main.asyncAfter(deadline: .now() + GameConfig.Visual.brickDestroyDelay) {
                    brickNode.removeFromParent()
                }
                
                // Player1 scores when their own bricks (top area) are destroyed
                gameDelegate?.didDestroyBrick(playerScored: true)
                
                if player1Bricks.isEmpty {
                    gameDelegate?.gameDidEnd(playerWon: true) // Player1 wins when all their target bricks are destroyed
                }
            }
        }
        
        // Ball hit player2 target brick (bottom area - pink)
        if contactMask == PhysicsCategory.ball | PhysicsCategory.player2Brick {
            let brick = contact.bodyA.categoryBitMask == PhysicsCategory.player2Brick ? contact.bodyA.node : contact.bodyB.node
            if let brickNode = brick as? SKSpriteNode, let index = player2Bricks.firstIndex(of: brickNode) {
                player2Bricks.remove(at: index)
                
                // Mark grid position as empty
                markBrickDestroyed(at: brickNode.position, isPlayer1Target: false)
                
                // Visual feedback - fade out
                brickNode.alpha = GameConfig.Visual.brickDestroyAlpha
                
                // Delayed removal for physics interaction
                DispatchQueue.main.asyncAfter(deadline: .now() + GameConfig.Visual.brickDestroyDelay) {
                    brickNode.removeFromParent()
                }
                
                // Player2 scores when their own bricks (bottom area) are destroyed
                gameDelegate?.didDestroyBrick(playerScored: false)
                
                if player2Bricks.isEmpty {
                    gameDelegate?.gameDidEnd(playerWon: false) // Player2 wins when all their target bricks are destroyed
                }
            }
        }
    }
}

// MARK: - Game Scene Delegate
protocol GameSceneDelegate: AnyObject {
    func didDestroyBrick(playerScored: Bool)
    func gameDidEnd(playerWon: Bool)
}