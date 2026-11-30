import SwiftUI

extension View {
  /// Registers the view to push for a ``NavigationDestination`` type, handing it the navigators
  /// of the view that registers it.
  ///
  /// This is `navigationDestination(for:destination:)` with one addition. Pushed destinations
  /// are presented by the system, and where that is not the stack itself (the detail column of a
  /// `NavigationSplitView` on macOS, for one) they don't inherit what the stack puts in the
  /// environment: `navigator` would be `nil` and `navigators` empty. The registering view sits
  /// under the stack's root, so it does see them, and they are forwarded from here.
  ///
  /// It is picked instead of SwiftUI's version for ``NavigationDestination`` types, so the same
  /// call is all that's needed:
  ///
  /// ```swift
  /// RootView()
  ///   .navigationDestination(for: DetailsDestination.self) { DetailsView(id: $0.id) }
  /// ```
  ///
  /// Nothing else of the environment is forwarded: the destination keeps what the system gives it.
  public func navigationDestination<Destination: NavigationDestination, Content: View>(
    for data: Destination.Type,
    @ViewBuilder destination: @escaping (Destination) -> Content
  ) -> some View {
    modifier(ManagedDestinationModifier(destination: destination))
  }
}

private struct ManagedDestinationModifier<Destination: NavigationDestination, Content: View>: ViewModifier {
  @Environment(\.navigator) private var navigator
  @Environment(\.navigators) private var navigators
  let destination: (Destination) -> Content

  func body(content: Self.Content) -> some View {
    registerWithSwiftUI(content, for: Destination.self) { value in
      destination(value)
        .environment(\.navigator, navigator)
        .environment(\.navigators, navigators)
    }
  }
}

/// SwiftUI's own `navigationDestination`. Kept in a function that only knows `Hashable`, so the
/// call can't resolve to the overload above and recurse.
private func registerWithSwiftUI<Data: Hashable, Registering: View, Destination: View>(
  _ view: Registering,
  for data: Data.Type,
  @ViewBuilder destination: @escaping (Data) -> Destination
) -> some View {
  view.navigationDestination(for: data, destination: destination)
}
