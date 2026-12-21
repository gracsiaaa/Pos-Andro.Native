import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pos_andro/core/errors/app_exception.dart';
import 'package:pos_andro/core/providers/app_providers.dart';
import 'package:pos_andro/features/auth/presentation/auth_notifier.dart';
import 'package:pos_andro/features/reports/data/report_models.dart';

class DashboardNotifier extends AsyncNotifier<DashboardData> {
  @override
  Future<DashboardData> build() async {
    return _load();
  }

  Future<DashboardData> _load() async {
    final isValid = await ref
        .read(authStateProvider.notifier)
        .revalidateCurrentSession();
    if (!isValid) {
      throw const AuthenticationException('Akun Anda telah dinonaktifkan.');
    }

    final user = ref.read(authStateProvider).user;
    if (user == null) {
      throw const AuthenticationException('Sesi tidak aktif.');
    }

    return ref.read(reportServiceProvider).getDashboardData(user);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(_load);
  }
}

final dashboardProvider =
    AsyncNotifierProvider<DashboardNotifier, DashboardData>(
      DashboardNotifier.new,
    );
