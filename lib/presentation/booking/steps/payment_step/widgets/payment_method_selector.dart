import 'package:bourgo_arena_mobile/presentation/booking/viewmodels/booking_view_model.dart';
import 'package:bourgo_arena_mobile/presentation/booking/steps/payment_step/widgets/payment_option.dart';
import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

class PaymentMethodSelector extends StatelessWidget {
  final BookingViewModel viewModel;

  const PaymentMethodSelector({super.key, required this.viewModel});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        PaymentOption(
          icon: Symbols.credit_card,
          label: AppLocalizations.of(context)!.bookingMethodCard,
          subtitle: AppLocalizations.of(context)!.paymentMethodCardDesc,
          isSelected:
              viewModel.paymentMethod == AppConstants.paymentMethodCardId,
          isLoyaltyOption: false,
          onTap: () =>
              viewModel.setPaymentMethod(AppConstants.paymentMethodCardId),
        ),
        const SizedBox(height: 12),
        PaymentOption(
          icon: Symbols.stars,
          label: AppLocalizations.of(context)!.bookingMethodWallet,
          subtitle: AppLocalizations.of(context)!.paymentMethodPointsDesc,
          isSelected:
              viewModel.paymentMethod == AppConstants.paymentMethodWalletId,
          isLoyaltyOption: true,
          onTap: () =>
              viewModel.setPaymentMethod(AppConstants.paymentMethodWalletId),
        ),
      ],
    );
  }
}
