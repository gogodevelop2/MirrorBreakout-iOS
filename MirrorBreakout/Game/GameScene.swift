import SpriteKit
import SwiftUI

class GameScene: SKScene {
    
    // MARK: - Game Objects
    private var playerPaddle: SKSpriteNode!  // Player paddle (bottom)
    private var aiPaddle: SKSpriteNode!      // AI paddle (top)
    private var ball1: SKSpriteNode!         // Free ball (no ownership)
    private var ball2: SKSpriteNode!         // Free ball (no ownership)
    private var playerBricks: [SKSpriteNode] = []  // Player's target bricks (top area)
    private var aiBricks: [SKSpriteNode] = []      // AI's target bricks (bottom area)
    
    // MARK: - Game State Communication
    weak var gameDelegate: GameSceneDelegate?
    private var isGamePlaying: Bool = false
    
    // MARK: - Input State
    private var isMovingLeft = false
    private var isMovingRight = false
    
    // MARK: - Paddle Movement Physics
    private let maxPaddleSpeed: CGFloat = 300 // maximum points per second
    private let paddleAcceleration: CGFloat = 1200 // points per second squared
    private let paddleDeceleration: CGFloat = 800 // points per second squared (friction/drag)
    private var currentPaddleVelocity: CGFloat = 0 // current velocity
    
    // MARK: - Physics Categories
    struct PhysicsCategory {
        static let ball: UInt32 = 1
        static let playerPaddle: UInt32 = 2
        static let aiPaddle: UInt32 = 4
        static let playerBrick: UInt32 = 8
        static let aiBrick: UInt32 = 16
        static let wall: UInt32 = 32
    }
    
    override func didMove(to view: SKView) {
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
        // Mirror Breakout Layout: Player targets top bricks, AI targets bottom bricks
        let centerY = size.height / 2
        let paddleDistanceFromCenter: CGFloat = 20
        
        // Player Paddle (top - in player area with player bricks)
        playerPaddle = createPaddle(isPlayer: true)
        playerPaddle.position = CGPoint(x: size.width / 2, y: centerY + paddleDistanceFromCenter)
        addChild(playerPaddle)
        
        // AI Paddle (bottom - in AI area with AI bricks)
        aiPaddle = createPaddle(isPlayer: false) 
        aiPaddle.position = CGPoint(x: size.width / 2, y: centerY - paddleDistanceFromCenter)
        addChild(aiPaddle)
        
        // Two free balls - no ownership
        createFreeBalls(centerY: centerY)
        
        // Bricks: Player targets = top area, AI targets = bottom area
        createBricks()
    }
    
    private func createPaddle(isPlayer: Bool) -> SKSpriteNode {
        // 80% width reduction: 80 * 0.8 = 64
        let paddleWidth: CGFloat = 64
        let paddleHeight: CGFloat = 12
        let cornerRadius: CGFloat = 6  // Half of height for rounded ends
        
        // Create rounded rectangle paddle
        let paddleShape = SKShapeNode(rect: CGRect(x: -paddleWidth/2, y: -paddleHeight/2, width: paddleWidth, height: paddleHeight), cornerRadius: cornerRadius)
        paddleShape.fillColor = isPlayer ? .cyan : .systemPink
        paddleShape.strokeColor = paddleShape.fillColor
        paddleShape.lineWidth = 0
        
        // Convert to SKSpriteNode for consistency
        let paddle = SKSpriteNode(texture: nil, size: CGSize(width: paddleWidth, height: paddleHeight))
        paddle.addChild(paddleShape)
        
        // Physics Body with rounded shape - use multiple circles for better rounded physics
        let physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: paddleWidth - cornerRadius, height: paddleHeight))
        
        // Add rounded ends with small circles
        let leftCircle = SKPhysicsBody(circleOfRadius: paddleHeight/2, center: CGPoint(x: -paddleWidth/2 + cornerRadius/2, y: 0))
        let rightCircle = SKPhysicsBody(circleOfRadius: paddleHeight/2, center: CGPoint(x: paddleWidth/2 - cornerRadius/2, y: 0))
        
        paddle.physicsBody = SKPhysicsBody(bodies: [physicsBody, leftCircle, rightCircle])
        paddle.physicsBody?.isDynamic = true
        
        // Control settings for stable paddle behavior
        paddle.physicsBody?.allowsRotation = false      // Prevent rotation
        paddle.physicsBody?.affectedByGravity = false   // Ignore gravity
        paddle.physicsBody?.mass = 1000.0              // Heavy mass to resist collision impact
        
        paddle.physicsBody?.categoryBitMask = isPlayer ? PhysicsCategory.playerPaddle : PhysicsCategory.aiPaddle
        paddle.physicsBody?.contactTestBitMask = PhysicsCategory.ball
        paddle.physicsBody?.collisionBitMask = 0  // Disable automatic collision - use custom physics
        paddle.physicsBody?.restitution = 1.0
        
        return paddle
    }
    
    private func createFreeBalls(centerY: CGFloat) {
        // Calculate positions between paddles and bricks for better gameplay
        let paddleDistanceFromCenter: CGFloat = 20
        let edgeMargin: CGFloat = 30
        let brickRows = 6
        let brickHeight: CGFloat = 18
        let brickGap: CGFloat = 3
        let brickAreaHeight = CGFloat(brickRows) * brickHeight + CGFloat(brickRows - 1) * brickGap
        
        // Calculate brick boundaries
        let playerBrickBottomY = size.height - edgeMargin - brickAreaHeight
        let aiBrickTopY = edgeMargin + brickAreaHeight
        
        // Calculate paddle positions
        let playerPaddleY = centerY + paddleDistanceFromCenter
        let aiPaddleY = centerY - paddleDistanceFromCenter
        
        // Position balls between bricks and paddles for optimal gameplay
        let playerSideBallY = (playerBrickBottomY + playerPaddleY) / 2  // Between player bricks and player paddle
        let aiSideBallY = (aiBrickTopY + aiPaddleY) / 2  // Between AI bricks and AI paddle
        
        // Ball 1 (starts in AI side, will move toward player area)
        ball1 = createBall()
        ball1.position = CGPoint(x: size.width / 2 - 40, y: aiSideBallY)
        ball1.name = "ball1"
        addChild(ball1)
        
        // Ball 2 (starts in player side, will move toward AI area)
        ball2 = createBall()
        ball2.position = CGPoint(x: size.width / 2 + 40, y: playerSideBallY)
        ball2.name = "ball2"
        addChild(ball2)
        
        // Don't set velocity yet - wait for countdown to finish
    }
    
    private func createBall() -> SKSpriteNode {
        // Create a perfect circle instead of square
        let ballRadius: CGFloat = 8
        let ball = SKShapeNode(circleOfRadius: ballRadius)
        ball.fillColor = .white
        ball.strokeColor = .white
        ball.lineWidth = 0
        
        // Convert to SKSpriteNode for consistency with existing code
        let ballSprite = SKSpriteNode(texture: nil, size: CGSize(width: ballRadius * 2, height: ballRadius * 2))
        ballSprite.addChild(ball)
        
        ballSprite.physicsBody = SKPhysicsBody(circleOfRadius: ballRadius)
        ballSprite.physicsBody?.categoryBitMask = PhysicsCategory.ball
        ballSprite.physicsBody?.contactTestBitMask = PhysicsCategory.playerPaddle | PhysicsCategory.aiPaddle | PhysicsCategory.playerBrick | PhysicsCategory.aiBrick
        ballSprite.physicsBody?.collisionBitMask = PhysicsCategory.playerBrick | PhysicsCategory.aiBrick | PhysicsCategory.wall  // No paddle collision - use custom physics
        
        // Explicit mass setting for consistent physics calculations
        ballSprite.physicsBody?.mass = 200.0  // 패들(1000.0)과 5:1 비율
        
        ballSprite.physicsBody?.restitution = 1.0
        ballSprite.physicsBody?.linearDamping = 0.0
        ballSprite.physicsBody?.angularDamping = 0.0
        ballSprite.physicsBody?.friction = 0.0
        
        return ballSprite
    }
    
    private func setInitialBallVelocity(ball: SKSpriteNode, movingUp: Bool) {
        let initialSpeed: CGFloat = 250
        let angle = Double.random(in: -Double.pi/6...Double.pi/6) // ±30 degrees
        
        let dx = sin(angle) * initialSpeed
        let dy = movingUp ? abs(cos(angle) * initialSpeed) : -abs(cos(angle) * initialSpeed)
        
        ball.physicsBody?.velocity = CGVector(dx: dx, dy: dy)
    }
    
    private func createBricks() {
        // Mirror Breakout brick layout
        let brickSize = CGSize(width: 55, height: 18)
        let gap: CGFloat = 3
        let rows = 6
        let cols = 7
        let edgeMargin: CGFloat = 30
        
        let totalWidth = CGFloat(cols) * brickSize.width + CGFloat(cols - 1) * gap
        let startX = (size.width - totalWidth) / 2
        
        // Player Target Bricks (top area - player needs to destroy these)
        let brickAreaHeight = CGFloat(rows) * brickSize.height + CGFloat(rows - 1) * gap
        let playerTargetStartY = size.height - edgeMargin - brickAreaHeight
        for row in 0..<rows {
            for col in 0..<cols {
                let brick = createBrick(isPlayerTarget: true)
                brick.position = CGPoint(
                    x: startX + CGFloat(col) * (brickSize.width + gap) + brickSize.width / 2,
                    y: playerTargetStartY + CGFloat(row) * (brickSize.height + gap)
                )
                addChild(brick)
                playerBricks.append(brick)
            }
        }
        
        // AI Target Bricks (bottom area - AI needs to destroy these)
        let aiTargetStartY = edgeMargin
        for row in 0..<rows {
            for col in 0..<cols {
                let brick = createBrick(isPlayerTarget: false)
                brick.position = CGPoint(
                    x: startX + CGFloat(col) * (brickSize.width + gap) + brickSize.width / 2,
                    y: aiTargetStartY + CGFloat(row) * (brickSize.height + gap)
                )
                addChild(brick)
                aiBricks.append(brick)
            }
        }
    }
    
    private func createBrick(isPlayerTarget: Bool) -> SKSpriteNode {
        let brick = SKSpriteNode(color: isPlayerTarget ? .cyan : .systemPink, size: CGSize(width: 55, height: 18))
        brick.physicsBody = SKPhysicsBody(rectangleOf: brick.size)
        brick.physicsBody?.isDynamic = false
        brick.physicsBody?.categoryBitMask = isPlayerTarget ? PhysicsCategory.playerBrick : PhysicsCategory.aiBrick
        brick.physicsBody?.contactTestBitMask = PhysicsCategory.ball
        brick.physicsBody?.restitution = 1.0
        
        return brick
    }
    
    private func setupWalls() {
        // Left Wall
        let leftWall = SKSpriteNode(color: .clear, size: CGSize(width: 1, height: size.height))
        leftWall.position = CGPoint(x: 0, y: size.height / 2)
        leftWall.physicsBody = SKPhysicsBody(rectangleOf: leftWall.size)
        leftWall.physicsBody?.isDynamic = false
        leftWall.physicsBody?.categoryBitMask = PhysicsCategory.wall
        leftWall.physicsBody?.restitution = 1.0
        addChild(leftWall)
        
        // Right Wall
        let rightWall = SKSpriteNode(color: .clear, size: CGSize(width: 1, height: size.height))
        rightWall.position = CGPoint(x: size.width, y: size.height / 2)
        rightWall.physicsBody = SKPhysicsBody(rectangleOf: rightWall.size)
        rightWall.physicsBody?.isDynamic = false
        rightWall.physicsBody?.categoryBitMask = PhysicsCategory.wall
        rightWall.physicsBody?.restitution = 1.0
        addChild(rightWall)
        
        // Top Wall
        let topWall = SKSpriteNode(color: .clear, size: CGSize(width: size.width, height: 1))
        topWall.position = CGPoint(x: size.width / 2, y: size.height)
        topWall.physicsBody = SKPhysicsBody(rectangleOf: topWall.size)
        topWall.physicsBody?.isDynamic = false
        topWall.physicsBody?.categoryBitMask = PhysicsCategory.wall
        topWall.physicsBody?.restitution = 1.0
        addChild(topWall)
        
        // Bottom Wall
        let bottomWall = SKSpriteNode(color: .clear, size: CGSize(width: size.width, height: 1))
        bottomWall.position = CGPoint(x: size.width / 2, y: 0)
        bottomWall.physicsBody = SKPhysicsBody(rectangleOf: bottomWall.size)
        bottomWall.physicsBody?.isDynamic = false
        bottomWall.physicsBody?.categoryBitMask = PhysicsCategory.wall
        bottomWall.physicsBody?.restitution = 1.0
        addChild(bottomWall)
    }
    
    // MARK: - Game Control
    func startGame() {
        isGamePlaying = true
        setInitialBallVelocity(ball: ball1, movingUp: false)  // Ball 1 (AI side) moves toward AI bricks (down)
        setInitialBallVelocity(ball: ball2, movingUp: true)   // Ball 2 (player side) moves toward player bricks (up)
    }
    
    func pauseGame() {
        isGamePlaying = false
        // Stop all ball movement
        ball1.physicsBody?.velocity = CGVector.zero
        ball2.physicsBody?.velocity = CGVector.zero
        // Stop AI movement
        aiPaddle.physicsBody?.velocity = CGVector.zero
    }
    
    func stopGame() {
        isGamePlaying = false
        ball1.physicsBody?.velocity = CGVector.zero
        ball2.physicsBody?.velocity = CGVector.zero
        aiPaddle.physicsBody?.velocity = CGVector.zero
        playerPaddle.physicsBody?.velocity = CGVector.zero
        currentPaddleVelocity = 0  // Reset paddle acceleration state
    }
    
    // MARK: - Input Handling
    func startMovingLeft() {
        isMovingLeft = true
    }
    
    func stopMovingLeft() {
        isMovingLeft = false
    }
    
    func startMovingRight() {
        isMovingRight = true
    }
    
    func stopMovingRight() {
        isMovingRight = false
    }
    
    override func update(_ currentTime: TimeInterval) {
        // Always allow player paddle movement (even during countdown)
        updatePaddleMovement()
        
        // Only update AI when game is actually playing
        if isGamePlaying {
            updateAI()
        }
    }
    
    private func updatePaddleMovement() {
        guard let paddleBody = playerPaddle.physicsBody else { return }
        
        // Calculate target velocity based on input
        var targetVelocity: CGFloat = 0
        if isMovingLeft && isMovingRight {
            // Both pressed: no movement (or last pressed wins)
            targetVelocity = 0
        } else if isMovingLeft {
            targetVelocity = -maxPaddleSpeed
        } else if isMovingRight {
            targetVelocity = maxPaddleSpeed
        } else {
            // No input: decelerate to stop
            targetVelocity = 0
        }
        
        // Apply acceleration/deceleration physics
        let deltaTime: CGFloat = 1.0 / 60.0  // Assuming 60 FPS
        
        if targetVelocity == 0 {
            // Decelerate to stop
            if currentPaddleVelocity > 0 {
                currentPaddleVelocity = max(0, currentPaddleVelocity - paddleDeceleration * deltaTime)
            } else if currentPaddleVelocity < 0 {
                currentPaddleVelocity = min(0, currentPaddleVelocity + paddleDeceleration * deltaTime)
            }
        } else {
            // Accelerate toward target velocity
            let velocityDifference = targetVelocity - currentPaddleVelocity
            let accelerationStep = paddleAcceleration * deltaTime
            
            if abs(velocityDifference) <= accelerationStep {
                // Close enough to target velocity
                currentPaddleVelocity = targetVelocity
            } else {
                // Accelerate toward target
                let direction: CGFloat = velocityDifference > 0 ? 1 : -1
                currentPaddleVelocity += direction * accelerationStep
            }
        }
        
        // Apply the calculated velocity
        paddleBody.velocity = CGVector(dx: currentPaddleVelocity, dy: 0)
        
        // Ensure paddle stays at correct Y position (prevent any Y-axis drift)
        let targetY = size.height / 2 + 20  // Player paddle Y position
        if abs(playerPaddle.position.y - targetY) > 1.0 {
            playerPaddle.position.y = targetY
            paddleBody.velocity.dy = 0
        }
        
        // Constrain paddle to screen bounds and stop velocity when hitting walls
        let halfWidth = playerPaddle.size.width / 2
        if playerPaddle.position.x < halfWidth {
            playerPaddle.position.x = halfWidth
            currentPaddleVelocity = max(0, currentPaddleVelocity) // Only allow rightward movement
            paddleBody.velocity.dx = currentPaddleVelocity
        } else if playerPaddle.position.x > size.width - halfWidth {
            playerPaddle.position.x = size.width - halfWidth
            currentPaddleVelocity = min(0, currentPaddleVelocity) // Only allow leftward movement
            paddleBody.velocity.dx = currentPaddleVelocity
        }
    }
    
    private func updateAI() {
        let centerY = size.height / 2
        guard let aiBody = aiPaddle.physicsBody else { return }
        
        // AI Configuration - tuned for balanced gameplay
        let baseAISpeed: CGFloat = 180           // Slightly faster than before
        let reactionDistance: CGFloat = 40       // Tighter reaction zone
        let predictionFactor: CGFloat = 0.3      // How much to predict ahead
        let imperfectionFactor: CGFloat = 15     // Random offset for human-like errors
        
        var targetBall: SKSpriteNode?
        var targetPriority: CGFloat = 0
        
        // Enhanced ball selection logic with priority system
        [ball1, ball2].forEach { ball in
            guard ball.position.y < centerY else { return } // Only balls in AI area
            
            guard let ballVelocity = ball.physicsBody?.velocity else { return }
            
            // Calculate priority based on proximity and threat level
            let distance = abs(ball.position.x - aiPaddle.position.x)
            let approachingSpeed = ballVelocity.dy < 0 ? abs(ballVelocity.dy) : 0 // Moving toward AI paddle
            let urgency = max(0, 400 - distance) + approachingSpeed * 0.5
            
            if urgency > targetPriority {
                targetPriority = urgency
                targetBall = ball
            }
        }
        
        if let ball = targetBall, let ballVelocity = ball.physicsBody?.velocity {
            let aiX = aiPaddle.position.x
            
            // Predictive targeting - anticipate where ball will be
            let predictedX = ball.position.x + (ballVelocity.dx * predictionFactor)
            
            // Add slight imperfection for balanced gameplay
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
            // No balls in AI area - return to center position slowly
            let centerX = size.width / 2
            let returnDistance = centerX - aiPaddle.position.x
            
            if abs(returnDistance) > 20 {
                let returnSpeed = baseAISpeed * 0.4 // Slower return to center
                let direction: CGFloat = returnDistance > 0 ? 1 : -1
                aiBody.velocity = CGVector(dx: direction * returnSpeed, dy: 0)
            } else {
                aiBody.velocity = CGVector(dx: 0, dy: 0)
            }
        }
        
        // Ensure AI paddle stays at correct Y position
        let targetY = size.height / 2 - 20  // AI paddle Y position
        if abs(aiPaddle.position.y - targetY) > 1.0 {
            aiPaddle.position.y = targetY
            aiBody.velocity.dy = 0
        }
        
        // Constrain AI paddle to screen bounds
        let halfWidth = aiPaddle.size.width / 2
        if aiPaddle.position.x < halfWidth {
            aiPaddle.position.x = halfWidth
            aiBody.velocity.dx = 0
        } else if aiPaddle.position.x > size.width - halfWidth {
            aiPaddle.position.x = size.width - halfWidth
            aiBody.velocity.dx = 0
        }
    }
    
    // MARK: - Custom Ball-Paddle Physics
    private func handleBallPaddleCollision(contact: SKPhysicsContact, isPlayerPaddle: Bool) {
        // Identify ball and paddle from contact
        let ball: SKSpriteNode
        let paddle: SKSpriteNode
        
        if contact.bodyA.categoryBitMask == PhysicsCategory.ball {
            ball = contact.bodyA.node as! SKSpriteNode
            paddle = contact.bodyB.node as! SKSpriteNode
        } else {
            ball = contact.bodyB.node as! SKSpriteNode
            paddle = contact.bodyA.node as! SKSpriteNode
        }
        
        guard let ballBody = ball.physicsBody, let paddleBody = paddle.physicsBody else { return }
        
        // Calculate collision point relative to paddle center
        let paddleCenter = paddle.position
        let ballCenter = ball.position
        let relativeContactX = ballCenter.x - paddleCenter.x
        let paddleHalfWidth = paddle.size.width / 2
        
        // Normalize contact point (-1.0 to 1.0, where 0 is center)
        let normalizedContact = max(-1.0, min(1.0, relativeContactX / paddleHalfWidth))
        
        // Breakout-style physics: angle based on contact position
        let maxAngle: CGFloat = .pi / 3  // 60 degrees max
        let bounceAngle = normalizedContact * maxAngle
        
        // Determine base speed (maintain energy, add paddle momentum)
        let currentSpeed = sqrt(ballBody.velocity.dx * ballBody.velocity.dx + ballBody.velocity.dy * ballBody.velocity.dy)
        let baseSpeed = max(250.0, currentSpeed) // Minimum speed to keep game alive
        
        // Add paddle momentum effect
        let paddleVelocity = isPlayerPaddle ? currentPaddleVelocity : paddleBody.velocity.dx
        let momentumBonus = paddleVelocity * 0.3 // 30% of paddle velocity transfers to ball
        let finalSpeed = baseSpeed + abs(momentumBonus) * 0.5 // Speed boost from paddle movement
        
        // Calculate new velocity
        let newVelocityX = sin(bounceAngle) * finalSpeed + momentumBonus
        let newVelocityY = abs(cos(bounceAngle)) * finalSpeed * (isPlayerPaddle ? 1 : -1) // Direction depends on paddle
        
        // Override SpriteKit's automatic collision response
        ballBody.velocity = CGVector(dx: newVelocityX, dy: newVelocityY)
    }
    
}

// MARK: - Contact Delegate
extension GameScene: SKPhysicsContactDelegate {
    func didBegin(_ contact: SKPhysicsContact) {
        let contactMask = contact.bodyA.categoryBitMask | contact.bodyB.categoryBitMask
        
        // Ball hit player target brick (top area - cyan)
        if contactMask == PhysicsCategory.ball | PhysicsCategory.playerBrick {
            let brick = contact.bodyA.categoryBitMask == PhysicsCategory.playerBrick ? contact.bodyA.node : contact.bodyB.node
            if let brickNode = brick as? SKSpriteNode, let index = playerBricks.firstIndex(of: brickNode) {
                playerBricks.remove(at: index)
                brickNode.removeFromParent()
                
                // Player scores when their own bricks (top area) are destroyed
                gameDelegate?.didDestroyBrick(playerScored: true)
                
                if playerBricks.isEmpty {
                    gameDelegate?.gameDidEnd(playerWon: true) // Player wins when all their target bricks are destroyed
                }
            }
        }
        
        // Ball hit player paddle - custom physics
        if contactMask == PhysicsCategory.ball | PhysicsCategory.playerPaddle {
            handleBallPaddleCollision(contact: contact, isPlayerPaddle: true)
        }
        
        // Ball hit AI paddle - custom physics
        if contactMask == PhysicsCategory.ball | PhysicsCategory.aiPaddle {
            handleBallPaddleCollision(contact: contact, isPlayerPaddle: false)
        }
        
        // Ball hit AI target brick (bottom area - pink)
        if contactMask == PhysicsCategory.ball | PhysicsCategory.aiBrick {
            let brick = contact.bodyA.categoryBitMask == PhysicsCategory.aiBrick ? contact.bodyA.node : contact.bodyB.node
            if let brickNode = brick as? SKSpriteNode, let index = aiBricks.firstIndex(of: brickNode) {
                aiBricks.remove(at: index)
                brickNode.removeFromParent()
                
                // AI scores when their own bricks (bottom area) are destroyed
                gameDelegate?.didDestroyBrick(playerScored: false)
                
                if aiBricks.isEmpty {
                    gameDelegate?.gameDidEnd(playerWon: false) // AI wins when all their target bricks are destroyed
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