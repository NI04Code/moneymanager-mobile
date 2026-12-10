import 'dart:math' as math;

import 'package:decimal/decimal.dart';
import 'package:moneymanager_mobile/core/utils/decimal_math.dart';
import 'package:moneymanager_mobile/features/recurring/domain/entities/recurring_workflow.dart';
import 'package:rational/rational.dart';

/// Pure-Dart calendar math & resolution helpers for [RecurringWorkflow].
abstract final class RecurrenceSchedule {
  static const List<String> _shortWeekdays = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  static const List<String> _shortMonths = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static DateTime normalizeUtcDate(DateTime date) =>
      DateTime.utc(date.year, date.month, date.day);

  static int daysInMonth(int year, int month) =>
      DateTime.utc(year, month + 1, 0).day;

  /// Computes the first scheduled occurrence on or after [startDate], or `null`
  /// if [endDate] / [maxOccurrences] immediately rule out all runs.
  static DateTime? computeFirstOccurrence({
    required RecurrenceFrequency frequency,
    required int intervalCount,
    required List<int> weekdays,
    required int? dayOfMonth,
    required int? monthOfYear,
    required DateTime startDate,
    DateTime? endDate,
    int? maxOccurrences,
  }) {
    if (maxOccurrences != null && maxOccurrences <= 0) return null;
    final start = normalizeUtcDate(startDate);
    final end = endDate == null ? null : normalizeUtcDate(endDate);
    final candidate = _findOccurrenceOnOrAfter(
      frequency: frequency,
      intervalCount: math.max(1, intervalCount),
      weekdays: weekdays,
      dayOfMonth: dayOfMonth,
      monthOfYear: monthOfYear,
      start: start,
      minCandidate: start,
    );
    if (end != null && candidate.isAfter(end)) return null;
    return candidate;
  }

  /// Advances a rule after completing or skipping [completedOccurrenceDateUtc],
  /// returning the next scheduled UTC date or `null` if finished.
  static DateTime? advanceAfterOccurrence(
    RecurringWorkflow rule, {
    required DateTime completedOccurrenceDateUtc,
    required int newOccurrencesCompleted,
  }) {
    if (rule.maxOccurrences != null &&
        newOccurrencesCompleted >= rule.maxOccurrences!) {
      return null;
    }
    final start = normalizeUtcDate(rule.startDate);
    final end = rule.endDate == null ? null : normalizeUtcDate(rule.endDate!);
    final completed = normalizeUtcDate(completedOccurrenceDateUtc);
    final minNext = completed.add(const Duration(days: 1));
    final next = _findOccurrenceOnOrAfter(
      frequency: rule.frequency,
      intervalCount: math.max(1, rule.intervalCount),
      weekdays: rule.weekdays,
      dayOfMonth: rule.dayOfMonth,
      monthOfYear: rule.monthOfYear,
      start: start,
      minCandidate: minNext.isBefore(start) ? start : minNext,
    );
    if (end != null && next.isAfter(end)) return null;
    return next;
  }

  static DateTime _findOccurrenceOnOrAfter({
    required RecurrenceFrequency frequency,
    required int intervalCount,
    required List<int> weekdays,
    required int? dayOfMonth,
    required int? monthOfYear,
    required DateTime start,
    required DateTime minCandidate,
  }) {
    switch (frequency) {
      case RecurrenceFrequency.weekly:
        final allowedDays =
            (weekdays.isEmpty ? [start.weekday] : weekdays).toSet();
        final startWeekMonday = start.subtract(
          Duration(days: start.weekday - DateTime.monday),
        );
        var cursor = minCandidate;
        // Scan up to intervalCount * 7 + 14 days so every valid week matches.
        final maxDays = intervalCount * 7 + 14;
        for (var i = 0; i <= maxDays; i++) {
          final weekMonday = cursor.subtract(
            Duration(days: cursor.weekday - DateTime.monday),
          );
          final weeksSinceStart =
              weekMonday.difference(startWeekMonday).inDays ~/ 7;
          if (weeksSinceStart >= 0 &&
              weeksSinceStart % intervalCount == 0 &&
              allowedDays.contains(cursor.weekday)) {
            return cursor;
          }
          cursor = cursor.add(const Duration(days: 1));
        }
        return minCandidate;

      case RecurrenceFrequency.monthly:
        final targetDom = dayOfMonth ?? start.day;
        final startMonths = start.year * 12 + (start.month - 1);
        final minMonths = minCandidate.year * 12 + (minCandidate.month - 1);
        var stepIndex = (minMonths - startMonths) <= 0
            ? 0
            : ((minMonths - startMonths) / intervalCount).floor();
        while (true) {
          final totalMonths = startMonths + stepIndex * intervalCount;
          final year = totalMonths ~/ 12;
          final month = (totalMonths % 12) + 1;
          final dim = daysInMonth(year, month);
          final day = targetDom <= 0 ? dim : math.min(targetDom, dim);
          final candidate = DateTime.utc(year, month, day);
          if (!candidate.isBefore(minCandidate) && !candidate.isBefore(start)) {
            return candidate;
          }
          stepIndex++;
        }

      case RecurrenceFrequency.yearly:
        final targetMonth = (monthOfYear ?? start.month).clamp(1, 12);
        final targetDom = dayOfMonth ?? start.day;
        var year = math.max(start.year, minCandidate.year);
        final offset = (year - start.year) % intervalCount;
        if (offset != 0) {
          year += intervalCount - offset;
        }
        while (true) {
          final dim = daysInMonth(year, targetMonth);
          final day = targetDom <= 0 ? dim : math.min(targetDom, dim);
          final candidate = DateTime.utc(year, targetMonth, day);
          if (!candidate.isBefore(minCandidate) && !candidate.isBefore(start)) {
            return candidate;
          }
          year += intervalCount;
        }
    }
  }

  /// Resolves exact integer minor units for each step in [steps], evaluating
  /// `% of Step 1 Inflow` steps cleanly without floating-point arithmetic.
  static Map<String, int> resolveStepAmountsMinor(
    List<RecurringWorkflowStep> steps, {
    Map<String, WorkflowStepExecutionOverride> overrides = const {},
  }) {
    if (steps.isEmpty) return const {};
    final ordered = [...steps]
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    final first = ordered.first;
    final step1AnchorMinor =
        overrides[first.id]?.amountMinor ?? first.amountMinor;

    final resolved = <String, int>{};
    for (final step in ordered) {
      final explicit = overrides[step.id]?.amountMinor;
      if (explicit != null) {
        resolved[step.id] = explicit;
      } else if (step.amountMode == StepAmountMode.percentOfStep1Inflow) {
        final bps = step.percentBps ?? 0;
        final scaled =
            Rational.fromInt(step1AnchorMinor) * Rational.fromInt(bps, 10000);
        resolved[step.id] = DecimalMath.roundHalfUpToInt(
          scaled.toDecimal(scaleOnInfinitePrecision: 18),
        );
      } else {
        resolved[step.id] = step.amountMinor;
      }
    }
    return resolved;
  }

  /// Converts a fixed cash budget in [accountCurrency] minor units into exact
  /// fractional asset units (`scale: 6` floor) given [unitPriceInAssetCurrency]
  /// and [assetToAccountFxRate].
  static Decimal computeUnitsFromCashBudget({
    required int cashBudgetMinor,
    required String accountCurrency,
    required Decimal unitPriceInAssetCurrency,
    required Decimal assetToAccountFxRate,
  }) {
    if (cashBudgetMinor <= 0 ||
        unitPriceInAssetCurrency <= Decimal.zero ||
        assetToAccountFxRate <= Decimal.zero) {
      return Decimal.zero;
    }
    final budgetInAccount =
        DecimalMath.minorUnitsToDecimal(cashBudgetMinor, accountCurrency);
    final unitPriceInAccount = unitPriceInAssetCurrency * assetToAccountFxRate;
    if (unitPriceInAccount <= Decimal.zero) return Decimal.zero;
    final rawUnits = (budgetInAccount / unitPriceInAccount).toDecimal(
      scaleOnInfinitePrecision: 8,
    );
    return rawUnits.floor(scale: 6);
  }

  static String formatScheduleSummary(RecurringWorkflow rule) {
    final interval = math.max(1, rule.intervalCount);
    switch (rule.frequency) {
      case RecurrenceFrequency.weekly:
        final days = (rule.weekdays.isEmpty
                ? [rule.startDate.weekday]
                : [...rule.weekdays]..sort())
            .map((d) => _shortWeekdays[(d - 1).clamp(0, 6)])
            .join(', ');
        return interval == 1
            ? 'Every Week · $days'
            : 'Every $interval Weeks · $days';

      case RecurrenceFrequency.monthly:
        final dom = rule.dayOfMonth ?? rule.startDate.day;
        final domLabel = dom <= 0 ? 'Last day' : _ordinal(dom);
        return interval == 1
            ? 'Every Month · $domLabel'
            : 'Every $interval Months · $domLabel';

      case RecurrenceFrequency.yearly:
        final m = (rule.monthOfYear ?? rule.startDate.month).clamp(1, 12);
        final dom = rule.dayOfMonth ?? rule.startDate.day;
        final dayStr = dom <= 0 ? 'Last' : '$dom';
        final dateStr = '${_shortMonths[m - 1]} $dayStr';
        return interval == 1
            ? 'Every Year · $dateStr'
            : 'Every $interval Years · $dateStr';
    }
  }

  static String _ordinal(int n) {
    final mod100 = n % 100;
    if (mod100 >= 11 && mod100 <= 13) return '${n}th';
    return switch (n % 10) {
      1 => '${n}st',
      2 => '${n}nd',
      3 => '${n}rd',
      _ => '${n}th',
    };
  }
}
