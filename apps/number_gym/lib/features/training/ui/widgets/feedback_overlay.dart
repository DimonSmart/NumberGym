import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lottie/lottie.dart';

import 'package:trainer_core/trainer_core.dart'
    show TrainingFeedback, TrainingOutcome;

import '../view_models/training_feedback_view_model.dart';

class FeedbackOverlay extends StatefulWidget {
  const FeedbackOverlay({
    super.key,
    required this.feedback,
    required this.accentColor,
    required this.successAssetPrefix,
    required this.fallbackSuccessAsset,
    this.animationSize = 240,
  });

  final TrainingFeedback feedback;
  final Color accentColor;
  final String successAssetPrefix;
  final String fallbackSuccessAsset;
  final double animationSize;

  @override
  State<FeedbackOverlay> createState() => _FeedbackOverlayState();
}

class _FeedbackOverlayState extends State<FeedbackOverlay>
    with SingleTickerProviderStateMixin {
  final Random _random = Random();
  final Map<String, Future<ByteData>> _assetLoads = {};
  static const double _speedMultiplier = 1.5;
  List<String> _successAssets = const [];
  String? _activeAsset;
  bool _manifestReady = false;
  Set<String> _availableAssets = const {};
  AnimationController? _animationController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(vsync: this);
    _selectAssetForFeedback();
    _loadSuccessAssets();
  }

  @override
  void didUpdateWidget(FeedbackOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feedback != widget.feedback) {
      _selectAssetForFeedback();
    }
  }

  @override
  void dispose() {
    _animationController?.dispose();
    super.dispose();
  }

  Future<void> _loadSuccessAssets() async {
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final allAssets = manifest.listAssets();
      final assets =
          allAssets
              .where(
                (key) =>
                    key.startsWith(widget.successAssetPrefix) &&
                    key.endsWith('.json'),
              )
              .toList()
            ..sort();
      if (!mounted) return;
      setState(() {
        _successAssets = assets;
        _availableAssets = allAssets.toSet();
        _manifestReady = true;
      });
      _selectAssetForFeedback();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _successAssets = const [];
        _availableAssets = const {};
        _manifestReady = true;
      });
    }
  }

  void _selectAssetForFeedback() {
    final feedback = widget.feedback;
    String? asset;
    if (feedback.outcome == TrainingOutcome.correct) {
      final pool = _successAssets.isEmpty
          ? [widget.fallbackSuccessAsset]
          : _successAssets;
      final candidate = pool[_random.nextInt(pool.length)];
      asset = _canUseAsset(candidate) ? candidate : null;
    } else {
      asset = null;
    }
    if (_activeAsset == asset) return;
    if (mounted) {
      setState(() {
        _activeAsset = asset;
      });
    } else {
      _activeAsset = asset;
    }
    _animationController?.reset();
  }

  @override
  Widget build(BuildContext context) {
    final asset =
        _activeAsset ??
        (widget.feedback.outcome == TrainingOutcome.correct
            ? widget.fallbackSuccessAsset
            : null);
    final theme = Theme.of(context);

    return ColoredBox(
      color: theme.colorScheme.surface.withValues(alpha: 0.92),
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: widget.animationSize,
                height: widget.animationSize,
                child: _buildAnimation(
                  asset: asset,
                  fallbackIcon:
                      widget.feedback.outcome == TrainingOutcome.correct
                      ? Icons.check_circle
                      : Icons.cancel,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                TrainingFeedbackViewModel.feedbackTextFor(
                  widget.feedback.outcome,
                ),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: widget.accentColor,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              if (widget.feedback.correctAnswer case final answer?) ...[
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Text(
                    'Correct answer: $answer',
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimation({
    required String? asset,
    required IconData fallbackIcon,
  }) {
    final fallbackSize = _resolveFallbackIconSize();
    if (!_manifestReady || asset == null || !_availableAssets.contains(asset)) {
      return _buildFallbackIcon(fallbackIcon, size: fallbackSize);
    }
    final future = _assetLoads.putIfAbsent(asset, () => rootBundle.load(asset));
    return FutureBuilder<ByteData>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _buildFallbackIcon(fallbackIcon, size: fallbackSize);
        }
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }
        return Lottie.memory(
          snapshot.data!.buffer.asUint8List(),
          controller: _animationController,
          repeat: false,
          fit: BoxFit.contain,
          onLoaded: (composition) {
            if (!mounted || _animationController == null) return;
            final targetMillis = max(
              1,
              (composition.duration.inMilliseconds / _speedMultiplier).round(),
            );
            _animationController!
              ..duration = Duration(milliseconds: targetMillis)
              ..forward(from: 0);
          },
        );
      },
    );
  }

  Widget _buildFallbackIcon(IconData icon, {required double size}) {
    return Center(
      child: Icon(icon, size: size, color: widget.accentColor),
    );
  }

  double _resolveFallbackIconSize() {
    final size = widget.animationSize * 0.6;
    if (size < 120) return 120;
    if (size > 220) return 220;
    return size;
  }

  bool _canUseAsset(String asset) {
    if (!_manifestReady) return false;
    return _availableAssets.contains(asset);
  }
}
