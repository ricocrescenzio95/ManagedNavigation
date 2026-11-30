#if os(macOS)
import AppKit
import SwiftUI
import Testing
@testable import ManagedNavigation

/// What the views of a stack see of the navigators, captured while they render.
@MainActor
private final class Probe {
  struct Snapshot: Equatable {
    var navigatorID: String?
    var nearestStackID: String?
    var count: Int
  }
  var snapshots: [Int: Snapshot] = [:]
}

private struct ProbeView: View {
  @Environment(\.navigator) private var navigator
  @Environment(\.navigators) private var navigators
  let level: Int
  let probe: Probe
  var registersDestination = false

  var body: some View {
    probe.snapshots[level] = .init(
      navigatorID: navigator?.id,
      nearestStackID: navigators.nearestStack?.id,
      count: navigators.count
    )
    return Text("level \(level)")
      .modifier(DestinationModifier(isEnabled: registersDestination, probe: probe))
  }
}

/// The shapes a stack is hosted in. All of them must hand pushed destinations the stack's navigator.
private enum Shape: String, CaseIterable, Sendable {
  /// Destinations registered by the stack's owner, around the root.
  case aroundRoot
  /// Destinations registered in the body of the root screen.
  case insideRoot
  /// As `insideRoot`, in the detail column of a `NavigationSplitView`, under a `Group` swapped with a transition.
  case splitViewDetail
}

private struct DestinationModifier: ViewModifier {
  var isEnabled: Bool
  let probe: Probe

  func body(content: Content) -> some View {
    if isEnabled {
      content.navigationDestination(for: Level.self) { ProbeView(level: $0.value, probe: probe) }
    } else {
      content
    }
  }
}

private struct StackHost: View {
  @State var manager = NavigationManager(id: "stack")
  let probe: Probe
  let shape: Shape
  var onManager: (Binding<NavigationManager>) -> Void

  var body: some View {
    onManager($manager)
    switch shape {
    case .aroundRoot:
      return AnyView(
        ManagedNavigationStack(manager: $manager) {
          ProbeView(level: 0, probe: probe)
            .navigationDestination(for: Level.self) { ProbeView(level: $0.value, probe: probe) }
        }
      )
    case .insideRoot:
      return AnyView(
        ManagedNavigationStack(manager: $manager) {
          ProbeView(level: 0, probe: probe, registersDestination: true)
        }
      )
    case .splitViewDetail:
      return AnyView(
        NavigationSplitView {
          List { Text("Sidebar") }
        } detail: {
          ManagedNavigationStack(manager: $manager) {
            Group {
              ProbeView(level: 0, probe: probe, registersDestination: true)
            }
            .transition(.opacity)
          }
          .animation(.easeOut(duration: 0.2), value: 0)
        }
      )
    }
  }
}

private struct Level: NavigationDestination {
  var value: Int
}

@MainActor
@Suite("ManagedNavigationStack environment (hosted)")
struct StackEnvironmentHostingTests {
  @Test("Pushed destinations see the stack's navigator, registered once", arguments: Shape.allCases)
  fileprivate func pushedDestinationsSeeNavigator(shape: Shape) async throws {
    let probe = Probe()
    var binding: Binding<NavigationManager>?
    let host = NSHostingView(rootView: StackHost(probe: probe, shape: shape) { binding = $0 })
    host.frame = NSRect(x: 0, y: 0, width: 900, height: 600)
    let window = NSWindow(
      contentRect: host.frame, styleMask: [.titled], backing: .buffered, defer: false
    )
    // ARC owns the window: the default would release it a second time on `close()`.
    window.isReleasedWhenClosed = false
    window.contentView = host
    window.orderBack(nil)

    func settle() async {
      for _ in 0..<20 {
        host.layoutSubtreeIfNeeded()
        try? await Task.sleep(for: .milliseconds(50))
      }
    }

    await settle()
    let expected = Probe.Snapshot(navigatorID: "stack", nearestStackID: "stack", count: 1)
    #expect(probe.snapshots[0] == expected, "root, \(shape): \(String(describing: probe.snapshots[0]))")

    let manager = try #require(binding)
    manager.wrappedValue.push(Level(value: 1))
    await settle()
    #expect(probe.snapshots[1] == expected, "pushed level 1, \(shape): \(String(describing: probe.snapshots[1]))")

    manager.wrappedValue.push(Level(value: 2))
    await settle()
    #expect(probe.snapshots[2] == expected, "pushed level 2, \(shape): \(String(describing: probe.snapshots[2]))")
    window.contentView = nil
    window.close()
  }
}
#endif
