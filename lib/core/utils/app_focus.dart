import 'package:flutter/widgets.dart';

/// Shared focus and keyboard helpers for form fields, pickers and sheets.
abstract class AppFocus {
  /// Clears focus from the active field, which also closes the keyboard.
  static void dismiss() {
    FocusManager.instance.primaryFocus?.unfocus();
  }
}
