import SwiftUI

struct BoundingBoxOverlay: View {
    let analysis: AnalysisResult
    let imageSize: CGSize
    
    var body: some View {
        GeometryReader { geometry in
            let params = calculateDisplayParams(viewSize: geometry.size)
            
            ZStack {
                drawBoxes(for: analysis.yeast, color: .orange, params: params)
                drawBoxes(for: analysis.triplePhosphate, color: .blue, params: params)
                drawBoxes(for: analysis.calciumOxalate, color: .red, params: params)
                drawBoxes(for: analysis.squamousCells, color: .green, params: params)
                drawBoxes(for: analysis.uricAcid, color: .purple, params: params)
            }
        }
    }
    
    private struct DisplayParams {
        let size: CGSize
        let offset: CGPoint
    }
    
    private func calculateDisplayParams(viewSize: CGSize) -> DisplayParams {
        let imageAspect = imageSize.width / imageSize.height
        let viewAspect = viewSize.width / viewSize.height
        
        if imageAspect > viewAspect {
            // Image is wider - fit to width
            let displayedSize = CGSize(
                width: viewSize.width,
                height: viewSize.width / imageAspect
            )
            let offset = CGPoint(
                x: 0,
                y: (viewSize.height - displayedSize.height) / 2
            )
            return DisplayParams(size: displayedSize, offset: offset)
        } else {
            // Image is taller - fit to height
            let displayedSize = CGSize(
                width: viewSize.height * imageAspect,
                height: viewSize.height
            )
            let offset = CGPoint(
                x: (viewSize.width - displayedSize.width) / 2,
                y: 0
            )
            return DisplayParams(size: displayedSize, offset: offset)
        }
    }
    
    // Helper to draw boxes for a detection type
    private func drawBoxes(for detection: ObjectDetection, color: Color, params: DisplayParams) -> some View {
        ForEach(0..<(detection.boundingBoxes?.count ?? 0), id: \.self) { index in
            if let box = detection.boundingBoxes?[index], box.count == 4 {
                // Coordinates are normalized (0-1), multiply by display size and add offset
                let x = CGFloat(box[0]) * params.size.width + params.offset.x
                let y = CGFloat(box[1]) * params.size.height + params.offset.y
                let w = CGFloat(box[2] - box[0]) * params.size.width
                let h = CGFloat(box[3] - box[1]) * params.size.height
                
                ZStack(alignment: .topLeading) {
                    Rectangle()
                        .stroke(color, lineWidth: 2)
                        .frame(width: w, height: h)
                        .position(x: x + w/2, y: y + h/2)
                    
                    Text("\(detection.name) \(Int(detection.confidence * 100))%")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .padding(2)
                        .background(color)
                        .cornerRadius(2)
                        .position(x: x + 30, y: y - 8)
                }
            }
        }
    }
}
