import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/router/app_router.dart';
import 'package:pos_andro/core/theme/app_theme.dart';
import 'package:pos_andro/features/design_preview/presentation/design_system_preview_screen.dart';

const bool _kDesignPreviewDefine = bool.fromEnvironment(
  'DESIGN_PREVIEW',
  defaultValue: false,
);

/// Root widget for the POS offline application.
class PosApp extends ConsumerWidget {
  const PosApp({super.key, this.enableDesignPreview});

  /// Allows debug-mode tests to toggle the design preview explicitly.
  /// Release builds always ignore this flag and render production routing.
  final bool? enableDesignPreview;

  bool get _showDesignPreview =>
      kDebugMode && (enableDesignPreview ?? _kDesignPreviewDefine);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (_showDesignPreview) {
      return MaterialApp(
        title: 'POS',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: const DesignSystemPreviewScreen(),
      );
    }

    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'POS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}
