import 'package:flutter/material.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../core/utils/responsive_layout.dart';
import '../../../core/values/app_colors.dart';
import '../../../data/models/cow_reproduction_report_models.dart';

/// Shows a responsive side-drawer (on Desktop/Tablet) or modal dialog (on Mobile)
/// displaying a female cow's complete Pregnancy, Delivery + Calves, and Abortion history.
class ReproductionCowDetailDialog extends StatelessWidget {
  final ReproductionReportRow row;

  const ReproductionCowDetailDialog({
    super.key,
    required this.row,
  });

  static Future<void> show(BuildContext context, ReproductionReportRow row) {
    final isMobile = ResponsiveLayout.isMobile(context);
    if (isMobile) {
      return showDialog<void>(
        context: context,
        builder: (ctx) => Dialog.fullscreen(
          child: _DetailDrawerBody(row: row, isFullscreen: true),
        ),
      );
    }

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close Reproduction Detail',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (ctx, anim1, anim2) {
        return Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: Colors.transparent,
            child: Container(
              width: 680,
              height: double.infinity,
              decoration: BoxDecoration(
                color: Theme.of(ctx).scaffoldBackgroundColor,
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 24,
                    offset: Offset(-4, 0),
                  ),
                ],
              ),
              child: _DetailDrawerBody(row: row, isFullscreen: false),
            ),
          ),
        );
      },
      transitionBuilder: (ctx, anim, secAnim, child) {
        final offsetAnim = Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: anim, curve: Curves.easeOutCubic));
        return SlideTransition(position: offsetAnim, child: child);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return _DetailDrawerBody(row: row, isFullscreen: false);
  }
}

class _DetailDrawerBody extends StatelessWidget {
  final ReproductionReportRow row;
  final bool isFullscreen;

  const _DetailDrawerBody({
    required this.row,
    required this.isFullscreen,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.backgroundDark : AppColors.backgroundLight,
      body: Column(
        children: [
          // Header
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
            decoration: BoxDecoration(
              color: isDark ? AppColors.cardDark : Colors.white,
              border: Border(
                bottom: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
            ),
            child: SafeArea(
              bottom: false,
              top: isFullscreen,
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      PhosphorIconsRegular.cow,
                      color: AppColors.primary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                row.tagId.isNotEmpty
                                    ? 'Tag: ${row.tagId}'
                                    : (row.cattleId.isNotEmpty
                                        ? row.cattleId
                                        : 'Cow Detail'),
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (row.calfName.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Text(
                                '(${row.calfName})',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isDark
                                      ? AppColors.textSecondaryDark
                                      : AppColors.textSecondaryLight,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 4),
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            if (row.type != null &&
                                row.type!.typeName.isNotEmpty)
                              _MetaChip(
                                label: row.type!.typeName,
                                color: Colors.indigo,
                              ),
                            if (row.shed != null &&
                                (row.shed!.shedNumber.isNotEmpty ||
                                    row.shed!.shedName.isNotEmpty))
                              _MetaChip(
                                label: row.shed!.shedNumber.isNotEmpty
                                    ? 'Shed ${row.shed!.shedNumber}'
                                    : row.shed!.shedName,
                                color: Colors.teal,
                              ),
                            if (row.breedingStatus.isNotEmpty)
                              _MetaChip(
                                label: row.breedingStatus,
                                color: row.pregnancy.isPregnant
                                    ? const Color(0xFF10B981)
                                    : Colors.blueGrey,
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Close',
                  ),
                ],
              ),
            ),
          ),

          // Body
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ReproductionHistorySections(row: row),
            ),
          ),
        ],
      ),
    );
  }
}

/// Reusable widget displaying Pregnancy History, Delivery History + Calves,
/// and Abortion History for a [ReproductionReportRow].
/// Used in both the Reproduction Report Detail Drawer and Single Cow Profile.
class ReproductionHistorySections extends StatelessWidget {
  final ReproductionReportRow row;

  const ReproductionHistorySections({
    super.key,
    required this.row,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top mini KPI summary strip
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            _SummaryMiniCard(
              title: 'Pregnancy Status',
              value: row.pregnancy.isPregnant ? 'Pregnant' : 'Not Pregnant',
              subtitle: row.pregnancy.isPregnant &&
                      row.pregnancy.pregTime.isNotEmpty
                  ? 'Duration: ${row.pregnancy.pregTime}'
                  : row.pregnancy.lastPregnancyTime.isNotEmpty
                      ? 'Since last: ${row.pregnancy.lastPregnancyTime}'
                      : 'Total Pregnancies: ${row.pregnancy.totalPregnancies}',
              color: row.pregnancy.isPregnant
                  ? const Color(0xFF10B981)
                  : Colors.blueGrey,
              icon: PhosphorIconsRegular.heartStraight,
              isDark: isDark,
            ),
            _SummaryMiniCard(
              title: 'Total Deliveries',
              value: '${row.delivery.totalDeliveries}',
              subtitle: row.delivery.deliveryTime.isNotEmpty
                  ? 'Since last: ${row.delivery.deliveryTime}'
                  : 'No deliveries recorded',
              color: const Color(0xFF0D9488),
              icon: PhosphorIconsRegular.sparkle,
              isDark: isDark,
            ),
            _SummaryMiniCard(
              title: 'Total Abortions',
              value: '${row.abortion.totalAbortions}',
              subtitle: row.abortion.lastAbortionDate.isNotEmpty
                  ? 'Last: ${row.abortion.lastAbortionDate}'
                  : 'No abortions recorded',
              color: const Color(0xFFEA580C),
              icon: PhosphorIconsRegular.prohibit,
              isDark: isDark,
            ),
          ],
        ),
        const SizedBox(height: 20),

        // 1. Pregnancy History
        _SectionCard(
          title: 'Pregnancy History',
          icon: PhosphorIconsRegular.heartStraight,
          accentColor: const Color(0xFF10B981),
          count: row.pregnancy.history.length,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (row.pregnancy.isPregnant) ...[
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFF10B981).withValues(alpha: 0.25),
                    ),
                  ),
                  child: Wrap(
                    spacing: 16,
                    runSpacing: 8,
                    children: [
                      _InlineField('Mating Date', row.pregnancy.matingDate),
                      _InlineField('PD Date', row.pregnancy.pdDate),
                      _InlineField('Preg Time', row.pregnancy.pregTime),
                      _InlineField(
                        'Expected Calving',
                        row.pregnancy.expectedCalvingDate,
                      ),
                    ],
                  ),
                ),
              ],
              if (row.pregnancy.history.isEmpty)
                _EmptyText('No pregnancy history records found.', isDark)
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 38,
                    dataRowMinHeight: 40,
                    dataRowMaxHeight: 54,
                    columnSpacing: 18,
                    columns: const [
                      DataColumn(label: Text('Mating Date')),
                      DataColumn(label: Text('PD Date')),
                      DataColumn(label: Text('Status')),
                      DataColumn(label: Text('Expected Calving')),
                      DataColumn(label: Text('Remarks')),
                    ],
                    rows: row.pregnancy.history.map((h) {
                      return DataRow(
                        cells: [
                          DataCell(Text(_dash(h.matingDate))),
                          DataCell(Text(_dash(h.pdDate))),
                          DataCell(_StatusPill(status: h.status)),
                          DataCell(Text(_dash(h.expectedCalvingDate))),
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 200),
                              child: Text(
                                _dash(h.remarks),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 2,
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 2. Delivery History + Calves
        _SectionCard(
          title: 'Delivery History & Calves',
          icon: PhosphorIconsRegular.sparkle,
          accentColor: const Color(0xFF0D9488),
          count: row.delivery.deliveries.length,
          isDark: isDark,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (row.delivery.deliveries.isEmpty)
                _EmptyText('No delivery records found.', isDark)
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 38,
                    dataRowMinHeight: 40,
                    dataRowMaxHeight: 54,
                    columnSpacing: 18,
                    columns: const [
                      DataColumn(label: Text('Mating Date')),
                      DataColumn(label: Text('Type')),
                      DataColumn(label: Text('PD Date')),
                      DataColumn(label: Text('Calving Date')),
                      DataColumn(label: Text('Remarks')),
                    ],
                    rows: row.delivery.deliveries.map((d) {
                      return DataRow(
                        cells: [
                          DataCell(Text(_dash(d.matingDate))),
                          DataCell(Text(_dash(d.matingType))),
                          DataCell(Text(_dash(d.pdDate))),
                          DataCell(
                            Text(
                              _dash(d.actualCalvingDate),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 200),
                              child: Text(
                                _dash(d.remarks),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 2,
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
              if (row.delivery.calves.isNotEmpty) ...[
                const SizedBox(height: 14),
                const Text(
                  'Calves Born',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: row.delivery.calves.map((c) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: isDark
                            ? AppColors.surfaceDark
                            : Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark
                              ? AppColors.borderDark
                              : AppColors.borderLight,
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            PhosphorIconsRegular.cow,
                            size: 16,
                            color: c.isDied
                                ? AppColors.error
                                : const Color(0xFF0D9488),
                          ),
                          const SizedBox(width: 8),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_dash(c.tagId)}${c.calfName.isNotEmpty ? ' • ${c.calfName}' : ''}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${_dash(c.gender)} • DOB: ${_dash(c.dob)}${c.isDied ? ' • Deceased' : ''}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: c.isDied
                                      ? AppColors.error
                                      : (isDark
                                          ? AppColors.textSecondaryDark
                                          : AppColors.textSecondaryLight),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),

        // 3. Abortion History
        _SectionCard(
          title: 'Abortion History',
          icon: PhosphorIconsRegular.prohibit,
          accentColor: const Color(0xFFEA580C),
          count: row.abortion.abortions.length,
          isDark: isDark,
          child: row.abortion.abortions.isEmpty
              ? _EmptyText('No abortion records found.', isDark)
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    headingRowHeight: 38,
                    dataRowMinHeight: 40,
                    dataRowMaxHeight: 54,
                    columnSpacing: 18,
                    columns: const [
                      DataColumn(label: Text('Mating Date')),
                      DataColumn(label: Text('PD Date')),
                      DataColumn(label: Text('Abortion Date')),
                      DataColumn(label: Text('Reason')),
                      DataColumn(label: Text('Remarks')),
                    ],
                    rows: row.abortion.abortions.map((a) {
                      return DataRow(
                        cells: [
                          DataCell(Text(_dash(a.matingDate))),
                          DataCell(Text(_dash(a.pdDate))),
                          DataCell(
                            Text(
                              _dash(a.abortionDate),
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Color(0xFFEA580C),
                              ),
                            ),
                          ),
                          DataCell(Text(_dash(a.abortionReason))),
                          DataCell(
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 200),
                              child: Text(
                                _dash(a.remarks),
                                overflow: TextOverflow.ellipsis,
                                maxLines: 2,
                              ),
                            ),
                          ),
                        ],
                      );
                    }).toList(),
                  ),
                ),
        ),
      ],
    );
  }

  static String _dash(String val) => val.trim().isEmpty ? '—' : val.trim();
}

class _MetaChip extends StatelessWidget {
  final String label;
  final Color color;

  const _MetaChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _SummaryMiniCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color color;
  final IconData icon;
  final bool isDark;

  const _SummaryMiniCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.color,
    required this.icon,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 195,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondaryLight,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: TextStyle(
              fontSize: 11,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accentColor;
  final int count;
  final bool isDark;
  final Widget child;

  const _SectionCard({
    required this.title,
    required this.icon,
    required this.accentColor,
    required this.count,
    required this.isDark,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: accentColor),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _InlineField extends StatelessWidget {
  final String label;
  final String value;

  const _InlineField(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.textSecondaryDark
                : AppColors.textSecondaryLight,
          ),
        ),
        Text(
          value.trim().isEmpty ? '—' : value.trim(),
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _EmptyText extends StatelessWidget {
  final String text;
  final bool isDark;

  const _EmptyText(this.text, this.isDark);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          color: isDark
              ? AppColors.textSecondaryDark
              : AppColors.textSecondaryLight,
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;

  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final upper = status.trim().toUpperCase();
    Color color = Colors.blueGrey;
    if (upper == 'PREGNANT') color = const Color(0xFF10B981);
    if (upper == 'CALVED') color = const Color(0xFF0D9488);
    if (upper == 'ABORTED') color = const Color(0xFFEA580C);
    if (upper == 'FAILED') color = const Color(0xFFEF4444);
    if (upper == 'PENDING_PD') color = const Color(0xFFF59E0B);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        upper.isEmpty ? '—' : upper,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: color,
        ),
      ),
    );
  }
}
