import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/domain/repositories/reservation_repository.dart';
import 'package:bourgo_arena_mobile/domain/usecases/loyalty/pay_with_loyalty_use_case.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/failed_view.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/idle_view.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/insufficient_points_view.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/loading_view.dart';
import 'package:bourgo_arena_mobile/presentation/booking/viewmodels/booking_view_model.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/animated_loyalty_balance.dart';
import 'package:bourgo_arena_mobile/presentation/common/widgets/confirm_action_modal.dart';
import 'package:bourgo_arena_mobile/presentation/payment/payment_webview_screen.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';

enum _KonnectPaymentState {
  idle,
  processingReservation,
  openingGateway,
  verifying,
  success,
  failed,
}

class PaymentStep extends StatefulWidget {
  final BookingViewModel viewModel;

  const PaymentStep({super.key, required this.viewModel});

  @override
  State<PaymentStep> createState() => _PaymentStepState();
}

class _PaymentStepState extends State<PaymentStep> {
  _KonnectPaymentState _konnectState = _KonnectPaymentState.idle;
  String? _errorMessage;
  String? _pendingReservationId;
  int? _pendingDepositPaymentId;
  bool _isProcessing = false;

  void _navigateToSuccess() {
    if (!mounted) return;
    setState(() => _konnectState = _KonnectPaymentState.idle);
    context.push('/booking-success', extra: widget.viewModel.selectedActivity);
  }

  Future<void> _handlePayment() async {
    if (_isProcessing) return;
    _isProcessing = true;

    setState(() {
      _konnectState = _KonnectPaymentState.processingReservation;
      _errorMessage = null;
    });

    final success = await widget.viewModel.makeReservation();
    if (!mounted) {
      _isProcessing = false;
      return;
    }

    if (!success) {
      _handlePaymentError();
      return;
    }

    final requiresDeposit = widget.viewModel.requiresDeposit;
    if (!requiresDeposit) {
      _isProcessing = false;
      _navigateToSuccess();
      return;
    }

    final reservationId = widget.viewModel.createdReservationId;
    final isLoyalty =
        widget.viewModel.paymentMethod == AppConstants.paymentMethodWalletId;

    if (isLoyalty) {
      final confirmed = await ConfirmActionModal.show(
        context: context,
        icon: Symbols.stars,
        title: AppLocalizations.of(context)!.paymentPointsTitle,
        message: AppLocalizations.of(context)!.paymentPointsDesc,
        content: Container(
          margin: const EdgeInsets.only(top: 16),
          padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
          decoration: BoxDecoration(
            color: Theme.of(context)
                .colorScheme
                .primary
                .withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const AnimatedLoyaltyBalance(isVisible: true),
        ),
        confirmLabel: AppLocalizations.of(context)!.actionPayNow,
      );
      if (confirmed != true) {
        setState(() {
          _isProcessing = false;
          _konnectState = _KonnectPaymentState.idle;
        });
        return;
      }
      await _handleLoyaltyPayment(reservationId);
    } else {
      await _openKonnectGateway(
        reservationId: reservationId,
        depositUrl: widget.viewModel.depositUrl,
        depositPaymentId: widget.viewModel.depositPaymentId,
      );
    }
  }

  void _handlePaymentError() {
    final viewModel = widget.viewModel;

    if (viewModel.hasExistingBooking) {
      setState(() {
        _isProcessing = false;
        _konnectState = _KonnectPaymentState.idle;
        _errorMessage =
            AppLocalizations.of(context)!.bookingDoubleBookConfirmed;
      });
      return;
    }

    if (viewModel.existingPaymentUrl != null) {
      _isProcessing = false;
      _openExistingPayment(viewModel.existingPaymentUrl!);
      return;
    }

    if (viewModel.availabilityErrorMessage != null) {
      setState(() {
        _isProcessing = false;
        _konnectState = _KonnectPaymentState.idle;
        _errorMessage = AppLocalizations.of(context)!.bookingSlotUnavailable;
      });
      return;
    }

    setState(() {
      _isProcessing = false;
      _konnectState = _KonnectPaymentState.failed;
      _errorMessage =
          viewModel.errorMessage ??
          AppLocalizations.of(context)!.paymentErrorGeneric;
    });
  }

  void _openExistingPayment(String paymentUrl) {
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PaymentWebViewScreen(paymentUrl: paymentUrl),
      ),
    );
  }

  Future<void> _handleLoyaltyPayment(String? reservationId) async {
    if (reservationId == null) {
      setState(() {
        _isProcessing = false;
        _konnectState = _KonnectPaymentState.failed;
        _errorMessage = AppLocalizations.of(context)!.paymentErrorMissingId;
      });
      return;
    }

    final parsedId = int.tryParse(reservationId);
    if (parsedId == null) {
      setState(() {
        _isProcessing = false;
        _konnectState = _KonnectPaymentState.failed;
        _errorMessage = AppLocalizations.of(context)!.paymentErrorInvalidId;
      });
      return;
    }

    setState(() => _konnectState = _KonnectPaymentState.verifying);

    final useCase = locator<PayWithLoyaltyUseCase>();
    final result = await useCase(type: 'reservation', id: parsedId);

    if (!mounted) {
      _isProcessing = false;
      return;
    }

    result.fold(
      onSuccess: (_) {
        _isProcessing = false;
        _navigateToSuccess();
      },
      onFailure: (failure) {
        setState(() {
          _isProcessing = false;
          _konnectState = _KonnectPaymentState.failed;
          _errorMessage = failure.message;
        });
      },
    );
  }

  Future<void> _openKonnectGateway({
    required String? reservationId,
    required String? depositUrl,
    required int? depositPaymentId,
  }) async {
    if (depositUrl == null || reservationId == null) {
      setState(() {
        _isProcessing = false;
        _konnectState = _KonnectPaymentState.failed;
        _errorMessage = AppLocalizations.of(context)!.paymentErrorNoUrl;
      });
      return;
    }

    _pendingReservationId = reservationId;
    _pendingDepositPaymentId = depositPaymentId;

    if (kIsWeb) {
      final uri = Uri.tryParse(depositUrl);
      if (uri != null && await canLaunchUrl(uri)) {
        await launchUrl(uri, webOnlyWindowName: '_self');
      } else if (mounted) {
        setState(() {
          _isProcessing = false;
          _konnectState = _KonnectPaymentState.failed;
          _errorMessage = AppLocalizations.of(context)!.paymentErrorCannotOpen;
        });
      }
      return;
    }

    setState(() => _konnectState = _KonnectPaymentState.openingGateway);

    final result = await Navigator.of(context).push<PaymentWebViewResult>(
      MaterialPageRoute(
        builder: (_) => PaymentWebViewScreen(paymentUrl: depositUrl),
      ),
    );

    if (!mounted) {
      _isProcessing = false;
      return;
    }

    switch (result) {
      case PaymentWebViewResult.success:
        await _verifyPayment();
      case PaymentWebViewResult.failure:
        setState(() {
          _isProcessing = false;
          _konnectState = _KonnectPaymentState.failed;
          _errorMessage = AppLocalizations.of(context)!.paymentErrorGeneric;
        });
      case PaymentWebViewResult.dismissed:
      case null:
        // The gateway may have completed server-side (Konnect webhook) even
        // if the in-app redirect was not detected. Verify quietly; if still
        // unpaid, treat it as a plain cancel (back to idle, no error toast).
        await _verifyPayment(silentIfUnpaid: true);
    }
  }

  Future<void> _verifyPayment({bool silentIfUnpaid = false}) async {
    setState(() => _konnectState = _KonnectPaymentState.verifying);

    final repository = locator<ReservationRepository>();
    final verifyResult = await repository.verifyPayment(
      _pendingReservationId!,
      _pendingDepositPaymentId?.toString() ?? '',
    );

    if (!mounted) {
      _isProcessing = false;
      return;
    }

    verifyResult.fold(
      onSuccess: (status) {
        if (status == 'paid' || status == 'completed') {
          _isProcessing = false;
          _navigateToSuccess();
        } else {
          setState(() {
            _isProcessing = false;
            _konnectState = _KonnectPaymentState.idle;
            _errorMessage = silentIfUnpaid
                ? null
                : AppLocalizations.of(context)!.paymentErrorUnconfirmed;
          });
        }
      },
      onFailure: (failure) {
        setState(() {
          _isProcessing = false;
          _konnectState = silentIfUnpaid
              ? _KonnectPaymentState.idle
              : _KonnectPaymentState.failed;
          _errorMessage = silentIfUnpaid ? null : failure.message;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    switch (_konnectState) {
      case _KonnectPaymentState.processingReservation:
        return LoadingView(
          message: AppLocalizations.of(context)!.paymentCreatingReservation,
        );
      case _KonnectPaymentState.openingGateway:
        return LoadingView(
          message: AppLocalizations.of(context)!.paymentOpeningGateway,
        );
      case _KonnectPaymentState.verifying:
        return LoadingView(
          message: AppLocalizations.of(context)!.paymentVerifying,
        );
      case _KonnectPaymentState.success:
        return const SizedBox.shrink();
      case _KonnectPaymentState.failed:
        final message =
            _errorMessage ?? AppLocalizations.of(context)!.paymentErrorGeneric;
        final isInsufficientPoints =
            message.toLowerCase().contains('insufficient');
        if (isInsufficientPoints) {
          return InsufficientPointsView(
            message: message,
            onRetry: () => setState(() {
              _konnectState = _KonnectPaymentState.idle;
              _errorMessage = null;
            }),
          );
        }
        return FailedView(
          message: message,
          onRetry: () => setState(() {
            _konnectState = _KonnectPaymentState.idle;
            _errorMessage = null;
          }),
        );
      case _KonnectPaymentState.idle:
        return IdleView(
          viewModel: widget.viewModel,
          onPay: _handlePayment,
          errorMessage: _errorMessage,
        );
    }
  }
}
