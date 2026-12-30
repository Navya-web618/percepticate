class RankTier {
  final int minXp;
  final String title;

  const RankTier(this.minXp, this.title);
}

class RankSnapshot {
  final String title;
  final int xp;
  final int nextXp;
  final double progress;

  const RankSnapshot({
    required this.title,
    required this.xp,
    required this.nextXp,
    required this.progress,
  });
}

class RankStore {
  static const List<RankTier> tiers = [
    RankTier(0, 'Apprentice'),
    RankTier(200, 'Stonecutter'),
    RankTier(500, 'Drafter'),
    RankTier(950, 'Architect'),
    RankTier(1500, 'Grandmaster'),
  ];

  int xp = 0;
  int endlessBest = 0;
  final Map<String, int> starsByStage = {};

  int get totalStars => starsByStage.values.fold(0, (a, b) => a + b);

  RankSnapshot get snapshot {
    RankTier current = tiers.first;
    RankTier? next = tiers[1];
    for (int i = 0; i < tiers.length; i++) {
      if (xp >= tiers[i].minXp) {
        current = tiers[i];
        next = (i + 1 < tiers.length) ? tiers[i + 1] : null;
      }
    }
    final progress = next == null
        ? 1.0
        : ((xp - current.minXp) / (next.minXp - current.minXp)).clamp(0.0, 1.0);
    return RankSnapshot(
      title: current.title,
      xp: xp,
      nextXp: next?.minXp ?? current.minXp,
      progress: progress,
    );
  }

  void recordWin({
    required String stageKey,
    required int stars,
    required int xpGain,
    int? endlessRound,
  }) {
    final prev = starsByStage[stageKey] ?? 0;
    if (stars > prev) {
      starsByStage[stageKey] = stars;
    }
    xp += xpGain;
    if (endlessRound != null && endlessRound > endlessBest) {
      endlessBest = endlessRound;
    }
  }
}
