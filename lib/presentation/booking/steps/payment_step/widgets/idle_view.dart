import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/bottom_pay_button.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/error_banner.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/payment_method_selector.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/section_title.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/summary_card.dart';
import 'package:bourgo_arena_mobile/presentation/booking/viewmodels/booking_view_model.dart';
import 'package:flutter/material.dart';

class IdleView extends StatelessWidget {
  final BookingViewModel viewModel;
  final VoidCallback onPay;
  final String? errorMessage;

  const IdleView({
    super.key,
    required this.viewModel,
    required this.onPay,
    required this.errorMessage,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle(title: l10n.bookingSummaryTitle),
                SummaryCard(viewModel: viewModel),
                const SizedBox(height: 32),
                SectionTitle(title: l10n.bookingPaymentTitle),
                PaymentMethodSelector(viewModel: viewModel),
                if (errorMessage != null) ...[
                  const SizedBox(height: 16),
                  ErrorBanner(message: errorMessage!),
                ],
              ],
            ),
          ),
        ),
        BottomPayButton(
          onPressed: onPay,
          price: viewModel.depositAmount,
          isLoading: false,
        ),
      ],
    );
  }
}
