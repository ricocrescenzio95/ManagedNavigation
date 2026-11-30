import SwiftUI
import ManagedNavigation

struct NavigatorProbeDestination: NavigationDestination {
  var level: Int
}

/// Reports what a view sees of the navigators, to check that pushed destinations get the same
/// environment as the root of the stack.
struct NavigatorProbeView: View {
  @Environment(\.navigator) private var navigator
  @Environment(\.navigators) private var navigators

  var level: Int
  /// When set, the destination is registered here, in the body of the root screen, as apps
  /// usually do. Otherwise it is registered by the stack's owner, around the root.
  var registersDestination = false

  var body: some View {
    List {
      Section("Environment") {
        Text(navigator?.id ?? "none")
          .accessibilityIdentifier("probe-navigator-\(level)")
        Text(navigators.nearestStack?.id ?? "none")
          .accessibilityIdentifier("probe-nearest-stack-\(level)")
        Text("\(navigators.count)")
          .accessibilityIdentifier("probe-count-\(level)")
        Text("\(navigators.navigators(of: .stack).count)")
          .accessibilityIdentifier("probe-stack-count-\(level)")
      }
      Section("Navigation") {
        // Through `navigators`, as view models do (`environment.navigators.nearestStack`).
        Button("Push next") {
          navigators.nearestStack?.push(NavigatorProbeDestination(level: level + 1))
        }
        .accessibilityIdentifier("probe-push-\(level)")
        Button("Pop") {
          navigators.nearestStack?.pop()
        }
        .accessibilityIdentifier("probe-pop-\(level)")
      }
    }
    .navigationTitle("Probe \(level)")
    .modifier(ProbeDestinationModifier(isEnabled: registersDestination))
  }
}

private struct ProbeDestinationModifier: ViewModifier {
  var isEnabled: Bool

  func body(content: Content) -> some View {
    if isEnabled {
      content.navigationDestination(for: NavigatorProbeDestination.self) {
        NavigatorProbeView(level: $0.level)
      }
    } else {
      content
    }
  }
}

/// A stack whose destinations are registered around the root.
struct NavigatorProbeOuterExample: View {
  @State private var manager = NavigationManager(id: "probe-outer")

  var body: some View {
    ManagedNavigationStack(manager: $manager) {
      NavigatorProbeView(level: 0)
        .navigationDestination(for: NavigatorProbeDestination.self) {
          NavigatorProbeView(level: $0.level)
        }
    }
  }
}

/// A stack whose root screen registers its own destinations in its body.
struct NavigatorProbeInnerExample: View {
  @State private var manager = NavigationManager(id: "probe-inner")

  var body: some View {
    ManagedNavigationStack(manager: $manager) {
      NavigatorProbeView(level: 0, registersDestination: true)
    }
  }
}
