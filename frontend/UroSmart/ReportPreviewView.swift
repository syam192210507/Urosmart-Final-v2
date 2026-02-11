import SwiftUI
import PDFKit

struct ReportPreviewView: View {
    let report: StoredReport
    @Binding var isPresented: Bool
    var onHome: () -> Void = {}
    
    @State private var isDownloading = false
    @State private var alertMessage: String?
    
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
    
    @ViewBuilder
    private var imageSection: some View {
        if let imageURL = report.imageURL {
            if FileManager.default.fileExists(atPath: imageURL.path),
               let imageData = try? Data(contentsOf: imageURL),
               let uiImage = UIImage(data: imageData) {
                ZStack {
                    Image(uiImage: uiImage)
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .cornerRadius(8)
                    
                    // Bounding Box Overlay
                    BoundingBoxOverlay(analysis: report.analysis, imageSize: uiImage.size)
                }
                .frame(height: 200)
                .cornerRadius(8)
                .padding(.bottom, 8)
            } else {
                // Placeholder when image cannot be loaded
                VStack(spacing: 12) {
                    Image(systemName: "photo")
                        .font(.system(size: 40))
                        .foregroundColor(.gray.opacity(0.5))
                    Text("Analysis image not available")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                    Text(imageURL.lastPathComponent)
                        .font(.system(size: 10))
                        .foregroundColor(.gray.opacity(0.7))
                }
                .frame(height: 200)
                .frame(maxWidth: .infinity)
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .padding(.bottom, 8)
            }
        } else {
            // Placeholder when image URL is nil
            VStack(spacing: 12) {
                Image(systemName: "photo")
                    .font(.system(size: 40))
                    .foregroundColor(.gray.opacity(0.5))
                Text("No image associated with report")
                    .font(.system(size: 12))
                    .foregroundColor(.gray)
            }
            .frame(height: 200)
            .frame(maxWidth: .infinity)
            .background(Color(.systemGray6))
            .cornerRadius(8)
            .padding(.bottom, 8)
        }
    }
    
    var body: some View {
        ZStack {
            backgroundGradient
                .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Button(action: {
                        onHome()
                        isPresented = false
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "xmark")
                                .font(.system(size: 14))
                            Text("Close")
                                .font(.system(size: 14))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(Color.white.opacity(0.2))
                        .cornerRadius(20)
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                .padding(.bottom, 10)
                
                // Main content card
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Success icon
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 60))
                                .foregroundColor(.green)
                                .padding(.top, 20)
                            
                            Text("Report Successfully Generated!")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundColor(.black)
                            
                            // Report details card
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Image(systemName: "doc.text.fill")
                                        .foregroundColor(.blue)
                                    Text("Report Details")
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                Divider()
                                
                                // Image with Bounding Boxes
                                imageSection
                                
                                // Case number
                                HStack {
                                    Text("Case No:")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                    Spacer()
                                    Text(report.caseNumber)
                                        .font(.system(size: 14, weight: .medium))
                                }
                                
                                // Date
                                HStack {
                                    Text("Date:")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                    Spacer()
                                    Text(report.date, style: .date)
                                        .font(.system(size: 14, weight: .medium))
                                }
                                
                                // Detection status
                                HStack {
                                    Text("Status:")
                                        .font(.system(size: 14))
                                        .foregroundColor(.gray)
                                    Spacer()
                                    Text(report.analysis.present ? "Objects Detected" : "No Objects Detected")
                                        .font(.system(size: 14, weight: .medium))
                                        .foregroundColor(report.analysis.present ? .green : .orange)
                                }
                            }
                            .padding(16)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            
                            // Detection Results
                            VStack(alignment: .leading, spacing: 16) {
                                HStack {
                                    Image(systemName: "scope")
                                        .foregroundColor(.blue)
                                    Text("Detection Results")
                                        .font(.system(size: 16, weight: .semibold))
                                    Spacer()
                                }
                                
                                Divider()
                                
                                DetectionRow(
                                    name: "Yeast",
                                    detection: report.analysis.yeast,
                                    icon: "circle.fill",
                                    color: .orange
                                )
                                
                                DetectionRow(
                                    name: "Triple Phosphate",
                                    detection: report.analysis.triplePhosphate,
                                    icon: "circle.fill",
                                    color: .blue
                                )
                                
                                DetectionRow(
                                    name: "Calcium Oxalate",
                                    detection: report.analysis.calciumOxalate,
                                    icon: "circle.fill",
                                    color: .red
                                )
                                
                                DetectionRow(
                                    name: "Squamous Cells",
                                    detection: report.analysis.squamousCells,
                                    icon: "circle.fill",
                                    color: .purple
                                )
                                
                                DetectionRow(
                                    name: "Uric Acid",
                                    detection: report.analysis.uricAcid,
                                    icon: "circle.fill",
                                    color: .green
                                )
                            }
                            .padding(16)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            
                            // Action Buttons
                            VStack(spacing: 12) {
                                Button(action: downloadPDF) {
                                    HStack {
                                        Image(systemName: "arrow.down.circle.fill")
                                        Text("Download PDF Report")
                                    }
                                    .font(.system(size: 16, weight: .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(8)
                                }
                                .disabled(isDownloading)
                                
                                Button(action: sharePDF) {
                                    HStack {
                                        Image(systemName: "square.and.arrow.up")
                                        Text("Share Report")
                                    }
                                    .font(.system(size: 16, weight: .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(Color.white)
                                    .foregroundColor(.blue)
                                    .cornerRadius(8)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8)
                                            .stroke(Color.blue, lineWidth: 1)
                                    )
                                }
                            }
                            .padding(.bottom, 20)
                        }
                        .padding(.horizontal, 20)
                    }
                }
                .background(Color.white)
                .cornerRadius(24, corners: [.topLeft, .topRight])
                .padding(.top, 8)
            }
            
            // Loading overlay for download
            if isDownloading {
                Color.black.opacity(0.3)
                    .ignoresSafeArea()
                ProgressView("Preparing PDF...")
                    .padding(24)
                    .background(Color(.systemBackground))
                    .cornerRadius(16)
                    .shadow(radius: 10)
            }
        }
        .alert(item: Binding(get: {
            alertMessage.map { PreviewAlertItem(message: $0) }
        }, set: { newValue in
            alertMessage = newValue?.message
        })) { item in
            Alert(title: Text("Error"), message: Text(item.message), dismissButton: .default(Text("OK")))
        }
    }
    
    private func downloadPDF() {
        guard !isDownloading else { return }
        isDownloading = true
        
        Task {
            do {
                let pdfURL = report.pdfURL
                print("📄 PDF URL: \(pdfURL.path)")
                
                // Check if file exists, if not try to download
                if !FileManager.default.fileExists(atPath: pdfURL.path) {
                    print("📄 PDF not found locally, attempting download: \(report.pdfFileName)")
                    // Verify we have a valid filename
                    if !report.pdfFileName.isEmpty {
                         _ = try await NetworkService.shared.downloadReportPDF(fileName: report.pdfFileName)
                         print("✅ PDF downloaded successfully")
                    } else {
                        throw NSError(domain: "ReportPreview", code: 404, userInfo: [NSLocalizedDescriptionKey: "Invalid PDF filename"])
                    }
                }
                
                // Verify existence again
                guard FileManager.default.fileExists(atPath: pdfURL.path) else {
                    await MainActor.run {
                        alertMessage = "PDF file not found at \(pdfURL.lastPathComponent)"
                        isDownloading = false
                    }
                    return
                }
                
                // Brief delay for UX
                try await Task.sleep(nanoseconds: 300_000_000)
                
                await MainActor.run {
                    // Use share sheet to let user choose where to save
                    let activityVC = UIActivityViewController(activityItems: [pdfURL], applicationActivities: nil)
                    activityVC.completionWithItemsHandler = { _, completed, _, error in
                        if completed {
                            print("✅ PDF shared successfully")
                        } else if let error = error {
                            print("❌ Error sharing PDF: \(error)")
                        }
                    }
                    
                    if let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
                       let window = windowScene.windows.first,
                       let rootVC = window.rootViewController {
                        
                        // Find the top-most view controller to present from
                        var topController = rootVC
                        while let presented = topController.presentedViewController {
                            topController = presented
                        }
                        
                        activityVC.popoverPresentationController?.sourceView = topController.view
                        activityVC.popoverPresentationController?.sourceRect = CGRect(x: topController.view.bounds.midX, y: topController.view.bounds.midY, width: 0, height: 0)
                        activityVC.popoverPresentationController?.permittedArrowDirections = []
                        
                        topController.present(activityVC, animated: true)
                    }
                    
                    isDownloading = false
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Error: \(error.localizedDescription)"
                    isDownloading = false
                }
            }
        }
    }
    
    private func sharePDF() {
        // Reuse the download logic which handles checking existence, downloading if needed, and sharing
        downloadPDF()
    }
}

private struct PreviewAlertItem: Identifiable {
    let id = UUID()
    let message: String
}

// Detection row component
struct DetectionRow: View {
    let name: String
    let detection: ObjectDetection
    let icon: String
    let color: Color
    
    var confidencePercentage: String {
        String(format: "%.0f%%", detection.confidence * 100)
    }
    
    var confidenceColor: Color {
        if detection.confidence >= 0.7 {
            return .green
        } else if detection.confidence >= 0.4 {
            return .orange
        } else {
            return .red
        }
    }
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 16))
                .foregroundColor(color)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.system(size: 14, weight: .medium))
                
                HStack(spacing: 6) {
                    Text(detection.present ? "Detected" : "Not Detected")
                        .font(.system(size: 12))
                        .foregroundColor(detection.present ? .green : .gray)
                    
                    if detection.present {
                        Text("•")
                            .foregroundColor(.gray.opacity(0.5))
                        
                        Text(confidencePercentage)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(confidenceColor)
                    }
                }
            }
            
            Spacer()
            
            if detection.present {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundColor(.green)
            } else {
                Image(systemName: "xmark.circle")
                    .foregroundColor(.gray.opacity(0.5))
            }
        }
    }
}

// Helper for rounded corners on specific edges
extension View {
    func cornerRadius(_ radius: CGFloat, corners: UIRectCorner) -> some View {
        clipShape(RoundedCorner(radius: radius, corners: corners))
    }
}

struct RoundedCorner: Shape {
    var radius: CGFloat = .infinity
    var corners: UIRectCorner = .allCorners
    
    func path(in rect: CGRect) -> Path {
        let path = UIBezierPath(
            roundedRect: rect,
            byRoundingCorners: corners,
            cornerRadii: CGSize(width: radius, height: radius)
        )
        return Path(path.cgPath)
    }
}
