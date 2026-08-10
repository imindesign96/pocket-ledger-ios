import SwiftUI
import VisionKit

struct ReceiptScannerView: UIViewControllerRepresentable {
    let onComplete: ([UIImage]) -> Void
    let onCancel: () -> Void
    let onFailure: (Error) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(parent: self)
    }

    func makeUIViewController(context: Context) -> VNDocumentCameraViewController {
        let controller = VNDocumentCameraViewController()
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(
        _ uiViewController: VNDocumentCameraViewController,
        context: Context
    ) {}

    final class Coordinator: NSObject, VNDocumentCameraViewControllerDelegate {
        private let parent: ReceiptScannerView

        init(parent: ReceiptScannerView) {
            self.parent = parent
        }

        func documentCameraViewControllerDidCancel(
            _ controller: VNDocumentCameraViewController
        ) {
            parent.onCancel()
        }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController,
            didFailWithError error: Error
        ) {
            parent.onFailure(error)
        }

        func documentCameraViewController(
            _ controller: VNDocumentCameraViewController,
            didFinishWith scan: VNDocumentCameraScan
        ) {
            parent.onComplete((0..<scan.pageCount).map(scan.imageOfPage(at:)))
        }
    }
}

struct ReceiptCaptureFlowView: View {
    let onImages: ([UIImage]) -> Void
    let onDemo: () -> Void
    let onCancel: () -> Void
    let onFailure: (Error) -> Void

    var body: some View {
        if canUseDocumentCamera {
            ReceiptScannerView(
                onComplete: onImages,
                onCancel: onCancel,
                onFailure: onFailure
            )
            .ignoresSafeArea()
        } else {
            NavigationStack {
                ContentUnavailableView {
                    Label("Camera scanner unavailable", systemImage: "doc.viewfinder")
                } description: {
                    Text("The Simulator has no document camera. Use a deterministic receipt to practice the review flow.")
                } actions: {
                    Button("Use Sample Receipt", action: onDemo)
                        .buttonStyle(.borderedProminent)
                        .accessibilityIdentifier("receipt.sample.button")
                }
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", action: onCancel)
                    }
                }
            }
        }
    }

    private var canUseDocumentCamera: Bool {
        VNDocumentCameraViewController.isSupported
            && !ProcessInfo.processInfo.arguments.contains("--ui-testing")
    }
}
