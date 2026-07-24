import SwiftUI
import UIKit

/// Holds a pop closure so rootView can be built before `self` exists in `init`.
private final class NavigationPopAction: ObservableObject {
    var pop: (() -> Void)?
}

/// Wraps feature content with a leading Back control that pops the UIKit nav stack.
private struct SwiftUIFeatureChrome<Content: View>: View {
    @ObservedObject var popAction: NavigationPopAction
    @ViewBuilder var content: Content

    var body: some View {
        content
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button {
                        popAction.pop?()
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("Back")
                        }
                    }
                    .accessibilityIdentifier("swiftui.nav.back")
                }
            }
    }
}

/// Hosts a SwiftUI `NavigationStack` and hides the outer UIKit nav bar (avoids double bars).
/// Adds an explicit Back button so users can return to the catalog.
final class SwiftUIFeatureHostController<Root: View>: UIHostingController<AnyView> {
    private let popAction: NavigationPopAction

    init(@ViewBuilder root: () -> Root) {
        let popAction = NavigationPopAction()
        self.popAction = popAction
        super.init(
            rootView: AnyView(
                NavigationStack {
                    SwiftUIFeatureChrome(popAction: popAction) {
                        root()
                    }
                }
            )
        )
        popAction.pop = { [weak self] in
            self?.navigationController?.popViewController(animated: true)
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        if isMovingFromParent {
            navigationController?.setNavigationBarHidden(false, animated: animated)
        }
    }
}
