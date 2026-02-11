import SwiftUI

struct ScanSubmissionView: View {
    @State private var caseNumber: String = ""
    @State private var firstImage: UIImage?
    @State private var secondImage: UIImage?
    @State private var showingImagePicker = false
    @State private var activeImagePicker: ImagePickerType?
    @Binding var isPresented: Bool
    var onViewAllReports: (() -> Void)? // Callback to navigate to reports
    @State private var isProcessing: Bool = false
    @State private var alertMessage: String?
    @State private var showReportPreview: Bool = false
    @State private var generatedReport: StoredReport?
    @State private var showDetectionsSheet: Bool = false
    @State private var detectionImage: UIImage?
    @State private var detectionAnalysis: AnalysisResult?
    @State private var showFeedback: Bool = false
    @State private var shouldGoToReports: Bool = false
    @State private var showLabelVerification: Bool = false
    @State private var uploadedImage: UIImage?
    @State private var analysisResult: AnalysisResult?
    
    
    // Responsive sizing
    private var isSmallDevice: Bool { DeviceType.current.isSmallDevice }
    private var horizontalPadding: CGFloat { ResponsiveSize.shared.horizontalPadding }
    private var imagePickerHeight: CGFloat { isSmallDevice ? 100 : 120 }
    
    enum ImagePickerType: Int, Identifiable {
        case first, second
        var id: Int { rawValue }
    }
    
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
            contentView
        }
        .navigationBarHidden(true)
        .sheet(item: $activeImagePicker) { item in
            ImagePicker(selectedImage: item == .first ? $firstImage : $secondImage)
        }
        .sheet(isPresented: $showDetectionsSheet) {
            DetectionsView(
                image: detectionImage,
                analysis: detectionAnalysis,
                isPresented: $showDetectionsSheet
            )
        }
        .overlay(loadingOverlay)
        .alert(item: Binding(get: {
            alertMessage.map { SubmissionAlertItem(message: $0) }
        }, set: { newValue in
            alertMessage = newValue?.message
        })) { item in
            Alert(title: Text("Submission"), message: Text(item.message), dismissButton: .default(Text("OK")))
        }
        .fullScreenCover(isPresented: $showFeedback) {
            if let report = generatedReport {
                FeedbackView(
                    caseNumber: report.caseNumber,
                    isPresented: $showFeedback,
                    onComplete: {
                        if shouldGoToReports {
                            isPresented = false
                            onViewAllReports?()
                        } else {
                            isPresented = false
                        }
                    }
                )
            }
        }
        .fullScreenCover(isPresented: $showReportPreview) {
            if let report = generatedReport {
                ReportPreviewView(
                    report: report,
                    isPresented: $showReportPreview,
                    onHome: {
                        self.showReportPreview = false
                    }
                )
            }
        }
        .fullScreenCover(isPresented: $showLabelVerification) {
            if let image = uploadedImage, let analysis = analysisResult {
                LabelVerificationView(
                    image: image,
                    analysis: analysis,
                    isPresented: $showLabelVerification,
                    onSubmit: { labels in
                        FederatedLearningManager.shared.collectTrainingData(image: image, labels: labels)
                        print("✅ Training data collected with verified labels")
                        showLabelVerification = false
                    },
                    onSkip: {
                        showLabelVerification = false
                    }
                )
            }
        }
        .task {
            if caseNumber.isEmpty {
                do {
                    let next = try await NetworkService.shared.getNextCaseNumber()
                    await MainActor.run {
                        self.caseNumber = next
                    }
                } catch {
                    await MainActor.run {
                        let localNumber = ReportStore.shared.generateLocalCaseNumber()
                        self.caseNumber = localNumber
                        print("📴 Backend unavailable, using local case number: \(localNumber)")
                    }
                }
            }
        }
        .onChange(of: showReportPreview) { _, isShowing in
            if !isShowing && generatedReport != nil {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    showLabelVerification = true
                }
            }
        }
        .onChange(of: showLabelVerification) { _, isShowing in
            if !isShowing && generatedReport != nil {
                if let user = AuthService.shared.getCurrentUser(),
                   !FeedbackStore.shared.hasFeedback(for: user.id) {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                        showFeedback = true
                    }
                } else {
                    if shouldGoToReports {
                        isPresented = false
                        onViewAllReports?()
                    } else {
                        isPresented = false
                    }
                }
            }
        }
    }
    
    private var contentView: some View {
        ZStack {
            backgroundGradient
                .ignoresSafeArea()
            
            ScrollView {
                VStack(spacing: 0) {
                    headerView
                    mainCard
                    Spacer(minLength: 20)
                }
            }
        }
    }
    
    private var loadingOverlay: some View {
        Group {
            if isProcessing {
                ZStack {
                    Color.black.opacity(0.2).ignoresSafeArea()
                    ProgressView("Analyzing...")
                        .padding(16)
                        .background(Color.white)
                        .cornerRadius(12)
                }
            }
        }
    }
    
    private var headerView: some View {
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
    }
    
    private var mainCard: some View {
        VStack(spacing: 0) {
            titleSection
            caseNumberInput
            imagePickersSection
            buttonSection
        }
        .background(Color.white)
        .cornerRadius(ResponsiveSize.shared.cardCornerRadius)
        .padding(.horizontal, isSmallDevice ? 12 : 16)
        .padding(.top, isSmallDevice ? 16 : 20)
    }
    
    private var titleSection: some View {
        VStack(spacing: isSmallDevice ? 8 : 12) {
            HStack {
                Image(systemName: "doc.text")
                    .font(.system(size: isSmallDevice ? 16 : 20))
                    .foregroundColor(.black)
                Text("New Scan Submission")
                    .font(.system(size: isSmallDevice ? 16 : 18, weight: .semibold))
                    .foregroundColor(.black)
                Spacer()
            }
            Text("Upload two medical scans for analysis. Ensure images are clear and properly oriented.")
                .font(.system(size: isSmallDevice ? 11 : 12))
                .foregroundColor(.gray)
                .minimumScaleFactor(0.9)
            
            Text("⚠️ Please upload the same type of medical scan images. Do not upload different types of scans.")
                .font(.system(size: isSmallDevice ? 10 : 11, weight: .medium))
                .foregroundColor(.orange)
                .minimumScaleFactor(0.9)
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.top, isSmallDevice ? 18 : 24)
    }
    
    private var caseNumberInput: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("Case No.")
                    .font(.system(size: isSmallDevice ? 12 : 14, weight: .medium))
                    .foregroundColor(.black)
                Text("*")
                    .foregroundColor(.red)
                    .font(.system(size: isSmallDevice ? 12 : 14))
            }
            TextField("Input case no. for easy identification", text: $caseNumber)
                .padding(.horizontal, isSmallDevice ? 12 : 16)
                .padding(.vertical, isSmallDevice ? 10 : 12)
                .background(Color(.systemGray6))
                .cornerRadius(8)
                .font(.system(size: isSmallDevice ? 13 : 14))
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, isSmallDevice ? 16 : 20)
    }
    
    private var imagePickersSection: some View {
        VStack(spacing: isSmallDevice ? 16 : 20) {
            imagePickerSection(
                title: "First Medical Image",
                image: $firstImage,
                pickerType: .first
            )
            imagePickerSection(
                title: "Second Medical Image",
                image: $secondImage,
                pickerType: .second
            )
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.bottom, isSmallDevice ? 20 : 30)
    }
    
    private var buttonSection: some View {
        HStack(spacing: 12) {
            Button(action: submitScan) {
                Text("Submit Scan")
                    .font(.system(size: isSmallDevice ? 14 : 16, weight: .medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, isSmallDevice ? 12 : 14)
                    .background(isProcessing ? Color.gray : Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(8)
            }
            .disabled(isProcessing)
            
            Button(action: { isPresented = false }) {
                Text("Cancel")
                    .font(.system(size: isSmallDevice ? 14 : 16, weight: .medium))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, isSmallDevice ? 12 : 14)
                    .background(Color.clear)
                    .foregroundColor(.gray)
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray.opacity(0.5), lineWidth: 1)
                    )
            }
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.bottom, isSmallDevice ? 16 : 20)
    }
}

private struct SubmissionAlertItem: Identifiable {
    let id = UUID()
    let message: String
}


extension ScanSubmissionView {
    
    // MARK: - Image Picker Section Builder
    private func imagePickerSection(title: String, image: Binding<UIImage?>, pickerType: ImagePickerType) -> some View {
        VStack(alignment: .leading, spacing: isSmallDevice ? 6 : 8) {
            Text(title)
                .font(.system(size: isSmallDevice ? 12 : 14, weight: .medium))
                .foregroundColor(.black)
            
            Button(action: {
                activeImagePicker = pickerType
            }) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(Color.gray.opacity(0.5), style: StrokeStyle(lineWidth: 2, dash: [8]))
                        .frame(height: imagePickerHeight)
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                    
                    if let selectedImage = image.wrappedValue {
                        Image(uiImage: selectedImage)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .frame(height: imagePickerHeight)
                            .clipped()
                            .cornerRadius(12)
                    } else {
                        VStack(spacing: isSmallDevice ? 6 : 8) {
                            Image(systemName: "photo")
                                .font(.system(size: isSmallDevice ? 24 : 30))
                                .foregroundColor(.gray)
                            
                            Text("Drop image here or click to browse")
                                .font(.system(size: isSmallDevice ? 10 : 12))
                                .foregroundColor(.gray)
                        }
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())
        }
    }
}

//
// MARK: - Processing Logic
//
extension ScanSubmissionView {
    
    private func showDetections(image: UIImage, analysis: AnalysisResult) {
        self.detectionImage = image
        self.detectionAnalysis = analysis
        self.showDetectionsSheet = true
    }

    private func submitScan() {
        guard !caseNumber.trimmingCharacters(in: .whitespaces).isEmpty else {
            alertMessage = "Please enter a Case No."
            return
        }
        
        // Check for duplicate case number
        if ReportStore.shared.caseNumberExists(caseNumber) {
            alertMessage = "Case number '\(caseNumber)' already exists. Please use a unique case number."
            return
        }
        
        guard let img1 = firstImage ?? secondImage else {
            alertMessage = "Please select at least one image."
            return
        }
        
        isProcessing = true
        
        Task {
            do {
                print("🔬 Starting image analysis...")
                let analyzer = ImageAnalyzer()
                
                // Validate Image First
                try analyzer.validateImage(img1)
                
                // Analyze image (Online -> Offline fallback)
                let analysis = await analyzer.analyzeAsync(img1)
                
                // Generate PDF
                let reportId = UUID().uuidString
                let pdfName = "\(reportId).pdf"
                let imageName = "\(reportId).jpg"
                let saveURL = ReportStore.shared.reportsDirectory.appendingPathComponent(pdfName)
                let imageSaveURL = ReportStore.shared.reportsDirectory.appendingPathComponent(imageName)
                
                // Save image for bounding box display
                if let data = img1.jpegData(compressionQuality: 0.8) {
                    try? data.write(to: imageSaveURL)
                }
                
                let generator = PDFReportGenerator()
                var imgs: [UIImage] = []
                if let i1 = firstImage { imgs.append(i1) }
                if let i2 = secondImage { imgs.append(i2) }
                
                try generator.generate(
                    caseNumber: caseNumber,
                    date: Date(),
                    images: imgs,
                    analysis: analysis,
                    saveURL: saveURL
                )
                
                let stored = StoredReport(
                    id: reportId,
                    caseNumber: caseNumber,
                    date: Date(),
                    analysis: analysis,
                    pdfFileName: pdfName,
                    imageFileName: imageName
                )
                
                await MainActor.run {
                    // Save locally ONLY
                    ReportStore.shared.add(report: stored)
                    
                    // Queue for backend sync
                    ReportSyncService.shared.queueReport(stored)
                    
                    print("✅ Report generated and saved: \(stored.pdfFileName)")
                    
                    isProcessing = false
                    
                    generatedReport = stored
                    
                    // Store image and analysis for label verification
                    self.uploadedImage = img1
                    self.analysisResult = analysis
                    
                    // ALWAYS show report first
                    print("⏩ Showing report preview")
                    showReportPreview = true
                }
                
            } catch {
                await MainActor.run {
                    isProcessing = false
                    alertMessage = "Failed to generate report: \(error.localizedDescription)"
                }
            }
        }
    }
}

//
// MARK: - Image Picker
//
struct ImagePicker: UIViewControllerRepresentable {
    @Binding var selectedImage: UIImage?
    @Environment(\.dismiss) private var dismiss
    
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.delegate = context.coordinator
        picker.sourceType = .photoLibrary
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let parent: ImagePicker
        
        init(_ parent: ImagePicker) {
            self.parent = parent
        }
        
        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey : Any]
        ) {
            if let image = info[.originalImage] as? UIImage {
                parent.selectedImage = image
            }
            parent.dismiss()
        }
        
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            parent.dismiss()
        }
    }
}

struct ScanSubmissionView_Previews: PreviewProvider {
    static var previews: some View {
        ScanSubmissionView(isPresented: .constant(true))
    }
}
