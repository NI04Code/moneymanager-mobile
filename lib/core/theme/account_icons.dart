import 'package:flutter/material.dart';

/// Maps persisted `AccountSubtype.dbValue` strings to matching Material icons.
IconData resolveAccountSubtypeIcon(String subtypeDbValue) {
  return switch (subtypeDbValue) {
    'bank' => Icons.account_balance_outlined,
    'e_wallet' => Icons.account_balance_wallet_outlined,
    'credit_card' => Icons.credit_card_outlined,
    'cash' => Icons.payments_outlined,
    'brokerage' => Icons.candlestick_chart_outlined,
    _ => Icons.wallet_outlined,
  };
}
