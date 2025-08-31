import SwiftUI

struct GameOverView: View {
    let player1Won: Bool
    let onRestart: () -> Void
    let onMainMenu: () -> Void
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Result Message
            VStack(spacing: 20) {
                Text(player1Won ? "승리!" : "패배!")
                    .font(.system(size: 60, weight: .bold))
                    .foregroundColor(player1Won ? .green : .red)
                
                Text(player1Won ? "플레이어 1 승리" : "플레이어 2 승리")
                    .font(.system(size: 24))
                    .foregroundColor(.white)
            }
            
            Spacer()
            
            // Buttons
            VStack(spacing: 20) {
                Button(action: onRestart) {
                    Text("다시 하기")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 40)
                        .padding(.vertical, 15)
                        .background(
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color.blue)
                        )
                }
                
                Button(action: onMainMenu) {
                    Text("메인 메뉴")
                        .font(.system(size: 18))
                        .foregroundColor(.gray)
                        .padding(.horizontal, 30)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.gray, lineWidth: 1)
                        )
                }
            }
            
            Spacer()
        }
        .padding()
    }
}

#Preview {
    Group {
        // Player Win Preview
        ZStack {
            Color.black.ignoresSafeArea()
            GameOverView(player1Won: true, onRestart: {}, onMainMenu: {})
        }
        
        // Player2 Win Preview
        ZStack {
            Color.black.ignoresSafeArea()
            GameOverView(player1Won: false, onRestart: {}, onMainMenu: {})
        }
    }
}