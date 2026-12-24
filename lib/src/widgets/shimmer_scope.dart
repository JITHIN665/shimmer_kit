import 'package:flutter/widgets.dart';

/// Tells descendants whether the enclosing shimmer is showing a skeleton.
class ShimmerScope extends InheritedWidget {
  /// Creates a scope.
  const ShimmerScope({super.key, required this.loading, this.outerFocus, required super.child});

  /// Whether the skeleton is showing. Null inside kept content, which behaves
  /// as if no shimmer were around it.
  final bool? loading;

  /// Focus node around the skeleton, while focus inside it is blocked.
  final FocusNode? outerFocus;

  /// Where kept content attaches to the focus tree to get around the block, or
  /// null for the usual place.
  static FocusNode? outerFocusOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShimmerScope>()?.outerFocus;

  /// Whether [context] is inside a skeleton that is showing.
  static bool isLoading(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShimmerScope>()?.loading ?? false;

  /// Whether any shimmer surrounds [context], showing or not.
  static bool exists(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShimmerScope>()?.loading != null;

  @override
  bool updateShouldNotify(ShimmerScope oldWidget) => loading != oldWidget.loading || outerFocus != oldWidget.outerFocus;
}
