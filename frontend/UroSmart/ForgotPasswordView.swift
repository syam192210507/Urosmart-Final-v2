import SwiftUI

struct ForgotPasswordView: View {
    @Binding var isPresented: Bool
    @State private var email = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showResetPasswordView = false
    
    @Environment(\.dismiss) private var dismiss
    
    // Responsive sizing
    private var isSmallDevice: Bool { DeviceType.current.isSmallDevice }
    private var horizontalPadding: CGFloat { ResponsiveSize.shared.horizontalPadding }
    
    var body: some View {
        NavigationStack {
            ZStack {
                // Gradient background matching app style
                LinearGradient(
                    gradient: Gradient(colors: [
                        Color(red: 0.2, green: 0.4, blue: 1.0),
                        Color(red: 0.0, green: 0.8, blue: 0.6)
                    ]),
                    startPoint: .top,
                    endPoint: .bottom
                )
                .ignoresSafeArea()
                
                ScrollView {
                    VStack {
                        Spacer(minLength: isSmallDevice ? 40 : 60)
                        
                        VStack(spacing: isSmallDevice ? 20 : 24) {
                            // Icon
                            ZStack {
                                Circle()
                                    .fill(Color(red: 0.3, green: 0.5, blue: 1.0))
                                    .frame(width: isSmallDevice ? 70 : 80, height: isSmallDevice ? 70 : 80)
                                
                                Image(systemName: "lock.rotation")
                                    .font(.system(size: isSmallDevice ? 34 : 40))
                                    .foregroundColor(.white)
                            }
                            .padding(.top, isSmallDevice ? 20 : 24)
                            
                            // Title and description
                            VStack(spacing: 8) {
                                Text("Forgot Password?")
                                    .font(.system(size: isSmallDevice ? 20 : 22, weight: .semibold))
                                    .foregroundColor(.black)
                                
                                Text("Enter your registered email address to reset your password")
                                    .font(.system(size: isSmallDevice ? 12 : 14))
                                    .foregroundColor(.gray)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 8)
                            }
                            
                            // Email field
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Email Address")
                                    .font(.system(size: isSmallDevice ? 11 : 12))
                                    .foregroundColor(.gray)
                                
                                TextField("enter your email", text: $email)
                                    .keyboardType(.emailAddress)
                                    .autocapitalization(.none)
                                    .padding(.horizontal, isSmallDevice ? 12 : 16)
                                    .padding(.vertical, isSmallDevice ? 10 : 12)
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                                    .font(.system(size: isSmallDevice ? 13 : 14))
                                    .disableKeyboardAccessory()
                            }
                            .padding(.horizontal, 8)
                            .padding(.top, isSmallDevice ? 8 : 12)
                            
                            // Error message
                            if let errorMessage = errorMessage {
                                Text(errorMessage)
                                    .font(.system(size: isSmallDevice ? 11 : 12))
                                    .foregroundColor(.red)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, 8)
                            }
                            
                            // Continue button
                            Button(action: verifyEmail) {
                                if isLoading {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Text("Continue")
                                        .font(.system(size: isSmallDevice ? 14 : 16, weight: .medium))
                                        .frame(maxWidth: .infinity)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, isSmallDevice ? 12 : 14)
                            .background(email.isEmpty || isLoading ? Color.blue.opacity(0.5) : Color.blue)
                            .foregroundColor(.white)
                            .cornerRadius(8)
                            .padding(.horizontal, 8)
                            .disabled(email.isEmpty || isLoading)
                            
                            // Back to login
                            Button(action: {
                                dismiss()
                            }) {
                                HStack(spacing: 4) {
                                    Image(systemName: "arrow.left")
                                        .font(.system(size: isSmallDevice ? 12 : 14, weight: .semibold))
                                    Text("Back to Login")
                                        .fontWeight(.semibold)
                                }
                                .font(.system(size: isSmallDevice ? 13 : 14))
                                .foregroundColor(.blue) // Changed to blue for visibility
                                .padding(.vertical, 8)
                            }
                            .padding(.bottom, isSmallDevice ? 24 : 30)
                        }
                        .background(Color.white)
                        .cornerRadius(ResponsiveSize.shared.cardCornerRadius)
                        .padding(.horizontal, horizontalPadding)
                        
                        Spacer(minLength: isSmallDevice ? 40 : 60)
                    }
                }
                .navigationDestination(isPresented: $showResetPasswordView) {
                    ResetPasswordView(email: email, isPresented: $isPresented)
                }
            }
            .navigationBarHidden(true)
        }
    }
    
    private func verifyEmail() {
        guard !email.isEmpty else { return }
        
        isLoading = true
        errorMessage = nil
        
        Task {
            do {
                try await AuthService.shared.checkEmailExists(email: email)
                
                await MainActor.run {
                    isLoading = false
                    showResetPasswordView = true
                }
            } catch {
                await MainActor.run {
                    errorMessage = error.localizedDescription
                    isLoading = false
                }
            }
        }
    }
}

struct ForgotPasswordView_Previews: PreviewProvider {
    static var previews: some View {
        ForgotPasswordView(isPresented: .constant(true))
    }
}
