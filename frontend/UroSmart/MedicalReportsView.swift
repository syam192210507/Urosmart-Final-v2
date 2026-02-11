import SwiftUI

struct MedicalReportsView: View {
    @Binding var isPresented: Bool
    @State private var searchText = ""
    @State private var selectedDate = Date()
    @State private var showingDatePicker = false
    @ObservedObject private var store = ReportStore.shared
    @ObservedObject private var syncService = ReportSyncService.shared
    @ObservedObject private var connectivity = ConnectivityMonitor.shared
    @State private var isFilteringByDate = false
    @State private var alertMessage: String?
    @State private var selectedReport: StoredReport?
    @State private var showingPreview = false
    @State private var reportToDelete: StoredReport?
    @State private var showDeleteConfirmation = false
    @State private var showClearAllConfirmation = false
    
    // Responsive sizing
    private var isSmallDevice: Bool { DeviceType.current.isSmallDevice }
    private var horizontalPadding: CGFloat { ResponsiveSize.shared.horizontalPadding }
    
    private var backgroundGradient: LinearGradient {
        LinearGradient(
            gradient: Gradient(colors: [
                Color(red: 0.25, green: 0.45, blue: 1.0),
                Color(red: 0.0, green: 0.75, blue: 0.6)
            ]),
            startPoint: .top,
            endPoint: .bottom
        )
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
                backgroundGradient
                    .ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Header
                    HStack {
                        Button(action: {
                            isPresented = false
                        }) {
                            HStack(spacing: isSmallDevice ? 6 : 8) {
                                Image(systemName: "arrow.left")
                                    .font(.system(size: isSmallDevice ? 14 : 16))
                                Text("Back to Dashboard")
                                    .font(.system(size: isSmallDevice ? 12 : 14))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, isSmallDevice ? 12 : 16)
                            .padding(.vertical, isSmallDevice ? 6 : 8)
                            .background(Color.white.opacity(0.2))
                            .cornerRadius(20)
                        }
                        
                        Spacer()
                    }
                    .padding(.horizontal, horizontalPadding)
                    .padding(.top, isSmallDevice ? 8 : 10)
                    
                    // Title with sync status
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Medical Reports")
                                .font(.system(size: isSmallDevice ? 20 : 24, weight: .bold))
                                .foregroundColor(.white)
                            
                            // Sync status indicator
                            HStack(spacing: 6) {
                                Circle()
                                    .fill(connectivity.isOnline ? Color.green : Color.gray)
                                    .frame(width: 8, height: 8)
                                
                                if syncService.isSyncing {
                                    Text("Syncing...")
                                        .font(.system(size: 12))
                                        .foregroundColor(.white.opacity(0.9))
                                    
                                    ProgressView()
                                        .scaleEffect(0.7)
                                        .tint(.white)
                                } else if connectivity.isOnline {
                                    if let lastSync = syncService.lastSyncDate {
                                        Text("Synced \(timeAgo(lastSync))")
                                            .font(.system(size: 12))
                                            .foregroundColor(.white.opacity(0.9))
                                    } else {
                                        Text("Online")
                                            .font(.system(size: 12))
                                            .foregroundColor(.white.opacity(0.9))
                                    }
                                } else {
                                    Text("Offline")
                                        .font(.system(size: 12))
                                        .foregroundColor(.white.opacity(0.9))
                                    
                                    if syncService.pendingUploads > 0 {
                                        Text("• \(syncService.pendingUploads) pending")
                                            .font(.system(size: 12))
                                            .foregroundColor(.yellow)
                                    }
                                }
                            }
                        }
                        
                        Spacer()
                        
                        // Manual sync button
                        if connectivity.isOnline && !syncService.isSyncing {
                            Button(action: {
                                Task {
                                    await syncService.syncNow()
                                }
                            }) {
                                Image(systemName: "arrow.clockwise")
                                    .font(.system(size: 16))
                                    .foregroundColor(.white)
                                    .padding(8)
                                    .background(Color.white.opacity(0.2))
                                    .clipShape(Circle())
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    .padding(.bottom, 20)
                    
                    // Main content card
                    VStack(spacing: 0) {
                        VStack(spacing: 16) {
                            // Search bar with calendar - Unified tap area
                            Button(action: {
                                showingDatePicker = true
                            }) {
                                HStack {
                                    Image(systemName: "magnifyingglass")
                                        .font(.system(size: 16))
                                        .foregroundColor(.gray)
                                    
                                    HStack {
                                        Text("Search for patient name or ID")
                                            .font(.system(size: 14))
                                            .foregroundColor(.gray)
                                        Spacer()
                                    }
                                    
                                    Image(systemName: "calendar")
                                        .font(.system(size: 18))
                                        .foregroundColor(.blue)
                                }
                                .padding(.horizontal, 16)
                                .padding(.vertical, 12)
                                .background(Color(.systemGray6))
                                .cornerRadius(8)
                            }
                            .buttonStyle(PlainButtonStyle())
                            
                            // Selected date display
                            if isFilteringByDate {
                                HStack {
                                    Text("Reports for: \(formattedDate)")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.blue)
                                    
                                    Spacer()
                                    
                                    Button("Clear Filter") {
                                        isFilteringByDate = false
                                        selectedDate = Date()
                                    }
                                    .font(.system(size: 12))
                                    .foregroundColor(.red)
                                }
                                .padding(.horizontal, 4)
                            } else {
                                HStack {
                                    Text("All Reports")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(.gray)
                                    Spacer()
                                    
                                    // Clear All History button
                                    if !store.reports.isEmpty {
                                        Button(action: {
                                            showClearAllConfirmation = true
                                        }) {
                                            HStack(spacing: 4) {
                                                Image(systemName: "trash")
                                                    .font(.system(size: 11))
                                                Text("Clear All")
                                                    .font(.system(size: 12, weight: .medium))
                                            }
                                            .foregroundColor(.red)
                                            .padding(.horizontal, 10)
                                            .padding(.vertical, 5)
                                            .background(Color.red.opacity(0.1))
                                            .cornerRadius(6)
                                        }
                                    }
                                }
                                .padding(.horizontal, 4)
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.top, 24)
                        .padding(.bottom, 20)
                        
                        // Reports section
                        VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Text("Medical Reports (\(filteredReports.count))")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(.black)
                                    Spacer()
                                }
                                .padding(.horizontal, 20)
                                
                                if filteredReports.isEmpty {
                                    VStack(spacing: 12) {
                                        Image(systemName: "doc.text")
                                            .font(.system(size: 40))
                                            .foregroundColor(.gray.opacity(0.5))
                                        
                                        Text("No reports found for selected date")
                                            .font(.system(size: 14))
                                            .foregroundColor(.gray)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 40)
                                } else {
                                    ScrollView {
                                        LazyVStack(spacing: 12) {
                                            ForEach(filteredReports) { report in
                                                ReportRowView(
                                                    report: report,
                                                    onView: {
                                                        selectedReport = report
                                                    },
                                                    onDelete: {
                                                        reportToDelete = report
                                                        showDeleteConfirmation = true
                                                    }
                                                )
                                            }
                                        }
                                        .padding(.horizontal, 16)
                                        .padding(.bottom, 20)
                                    }
                                }
                            }
                        }
                        .background(Color.white)
                        .cornerRadius(20)
                        .padding(.horizontal, 16)
                        
                        Spacer()
                    }
                }
            }
            .navigationBarHidden(true)
            .sheet(isPresented: $showingDatePicker) {
                DatePickerView(selectedDate: $selectedDate, onDateSelected: {
                    isFilteringByDate = true
                }, onShowAll: {
                    isFilteringByDate = false
                })
            }
            .alert(item: Binding(get: {
                alertMessage.map { MedicalReportAlertItem(message: $0) }
            }, set: { newValue in
                alertMessage = newValue?.message
            })) { item in
                Alert(title: Text("Error"), message: Text(item.message), dismissButton: .default(Text("OK")))
            }
            .alert("Delete Report", isPresented: $showDeleteConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Delete Locally Only", role: .destructive) {
                    if let report = reportToDelete {
                        deleteReportLocally(report)
                    }
                }
                if connectivity.isOnline {
                    Button("Delete Everywhere", role: .destructive) {
                        if let report = reportToDelete {
                            deleteReportEverywhere(report)
                        }
                    }
                }
            } message: {
                if connectivity.isOnline {
                    Text("Delete locally only (will re-sync from server) or delete from server permanently?")
                } else {
                    Text("You're offline. This will delete the report locally only. It will re-sync from the server when you're online.")
                }
            }
            .alert("Clear All History", isPresented: $showClearAllConfirmation) {
                Button("Cancel", role: .cancel) { }
                Button("Clear All", role: .destructive) {
                    clearAllReports()
                }
            } message: {
                Text("This will delete all \(store.reports.count) reports locally. This action cannot be undone.")
            }
            .fullScreenCover(item: $selectedReport) { report in
                ReportPreviewView(
                    report: report,
                    isPresented: Binding(
                        get: { selectedReport != nil },
                        set: { if !$0 { selectedReport = nil } }
                    ),
                    onHome: {
                        selectedReport = nil
                    }
                )
            }
            .onAppear {
                store.load()
                Task {
                    await syncService.fetchReports()
                }
            }
        }
    
    private var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        return formatter.string(from: selectedDate)
    }
    
    private var filteredReports: [StoredReport] {
        let calendar = Calendar.current
        
        // Start with all reports
        var result = store.reports
        
        // Filter by date if enabled
        if isFilteringByDate {
            result = result.filter { report in
                calendar.isDate(report.date, inSameDayAs: selectedDate)
            }
        }
        
        // Filter by search text
        if !searchText.isEmpty {
            result = result.filter { report in
                report.caseNumber.localizedCaseInsensitiveContains(searchText)
            }
        }
        
        return result
    }
    
    private func timeAgo(_ date: Date) -> String {
        let seconds = Date().timeIntervalSince(date)
        
        if seconds < 60 {
            return "just now"
        } else if seconds < 3600 {
            let minutes = Int(seconds / 60)
            return "\(minutes)m ago"
        } else if seconds < 86400 {
            let hours = Int(seconds / 3600)
            return "\(hours)h ago"
        } else {
            let days = Int(seconds / 86400)
            return "\(days)d ago"
        }
    }
    
    // MARK: - Delete Methods
    
    private func deleteReportLocally(_ report: StoredReport) {
        ReportStore.shared.delete(reportId: report.id)
        reportToDelete = nil
    }
    
    private func deleteReportEverywhere(_ report: StoredReport) {
        // 1. Delete locally immediately so it disappears from UI
        ReportStore.shared.delete(reportId: report.id)
        reportToDelete = nil
        
        // 2. Queue for server deletion (handles offline/retry)
        syncService.queueDeletion(reportId: report.id)
        
        // 3. Show confirmation toast/message if needed (optional)
        if !connectivity.isOnline {
            alertMessage = "Deleted locally. Will delete from server when online."
        }
    }
    
    private func clearAllReports() {
        // Delete all reports locally
        for report in store.reports {
            ReportStore.shared.delete(reportId: report.id)
        }
    }
}

private struct MedicalReportAlertItem: Identifiable {
    let id = UUID()
    let message: String
}

// Report row component
struct ReportRowView: View {
    let report: StoredReport
    let onView: () -> Void
    let onDelete: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(report.caseNumber)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.black)
                
                // Show detected objects
                let detectedObjects = [
                    report.analysis.yeast.present ? "Yeast" : nil,
                    report.analysis.triplePhosphate.present ? "Triple Phosphate" : nil,
                    report.analysis.calciumOxalate.present ? "Calcium Oxalate" : nil,
                    report.analysis.squamousCells.present ? "Squamous Cells" : nil,
                    report.analysis.uricAcid.present ? "Uric Acid" : nil
                ].compactMap { $0 }
                
                if detectedObjects.isEmpty {
                    Text("No objects detected")
                        .font(.system(size: 12))
                        .foregroundColor(.green)
                } else {
                    Text("Detected: \(detectedObjects.joined(separator: ", "))")
                        .font(.system(size: 12))
                        .foregroundColor(.red)
                        .lineLimit(2)
                }
            }
            
            Spacer()
            
            // Action buttons
            HStack(spacing: 8) {
                // View button
                Button(action: onView) {
                    Image(systemName: "eye")
                        .font(.system(size: 16))
                        .foregroundColor(.blue)
                        .frame(width: 32, height: 32)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(6)
                }
                
                // PDF download/share button
                if FileManager.default.fileExists(atPath: report.pdfURL.path) {
                    ShareLink(item: report.pdfURL) {
                        Image(systemName: "arrow.down.circle")
                            .font(.system(size: 16))
                            .foregroundColor(.green)
                            .frame(width: 32, height: 32)
                            .background(Color.green.opacity(0.1))
                            .cornerRadius(6)
                    }
                }
                
                // Delete button
                Button(action: onDelete) {
                    Image(systemName: "trash")
                        .font(.system(size: 16))
                        .foregroundColor(.red)
                        .frame(width: 32, height: 32)
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(6)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive) {
                onDelete()
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
    }
}


// Date picker modal
struct DatePickerView: View {
    @Binding var selectedDate: Date
    @Environment(\.dismiss) private var dismiss
    let onDateSelected: () -> Void
    let onShowAll: () -> Void
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                DatePicker(
                    "Select Date",
                    selection: $selectedDate,
                    displayedComponents: [.date]
                )
                .datePickerStyle(GraphicalDatePickerStyle())
                .padding()
                
                Button(action: {
                    onShowAll()
                    dismiss()
                }) {
                    HStack {
                        Image(systemName: "list.bullet")
                        Text("Show All Reports")
                    }
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
                }
                .padding(.horizontal)
                
                Spacer()
            }
            .navigationTitle("Select Date")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        onDateSelected()
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
    }
}

struct MedicalReportsView_Previews: PreviewProvider {
    static var previews: some View {
        MedicalReportsView(isPresented: .constant(true))
    }
}
