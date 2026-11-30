import 'package:intl/intl.dart';
import 'dart:developer';

extension NumFormat on num {
  String get vnd {
    var value = '';
    try {
      value = NumberFormat.currency(
        locale: 'vi_vn',
        symbol: '₫',
        customPattern: "#,##0.00¤",
      ).format(this);
    } catch (e, s) {
      log('$e $s');
    }
    return value;
  }

  String get vndSign {
    var value = '';
    try {
      value = NumberFormat.currency(
        locale: 'vi_vn',
        symbol: '₫',
        customPattern: '#,##0 ¤',
      ).format(this);
    } catch (e, s) {
      log('$e $s');
    }
    return value;
  }

  String get point {
    var value = '';
    try {
      value = NumberFormat.decimalPattern('vi_VN').format(this);
    } catch (e, s) {
      log('$e $s');
    }
    return value;
  }
}
