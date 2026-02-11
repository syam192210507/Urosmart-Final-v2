import SwiftUI

struct FeedbackView: View {
    let caseNumber: String
    @Binding var isPresented: Bool
    var onComplete: () -> Void
    
    @State private var scanClarityRating: Int = 0
    @State private var scanAccuracyRating: Int = 0
    @State private var easeOfUseRating: Int = 0
    @State private var overallSatisfactionRating: Int = 0
    @State private var comments: String = ""
    @State private var isSubmitting = false
    
    @Environment(\.dismiss) private var dismiss
    
    // Responsive sizing
    private var isSmallDevice: Bool { DeviceType.current.isSmallDevice }
    private var horizontalPadding: CGFloat { ResponsiveSize.shared.horizontalPadding }
    
    var body: some View {
        ZStack {
            // Gradient background matching app style
            LinearGradient(
                gradient: Gradient(colors: [
                    Color(red: 0.25, green: 0.45, blue: 1.0),
                    Color(red: 0.0, green: 0.75, blue: 0.6)
                ]),
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 0) {
                    // MARK: - Header
                    HStack {
                        Button(action: skipFeedback) {
                            HStack(spacing: isSmallDevice ? 6 : 8) {
                                Image(systemName: "xmark")
                                    .font(.system(size: isSmallDevice ? 14 : 16))
                                Text("Skip")
                                    .font(.system(size: isSmallDevice ? 12 : 14))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, isSmallDevice ? 12 : 16)
                            .padding(.vertical, isSmallDevice ? 6 : 8)
                            .background(Color.white.opacity(0.2))
                            .cornerRadius(20)
                        }
                        
                        Spacer()
                        
                        Text("Feedback")
                            .font(.system(size: isSmallDevice ? 16 : 18, weight: .semibold))
                            .foregroundColor(.white)
                        
                        Spacer()
                        
                        // Placeholder for symmetry
                        Color.clear.frame(width: isSmallDevice ? 70 : 80)
                    }
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, isSmallDevice ? 8 : 10)
                    .padding(.bottom, isSmallDevice ? 8 : 10)
                    
                    // MARK: - Main Card
                    VStack(spacing: 0) {
                        VStack(spacing: isSmallDevice ? 16 : 20) {
                            // Icon and description
                            VStack(spacing: 12) {
                                Image(systemName: "star.bubble")
                                    .font(.system(size: isSmallDevice ? 44 : 50))
                                    .foregroundColor(.blue)
                                    .padding(.top, isSmallDevice ? 16 : 20)
                                
                                Text("How was your experience?")
                                    .font(.system(size: isSmallDevice ? 18 : 20, weight: .semibold))
                                    .foregroundColor(.black)
                                
                                Text("Your feedback helps us improve UroSmart")
                                    .font(.system(size: isSmallDevice ? 12 : 13))
                                    .foregroundColor(.gray)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal, isSmallDevice ? 16 : 20)
                            }
                            
                            Divider()
                                .padding(.horizontal, horizontalPadding)
                            
                            // MARK: - Rating Questions
                            VStack(spacing: isSmallDevice ? 20 : 24) {
                                // Question 1: Scan Clarity
                                RatingQuestion(
                                    title: "How clear was the scan image?",
                                    rating: $scanClarityRating
                                )
                                
                                // Question 2: Scan Accuracy
                                RatingQuestion(
                                    title: "Was the scan analysis accurate?",
                                    rating: $scanAccuracyRating
                                )
                                
                                // Question 3: Ease of Use
                                RatingQuestion(
                                    title: "How easy was it to submit a scan?",
                                    rating: $easeOfUseRating
                                )
                                
                                // Question 4: Overall Satisfaction
                                RatingQuestion(
                                    title: "How satisfied are you with the app overall?",
                                    rating: $overallSatisfactionRating
                                )
                            }
                            .padding(.horizontal, horizontalPadding)
                            
                            // MARK: - Comments Section
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Any additional comments or suggestions?")
                                    .font(.system(size: isSmallDevice ? 12 : 14, weight: .medium))
                                    .foregroundColor(.black)
                                
                                Text("Optional")
                                    .font(.system(size: 10))
                                    .foregroundColor(.gray)
                                
                                TextEditor(text: $comments)
                                    .frame(height: isSmallDevice ? 80 : 100)
                                    .padding(8)
                                    .background(Color(.systemGray6))
                                    .cornerRadius(8)
                                    .font(.system(size: isSmallDevice ? 13 : 14))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                    )
                            }
                            .padding(.horizontal, horizontalPadding)
                            .padding(.top, isSmallDevice ? 4 : 8)
                            
                            // MARK: - Submit Button
                            Button(action: submitFeedback) {
                                if isSubmitting {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                } else {
                                    Text("Submit Feedback")
                                        .font(.system(size: isSmallDevice ? 14 : 16, weight: .medium))
                                        .frame(maxWidth: .infinity)
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, isSmallDevice ? 12 : 14)
                            .background(canSubmit ? Color.blue : Color.blue.opacity(0.5))
                            .foregroundColor(.white)
                            .cornerRadius(8)
                            .padding(.horizontal, horizontalPadding)
                            .padding(.top, isSmallDevice ? 8 : 12)
                            .disabled(!canSubmit || isSubmitting)
                            
                            // Skip link
                            Button(action: skipFeedback) {
                                Text("Skip for now")
                                    .font(.system(size: isSmallDevice ? 12 : 13))
                                    .foregroundColor(.gray)
                                    .underline()
                            }
                            .padding(.bottom, isSmallDevice ? 20 : 24)
                        }
                    }
                    .background(Color.white)
                    .cornerRadius(ResponsiveSize.shared.cardCornerRadius)
                    .padding(.horizontal, isSmallDevice ? 12 : 16)
                    .padding(.top, isSmallDevice ? 8 : 12)
                    
                    Spacer(minLength: 20)
                }
            }
        }
        .navigationBarHidden(true)
    }
    
    // MARK: - Helpers
    private var canSubmit: Bool {
        scanClarityRating > 0 &&
        scanAccuracyRating > 0 &&
        easeOfUseRating > 0 &&
        overallSatisfactionRating > 0
    }
    
    private func submitFeedback() {
        isSubmitting = true
        
        let feedback = Feedback(
            caseNumber: caseNumber,
            scanClarityRating: scanClarityRating,
            scanAccuracyRating: scanAccuracyRating,
            easeOfUseRating: easeOfUseRating,
            overallSatisfactionRating: overallSatisfactionRating,
            comments: comments.isEmpty ? nil : comments
        )
        
        // Save feedback
        FeedbackStore.shared.add(feedback: feedback)
        
        // Small delay for better UX
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            isSubmitting = false
            isPresented = false
            onComplete()
        }
    }
    
    private func skipFeedback() {
        isPresented = false
        onComplete()
    }
}

// MARK: - Rating Question Component
struct RatingQuestion: View {
    let title: String
    @Binding var rating: Int
    
    private var isSmallDevice: Bool { DeviceType.current.isSmallDevice }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: isSmallDevice ? 13 : 14, weight: .medium))
                .foregroundColor(.black)
            
            HStack(spacing: isSmallDevice ? 8 : 12) {
                ForEach(1...5, id: \.self) { star in
                    Button(action: {
                        rating = star
                    }) {
                        Image(systemName: star <= rating ? "star.fill" : "star")
                            .font(.system(size: isSmallDevice ? 24 : 28))
                            .foregroundColor(star <= rating ? .yellow : .gray.opacity(0.3))
                    }
                }
            }
        }
    }
}

struct FeedbackView_Previews: PreviewProvider {
    static var previews: some View {
        FeedbackView(
            caseNumber: "TEST-001",
            isPresented: .constant(true),
            onComplete: {}
        )
    }
}
