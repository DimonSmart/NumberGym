# Technical specification

## 1. Product purpose

Numbers Gym trains spoken and recognition skills with short cards:
- pronunciation;
- listening;
- multiple-choice transformations (value <-> text);

## 2. Supported languages

- English (`en`)
- Spanish (`es`)
- French (`fr`)
- German (`de`)
- Hebrew (`he`)

All progress and settings are scoped by selected language.

## 3. Training content

### 3.1 Numbers

- digits: `0..9`
- base: `10..99`
- hundreds: `100..900` (step 100)
- thousands: `1000..9000` (step 1000)

### 3.2 Time

- `timeExact`
- `timeQuarter`
- `timeHalf`
- `timeRandom`

### 3.3 Phone formats

- `phone33x3`
- `phone3222`
- `phone2322`

## 4. Learning methods

- `numberPronunciation`
- `valueToText`
- `textToValue`
- `listening`

Compatibility matrix: `Docs/itemtype_learning_method.md`.

## 5. Session and scheduling rules

[IDD-0005](../.idd/intent/IDD-0005.spec-learning-progress-and-gamification.md) is the authoritative behavior for scheduling, mastery, sessions, streaks and rewards.

## 6. Progress and mastery

Progress stores stable card IDs, lifetime counts, exact recent outcomes, daily time clusters and earned mastery. The shared trainer owns calculations; content provides mastery thresholds and labels.

## 7. Task availability

- Speech tasks require speech recognition availability.
- Listening tasks require TTS availability for selected language.
- Multiple-choice modes remain usable without internet. Voice-dependent modes
  depend on locally available speech recognition or TTS services.

If forced debug method/type is incompatible or unavailable, session is paused
with explicit error text.

## 8. Settings (local)

Stored values include:
- language;
- answer duration;
- hint streak threshold;
- forced debug learning method (debug only);
- forced debug item type (debug only);
- selected TTS voice per language;
- daily session stats per language;
- study streak per language.

## 9. Statistics

The app shows:
- total and learned card counts;
- daily completion summary;
- session stats;
- streak snapshot;
- queue diagnostics from progress data.

## 10. Session lifecycle behavior

- Start: warm availability, reset session counters, attach first runtime.
- Completion: record progress, show feedback, optionally queue celebration.
- Pause/overlay: dispose active runtime and disable keep-awake.
- Stop: persist session stats, clear runtime/feedback, reset selection state.

## 11. Out of scope right now

- Automatic review of already learned cards in normal flow.
- Cloud sync.
- Multi-device conflict resolution.
