import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/services/connectivity_service.dart';
import 'package:bourgo_arena_mobile/presentation/auth/auth_state_notifier.dart';
import 'package:bourgo_arena_mobile/domain/entities/auth_state.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/auth_required_modal.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';

/// Checks if the user is authenticated.
/// If not, it shows the Auth Required Modal and returns false.
/// If authenticated, it returns true.
bool ensureAuthenticated(BuildContext context) {
  final authState = locator<AuthStateNotifier>().state;
  if (authState == AuthState.unauthenticated || authState == AuthState.guest) {
    showAuthRequiredModal(context);
    return false;
  }
  return true;
}

/// Checks if the device has internet connectivity.
/// If offline, shows a blocking dialog and returns false.
/// If online, returns true.
bool ensureOnline(BuildContext context) {
  final service = locator<ConnectivityService>();
  if (service.isOnline) return true;
  final l10n = AppLocalizations.of(context)!;
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => PopScope(
      canPop: false,
      child: AlertDialog(
        icon: const Icon(Icons.wifi_off, size: 48),
        title: Text(l10n.offlineTitle),
        content: Text(l10n.offlineSubtitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.closeButton.toUpperCase()),
          ),
        ],
      ),
    ),
  );
  return false;
}
