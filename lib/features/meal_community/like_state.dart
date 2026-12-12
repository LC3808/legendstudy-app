// Adapted from Muselry 54e20f0: lib/features/likes/like_state.dart.
class LikeState {
  final bool liked;
  final int likeCount;
  final bool loading;
  final bool inFlight;
  final bool available;
  final String? error;

  const LikeState({
    this.liked = false,
    this.likeCount = 0,
    this.loading = false,
    this.inFlight = false,
    this.available = true,
    this.error,
  });
}
