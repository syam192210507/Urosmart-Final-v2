import Foundation
import Combine

/// Syncs medical reports to backend when online
class ReportSyncService: ObservableObject {
    static let shared = ReportSyncService()
    
    @Published var isSyncing: Bool = false
    @Published var lastSyncDate: Date? = nil
    @Published var pendingUploads: Int = 0
    
    private let connectivity = ConnectivityMonitor.shared
    private let network = NetworkService.shared
    private let queueKey = "pending_reports_queue"
    
    private init() {
        // Load pending count
        pendingUploads = getPendingReports().count
    }
    
    // MARK: - Queue Management
    
    func queueReport(_ report: StoredReport) {
        var queue = getPendingReports()
        queue.append(report)
        savePendingReports(queue)
        
        let newCount = queue.count
        DispatchQueue.main.async {
            self.pendingUploads = newCount
        }
        
        print("📋 Queued report for sync: \(report.id)")
        
        // Try immediate sync if online
        if connectivity.isOnline {
            Task {
                await syncNow()
            }
        }
    }
    
    func syncNow() async {
        guard connectivity.isOnline else {
            print("📴 Offline - skipping sync")
            return
        }
        
        await MainActor.run {
            self.isSyncing = true
        }
        
        // 1. Upload pending reports
        var queue = getPendingReports()
        var syncedReports: [String] = []
        
        print("🔄 Syncing \(queue.count) pending reports...")
        
        for report in queue {
            do {
                let backendId = try await network.uploadReport(report)
                syncedReports.append(report.id)
                
                // Update local report ID to match backend ID
                await MainActor.run {
                    ReportStore.shared.updateReportId(oldId: report.id, newId: backendId)
                }
                
                print("✅ Synced report: \(report.id) -> \(backendId)")
            } catch let error as URLError where error.code == .cannotConnectToHost {
                print("⚠️ Server unreachable. Will retry later.")
            } catch {
                print("❌ Failed to sync report \(report.id): \(error)")
            }
        }
        
        // Remove successfully synced reports from queue
        if !syncedReports.isEmpty {
            queue.removeAll { syncedReports.contains($0.id) }
            savePendingReports(queue)
            
            let remainingCount = queue.count
            await MainActor.run {
                self.pendingUploads = remainingCount
            }
            
            print("✅ Synced \(syncedReports.count) reports")
        }
        
        // 1.5 Process pending deletions
        var deletionQueue = getPendingDeletions()
        var syncedDeletions: [String] = []
        
        if !deletionQueue.isEmpty {
            print("🗑️ Syncing \(deletionQueue.count) pending deletions...")
            for id in deletionQueue {
                do {
                    try await network.deleteReport(reportId: id)
                    syncedDeletions.append(id)
                    print("✅ Synced deletion: \(id)")
                } catch {
                    // Check if it's already gone (404)
                    if let netError = error as? NetworkError,
                       case .serverError(let msg) = netError,
                       msg.lowercased().contains("not found") {
                        syncedDeletions.append(id)
                    } else {
                        print("❌ Failed to sync deletion \(id): \(error)")
                    }
                }
            }
            
            if !syncedDeletions.isEmpty {
                deletionQueue.removeAll { syncedDeletions.contains($0) }
                savePendingDeletions(deletionQueue)
                print("✅ Removed \(syncedDeletions.count) deletions from queue")
            }
        }
        
        // 2. Fetch remote reports
        await fetchReports()
        
        await MainActor.run {
            self.lastSyncDate = Date()
            self.isSyncing = false
        }
    }
    
    func fetchReports() async {
        do {
            print("📥 Fetching remote reports...")
            var reports = try await network.fetchReports()
            
            // Filter out pending deletions
            let pendingDeletions = getPendingDeletions()
            if !pendingDeletions.isEmpty {
                print("Skipping \(pendingDeletions.count) pending deletions from fetch results")
                reports.removeAll { pendingDeletions.contains($0.id) }
            }
            
            let fetchedReports = reports
            await MainActor.run {
                ReportStore.shared.merge(newReports: fetchedReports)
            }
            print("✅ Fetched \(reports.count) reports")
        } catch {
            print("❌ Failed to fetch reports: \(error)")
        }
    }
    
    // MARK: - Helpers
    
    private func getPendingReports() -> [StoredReport] {
        guard let data = UserDefaults.standard.data(forKey: queueKey),
              let reports = try? JSONDecoder().decode([StoredReport].self, from: data) else {
            return []
        }
        return reports
    }
    
    private func savePendingReports(_ reports: [StoredReport]) {
        if let data = try? JSONEncoder().encode(reports) {
            UserDefaults.standard.set(data, forKey: queueKey)
        }
    }
    
    // MARK: - Deletion Queue
    
    private let deletionQueueKey = "pending_deletions_queue"
    
    func queueDeletion(reportId: String) {
        var queue = getPendingDeletions()
        if !queue.contains(reportId) {
            queue.append(reportId)
            savePendingDeletions(queue)
            print("🗑️ Queued deletion for report: \(reportId)")
        }
        
        // Try immediate sync if online
        if connectivity.isOnline {
            Task {
                await syncNow()
            }
        }
    }
    
    private func getPendingDeletions() -> [String] {
        return UserDefaults.standard.stringArray(forKey: deletionQueueKey) ?? []
    }
    
    private func savePendingDeletions(_ ids: [String]) {
        UserDefaults.standard.set(ids, forKey: deletionQueueKey)
    }
    
    func isPendingDeletion(reportId: String) -> Bool {
        return getPendingDeletions().contains(reportId)
    }
}
