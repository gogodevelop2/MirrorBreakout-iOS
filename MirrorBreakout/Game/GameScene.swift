import SpriteKit
import SwiftUI

class GameScene: SKScene {
    
    // MARK: - Game Objects
    private var playerPaddle: SKSpriteNode!
    private var aiPaddle: SKSpriteNode!
    private var gameBall: SKSpriteNode!
    private var playerBricks: [SKSpriteNode] = []
    private var aiBricks: [SKSpriteNode] = []
    
    // MARK: - Game State Communication
    weak var gameDelegate: GameSceneDelegate?
    
    // MARK: - Input State
    private var isMovingLeft = false
    private var isMovingRight = false
    private let paddleSpeed: CGFloat = 300 // points per second
    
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
        // Mirror Breakout Layout: Player at bottom, AI at top
        let centerY = size.height / 2
        let paddleDistanceFromCenter: CGFloat = 20
        
        // Player Paddle (bottom area, near center line)
        playerPaddle = createPaddle(isPlayer: true)
        playerPaddle.position = CGPoint(x: size.width / 2, y: centerY - paddleDistanceFromCenter)
        addChild(playerPaddle)
        
        // AI Paddle (top area, near center line)
        aiPaddle = createPaddle(isPlayer: false) 
        aiPaddle.position = CGPoint(x: size.width / 2, y: centerY + paddleDistanceFromCenter)
        addChild(aiPaddle)
        
        // Single ball for now (will add second ball in step 2)
        gameBall = createBall()
        gameBall.position = CGPoint(x: size.width / 2, y: centerY)
        addChild(gameBall)
        
        // Bricks (will implement proper mirror layout in step 3)
        createBricks()
    }
    
    private func createPaddle(isPlayer: Bool) -> SKSpriteNode {
        let paddle = SKSpriteNode(color: isPlayer ? .cyan : .magenta, size: CGSize(width: 80, height: 12))
        
        // Physics Body
        paddle.physicsBody = SKPhysicsBody(rectangleOf: paddle.size)
        paddle.physicsBody?.isDynamic = false
        paddle.physicsBody?.categoryBitMask = isPlayer ? PhysicsCategory.playerPaddle : PhysicsCategory.aiPaddle
        paddle.physicsBody?.contactTestBitMask = PhysicsCategory.ball
        paddle.physicsBody?.restitution = 1.0
        
        return paddle
    }
    
    private func createBall() -> SKSpriteNode {
        let ball = SKSpriteNode(color: .white, size: CGSize(width: 16, height: 16))
        ball.physicsBody = SKPhysicsBody(circleOfRadius: 8)
        ball.physicsBody?.categoryBitMask = PhysicsCategory.ball
        ball.physicsBody?.contactTestBitMask = PhysicsCategory.playerPaddle | PhysicsCategory.aiPaddle | PhysicsCategory.playerBrick | PhysicsCategory.aiBrick
        ball.physicsBody?.collisionBitMask = PhysicsCategory.playerPaddle | PhysicsCategory.aiPaddle | PhysicsCategory.playerBrick | PhysicsCategory.aiBrick | PhysicsCategory.wall
        ball.physicsBody?.restitution = 1.0
        ball.physicsBody?.linearDamping = 0.0
        ball.physicsBody?.angularDamping = 0.0
        ball.physicsBody?.friction = 0.0
        
        // Initial velocity
        let initialSpeed: CGFloat = 250
        let angle = Double.random(in: -Double.pi/6...Double.pi/6) // ±30 degrees
        ball.physicsBody?.velocity = CGVector(
            dx: sin(angle) * initialSpeed,
            dy: -cos(angle) * initialSpeed
        )
        
        return ball
    }
    
    private func createBricks() {
        // Simplified brick layout for Step 1 testing
        let brickSize = CGSize(width: 55, height: 18)
        let gap: CGFloat = 3
        let rows = 6
        let cols = 7
        let edgeMargin: CGFloat = 30
        
        let totalWidth = CGFloat(cols) * brickSize.width + CGFloat(cols - 1) * gap
        let startX = (size.width - totalWidth) / 2
        
        // Player Bricks (bottom area - blue)
        let playerStartY = edgeMargin
        for row in 0..<rows {
            for col in 0..<cols {
                let brick = createBrick(isPlayerBrick: true)
                brick.position = CGPoint(
                    x: startX + CGFloat(col) * (brickSize.width + gap) + brickSize.width / 2,
                    y: playerStartY + CGFloat(row) * (brickSize.height + gap)
                )
                addChild(brick)
                playerBricks.append(brick)
            }
        }
        
        // AI Bricks (top area - pink, mirrored)
        let brickAreaHeight = CGFloat(rows) * brickSize.height + CGFloat(rows - 1) * gap
        let aiStartY = size.height - edgeMargin - brickAreaHeight
        for row in 0..<rows {
            for col in 0..<cols {
                let brick = createBrick(isPlayerBrick: false)
                brick.position = CGPoint(
                    x: startX + CGFloat(col) * (brickSize.width + gap) + brickSize.width / 2,
                    y: aiStartY + CGFloat(row) * (brickSize.height + gap)
                )
                addChild(brick)
                aiBricks.append(brick)
            }
        }
    }
    
    private func createBrick(isPlayerBrick: Bool) -> SKSpriteNode {
        let brick = SKSpriteNode(color: isPlayerBrick ? .cyan : .systemPink, size: CGSize(width: 55, height: 18))
        brick.physicsBody = SKPhysicsBody(rectangleOf: brick.size)
        brick.physicsBody?.isDynamic = false
        brick.physicsBody?.categoryBitMask = isPlayerBrick ? PhysicsCategory.playerBrick : PhysicsCategory.aiBrick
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
        updatePaddleMovement()
        updateAI()
        checkBallBounds()
    }
    
    private func updatePaddleMovement() {
        guard let paddleBody = playerPaddle.physicsBody else { return }
        
        var velocity: CGFloat = 0
        if isMovingLeft {
            velocity -= paddleSpeed
        }
        if isMovingRight {
            velocity += paddleSpeed
        }
        
        paddleBody.velocity = CGVector(dx: velocity, dy: 0)
        
        // Constrain paddle to screen bounds
        let halfWidth = playerPaddle.size.width / 2
        if playerPaddle.position.x < halfWidth {
            playerPaddle.position.x = halfWidth
            paddleBody.velocity = CGVector.zero
        } else if playerPaddle.position.x > size.width - halfWidth {
            playerPaddle.position.x = size.width - halfWidth
            paddleBody.velocity = CGVector.zero
        }
    }
    
    private func updateAI() {
        // Simple AI: follow ball
        let aiSpeed: CGFloat = 150
        let distanceToFollow: CGFloat = 50
        
        guard let aiBody = aiPaddle.physicsBody else { return }
        
        let ballX = gameBall.position.x
        let aiX = aiPaddle.position.x
        let distance = ballX - aiX
        
        if abs(distance) > distanceToFollow {
            let direction = distance > 0 ? 1 : -1
            aiBody.velocity = CGVector(dx: CGFloat(direction) * aiSpeed, dy: 0)
        } else {
            aiBody.velocity = CGVector(dx: 0, dy: 0)
        }
        
        // Constrain AI paddle to screen bounds
        let halfWidth = aiPaddle.size.width / 2
        if aiPaddle.position.x < halfWidth {
            aiPaddle.position.x = halfWidth
            aiBody.velocity = CGVector.zero
        } else if aiPaddle.position.x > size.width - halfWidth {
            aiPaddle.position.x = size.width - halfWidth
            aiBody.velocity = CGVector.zero
        }
    }
    
    private func checkBallBounds() {
        let ballY = gameBall.position.y
        
        // Ball went out of bounds - reset to center
        if ballY < -50 || ballY > size.height + 50 {
            resetBall()
        }
    }
    
    private func resetBall() {
        gameBall.position = CGPoint(x: size.width / 2, y: size.height / 2)
        
        let initialSpeed: CGFloat = 250
        let angle = Double.random(in: -Double.pi/6...Double.pi/6)
        gameBall.physicsBody?.velocity = CGVector(
            dx: sin(angle) * initialSpeed,
            dy: -cos(angle) * initialSpeed
        )
    }
}

// MARK: - Contact Delegate
extension GameScene: SKPhysicsContactDelegate {
    func didBegin(_ contact: SKPhysicsContact) {
        let contactMask = contact.bodyA.categoryBitMask | contact.bodyB.categoryBitMask
        
        // Ball hit player brick
        if contactMask == PhysicsCategory.ball | PhysicsCategory.playerBrick {
            let brick = contact.bodyA.categoryBitMask == PhysicsCategory.playerBrick ? contact.bodyA.node : contact.bodyB.node
            if let brickNode = brick as? SKSpriteNode, let index = playerBricks.firstIndex(of: brickNode) {
                playerBricks.remove(at: index)
                brickNode.removeFromParent()
                gameDelegate?.didDestroyBrick(isPlayerBrick: true)
                
                if playerBricks.isEmpty {
                    gameDelegate?.gameDidEnd(playerWon: false)
                }
            }
        }
        
        // Ball hit AI brick
        if contactMask == PhysicsCategory.ball | PhysicsCategory.aiBrick {
            let brick = contact.bodyA.categoryBitMask == PhysicsCategory.aiBrick ? contact.bodyA.node : contact.bodyB.node
            if let brickNode = brick as? SKSpriteNode, let index = aiBricks.firstIndex(of: brickNode) {
                aiBricks.remove(at: index)
                brickNode.removeFromParent()
                gameDelegate?.didDestroyBrick(isPlayerBrick: false)
                
                if aiBricks.isEmpty {
                    gameDelegate?.gameDidEnd(playerWon: true)
                }
            }
        }
    }
}

// MARK: - Game Scene Delegate
protocol GameSceneDelegate: AnyObject {
    func didDestroyBrick(isPlayerBrick: Bool)
    func gameDidEnd(playerWon: Bool)
}