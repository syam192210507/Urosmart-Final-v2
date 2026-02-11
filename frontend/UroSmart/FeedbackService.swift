import Foundation

class FeedbackService: ObservableObject {
    static let shared = FeedbackService()
    
    @Published var isSyncing = false
    
    private init() {}
    
    // MARK: - Submit Feedback to Backend
    func submitFeedback(_ feedback: Feedback) async {
        await MainActor.run {
            isSyncing = true
        }
        
        defer {
            Task { @MainActor in
                isSyncing = false
            }
        }
        
        // Check if online
        guard ConnectivityMonitor.shared.isOnline else {
            print("📴 Offline - feedback will sync later")
            return
        }
        
        do {
            let endpoint = "\(AppConfig.apiBaseURL)/feedback/submit.php"
            
            guard let url = URL(string: endpoint) else {
                throw NSError(domain: "FeedbackService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid URL"])
            }
            
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            
            // Add auth token if available
            if let token = KeychainHelper.shared.get(forKey: KeychainHelper.Key.accessToken) {
                request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
            }
            
            // Prepare request body
            let body: [String: Any] = [
                "case_number": feedback.caseNumber,
                "scan_clarity_rating": feedback.scanClarityRating,
                "scan_accuracy_rating": feedback.scanAccuracyRating,
                "ease_of_use_rating": feedback.easeOfUseRating,
                "overall_satisfaction_rating": feedback.overallSatisfactionRating,
                "comments": feedback.comments ?? ""
            ]
            
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
            
            let (data, response) = try await URLSession.shared.data(for: request)
            
            guard let httpResponse = response as? HTTPURLResponse else {
                throw NSError(domain: "FeedbackService", code: -1, userInfo: [NSLocalizedDescriptionKey: "Invalid response"])
            }
            
            if httpResponse.statusCode == 200 || httpResponse.statusCode == 201 {
                print("✅ Feedback submitted successfully")
                
                // Mark as synced
                await MainActor.run {
                    FeedbackStore.shared.markSynced(feedbackId: feedback.id)
                }
            } else {
                let errorMsg = String(data: data, encoding: .utf8) ?? "Unknown error"
                print("❌ Feedback submission failed: \(httpResponse.statusCode) - \(errorMsg)")
            }
            
        } catch {
            print("❌ Failed to submit feedback: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Sync All Unsynced Feedback
    func syncPendingFeedback() async {
        let unsynced = FeedbackStore.shared.unsyncedFeedbacks
        
        guard !unsynced.isEmpty else {
            print("✅ No pending feedback to sync")
            return
        }
        
        print("🔄 Syncing \(unsynced.count) pending feedback(s)...")
        
        for feedback in unsynced {
            await submitFeedback(feedback)
        }
    }
}
