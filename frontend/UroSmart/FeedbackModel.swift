import Foundation

// MARK: - Feedback Model
struct Feedback: Codable, Identifiable {
    let id: String
    let userId: Int?
    let caseNumber: String
    let scanClarityRating: Int
    let scanAccuracyRating: Int
    let easeOfUseRating: Int
    let overallSatisfactionRating: Int
    let comments: String?
    let timestamp: Date
    let synced: Bool
    
    init(
        id: String = UUID().uuidString,
        userId: Int? = nil,
        caseNumber: String,
        scanClarityRating: Int,
        scanAccuracyRating: Int,
        easeOfUseRating: Int,
        overallSatisfactionRating: Int,
        comments: String?,
        timestamp: Date = Date(),
        synced: Bool = false
    ) {
        self.id = id
        self.userId = userId
        self.caseNumber = caseNumber
        self.scanClarityRating = scanClarityRating
        self.scanAccuracyRating = scanAccuracyRating
        self.easeOfUseRating = easeOfUseRating
        self.overallSatisfactionRating = overallSatisfactionRating
        self.comments = comments
        self.timestamp = timestamp
        self.synced = synced
    }
}

// MARK: - Feedback Store
class FeedbackStore: ObservableObject {
    static let shared = FeedbackStore()
    
    @Published var feedbacks: [Feedback] = []
    
    private let feedbacksFile: URL
    
    private init() {
        let documentsDirectory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let feedbackDirectory = documentsDirectory.appendingPathComponent("UroSmartFeedback")
        
        // Create directory if needed
        if !FileManager.default.fileExists(atPath: feedbackDirectory.path) {
            try? FileManager.default.createDirectory(at: feedbackDirectory, withIntermediateDirectories: true)
        }
        
        feedbacksFile = feedbackDirectory.appendingPathComponent("feedbacks.json")
        load()
    }
    
    // MARK: - Persistence
    func load() {
        guard FileManager.default.fileExists(atPath: feedbacksFile.path) else {
            feedbacks = []
            return
        }
        
        do {
            let data = try Data(contentsOf: feedbacksFile)
            feedbacks = try JSONDecoder().decode([Feedback].self, from: data)
            print("✅ Loaded \(feedbacks.count) feedbacks from disk")
        } catch {
            print("⚠️ Failed to load feedbacks: \(error)")
            feedbacks = []
        }
    }
    
    func save() {
        do {
            let encoder = JSONEncoder()
            encoder.dateEncodingStrategy = .iso8601
            let data = try encoder.encode(feedbacks)
            try data.write(to: feedbacksFile)
            print("✅ Saved \(feedbacks.count) feedbacks to disk")
        } catch {
            print("❌ Failed to save feedbacks: \(error)")
        }
    }
    
    // MARK: - CRUD Operations
    func add(feedback: Feedback) {
        feedbacks.append(feedback)
        save()
        
        // Queue for sync
        Task {
            await FeedbackService.shared.submitFeedback(feedback)
        }
    }
    
    func markSynced(feedbackId: String) {
        if let index = feedbacks.firstIndex(where: { $0.id == feedbackId }) {
            let updated = feedbacks[index]
            // Create new instance with synced = true
            let synced = Feedback(
                id: updated.id,
                userId: updated.userId,
                caseNumber: updated.caseNumber,
                scanClarityRating: updated.scanClarityRating,
                scanAccuracyRating: updated.scanAccuracyRating,
                easeOfUseRating: updated.easeOfUseRating,
                overallSatisfactionRating: updated.overallSatisfactionRating,
                comments: updated.comments,
                timestamp: updated.timestamp,
                synced: true
            )
            feedbacks[index] = synced
            save()
        }
    }
    
    var unsyncedFeedbacks: [Feedback] {
        feedbacks.filter { !$0.synced }
    }
    
    // MARK: - Helper Check
    func hasFeedback(for userId: Int) -> Bool {
        return feedbacks.contains { $0.userId == userId }
    }
}
