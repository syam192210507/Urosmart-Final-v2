import SwiftUI

struct ResetPasswordView: View {
    let email: String
    @Binding var isPresented: Bool
    
    @State private var newPassword = ""
    @State private var confirmPassword = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var successMessage: String?
    
    @Environment(\.dismiss) private var dismiss
    
    // Responsive sizing
    private var isSmallDevice: Bool { DeviceType.current.isSmallDevice }
    private var horizontalPadding: CGFloat { ResponsiveSize.shared.horizontalPadding }
    
    var body: some View {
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
                            
                            Image(systemName: "lock.shield")
                                .font(.system(size: isSmallDevice ? 34 : 40))
                                .foregroundColor(.white)
                        }
                        .padding(.top, isSmallDevice ? 20 : 24)
                        
                        // Title and description
                        VStack(spacing: 8) {
                            Text("Create New Password")
                                .font(.system(size: isSmallDevice ? 20 : 22, weight: .semibold))
                                .foregroundColor(.black)
                            
                            Text("Enter a strong password to protect your account")
                                .font(.system(size: isSmallDevice ? 12 : 14))
                                .foregroundColor(.gray)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 8)
                        }
                        
                        // Password fields
                        VStack(spacing: isSmallDevice ? 12 : 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("New Password")
                                    .font(.system(size: isSmallDevice ? 11 : 12))
                                    .foregroundColor(.gray)
                                
                                SecureField("enter new password", text: $newPassword)
                                    .padding(.horizontal, isSmallDevice ? 12 : 16)
                                    .padding(.vertical, isSmallDevice ? 10 : 12)
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                                    .font(.system(size: isSmallDevice ? 13 : 14))
                                    .disableKeyboardAccessory()
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Confirm Password")
                                    .font(.system(size: isSmallDevice ? 11 : 12))
                                    .foregroundColor(.gray)
                                
                                SecureField("confirm new password", text: $confirmPassword)
                                    .padding(.horizontal, isSmallDevice ? 12 : 16)
                                    .padding(.vertical, isSmallDevice ? 10 : 12)
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                                    .font(.system(size: isSmallDevice ? 13 : 14))
                                    .disableKeyboardAccessory()
                            }
                        }
                        .padding(.horizontal, 8)
                        .padding(.top, isSmallDevice ? 8 : 12)
                        
                        // Error / Success message
                        if let errorMessage = errorMessage {
                            Text(errorMessage)
                                .font(.system(size: isSmallDevice ? 11 : 12))
                                .foregroundColor(.red)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 8)
                        }
                        
                        if let successMessage = successMessage {
                            HStack(spacing: 6) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(.green)
                                Text(successMessage)
                                    .font(.system(size: isSmallDevice ? 11 : 12))
                                    .foregroundColor(.green)
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color.green.opacity(0.1))
                            .cornerRadius(8)
                        }
                        
                        // Reset button
                        Button(action: resetPassword) {
                            if isLoading {
                                ProgressView()
                                    .progressViewStyle(CircularProgressViewStyle(tint: .white))
                            } else {
                                Text("Reset Password")
                                    .font(.system(size: isSmallDevice ? 14 : 16, weight: .medium))
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, isSmallDevice ? 12 : 14)
                        .background(newPassword.isEmpty || confirmPassword.isEmpty || isLoading ? Color.blue.opacity(0.5) : Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(8)
                        .padding(.horizontal, 8)
                        .disabled(newPassword.isEmpty || confirmPassword.isEmpty || isLoading)
                        
                        // Password requirements (optional)
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Password must be at least 6 characters")
                                .font(.system(size: 10))
                                .foregroundColor(.gray)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 8)
                        .padding(.bottom, isSmallDevice ? 24 : 30)
                    }
                    .background(Color.white)
                    .cornerRadius(ResponsiveSize.shared.cardCornerRadius)
                    .padding(.horizontal, horizontalPadding)
                    
                    Spacer(minLength: isSmallDevice ? 40 : 60)
                }
            }
        }
        .navigationBarTitle("New Password", displayMode: .inline)
        .navigationBarHidden(false)
    }
    
    private func resetPassword() {
        guard newPassword == confirmPassword else {
            errorMessage = "Passwords do not match"
            return
        }
        
        guard newPassword.count >= 6 else {
            errorMessage = "Password must be at least 6 characters"
            return
        }
        
        isLoading = true
        errorMessage = nil
        successMessage = nil
        
        Task {
            do {
                try await AuthService.shared.resetPasswordWithEmail(email: email, newPassword: newPassword)
                
                await MainActor.run {
                    successMessage = "Password reset successfully!"
                    isLoading = false
                    
                    // Dismiss after delay to return to login
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        isPresented = false
                    }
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

struct ResetPasswordView_Previews: PreviewProvider {
    static var previews: some View {
        ResetPasswordView(email: "user@example.com", isPresented: .constant(true))
    }
}
