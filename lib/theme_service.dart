import 'package:flutter/widgets.dart';

class ThemeService {
  ThemeService._();
  static final ValueNotifier<bool> darkMode = ValueNotifier<bool>(false);

  /// Turns dark mode on/off and rebuilds every widget so all screens
  /// pick up the new colors immediately (including const widgets).
  static void setDark(bool value) {
    darkMode.value = value;
    void rebuild(Element el) {
      el.markNeedsBuild();
      el.visitChildren(rebuild);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(rebuild);
  }
}
