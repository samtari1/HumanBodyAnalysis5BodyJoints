//
//  ContentView.swift
//  HumanBodyAnalysis5BodyJoints
//
//  Created by Quanpeng Yang on 3/22/26.
//

import SwiftUI
import Vision

struct ContentView: View {
    @State private var observations: [HumanBodyPoseObservation] = []
    let imageName = "people" // Ensure this is in your Assets
    @State private var calculatedHeight: CGFloat = 500

    var body: some View {
        VStack(spacing: 20) {
            Button("Detect Body Pose") {
                Task {
                    await detectBodies()
                }
            }
            .buttonStyle(.borderedProminent)

            ScrollView {
                GeometryReader { geometry in
                    Canvas { context, size in
                        guard let uiImage = UIImage(named: imageName) else { return }
                        
                        // 1. Calculate aspect ratio height
                        let imageSize = uiImage.size
                        let screenWidth = geometry.size.width
                        let scale = screenWidth / imageSize.width
                        let height = imageSize.height * scale
                        
                        // Update height on main thread
                        Task { @MainActor in
                            if self.calculatedHeight != height {
                                self.calculatedHeight = height
                            }
                        }

                        let imageFrame = CGRect(origin: .zero, size: CGSize(width: screenWidth, height: height))
                        context.draw(Image(uiImage: uiImage), in: imageFrame)
                        
                        // 2. Draw Skeleton Joints
                        for observation in observations {
                            // Get all detected joints (knees, elbows, etc.)
                            let joints = observation.allJoints()
                            
                            for (_, jointValue) in joints {
                                // Only draw if the joint was actually detected (confidence > 0)
                                guard jointValue.confidence > 0.1 else { continue }
                                
                                // Convert normalized point to Canvas coordinates
                                let point = jointValue.location.toImageCoordinates(
                                    imageFrame.size,
                                    origin: .upperLeft
                                )
                                
                                let dotSize: CGFloat = 6
                                let circleFrame = CGRect(
                                    x: point.x - (dotSize / 2),
                                    y: point.y - (dotSize / 2),
                                    width: dotSize,
                                    height: dotSize
                                )
                                
                                context.fill(Circle().path(in: circleFrame), with: .color(.green))
                            }
                        }
                    }
                }
                .frame(height: calculatedHeight)
            }
            .background(Color(.systemGray6))
            .cornerRadius(12)
            
            Spacer()
        }
        .padding()
    }

    func detectBodies() async {
        // Load from Assets
        guard let uiImage = UIImage(named: imageName),
              let cgImage = uiImage.cgImage else {
            print("Image not found in Assets")
            return
        }
        
        do {
            // DetectHumanBodyPoseRequest finds 19+ points on the human body
            let request = DetectHumanBodyPoseRequest()
            let results = try await request.perform(on: cgImage, orientation: .up)
            self.observations = results
        } catch {
            print("Error performing the body pose request: \(error)")
        }
    }
}
