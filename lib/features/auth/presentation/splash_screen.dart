import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/constants/app_constants.dart';
import 'package:pos_andro/core/theme/app_colors.dart';
import 'package:pos_andro/core/theme/app_dimensions.dart';
import 'package:pos_andro/core/theme/app_radius.dart';
import 'package:pos_andro/core/theme/app_spacing.dart';
import 'package:pos_andro/core/theme/app_typography.dart';
import 'package:pos_andro/core/widgets/app_loading_state.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';

/// Startup splash screen initializing SQLite, demo seeder, and remembered session (`AUTH-001`).
class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(authStateProvider.notifier).initialize();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(AppSpacing.s24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: AppDimensions.iconContainerLarge + 8,
                      height: AppDimensions.iconContainerLarge + 8,
                      decoration: BoxDecoration(
                        color: AppColors.secondarySurface,
                        borderRadius: BorderRadius.circular(AppRadius.formCard),
                      ),
                      child: const Icon(
                        Icons.point_of_sale_rounded,
                        size: 36,
                        color: AppColors.primary,
                      ),
                    ),
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        width: 16,
                        height: 16,
                        decoration: BoxDecoration(
                          color: AppColors.turquoiseAccent,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.background,
                            width: 2.5,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.s16),
                const Text(AppConstants.appName, style: AppTypography.display),
                const SizedBox(height: AppSpacing.s4),
                const Text(
                  'Sistem Point of Sale Offline',
                  textAlign: TextAlign.center,
                  style: AppTypography.bodySecondary,
                ),
                const SizedBox(height: AppSpacing.s24),
                const AppLoadingState(message: 'Menyiapkan database lokal...'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
