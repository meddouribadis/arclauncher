/*
 * FLauncher
 * Copyright (C) 2021 Étienne Fesser
 *
 * This program is free software: you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation, either version 3 of the License, or
 * (at your option) any later version.
 *
 * This program is distributed in the hope that it will be useful,
 * but WITHOUT ANY WARRANTY; without even the implied warranty of
 * MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE. See the
 * GNU General Public License for more details.
 *
 * You should have received a copy of the GNU General Public License
 * along with this program. If not, see <https://www.gnu.org/licenses/>.
 */

import 'package:arclauncher/models/watch_next_item.dart';
import 'package:arclauncher/actions.dart';
import 'package:arclauncher/providers/settings_service.dart';
import 'package:arclauncher/providers/apps_service.dart';
import 'package:arclauncher/providers/watch_next_service.dart';
import 'package:arclauncher/widgets/app_card.dart';
import 'package:arclauncher/widgets/app_card_contour_painter.dart';
import 'package:arclauncher/widgets/watch_next_hero.dart';
import 'package:arclauncher/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

void _playFocusSound(BuildContext context) {
  final settingsService = context.read<SettingsService>();
  if (settingsService.appKeyClickEnabled) {
    Feedback.forTap(context);
  } else {
    context.findRenderObject()?.sendSemanticsEvent(const TapSemanticEvent());
  }
}

const double _kWatchNextItemWidth = 320;
const double _kWatchNextItemHeight = 180;
const double _kWatchNextItemSpacing = 24;
const double _kWatchNextRowVerticalPadding = 16;
const double _kWatchNextCleanRowHeight =
    _kWatchNextItemHeight + 2 * _kWatchNextRowVerticalPadding;
const double _kWatchNextCleanBottomSpacing = 12;
const double kWatchNextCleanSectionHeight =
    _kWatchNextCleanRowHeight + _kWatchNextCleanBottomSpacing;
const double _kWatchNextHorizontalPadding =
    kLauncherSectionHorizontalPadding + kAppCardHorizontalPadding;

class WatchNextRow extends StatelessWidget {
  final bool isFirstSection;
  final bool isAboveDock;
  final VoidCallback? onItemFocused;

  const WatchNextRow({
    super.key,
    this.isFirstSection = false,
    this.isAboveDock = false,
    this.onItemFocused,
  });

  @override
  Widget build(BuildContext context) {
    final showWatchNext = context.select<SettingsService, bool>((s) => s.showWatchNextSection);

    if (!showWatchNext) {
      return const SizedBox.shrink();
    }

    return Selector<WatchNextService, ({bool hasPermission, List<WatchNextItem> items})>(
      selector: (_, service) => (
        hasPermission: service.hasPermission,
        items: service.items,
      ),
      builder: (context, data, child) {
        final localizations = AppLocalizations.of(context)!;
        final watchNextService = context.read<WatchNextService>();

        if (!data.hasPermission) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _WatchNextSectionTitle(title: localizations.watchNextSectionTitle),
              _WatchNextPermissionBanner(
                onGrant: () => watchNextService.requestPermission(),
                onRecheck: () => watchNextService.refreshPermissionAndItems(),
              ),
              const SizedBox(height: 12),
            ],
          );
        }

        if (data.items.isEmpty) {
          return const SizedBox.shrink();
        }

        final isBigPicture = context.select<SettingsService, bool>((s) => s.watchNextBigPictureMode);

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isBigPicture)
              WatchNextHero(
                items: data.items,
                isFirstSection: isFirstSection,
                handleUpNavigationToSettings: isAboveDock,
                onItemFocused: onItemFocused,
              )
            else
              _WatchNextCleanRow(
                items: data.items,
                isFirstSection: isFirstSection,
                handleUpNavigationToSettings: isAboveDock,
                onItemFocused: onItemFocused,
              ),
            SizedBox(height: isBigPicture ? 16 : _kWatchNextCleanBottomSpacing),
          ],
        );
      },
    );
  }
}

class _WatchNextSectionTitle extends StatelessWidget {
  final String title;

  const _WatchNextSectionTitle({required this.title});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 40, bottom: 8, top: 8),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleLarge!.copyWith(
          shadows: const [
            Shadow(
              color: Colors.black54,
              offset: Offset(1, 1),
              blurRadius: 8,
            ),
          ],
        ),
      ),
    );
  }
}

class _WatchNextPermissionBanner extends StatelessWidget {
  final VoidCallback onGrant;
  final VoidCallback onRecheck;

  const _WatchNextPermissionBanner({
    required this.onGrant,
    required this.onRecheck,
  });

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              const Icon(Icons.tv, size: 36),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      localizations.watchNextPermissionTitle,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      localizations.watchNextPermissionBody,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  ElevatedButton.icon(
                    autofocus: true,
                    onPressed: onGrant,
                    icon: const Icon(Icons.lock_open),
                    label: Text(localizations.watchNextGrantPermission),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: onRecheck,
                    icon: const Icon(Icons.refresh),
                    label: Text(localizations.watchNextCheckPermission),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WatchNextCleanRow extends StatefulWidget {
  final List<WatchNextItem> items;
  final bool isFirstSection;
  final bool handleUpNavigationToSettings;
  final VoidCallback? onItemFocused;

  const _WatchNextCleanRow({
    required this.items,
    this.isFirstSection = false,
    this.handleUpNavigationToSettings = false,
    this.onItemFocused,
  });

  @override
  State<_WatchNextCleanRow> createState() => _WatchNextCleanRowState();
}

class _WatchNextCleanRowState extends State<_WatchNextCleanRow> {
  final ScrollController _scrollController = ScrollController();
  final List<FocusNode> _focusNodes = [];
  double? _lastScrollTarget;

  @override
  void initState() {
    super.initState();
    _createFocusNodes();
  }

  @override
  void didUpdateWidget(covariant _WatchNextCleanRow oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.items.length != widget.items.length) {
      _disposeFocusNodes();
      _createFocusNodes();
    }
  }

  void _createFocusNodes() {
    _focusNodes.clear();
    for (int i = 0; i < widget.items.length; i++) {
      _focusNodes.add(FocusNode());
    }
  }

  void _disposeFocusNodes() {
    for (var node in _focusNodes) {
      node.dispose();
    }
    _focusNodes.clear();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _disposeFocusNodes();
    super.dispose();
  }

  KeyEventResult _handleNavigationKey(int index, LogicalKeyboardKey key) {
    if (key == LogicalKeyboardKey.arrowRight && index < widget.items.length - 1) {
      _focusNodes[index + 1].requestFocus();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft && index > 0) {
      _focusNodes[index - 1].requestFocus();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onFocusChanged(int index, bool focused) {
    if (focused) {
      widget.onItemFocused?.call();
      _scrollToIndex(index);
    }
  }

  void _scrollToIndex(int index) {
    if (!_scrollController.hasClients) return;

    final position = _scrollController.position;
    final viewportWidth = position.viewportDimension;
    final slotWidth = _kWatchNextItemWidth + _kWatchNextItemSpacing;

    final cardStart = _kWatchNextHorizontalPadding + index * slotWidth;
    final cardCenter = cardStart + _kWatchNextItemWidth / 2;
    final targetOffset = (cardCenter - viewportWidth / 2).clamp(
      position.minScrollExtent,
      position.maxScrollExtent,
    );

    const minDelta = 8.0;
    if ((position.pixels - targetOffset).abs() < minDelta) {
      return;
    }
    if (_lastScrollTarget != null && (_lastScrollTarget! - targetOffset).abs() < minDelta) {
      return;
    }

    _lastScrollTarget = targetOffset;
    position.animateTo(
      targetOffset,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: _kWatchNextCleanRowHeight,
      child: ListView.builder(
        controller: _scrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(
          horizontal: _kWatchNextHorizontalPadding,
          vertical: _kWatchNextRowVerticalPadding,
        ),
        itemExtent: _kWatchNextItemWidth + _kWatchNextItemSpacing,
        addSemanticIndexes: false,
        addRepaintBoundaries: true,
        itemCount: widget.items.length,
        itemBuilder: (context, index) {
          final item = widget.items[index];
          return _WatchNextCard(
            item: item,
            focusNode: _focusNodes[index],
            autofocus: widget.isFirstSection && index == 0,
            onFocusChanged: (focused) => _onFocusChanged(index, focused),
            onNavigationKey: (key) => _handleNavigationKey(index, key),
            handleUpNavigationToSettings: widget.handleUpNavigationToSettings,
          );
        },
      ),
    );
  }
}

class _WatchNextCard extends StatefulWidget {
  final WatchNextItem item;
  final FocusNode focusNode;
  final bool autofocus;
  final ValueChanged<bool> onFocusChanged;
  final KeyEventResult Function(LogicalKeyboardKey key) onNavigationKey;
  final bool handleUpNavigationToSettings;

  const _WatchNextCard({
    required this.item,
    required this.focusNode,
    this.autofocus = false,
    required this.onFocusChanged,
    required this.onNavigationKey,
    this.handleUpNavigationToSettings = false,
  });

  @override
  State<_WatchNextCard> createState() => _WatchNextCardState();
}

class _WatchNextCardState extends State<_WatchNextCard> {
  bool _isHovered = false;
  bool _clicked = false;
  static const double _focusedScale = 1.06;
  static const double _focusedLift = -4.0;

  @override
  void initState() {
    super.initState();
    final uri = context.read<WatchNextService>().getPosterUriForItem(widget.item);
    context.read<WatchNextService>().ensurePosterLoaded(uri);
  }

  @override
  void didUpdateWidget(covariant _WatchNextCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.focusNode != widget.focusNode) {
      _isHovered = widget.focusNode.hasFocus;
    }
    final oldUri = context.read<WatchNextService>().getPosterUriForItem(oldWidget.item);
    final newUri = context.read<WatchNextService>().getPosterUriForItem(widget.item);
    if (oldUri != newUri) {
      context.read<WatchNextService>().ensurePosterLoaded(newUri);
    }
  }

  void _handleTap() {
    _triggerLaunchWithFeedback();
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is KeyDownEvent) {
      switch (event.logicalKey) {
        case LogicalKeyboardKey.arrowLeft:
        case LogicalKeyboardKey.arrowRight:
          return widget.onNavigationKey(event.logicalKey);
        case LogicalKeyboardKey.arrowUp:
          if (widget.handleUpNavigationToSettings) {
            Actions.invoke(context, const MoveFocusToSettingsIntent());
            return KeyEventResult.handled;
          }
          break;
        case LogicalKeyboardKey.select:
        case LogicalKeyboardKey.enter:
          _triggerLaunchWithFeedback();
          return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void _triggerLaunchWithFeedback() {
    if (_clicked) return;
    setState(() => _clicked = true);
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted) return;
      context.read<WatchNextService>().launchItem(widget.item);
      Future.delayed(const Duration(milliseconds: 500), () {
        if (mounted) {
          setState(() => _clicked = false);
        }
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final (posterData, posterLoadFailed) = context.select<WatchNextService, (Uint8List?, bool)>(
      (service) {
        final uri = service.getPosterUriForItem(widget.item);
        return (
          service.getCachedPoster(uri),
          service.hasPosterLoadFailed(uri),
        );
      },
    );
    final targetScale = _clicked ? 0.97 : (_isHovered ? _focusedScale : 1.0);
    final targetLift = _isHovered && !_clicked ? _focusedLift : 0.0;
    final (bool showFocusBorders, double borderThickness) = context.select<SettingsService, (bool, double)>(
      (s) => (s.showFocusBorders, s.focusBorderThickness),
    );


    return Padding(
      padding: const EdgeInsets.only(right: _kWatchNextItemSpacing),
      child: RepaintBoundary(
        child: Focus(
          focusNode: widget.focusNode,
          autofocus: widget.autofocus,
          onKeyEvent: _handleKeyEvent,
          onFocusChange: (focused) {
            if (_isHovered == focused) return;
            setState(() => _isHovered = focused);
            if (focused) {
              _playFocusSound(context);
            }
            widget.onFocusChanged(focused);
          },
          child: GestureDetector(
            onTap: _handleTap,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: targetLift),
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              builder: (context, lift, child) {
                return Transform.translate(offset: Offset(0, lift), child: child);
              },
              child: AnimatedScale(
                scale: targetScale,
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                child: Card(
                  margin: EdgeInsets.zero,
                  color: Colors.transparent,
                  elevation: 0,
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: SizedBox(
                    width: _kWatchNextItemWidth,
                    height: _kWatchNextItemHeight,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildPoster(posterData, posterLoadFailed),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          child: _buildCardLabels(showDescription: _isHovered),
                        ),
                        if (_isHovered) _buildProgressIndicator(),
                        if (_isHovered && showFocusBorders)
                          IgnorePointer(
                            child: CustomPaint(
                              foregroundPainter: AppCardContourPainter(
                                radius: 8,
                                strokeWidth: borderThickness,
                                accentColor: Theme.of(context).colorScheme.primary,
                              ),
                              child: const SizedBox.expand(),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPoster(Uint8List? posterData, bool posterLoadFailed) {
    if (posterData != null) {
      final scale = MediaQuery.devicePixelRatioOf(context).clamp(1.0, 2.0);
      return Image(
        image: ResizeImage(
          MemoryImage(posterData),
          width: (_kWatchNextItemWidth * scale).round(),
          height: (_kWatchNextItemHeight * scale).round(),
          policy: ResizeImagePolicy.fit,
        ),
        fit: BoxFit.contain,
        filterQuality: FilterQuality.medium,
      );
    }

    return widget.item.posterUri != null && !posterLoadFailed
        ? const Center(child: CircularProgressIndicator(strokeWidth: 2))
        : _buildFallbackWidget();
  }

  String _sourceLabel() {
    final package = widget.item.packageName;
    final app = package == null
        ? null
        : context.watch<AppsService>().getApplication(package);
    final label = widget.item.metadataLabel(app?.name);
    return label.isNotEmpty
        ? label
        : AppLocalizations.of(context)!.watchNextSectionTitle;
  }

  Widget _buildFallbackWidget() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(
          Icons.play_circle_outline,
          size: 40,
          color: Colors.white70,
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Column(
            children: [
              Text(
                widget.item.title,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                _sourceLabel(),
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCardLabels({required bool showDescription}) {

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            widget.item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              shadows: [Shadow(color: Colors.black, blurRadius: 5)],
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            _sourceLabel(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              shadows: [Shadow(color: Colors.black, blurRadius: 5)],
              fontSize: 10,
            ),
          ),
          if (showDescription && widget.item.description != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                widget.item.description!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  shadows: [Shadow(color: Colors.black, blurRadius: 5)],
                  fontSize: 10,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    if (widget.item.progressPercent == null || widget.item.progressPercent == 0) {
      return const SizedBox.shrink();
    }

    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: LinearProgressIndicator(
        value: widget.item.progressPercent! / 100.0,
        backgroundColor: Colors.white24,
        valueColor: AlwaysStoppedAnimation<Color>(
          Theme.of(context).colorScheme.primary,
        ),
        minHeight: 3,
      ),
    );
  }
}
