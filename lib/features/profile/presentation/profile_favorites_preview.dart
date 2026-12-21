import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'package:cronicle/shared/widgets/eva_style.dart';
import 'package:cronicle/shared/widgets/signal_style.dart';

class ProfileFavPreviewThumb {
  const ProfileFavPreviewThumb({this.imageUrl, required this.fallbackIcon});

  final String? imageUrl;
  final IconData fallbackIcon;
}

class ProfileFavoritesPreviewRow extends StatelessWidget {
  const ProfileFavoritesPreviewRow({
    super.key,
    required this.index,
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.count,
    required this.thumbs,
    required this.onTap,
  });

  final int index;
  final IconData icon;
  final Color iconColor;
  final String title;
  final int count;
  final List<ProfileFavPreviewThumb> thumbs;
  final VoidCallback onTap;

  static const double thumbWidth = 38;
  static const double thumbHeight = 56;
  static const double _thumbGap = 5;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final orange = nervOrange(Theme.of(context).brightness);
    return SignalSurface(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                signalIndex(index),
                style: signalFont(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.8,
                  color: orange,
                ),
              ),
              const SizedBox(width: 6),
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '// ${title.toUpperCase()}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: signalFont(
                    fontSize: 11,
                    letterSpacing: 1.1,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),
              Text(
                '$count',
                style: signalFont(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.4,
                  color: orange,
                ),
              ),
              Icon(
                Icons.chevron_right_sharp,
                color: cs.onSurfaceVariant,
                size: 22,
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (thumbs.isEmpty)
            const SizedBox(height: thumbHeight)
          else
            SizedBox(
              height: thumbHeight,
              child: Row(
                children: [
                  for (
                    var i = 0;
                    i < (thumbs.length < 5 ? thumbs.length : 5);
                    i++
                  ) ...[
                    if (i > 0) const SizedBox(width: _thumbGap),
                    Expanded(
                      child: _ThumbCell(
                        thumb: thumbs[i],
                        colorScheme: cs,
                        showMoreBadge:
                            i == (thumbs.length < 5 ? thumbs.length : 5) - 1 &&
                            thumbs.length > 5,
                        moreCount: thumbs.length - 5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _ThumbCell extends StatelessWidget {
  const _ThumbCell({
    required this.thumb,
    required this.colorScheme,
    this.showMoreBadge = false,
    this.moreCount = 0,
  });

  final ProfileFavPreviewThumb thumb;
  final ColorScheme colorScheme;
  final bool showMoreBadge;
  final int moreCount;

  @override
  Widget build(BuildContext context) {
    final t = thumb;
    final child = (t.imageUrl != null && t.imageUrl!.isNotEmpty)
        ? CachedNetworkImage(
            imageUrl: t.imageUrl!,
            width: double.infinity,
            height: double.infinity,
            fit: BoxFit.cover,
            errorWidget: (context, url, error) =>
                _fallbackBox(colorScheme, t.fallbackIcon),
          )
        : _fallbackBox(colorScheme, t.fallbackIcon);

    final image = Material(
      color: colorScheme.surfaceContainerHighest,
      shape: signalChamfer(8, radius: 3, bevelBottomLeft: false),
      clipBehavior: Clip.antiAlias,
      child: SizedBox.expand(child: child),
    );

    if (!showMoreBadge || moreCount <= 0) {
      return image;
    }

    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        Positioned.fill(child: image),
        Positioned(
          right: 2,
          bottom: 2,
          child: DecoratedBox(
            decoration: BoxDecoration(color: const Color(0xE6101014)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: Text(
                '+$moreCount',
                style: signalFont(
                  fontSize: 10,
                  letterSpacing: 0.4,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _fallbackBox(ColorScheme cs, IconData i) {
    return SizedBox.expand(
      child: ColoredBox(
        color: cs.surfaceContainerHighest,
        child: Center(child: Icon(i, size: 20, color: cs.onSurfaceVariant)),
      ),
    );
  }
}
