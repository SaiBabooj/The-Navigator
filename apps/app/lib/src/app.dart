import 'package:core_ui/core_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'router.dart';

class NavigatorApp extends ConsumerWidget {
  const NavigatorApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'The Navigator',
      debugShowCheckedModeBanner: false,
      theme: NavTheme.light(),
      routerConfig: router,
    );
  }
}
