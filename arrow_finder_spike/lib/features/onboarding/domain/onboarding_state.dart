/// Estado do onboarding armazenado localmente
class OnboardingState {
  /// Se o onboarding foi completado
  final bool isCompleted;

  /// Timestamp de quando foi completado (para analytics futura)
  final DateTime? completedAt;

  /// Slide onde o usuário parou (para retomar se interrompido - AC6)
  final int lastSeenSlide;

  const OnboardingState({
    this.isCompleted = false,
    this.completedAt,
    this.lastSeenSlide = 0,
  });

  OnboardingState copyWith({
    bool? isCompleted,
    DateTime? completedAt,
    int? lastSeenSlide,
  }) {
    return OnboardingState(
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: completedAt ?? this.completedAt,
      lastSeenSlide: lastSeenSlide ?? this.lastSeenSlide,
    );
  }
}
