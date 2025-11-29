import 'package:flutter/widgets.dart';
import '../services/data_service.dart';
import '../services/auth_service.dart';

class AppState extends InheritedWidget {
  final DataService dataService;
  final AuthService authService;

  const AppState({
    super.key,
    required this.dataService,
    required this.authService,
    required super.child,
  });

  static AppState of(BuildContext context) {
    final AppState? result = context.dependOnInheritedWidgetOfExactType<AppState>();
    assert(result != null);
    return result!;
  }

  @override
  bool updateShouldNotify(covariant AppState oldWidget) {
    return false;
  }
}
