import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dealer_repository.dart';

enum LoadError { noInternet, other }

class DashboardState {
  const DashboardState({
    this.data,
    this.updatedAt,
    this.isLoading = true,
    this.error,
  });

  /// The last data that loaded, kept when a later refresh fails.
  final DashboardData? data;
  final DateTime? updatedAt;
  final bool isLoading;
  final LoadError? error;
}

final dashboardProvider =
    NotifierProvider.autoDispose<DashboardController, DashboardState>(
      DashboardController.new,
    );

class DashboardController extends Notifier<DashboardState> {
  int _latestRequest = 0;

  @override
  DashboardState build() {
    ref.watch(dealerRepositoryProvider);
    Future.microtask(load);
    return const DashboardState();
  }

  Future<void> load() async {
    if (!ref.mounted) return;
    final request = ++_latestRequest;
    final DashboardState(:data, :updatedAt, :error) = state;
    state = DashboardState(
      data: data,
      updatedAt: updatedAt,
      // Keep the offline banner in place while retrying.
      error: data == null ? null : error,
    );

    DashboardState result;
    try {
      result = DashboardState(
        data: await ref.read(dealerRepositoryProvider).fetchDashboard(),
        updatedAt: DateTime.now(),
        isLoading: false,
      );
    } catch (e) {
      result = DashboardState(
        data: data,
        updatedAt: updatedAt,
        isLoading: false,
        error: e is NoInternetException
            ? LoadError.noInternet
            : LoadError.other,
      );
    }
    // Ignore responses that a newer request has replaced.
    if (ref.mounted && request == _latestRequest) state = result;
  }

  /// Demo only: shows how the dashboard behaves in [scenario].
  void preview(DemoScenario scenario, {bool keepData = false}) {
    final repository = ref.read(dealerRepositoryProvider);
    if (repository is! FakeDealerRepository) return;
    repository.scenario = scenario;
    if (!keepData) state = const DashboardState();
    load();
  }
}
