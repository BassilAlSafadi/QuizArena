import 'package:flutter/material.dart';
import 'package:quiz_arena/core/theme/app_spacing.dart';

/// True on tablets and on phones held in landscape.
bool isWide(BuildContext context) =>
    MediaQuery.sizeOf(context).width >= AppSpacing.wideBreakpoint;

/// True on a phone held in landscape: wide, but with little height.
bool isShortAndWide(BuildContext context) =>
    isWide(context) && MediaQuery.sizeOf(context).height < 500;

/// Scrollable screen body that stays centred and readable on wide screens.
class PageBody extends StatelessWidget {
  final List<Widget> children;
  final double maxWidth;

  const PageBody({
    super.key,
    required this.children,
    this.maxWidth = AppSpacing.contentMaxWidth,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.l),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Icon + title + explanation used when a list has nothing to show.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 80, color: theme.colorScheme.primary),
            const SizedBox(height: AppSpacing.l),
            Text(
              title,
              style: theme.textTheme.headlineSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              message,
              style: theme.textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
