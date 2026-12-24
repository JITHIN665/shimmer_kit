/// The direction the highlight travels.
enum ShimmerDirection {
  /// Along the reading direction: left to right in LTR, right to left in RTL.
  startToEnd,

  /// Against the reading direction.
  endToStart,

  /// Downwards.
  topToBottom,

  /// Upwards.
  bottomToTop,
}
