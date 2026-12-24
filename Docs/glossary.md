# Domain glossary

- Card: one training item with prompt, accepted answers, and item type.
- Card ID (`TrainingItemId`): stable key built from item type plus value/time.
- Item type (`TrainingItemType`): content category (`digits`, `timeRandom`, `phone3222`, etc.).
- Learning method (`LearningMethod`): interaction type (`numberPronunciation`, `listening`, etc.).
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
