import 'package:flutter/material.dart';

import '../design/tokens.dart';
import 'app_icons.dart';

/// Standard screen: 64 dp header (title, optional subtitle, trailing actions), then a
/// scrollable body with 16 dp side padding, centred and capped in width on tablets.
/// [onRefresh] adds pull-to-refresh. [bottom] is a sticky action area above the nav bar.
class AppScreen extends StatelessWidget {
  const AppScreen({
    super.key,
    required this.title,
    required this.body,
    this.subtitle,
    this.actions = const [],
    this.below,
    this.onRefresh,
    this.showBack = false,
    this.bottom,
    this.scrollable = true,
  });

  final String title;
  final String? subtitle;
  final List<Widget> actions;

  /// Under the header, outside the scroll (e.g. the field switcher).
  final Widget? below;
  final Widget body;
  final Future<void> Function()? onRefresh;
  final bool showBack;
  final Widget? bottom;
  final bool scrollable;

  @override
  Widget build(BuildContext context) {
    final space = context.space;
    final content = Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: context.shape.maxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(space.s4, space.s4, space.s4, space.s6),
          child: body,
        ),
      ),
    );

    Widget scroll = scrollable
        ? CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [SliverToBoxAdapter(child: content)],
          )
        : content;
    if (onRefresh != null && scrollable) {
      scroll = RefreshIndicator(
        onRefresh: onRefresh!,
        color: context.colors.brandSolid,
        backgroundColor: context.colors.surface,
        child: scroll,
      );
    }

    final scaffold = Scaffold(
      backgroundColor: context.colors.canvas,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            ScreenHeader(title: title, subtitle: subtitle, actions: actions, showBack: showBack),
            if (below != null)
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: context.shape.maxContentWidth),
                  child: Padding(padding: EdgeInsets.symmetric(horizontal: space.s4), child: below),
                ),
              ),
            Expanded(child: scroll),
          ],
        ),
      ),
      bottomNavigationBar: bottom == null
          ? null
          : SafeArea(
              top: false,
              child: Container(
                padding: EdgeInsets.fromLTRB(space.s4, space.s3, space.s4, space.s3),
                decoration: BoxDecoration(
                  color: context.colors.surface,
                  border: Border(top: BorderSide(color: context.colors.borderDefault)),
                ),
                child: bottom,
              ),
            ),
    );
    // With a sticky action bar, snackbars from this screen float above the bar instead of
    // over it (the shell's messenger would cover Stop / Save for a few seconds).
    return bottom == null ? scaffold : ScaffoldMessenger(child: scaffold);
  }
}

class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.title, this.subtitle, this.actions = const [], this.showBack = false});

  final String title;
  final String? subtitle;
  final List<Widget> actions;
  final bool showBack;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: context.shape.headerHeight,
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: showBack ? context.space.s1 : context.space.s4),
        child: Row(
          children: [
            if (showBack) const BackChevron(),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: Text(title, style: context.type.pageTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                  if (subtitle != null)
                    Text(subtitle!, style: context.type.caption.copyWith(color: context.colors.textTertiary)),
                ],
              ),
            ),
            ...actions,
          ],
        ),
      ),
    );
  }
}

class BackChevron extends StatelessWidget {
  const BackChevron({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Back',
        icon: const Icon(AppIcons.back),
        onPressed: () => Navigator.of(context).maybePop(),
      );
}

/// Group label above a list of rows ("Farm", "App").
class SectionLabel extends StatelessWidget {
  const SectionLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(left: context.space.s1, bottom: context.space.s2, top: context.space.s2),
        child: Text(text, style: context.type.label.copyWith(color: context.colors.textTertiary)),
      );
}

/// Vertical stack with the standard 12 dp gap between cards.
class CardStack extends StatelessWidget {
  const CardStack({super.key, required this.children, this.gap});

  final List<Widget> children;
  final double? gap;

  @override
  Widget build(BuildContext context) {
    final g = gap ?? context.space.s3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < children.length; i++) ...[if (i > 0) SizedBox(height: g), children[i]],
      ],
    );
  }
}

/// The AgriMind mark: a green rounded square with a water drop.
class BrandMark extends StatelessWidget {
  const BrandMark({super.key, this.size = 48});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: context.colors.brandSolid, borderRadius: BorderRadius.circular(size / 4)),
          child: Icon(AppIcons.brand, color: context.colors.textInverse, size: size / 2),
        ),
      );
}
