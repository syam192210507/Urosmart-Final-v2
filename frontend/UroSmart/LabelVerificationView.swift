import SwiftUI

struct LabelVerificationView: View {
    let image: UIImage
    let analysis: AnalysisResult
    @Binding var isPresented: Bool
    var onSubmit: (GroundTruthLabels) -> Void
    var onSkip: () -> Void
    
    // Toggle states initialized with AI predictions
    @State private var yeastPresent: Bool
    @State private var triplePhosphatePresent: Bool
    @State private var calciumOxalatePresent: Bool
    @State private var squamousCellsPresent: Bool
    @State private var uricAcidPresent: Bool
    
    // Responsive sizing
    private var isSmallDevice: Bool { DeviceType.current.isSmallDevice }
    private var horizontalPadding: CGFloat { ResponsiveSize.shared.horizontalPadding }
    
    init(image: UIImage, analysis: AnalysisResult, isPresented: Binding<Bool>, onSubmit: @escaping (GroundTruthLabels) -> Void, onSkip: @escaping () -> Void) {
        self.image = image
        self.analysis = analysis
        self._isPresented = isPresented
        self.onSubmit = onSubmit
        self.onSkip = onSkip
        
        // Initialize toggle states with AI predictions
        _yeastPresent = State(initialValue: analysis.yeast.present)
        _triplePhosphatePresent = State(initialValue: analysis.triplePhosphate.present)
        _calciumOxalatePresent = State(initialValue: analysis.calciumOxalate.present)
        _squamousCellsPresent = State(initialValue: analysis.squamousCells.present)
        _uricAcidPresent = State(initialValue: analysis.uricAcid.present)
    }
    
    var body: some View {
        NavigationStack {
            ZStack {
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
                            Button(action: {
                                onSkip()
                            }) {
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
                        }
                        .padding(.horizontal, horizontalPadding)
                        .padding(.top, isSmallDevice ? 8 : 10)
                        
                        // MARK: - Main Card
                        VStack(spacing: 0) {
                            
                            // MARK: - Title
                            VStack(spacing: isSmallDevice ? 8 : 12) {
                                HStack {
                                    Image(systemName: "checkmark.seal.fill")
                                        .font(.system(size: isSmallDevice ? 18 : 22))
                                        .foregroundColor(.blue)
                                    
                                    Text("Verify Detections")
                                        .font(.system(size: isSmallDevice ? 17 : 20, weight: .semibold))
                                        .foregroundColor(.black)
                                    
                                    Spacer()
                                }
                                
                                Text("Help improve our AI by verifying the detections below. Your feedback trains the model to be more accurate.")
                                    .font(.system(size: isSmallDevice ? 12 : 13))
                                    .foregroundColor(.gray)
                                    .minimumScaleFactor(0.9)
                            }
                            .padding(.horizontal, horizontalPadding)
                            .padding(.top, isSmallDevice ? 20 : 24)
                            
                            // MARK: - Image Preview
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Analyzed Image")
                                    .font(.system(size: isSmallDevice ? 12 : 14, weight: .medium))
                                    .foregroundColor(.black)
                                
                                Image(uiImage: image)
                                    .resizable()
                                    .aspectRatio(contentMode: .fit)
                                    .frame(height: isSmallDevice ? 150 : 180)
                                    .cornerRadius(12)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 12)
                                            .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                                    )
                            }
                            .padding(.horizontal, horizontalPadding)
                            .padding(.top, isSmallDevice ? 16 : 20)
                            
                            // MARK: - Detection Toggles
                            VStack(alignment: .leading, spacing: isSmallDevice ? 12 : 16) {
                                HStack {
                                    Text("Verify Each Detection")
                                        .font(.system(size: isSmallDevice ? 13 : 15, weight: .semibold))
                                        .foregroundColor(.black)
                                    
                                    Spacer()
                                    
                                    Text("AI Prediction")
                                        .font(.system(size: isSmallDevice ? 10 : 11))
                                        .foregroundColor(.gray)
                                }
                                
                                Divider()
                                
                                DetectionToggleRow(
                                    name: "Yeast",
                                    icon: "circle.fill",
                                    color: .orange,
                                    aiPrediction: analysis.yeast.present,
                                    confidence: analysis.yeast.confidence,
                                    isPresent: $yeastPresent
                                )
                                
                                DetectionToggleRow(
                                    name: "Triple Phosphate",
                                    icon: "triangle.fill",
                                    color: .blue,
                                    aiPrediction: analysis.triplePhosphate.present,
                                    confidence: analysis.triplePhosphate.confidence,
                                    isPresent: $triplePhosphatePresent
                                )
                                
                                DetectionToggleRow(
                                    name: "Calcium Oxalate",
                                    icon: "diamond.fill",
                                    color: .red,
                                    aiPrediction: analysis.calciumOxalate.present,
                                    confidence: analysis.calciumOxalate.confidence,
                                    isPresent: $calciumOxalatePresent
                                )
                                
                                DetectionToggleRow(
                                    name: "Squamous Cells",
                                    icon: "square.fill",
                                    color: .green,
                                    aiPrediction: analysis.squamousCells.present,
                                    confidence: analysis.squamousCells.confidence,
                                    isPresent: $squamousCellsPresent
                                )
                                
                                DetectionToggleRow(
                                    name: "Uric Acid",
                                    icon: "hexagon.fill",
                                    color: .purple,
                                    aiPrediction: analysis.uricAcid.present,
                                    confidence: analysis.uricAcid.confidence,
                                    isPresent: $uricAcidPresent
                                )
                            }
                            .padding(.horizontal, horizontalPadding)
                            .padding(.top, isSmallDevice ? 20 : 24)
                            
                            // MARK: - Info Box
                            HStack(spacing: 10) {
                                Image(systemName: "info.circle.fill")
                                    .foregroundColor(.blue)
                                    .font(.system(size: 16))
                                
                                Text("Toggle switches to verify or correct each detection. Your input helps train our AI.")
                                    .font(.system(size: isSmallDevice ? 10 : 11))
                                    .foregroundColor(.gray)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            .padding(isSmallDevice ? 10 : 12)
                            .background(Color.blue.opacity(0.05))
                            .cornerRadius(8)
                            .padding(.horizontal, horizontalPadding)
                            .padding(.top, isSmallDevice ? 16 : 20)
                            
                            // MARK: - Action Buttons
                            VStack(spacing: 12) {
                                Button(action: submitVerification) {
                                    HStack {
                                        Image(systemName: "checkmark.circle.fill")
                                        Text("Submit & Help Improve AI")
                                    }
                                    .font(.system(size: isSmallDevice ? 14 : 16, weight: .medium))
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, isSmallDevice ? 12 : 14)
                                    .background(Color.blue)
                                    .foregroundColor(.white)
                                    .cornerRadius(12)
                                }
                                
                                Button(action: {
                                    onSkip()
                                }) {
                                    Text("Skip for Now")
                                        .font(.system(size: isSmallDevice ? 13 : 14))
                                        .foregroundColor(.gray)
                                        .underline()
                                }
                            }
                            .padding(.horizontal, horizontalPadding)
                            .padding(.vertical, isSmallDevice ? 20 : 24)
                        }
                        .background(Color.white)
                        .cornerRadius(ResponsiveSize.shared.cardCornerRadius)
                        .padding(.horizontal, isSmallDevice ? 12 : 16)
                        .padding(.top, isSmallDevice ? 16 : 20)
                        
                        Spacer(minLength: 20)
                    }
                }
            }
        }
        .navigationBarHidden(true)
    }
    
    private func submitVerification() {
        let labels = GroundTruthLabels(
            yeast: yeastPresent,
            triplePhosphate: triplePhosphatePresent,
            calciumOxalate: calciumOxalatePresent,
            squamousCells: squamousCellsPresent,
            uricAcid: uricAcidPresent
        )
        
        onSubmit(labels)
    }
}

// MARK: - Detection Toggle Row Component
struct DetectionToggleRow: View {
    let name: String
    let icon: String
    let color: Color
    let aiPrediction: Bool
    let confidence: Double
    @Binding var isPresent: Bool
    
    private var isSmallDevice: Bool { DeviceType.current.isSmallDevice }
    
    var confidencePercentage: String {
        String(format: "%.0f%%", confidence * 100)
    }
    
    var body: some View {
        HStack(spacing: 12) {
            // Icon
            Image(systemName: icon)
                .font(.system(size: isSmallDevice ? 14 : 16))
                .foregroundColor(color)
                .frame(width: 24)
            
            // Name and AI prediction
            VStack(alignment: .leading, spacing: 4) {
                Text(name)
                    .font(.system(size: isSmallDevice ? 13 : 14, weight: .medium))
                    .foregroundColor(.black)
                
                HStack(spacing: 6) {
                    Text("AI: \(aiPrediction ? "Detected" : "Not detected")")
                        .font(.system(size: isSmallDevice ? 10 : 11))
                        .foregroundColor(.gray)
                    
                    if aiPrediction {
                        Text(confidencePercentage)
                            .font(.system(size: isSmallDevice ? 9 : 10, weight: .semibold))
                            .foregroundColor(.blue)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 2)
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(4)
                    }
                }
            }
            
            Spacer()
            
            // Toggle
            Toggle("", isOn: $isPresent)
                .labelsHidden()
                .toggleStyle(SwitchToggleStyle(tint: color))
        }
        .padding(.vertical, isSmallDevice ? 4 : 6)
    }
}

// MARK: - Preview
struct LabelVerificationView_Previews: PreviewProvider {
    static var previews: some View {
        LabelVerificationView(
            image: UIImage(systemName: "photo")!,
            analysis: AnalysisResult(
                yeast: ObjectDetection(name: "Yeast", present: true, confidence: 0.85),
                triplePhosphate: ObjectDetection(name: "Triple Phosphate", present: false, confidence: 0.12),
                calciumOxalate: ObjectDetection(name: "Calcium Oxalate", present: true, confidence: 0.72),
                squamousCells: ObjectDetection(name: "Squamous Cells", present: false, confidence: 0.35),
                uricAcid: ObjectDetection(name: "Uric Acid", present: true, confidence: 0.68)
            ),
            isPresented: .constant(true),
            onSubmit: { _ in },
            onSkip: { }
        )
    }
}
