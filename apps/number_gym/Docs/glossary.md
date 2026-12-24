# Domain glossary

- Exercise card: one training card with prompt, accepted answers, mode specs, and optional dynamic resolver.
- Exercise ID (`ExerciseId`): stable key built from `moduleId`, `familyId`, and `variantId`.
- Exercise family (`ExerciseFamily`): stable content boundary such as `digits`, `timeRandom`, or `phone3222`.
- Exercise mode (`ExerciseMode`): interaction type such as `speak`, `listenAndChoose`, or `chooseFromPrompt`.
- Progress ID: stable key used for mastery tracking even when displayed content is generated dynamically.
- Dynamic resolver: per-card function that re-materializes dynamic content without changing progress ownership.
- Cluster: aggregated attempts made within a short time gap on the same local date.
- Cluster gap: max gap that still keeps attempts in same cluster.
- Mastery window: recent attempts window used to compute recent accuracy.
- Learned: state reached when minimum submitted answers and exact recent target accuracy are satisfied on a correct answer.
- Learned exclusion policy: learned cards are not scheduled in normal flow.
- Daily goal: 50 submitted answers; additional practice is optional.
- Daily new-card limit: soft cap for cards first introduced today.
- Cooldown: temporary penalty for cards shown recently.
- Weakness boost: extra weight for cards below target accuracy.
- Session block: 50 submitted answers, irrespective of how often the screen is opened.
- Session stats: full blocks, submitted answers and practice duration recorded for the day.
- Streak: count of consecutive local days with at least one full block.
