import 'package:flutter/material.dart';
import '../utils/responsive_layout.dart';
import '../values/app_colors.dart';

/// Shows an adaptive dialog: pushes a full-screen MaterialPageRoute on mobile
/// (< 768px) and displays standard modal showDialog on desktop/tablet.
Future<T?> showAppAdaptiveDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = false,
}) {
  if (ResponsiveLayout.isMobile(context)) {
    return Navigator.of(context).push<T>(
      MaterialPageRoute(builder: builder),
    );
  }
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: builder,
  );
}

/// Adaptive container for dialogs that renders as a full-screen Scaffold
/// on mobile viewports (< 768px) with AppBar and back navigation,
/// and as a centered floating Dialog on desktop and tablet viewports.
class AdaptiveDialogFrame extends StatelessWidget {
  final String title;
  final Widget? header;
  final Widget body;
  final Widget? footer;
  final double maxWidth;
  final double maxHeight;
  final VoidCallback? onClose;
  final List<Widget>? appBarActions;
  final Color? backgroundColor;

  const AdaptiveDialogFrame({
    super.key,
    required this.title,
    this.header,
    required this.body,
    this.footer,
    this.maxWidth = 680,
    this.maxHeight = 780,
    this.onClose,
    this.appBarActions,
    this.backgroundColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    if (ResponsiveLayout.isMobile(context)) {
      return Scaffold(
        resizeToAvoidBottomInset: true,
        appBar: AppBar(
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            tooltip: 'Back',
            onPressed: onClose ?? () => Navigator.of(context).pop(),
          ),
          actions: appBarActions,
          elevation: 0,
        ),
        backgroundColor: backgroundColor ?? (isDark ? AppColors.surfaceDark : Colors.white),
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => FocusScope.of(context).unfocus(),
          child: SafeArea(
            child: Column(
              children: [
                Expanded(child: body),
                ?footer,
              ],
            ),
          ),
        ),
      );
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      backgroundColor: backgroundColor ?? (isDark ? AppColors.surfaceDark : Colors.white),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth, maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ?header,
            Expanded(child: body),
            ?footer,
          ],
        ),
      ),
    );
  }
}
