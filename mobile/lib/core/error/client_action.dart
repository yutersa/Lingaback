enum ClientAction(final String wireValue) {
  none('none'),
  refreshToken('refresh_token'),
  forceLogout('force_logout'),
  showInline('show_inline'),
  showBanner('show_banner'),
  queueRetry('queue_retry');

  static ClientAction fromWire(String raw) => values.firstWhere(
    (action) => action.wireValue == raw,
    orElse: () => ClientAction.showBanner,
  );
}
