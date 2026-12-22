import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';
import 'package:moneymanager_mobile/core/theme/widgets/ledger_card.dart';
import 'package:moneymanager_mobile/core/utils/currency_input_formatter.dart';
import 'package:moneymanager_mobile/features/accounts/domain/entities/account.dart';
import 'package:moneymanager_mobile/features/categories/domain/entities/category.dart';

/// Combines a locally selected calendar date with the current time-of-day
/// and converts to UTC so ledger timestamps stay cleanly ordered.
DateTime normalizePickedDateToUtc(DateTime localDate) {
  final now = DateTime.now();
  return DateTime(
    localDate.year,
    localDate.month,
    localDate.day,
    now.hour,
    now.minute,
    now.second,
  ).toUtc();
}

/// Reusable Minimalist Ledger date selector used across Record Entry forms.
class RecordDatePickerField extends StatelessWidget {
  const RecordDatePickerField({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
    this.label = 'Date',
  });

  final DateTime selectedDate;
  final ValueChanged<DateTime> onDateSelected;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final now = DateTime.now();
    final isToday = selectedDate.year == now.year &&
        selectedDate.month == now.month &&
        selectedDate.day == now.day;
    final formatted = DateFormat('EEE, MMM d, y').format(selectedDate);

    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.regular),
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: selectedDate,
          firstDate: DateTime(2000),
          lastDate: now.add(const Duration(days: 365)),
        );
        if (picked != null) {
          onDateSelected(picked);
        }
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          suffixIcon: Icon(
            Icons.edit_calendar_outlined,
            size: 18,
            color: colors.onSurfaceMuted,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: colors.primary,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Text(
                isToday ? '$formatted · Today' : formatted,
                style: AppTypography.bodyMd(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AccountDropdownField extends StatelessWidget {
  const AccountDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.accounts,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final List<Account> accounts;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final safeValue = accounts.any((a) => a.id == value) ? value : null;
    return DropdownButtonFormField<String>(
      initialValue: safeValue,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: accounts
          .map(
            (a) => DropdownMenuItem(
              value: a.id,
              child: Text(
                '${a.name} (${a.currency})',
                overflow: TextOverflow.ellipsis,
              ),
            ),
          )
          .toList(growable: false),
      onChanged: onChanged,
    );
  }
}

class CategoryDropdownField extends StatelessWidget {
  const CategoryDropdownField({
    super.key,
    required this.label,
    required this.value,
    required this.categories,
    required this.onChanged,
  });

  final String label;
  final String? value;
  final List<Category> categories;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    final safeValue = categories.any((c) => c.id == value) ? value : null;
    return DropdownButtonFormField<String>(
      initialValue: safeValue,
      isExpanded: true,
      decoration: InputDecoration(labelText: label),
      items: categories
          .map(
            (c) => DropdownMenuItem(
              value: c.id,
              child: Text(c.name, overflow: TextOverflow.ellipsis),
            ),
          )
          .toList(growable: false),
      onChanged: onChanged,
    );
  }
}

/// Standardized primary money input used across all Record & Edit forms.
class HeroMoneyInputField extends StatefulWidget {
  const HeroMoneyInputField({
    super.key,
    required this.controller,
    required this.currencyCode,
    this.hintText = 'Amount',
    this.allowDecimal,
    this.maxFractionDigits,
    this.readOnly = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String currencyCode;
  final String hintText;
  final bool? allowDecimal;
  final int? maxFractionDigits;
  final bool readOnly;
  final ValueChanged<String>? onChanged;

  @override
  State<HeroMoneyInputField> createState() => _HeroMoneyInputFieldState();
}

class _HeroMoneyInputFieldState extends State<HeroMoneyInputField> {
  @override
  void didUpdateWidget(covariant HeroMoneyInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currencyCode != widget.currencyCode ||
        oldWidget.allowDecimal != widget.allowDecimal ||
        oldWidget.maxFractionDigits != widget.maxFractionDigits) {
      final snapshot = widget.controller.value;
      if (snapshot.text.trim().isEmpty) return;
      final reformatted =
          CurrencyAmountInputFormatter.reformatForCurrencyChange(
        currentValue: snapshot,
        fromCurrency: oldWidget.currencyCode,
        toCurrency: widget.currencyCode,
        allowDecimal: widget.allowDecimal,
        maxFractionDigits: widget.maxFractionDigits,
      );
      if (reformatted.text != snapshot.text) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || widget.controller.text != snapshot.text) return;
          widget.controller.value = reformatted;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    return LedgerCard(
      variant: LedgerCardVariant.sunken,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text(
            widget.currencyCode,
            style: AppTypography.labelLg(color: colors.onSurfaceMuted),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: TextField(
              controller: widget.controller,
              readOnly: widget.readOnly,
              onChanged: widget.onChanged,
              inputFormatters: widget.readOnly
                  ? null
                  : <TextInputFormatter>[
                      CurrencyAmountInputFormatter(
                        currencyCode: widget.currencyCode,
                        allowDecimal: widget.allowDecimal,
                        maxFractionDigits: widget.maxFractionDigits,
                      ),
                    ],
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              style: AppTypography.headlineLg(color: colors.onSurface)
                  .copyWith(fontFeatures: AppTypography.tabularFeatures),
              decoration: InputDecoration(
                hintText: widget.hintText,
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DecimalInputField extends StatefulWidget {
  const DecimalInputField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.currencyPrefix,
    this.currencyCode,
    this.allowDecimal,
    this.maxFractionDigits,
    this.readOnly = false,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final String? currencyPrefix;
  final String? currencyCode;
  final bool? allowDecimal;
  final int? maxFractionDigits;
  final bool readOnly;
  final ValueChanged<String>? onChanged;

  static String? resolveCurrencyCode({
    String? currencyCode,
    String? currencyPrefix,
  }) {
    final explicit = currencyCode?.trim().toUpperCase();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    final prefix = currencyPrefix?.trim().toUpperCase();
    if (prefix != null && RegExp(r'^[A-Z]{3}$').hasMatch(prefix)) {
      return prefix;
    }
    return null;
  }

  @override
  State<DecimalInputField> createState() => _DecimalInputFieldState();
}

class _DecimalInputFieldState extends State<DecimalInputField> {
  @override
  void didUpdateWidget(covariant DecimalInputField oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldCurrency = DecimalInputField.resolveCurrencyCode(
      currencyCode: oldWidget.currencyCode,
      currencyPrefix: oldWidget.currencyPrefix,
    );
    final newCurrency = DecimalInputField.resolveCurrencyCode(
      currencyCode: widget.currencyCode,
      currencyPrefix: widget.currencyPrefix,
    );
    if (oldCurrency != null &&
        newCurrency != null &&
        (oldCurrency != newCurrency ||
            oldWidget.allowDecimal != widget.allowDecimal ||
            oldWidget.maxFractionDigits != widget.maxFractionDigits)) {
      final snapshot = widget.controller.value;
      if (snapshot.text.trim().isEmpty) return;
      final reformatted =
          CurrencyAmountInputFormatter.reformatForCurrencyChange(
        currentValue: snapshot,
        fromCurrency: oldCurrency,
        toCurrency: newCurrency,
        allowDecimal: widget.allowDecimal,
        maxFractionDigits: widget.maxFractionDigits,
      );
      if (reformatted.text != snapshot.text) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || widget.controller.text != snapshot.text) return;
          widget.controller.value = reformatted;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final activeCurrency = DecimalInputField.resolveCurrencyCode(
      currencyCode: widget.currencyCode,
      currencyPrefix: widget.currencyPrefix,
    );
    return TextField(
      controller: widget.controller,
      readOnly: widget.readOnly,
      onChanged: widget.onChanged,
      inputFormatters: widget.readOnly
          ? null
          : activeCurrency == null
              ? <TextInputFormatter>[
                  PlainDecimalInputFormatter(
                    allowDecimal: widget.allowDecimal ?? true,
                  ),
                ]
              : <TextInputFormatter>[
                  CurrencyAmountInputFormatter(
                    currencyCode: activeCurrency,
                    allowDecimal: widget.allowDecimal,
                    maxFractionDigits: widget.maxFractionDigits,
                  ),
                ],
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: AppTypography.bodyMd(
        color: colors.onSurface,
        fontWeight: FontWeight.w500,
      ).copyWith(fontFeatures: AppTypography.tabularFeatures),
      decoration: InputDecoration(
        labelText: widget.label,
        hintText: widget.hintText,
        prefixText:
            widget.currencyPrefix == null ? null : '${widget.currencyPrefix} ',
        prefixStyle: AppTypography.labelLg(color: colors.onSurfaceMuted),
      ),
    );
  }
}

/// Normalizes an optional transaction memo input to `null` when empty.
String? normalizeOptionalMemo(String raw) {
  final trimmed = raw.trim();
  return trimmed.isEmpty ? null : trimmed;
}

/// Shared Title (transaction `description`) and optional long-form Memo
/// (transaction `note`) input pair for all Record add/edit forms.
class RecordTitleAndMemoFields extends StatelessWidget {
  const RecordTitleAndMemoFields({
    super.key,
    required this.titleController,
    required this.memoController,
    required this.titleLabel,
  });

  final TextEditingController titleController;
  final TextEditingController memoController;
  final String titleLabel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          controller: titleController,
          decoration: InputDecoration(
            labelText: titleLabel,
            hintText: 'Shown as title in Record History',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: memoController,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Memo (Optional)',
            hintText: 'Extra details, receipt ref, or rationale',
            alignLabelWithHint: true,
          ),
        ),
      ],
    );
  }
}
