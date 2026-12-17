import 'package:flutter/material.dart';
import 'package:moneymanager_mobile/core/theme/app_colors.dart';
import 'package:moneymanager_mobile/core/theme/app_tokens.dart';

/// Metadata for a curated flat outlined category icon option.
final class CategoryIconOption {
  const CategoryIconOption({
    required this.key,
    required this.label,
    required this.icon,
    this.isInvestmentFocused = false,
  });

  final String key;
  final String label;
  final IconData icon;
  final bool isInvestmentFocused;
}

const String defaultCategoryIconKey = 'folder';

/// Curated set of Minimalist Ledger flat outlined icons covering daily expenses,
/// savings buckets, and investment portfolios.
const List<CategoryIconOption> categoryIconOptions = [
  CategoryIconOption(
    key: defaultCategoryIconKey,
    label: 'Folder',
    icon: Icons.folder_outlined,
  ),
  // Daily / Expense
  CategoryIconOption(
    key: 'food',
    label: 'Food',
    icon: Icons.restaurant_outlined,
  ),
  CategoryIconOption(
    key: 'coffee',
    label: 'Coffee',
    icon: Icons.local_cafe_outlined,
  ),
  CategoryIconOption(
    key: 'groceries',
    label: 'Groceries',
    icon: Icons.shopping_cart_outlined,
  ),
  CategoryIconOption(
    key: 'transport',
    label: 'Transport',
    icon: Icons.directions_car_outlined,
  ),
  CategoryIconOption(
    key: 'transit',
    label: 'Transit',
    icon: Icons.directions_bus_outlined,
  ),
  CategoryIconOption(
    key: 'fuel',
    label: 'Fuel',
    icon: Icons.local_gas_station_outlined,
  ),
  CategoryIconOption(
    key: 'flight',
    label: 'Travel',
    icon: Icons.flight_outlined,
  ),
  CategoryIconOption(
    key: 'shopping',
    label: 'Shopping',
    icon: Icons.shopping_bag_outlined,
  ),
  CategoryIconOption(
    key: 'home',
    label: 'Home',
    icon: Icons.home_outlined,
  ),
  CategoryIconOption(
    key: 'bills',
    label: 'Bills',
    icon: Icons.receipt_long_outlined,
  ),
  CategoryIconOption(
    key: 'health',
    label: 'Health',
    icon: Icons.medical_services_outlined,
  ),
  CategoryIconOption(
    key: 'entertainment',
    label: 'Media',
    icon: Icons.movie_outlined,
  ),
  CategoryIconOption(
    key: 'education',
    label: 'Education',
    icon: Icons.school_outlined,
  ),
  CategoryIconOption(
    key: 'subscriptions',
    label: 'Subscriptions',
    icon: Icons.subscriptions_outlined,
  ),
  CategoryIconOption(
    key: 'gift',
    label: 'Gift',
    icon: Icons.card_giftcard_outlined,
  ),
  // Savings & Investments
  CategoryIconOption(
    key: 'savings',
    label: 'Savings',
    icon: Icons.savings_outlined,
    isInvestmentFocused: true,
  ),
  CategoryIconOption(
    key: 'portfolio',
    label: 'Portfolio',
    icon: Icons.pie_chart_outline,
    isInvestmentFocused: true,
  ),
  CategoryIconOption(
    key: 'stocks',
    label: 'Stocks',
    icon: Icons.candlestick_chart_outlined,
    isInvestmentFocused: true,
  ),
  CategoryIconOption(
    key: 'growth',
    label: 'Growth',
    icon: Icons.trending_up,
    isInvestmentFocused: true,
  ),
  CategoryIconOption(
    key: 'dividends',
    label: 'Dividends',
    icon: Icons.payments_outlined,
    isInvestmentFocused: true,
  ),
  CategoryIconOption(
    key: 'crypto',
    label: 'Crypto',
    icon: Icons.currency_bitcoin,
    isInvestmentFocused: true,
  ),
  CategoryIconOption(
    key: 'property',
    label: 'Property',
    icon: Icons.apartment_outlined,
    isInvestmentFocused: true,
  ),
  CategoryIconOption(
    key: 'gold',
    label: 'Gold',
    icon: Icons.diamond_outlined,
    isInvestmentFocused: true,
  ),
  CategoryIconOption(
    key: 'bank',
    label: 'Bank',
    icon: Icons.account_balance_outlined,
    isInvestmentFocused: true,
  ),
];

/// Resolves a stored semantic [iconKey] to its constant flat outlined [IconData].
IconData resolveCategoryIcon(
  String? iconKey, {
  IconData fallback = Icons.folder_outlined,
}) {
  final normalized = iconKey?.trim().toLowerCase();
  if (normalized == null || normalized.isEmpty) return fallback;
  for (final option in categoryIconOptions) {
    if (option.key == normalized) return option.icon;
  }
  return fallback;
}

/// Returns presets keeping default Folder first, then context-relevant icons.
List<CategoryIconOption> orderedCategoryIconOptions({
  required bool prioritizeInvestment,
}) {
  final defaultOpt = categoryIconOptions.first;
  final rest = categoryIconOptions.skip(1).toList(growable: false);
  final primary = rest.where((o) => o.isInvestmentFocused == prioritizeInvestment);
  final secondary =
      rest.where((o) => o.isInvestmentFocused != prioritizeInvestment);
  return [defaultOpt, ...primary, ...secondary];
}

/// Compact two-row horizontal selector for flat category icons inside dialogs.
class CategoryIconSelector extends StatelessWidget {
  const CategoryIconSelector({
    super.key,
    required this.selectedKey,
    required this.prioritizeInvestment,
    required this.onSelected,
  });

  final String selectedKey;
  final bool prioritizeInvestment;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.appColors;
    final options = orderedCategoryIconOptions(
      prioritizeInvestment: prioritizeInvestment,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Icon',
          style: AppTypography.labelSm(color: colors.onSurfaceMuted),
        ),
        const SizedBox(height: AppSpacing.xs),
        SizedBox(
          width: 300,
          height: 88,
          child: GridView.builder(
            scrollDirection: Axis.horizontal,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: AppSpacing.xs,
              crossAxisSpacing: AppSpacing.xs,
            ),
            itemCount: options.length,
            itemBuilder: (context, index) {
              final option = options[index];
              final isSelected = option.key == selectedKey;
              return Tooltip(
                message: option.label,
                child: Material(
                  color: isSelected
                      ? colors.primaryContainer.withValues(alpha: 0.6)
                      : colors.surfaceSunken,
                  borderRadius: BorderRadius.circular(AppRadius.regular),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(AppRadius.regular),
                    onTap: () => onSelected(option.key),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppRadius.regular),
                        border: Border.all(
                          color: isSelected ? colors.primary : colors.outline,
                          width: isSelected ? 1.5 : 1,
                        ),
                      ),
                      alignment: Alignment.center,
                      child: Icon(
                        option.icon,
                        size: 20,
                        color:
                            isSelected ? colors.primary : colors.onSurfaceMuted,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
