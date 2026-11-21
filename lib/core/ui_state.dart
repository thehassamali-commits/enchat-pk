/// The four states every screen with data must handle:
/// Loading, Empty, Content and Error (with a Retry button).
sealed class UiState<T> {
  const UiState();
}

final class UiLoading<T> extends UiState<T> {
  const UiLoading();
}

final class UiEmpty<T> extends UiState<T> {
  const UiEmpty();
}

final class UiContent<T> extends UiState<T> {
  const UiContent(this.data);

  final T data;
}

final class UiError<T> extends UiState<T> {
  const UiError(this.message);

  final String message;
}
