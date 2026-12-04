import 'package:appex_lead/main.dart';
import 'package:appex_lead/utils/helpers.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

class CustomDateFilterButton extends StatelessWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final void Function(DateTime start, DateTime end) onDateRangeSelected;

  const CustomDateFilterButton({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.onDateRangeSelected,
  });

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () async {
        final List<DateTime>? picked = await showCustomDateRangePicker(
          context: context,
          initialDateRange: startDate != null && endDate != null
              ? DateTimeRange(start: startDate!, end: endDate!)
              : null,
          firstDate: DateTime(2000),
          lastDate: DateTime(2100),
        );

        if (picked != null && picked.length == 2) {
          onDateRangeSelected(picked[0], picked[1]);
        }
      },
      icon: HugeIcon(
        icon: HugeIcons.strokeRoundedCalendarUser,
        color: colorManager.whiteColor,
      ),
    );
  }
}

class ActiveDateFilterBanner extends StatelessWidget {
  final DateTime? startDate;
  final DateTime? endDate;
  final VoidCallback onClear;

  const ActiveDateFilterBanner({
    super.key,
    required this.startDate,
    required this.endDate,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    if (startDate == null || endDate == null) {
      return const SizedBox.shrink();
    }

    final String start =
        "${startDate!.day}/${startDate!.month}/${startDate!.year}";
    final String end = "${endDate!.day}/${endDate!.month}/${endDate!.year}";

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: colorManager.accentColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colorManager.accentColor.withOpacity(0.2)),
        ),
        child: Row(
          children: [
            HugeIcon(
              icon: HugeIcons.strokeRoundedCalendarUser,
              size: 18,
              color: colorManager.accentColor,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Date Range Filter",
                    style: TextStyle(
                      color: colorManager.primaryColor.withOpacity(0.6),
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                    ),
                  ),
                  Text(
                    "$start - $end",
                    style: TextStyle(
                      color: colorManager.primaryColor,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onClear,
              icon: Icon(
                Icons.close,
                size: 18,
                color: colorManager.primaryColor.withOpacity(0.7),
              ),
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
            ),
          ],
        ),
      ),
    );
  }
}
