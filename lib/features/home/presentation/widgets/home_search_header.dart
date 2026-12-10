import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import '../../../comparison/presentation/providers/comparison_provider.dart';

class HomeSearchHeader extends ConsumerStatefulWidget {
  const HomeSearchHeader({
    super.key,
    required this.onTap,
    required this.topInset,
  });

  final VoidCallback onTap;
  final double topInset;

  @override
  ConsumerState<HomeSearchHeader> createState() => _HomeSearchHeaderState();
}

class _HomeSearchHeaderState extends ConsumerState<HomeSearchHeader> {
  late final stt.SpeechToText _speech;

  bool _isListening = false;
  bool _isAvailable = false;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
  }

  Future<void> _startVoiceSearch() async {
    try {
      _isAvailable = await _speech.initialize(
        onStatus: (status) {
          if (mounted) {
            setState(() {
              _isListening = status == 'listening';
            });
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() => _isListening = false);

            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Speech recognition error: ${error.errorMsg}'),
              ),
            );
          }
        },
      );

      if (!_isAvailable) {
        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Speech recognition is not available on this device.',
            ),
          ),
        );
        return;
      }

      if (_isListening) {
        await _speech.stop();
        return;
      }

      await _speech.listen(
        listenOptions: stt.SpeechListenOptions(
          listenFor: const Duration(seconds: 30),
          pauseFor: const Duration(seconds: 3),
        ),
        onResult: (result) {
          if (result.finalResult) {
            final query = result.recognizedWords.trim();

            if (query.isNotEmpty && mounted) {
              setState(() => _isListening = false);

              _speech.stop();

              context.push(
                '/search/results?q=${Uri.encodeQueryComponent(query)}',
              );
            }
          }
        },
      );

      if (mounted) {
        setState(() => _isListening = true);
      }
    } catch (error) {
      if (!mounted) return;

      setState(() => _isListening = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to start voice search: $error')),
      );
    }
  }

  @override
  void dispose() {
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCompareSelected = ref.watch(comparisonProvider).isNotEmpty;

    return SliverPersistentHeader(
      pinned: true,
      floating: true,
      delegate: _HomeSearchHeaderDelegate(
        onTap: widget.onTap,
        onMicTap: _startVoiceSearch,
        isListening: _isListening,
        topInset: widget.topInset,
        isCompareSelected: isCompareSelected,
      ),
    );
  }
}

class _HomeSearchHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _HomeSearchHeaderDelegate({
    required this.onTap,
    required this.onMicTap,
    required this.isListening,
    required this.topInset,
    required this.isCompareSelected,
  });

  final VoidCallback onTap;
  final VoidCallback onMicTap;
  final bool isListening;
  final double topInset;
  final bool isCompareSelected;

  static const double toolbarHeight = 56;
  static const double searchAreaHeight = 72;

  @override
  double get minExtent => topInset + searchAreaHeight;

  @override
  double get maxExtent => topInset + toolbarHeight + searchAreaHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final colorScheme = Theme.of(context).colorScheme;

    final progress = Curves.easeInOutCubic.transform(
      (shrinkOffset / toolbarHeight).clamp(0.0, 1.0),
    );

    final showCompare = shrinkOffset > 1;

    return ClipRect(
      child: Stack(
        children: [
          Positioned.fill(
            child: ShaderMask(
              blendMode: BlendMode.dstIn,
              shaderCallback: (bounds) {
                return const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white, Colors.white, Colors.transparent],
                  stops: [0.0, 0.45, 1.0],
                ).createShader(bounds);
              },
              child: BackdropFilter(
                filter: ui.ImageFilter.blur(sigmaX: 1.5, sigmaY: 1.5),
                child: Container(
                  color: colorScheme.surface.withValues(alpha: 0.72),
                ),
              ),
            ),
          ),

          Positioned(
            top: topInset,
            left: 0,
            right: 0,
            height: toolbarHeight,
            child: IgnorePointer(
              ignoring: progress > 0.95,
              child: Opacity(
                opacity: 1.0 - progress,
                child: Transform.translate(
                  offset: Offset(0, -toolbarHeight * progress),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        'TechShop',
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),

          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: searchAreaHeight,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(30),
                      child: Material(
                        color: colorScheme.surface.withValues(alpha: 0.94),
                        child: Container(
                          height: 56,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(30),
                            border: Border.all(
                              color: colorScheme.outlineVariant.withValues(
                                alpha: 0.65,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: onTap,
                                  borderRadius: BorderRadius.circular(30),
                                  child: Padding(
                                    padding: const EdgeInsets.only(left: 16),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.search,
                                          size: 25,
                                          color: colorScheme.onSurface,
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Text(
                                            'Search products, brands and categories',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 15,
                                              color:
                                                  colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),

                              AnimatedContainer(
                                duration: const Duration(milliseconds: 200),
                                decoration: BoxDecoration(
                                  color: isListening
                                      ? colorScheme.primaryContainer
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                ),
                                child: IconButton(
                                  tooltip: isListening
                                      ? 'Stop voice search'
                                      : 'Search by voice',
                                  onPressed: onMicTap,
                                  icon: Icon(
                                    isListening
                                        ? Icons.mic
                                        : Icons.mic_none_rounded,
                                    color: isListening
                                        ? colorScheme.primary
                                        : colorScheme.onSurface,
                                    size: 23,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),

                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    width: showCompare ? 44 : 0,
                    child: AnimatedOpacity(
                      duration: const Duration(milliseconds: 200),
                      opacity: showCompare ? 1 : 0,
                      child: showCompare
                          ? Padding(
                              padding: const EdgeInsets.only(left: 4),
                              child: Material(
                                color: isCompareSelected
                                    ? colorScheme.primary
                                    : Colors.transparent,
                                shape: const CircleBorder(),
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: () {
                                    context.push('/compare');
                                  },
                                  child: SizedBox(
                                    width: 40,
                                    height: 40,
                                    child: Icon(
                                      Icons.compare_arrows_rounded,
                                      size: 25,
                                      weight: isCompareSelected ? 700 : 400,
                                      color: isCompareSelected
                                          ? colorScheme.onPrimary
                                          : colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _HomeSearchHeaderDelegate oldDelegate) {
    return oldDelegate.onTap != onTap ||
        oldDelegate.onMicTap != onMicTap ||
        oldDelegate.isListening != isListening ||
        oldDelegate.topInset != topInset ||
        oldDelegate.isCompareSelected != isCompareSelected;
  }
}
