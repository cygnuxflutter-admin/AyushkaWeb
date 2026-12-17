import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../../../core/values/app_colors.dart';
import '../../../data/models/notification_model.dart';

/// Reusable, highly responsive Notification and Warning Card
class NotificationCard extends StatefulWidget {
  final NotificationModel notification;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;
  final VoidCallback? onMarkRead;

  const NotificationCard({
    super.key,
    required this.notification,
    this.onTap,
    this.onDelete,
    this.onMarkRead,
  });

  @override
  State<NotificationCard> createState() => _NotificationCardState();
}

class _NotificationCardState extends State<NotificationCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final notif = widget.notification;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isUnread = !notif.isRead;

    // Detect warning category and configure visual theme
    final String type = (notif.type ?? '').toUpperCase();
    final String combined = '$type ${notif.title} ${notif.message}'.toLowerCase();

    IconData icon;
    Color iconColor;
    Color iconBgColor;
    String categoryBadge;

    if (type.contains('MILK') || combined.contains('milk') || combined.contains('yield')) {
      icon = PhosphorIconsRegular.dropHalfBottom;
      iconColor = const Color(0xFF2563EB);
      iconBgColor = isDark ? const Color(0xFF1E293B) : const Color(0xFFEFF6FF);
      categoryBadge = 'MILK';
    } else if (type.contains('MED') || combined.contains('medicine') || combined.contains('pharmacy')) {
      icon = PhosphorIconsRegular.pill;
      iconColor = const Color(0xFF8B5CF6);
      iconBgColor = isDark ? const Color(0xFF2E1065) : const Color(0xFFF5F3FF);
      categoryBadge = 'PHARMACY';
    } else if (type.contains('FEED') || combined.contains('feed')) {
      icon = PhosphorIconsRegular.plant;
      iconColor = const Color(0xFF10B981);
      iconBgColor = isDark ? const Color(0xFF064E3B) : const Color(0xFFECFDF5);
      categoryBadge = 'FEED';
    } else if (type.contains('HEAT') || combined.contains('heat')) {
      icon = PhosphorIconsRegular.flame;
      iconColor = const Color(0xFFF97316);
      iconBgColor = isDark ? const Color(0xFF431407) : const Color(0xFFFFF7ED);
      categoryBadge = 'HEAT';
    } else if (type.contains('BREED') || type.contains('MATING') || type.contains('PD')) {
      icon = PhosphorIconsRegular.heartbeat;
      iconColor = const Color(0xFFE11D48);
      iconBgColor = isDark ? const Color(0xFF4C0519) : const Color(0xFFFFF1F2);
      categoryBadge = 'BREEDING';
    } else if (type.contains('SHED') || combined.contains('shed') || combined.contains('barn')) {
      icon = PhosphorIconsRegular.barn;
      iconColor = const Color(0xFF0D9488);
      iconBgColor = isDark ? const Color(0xFF134E4A) : const Color(0xFFF0FDFA);
      categoryBadge = 'HOUSING';
    } else {
      final bool isDose = combined.contains('dose');
      icon = isDose ? PhosphorIconsRegular.syringe : PhosphorIconsRegular.firstAid;
      iconColor = isDose ? const Color(0xFFDC2626) : AppColors.primary;
      iconBgColor = isDark
          ? (isDose ? const Color(0xFF450A0A) : AppColors.primary.withValues(alpha: 0.15))
          : (isDose ? const Color(0xFFFEF2F2) : AppColors.primary.withValues(alpha: 0.1));
      categoryBadge = isDose ? 'DOSE DUE' : 'TREATMENT';
    }

    final bool isWarning = type.contains('WARNING') || notif.title.contains('⚠️');

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: SystemMouseCursors.click,
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: isUnread
                ? (isDark
                    ? (isWarning ? const Color(0xFF26190D) : AppColors.primary.withValues(alpha: 0.14))
                    : (isWarning ? const Color(0xFFFFFBEB) : const Color(0xFFF3F7EF)))
                : (isDark ? AppColors.cardDark : Colors.white),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isUnread
                  ? (isWarning ? const Color(0xFFF59E0B) : AppColors.primary.withValues(alpha: 0.45))
                  : (_isHovered
                      ? (isDark ? AppColors.borderDark : AppColors.borderLight)
                      : (isDark ? AppColors.borderDark.withValues(alpha: 0.5) : const Color(0xFFEDF2E8))),
              width: isUnread ? 1.4 : 1.0,
            ),
            boxShadow: _isHovered
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Category Icon Badge
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: iconBgColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: iconColor.withValues(alpha: 0.2), width: 0.8),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: iconColor,
                ),
              ),
              const SizedBox(width: 12),

              // Title, Message, Time & Action
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 2),
                          margin: const EdgeInsets.only(right: 6),
                          decoration: BoxDecoration(
                            color: iconColor.withValues(alpha: isDark ? 0.25 : 0.12),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: iconColor.withValues(alpha: 0.35), width: 0.7),
                          ),
                          child: Text(
                            categoryBadge,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.w800,
                              color: iconColor,
                              letterSpacing: 0.3,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            notif.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: isUnread ? FontWeight.bold : FontWeight.w600,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                            ),
                          ),
                        ),
                        if (isUnread) ...[
                          const SizedBox(width: 6),
                          Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: isWarning ? const Color(0xFFF59E0B) : AppColors.primary,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      notif.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.35,
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(
                          PhosphorIconsRegular.clock,
                          size: 12,
                          color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            notif.timeAgo,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: isDark ? AppColors.textMutedDark : AppColors.textMutedLight,
                            ),
                          ),
                        ),
                        if (widget.onTap != null) ...[
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '• Details →',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: iconColor,
                              ),
                            ),
                          ),
                        ] else
                          const Spacer(),
                        if (widget.onDelete != null) ...[
                          const SizedBox(width: 4),
                          InkWell(
                            onTap: widget.onDelete,
                            borderRadius: BorderRadius.circular(4),
                            child: const Padding(
                              padding: EdgeInsets.all(3.0),
                              child: Icon(
                                PhosphorIconsRegular.trash,
                                size: 15,
                                color: Colors.grey,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
