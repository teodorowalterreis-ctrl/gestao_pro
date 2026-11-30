import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class AppFormatters {
  static final NumberFormat _mtFormat = NumberFormat.currency(
    locale: 'pt_PT',
    symbol: 'MT',
    decimalDigits: 2,
  );

  static String formatMT(double value) {
    return _mtFormat.format(value);
  }

  static String formatDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      return DateFormat('dd/MM/yyyy').format(dt);
    } catch (_) {
      return isoDate;
    }
  }

  static String formatDateTime(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      return DateFormat('dd/MM/yyyy HH:mm').format(dt);
    } catch (_) {
      return isoDate;
    }
  }

  static Color canalColor(String canal) {
    switch (canal) {
      case 'M-Pesa':
        return const Color(0xFFD32F2F);
      case 'e-Mola':
        return const Color(0xFFF57C00);
      case 'Transferência BIM/BCI':
        return const Color(0xFF1565C0);
      case 'POS/Cartão':
        return const Color(0xFF6A1B9A);
      case 'Dinheiro':
      default:
        return const Color(0xFF2E7D32);
    }
  }

  static IconData canalIcon(String canal) {
    switch (canal) {
      case 'M-Pesa':
      case 'e-Mola':
        return Icons.phone_android_rounded;
      case 'Transferência BIM/BCI':
        return Icons.account_balance_rounded;
      case 'POS/Cartão':
        return Icons.credit_card_rounded;
      case 'Dinheiro':
      default:
        return Icons.payments_rounded;
    }
  }
}