// Run from apps/number_gym with flutter run -t lib/preview_five.dart.
import 'package:flutter/material.dart';
import 'features/training/ui/widgets/five_mascot.dart';

void main() => runApp(
  const MaterialApp(debugShowCheckedModeBanner: false, home: _Gallery()),
);

class _Gallery extends StatefulWidget {
  const _Gallery();
  @override
  State<_Gallery> createState() => _GalleryState();
}

class _GalleryState extends State<_Gallery> {
  FiveAction action = FiveAction.idle;
  int replay = 0;
  void play(FiveAction next) => setState(() {
    action = next;
    replay++;
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xfff1f8ff),
    appBar: AppBar(title: const Text('NumberGym · Five')),
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: FiveMascot(action, key: ValueKey(replay)),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () => play(action),
            icon: const Icon(Icons.replay),
            label: Text(
              '${action.name} · ${action.duration.inMilliseconds} ms',
            ),
          ),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  for (final next in FiveAction.values)
                    ChoiceChip(
                      label: Text(next.name),
                      selected: action == next,
                      onSelected: (_) => play(next),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
