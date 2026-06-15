import 'package:bourgo_arena_mobile/core/base/base_view_model.dart';
import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/constants/app_constants.dart';
import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/domain/entities/activity.dart';
import 'package:bourgo_arena_mobile/domain/entities/family_member.dart';
import 'package:bourgo_arena_mobile/domain/entities/member_tier.dart';
import 'package:bourgo_arena_mobile/domain/entities/time_slot.dart';
import 'package:bourgo_arena_mobile/domain/entities/reservation.dart';
import 'package:bourgo_arena_mobile/domain/usecases/activity/get_activities_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/activity/get_time_slots_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/booking/cancel_booking_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/booking/check_availability_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/booking/get_user_bookings_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/booking/make_reservation_use_case.dart';
import 'package:bourgo_arena_mobile/domain/core/failure.dart';
import 'package:bourgo_arena_mobile/domain/usecases/family/get_family_members_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/family/get_child_reservations_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/loyalty/get_member_tier_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/loyalty/project_points_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/pricing/get_contextual_price_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/user/get_user_profile_use_case.dart';
import 'dart:developer' as developer;

/// ViewModel for the multi-step booking flow.
class BookingViewModel extends BaseViewModel {
  final GetActivitiesUseCase _getActivitiesUseCase;
  final GetTimeSlotsUseCase _getTimeSlotsUseCase;
  final GetUserBookingsUseCase _getUserBookingsUseCase;
  final CheckAvailabilityUseCase _checkAvailabilityUseCase;
  final MakeReservationUseCase _makeReservationUseCase;
  final CancelBookingUseCase _cancelBookingUseCase;
  final GetFamilyMembersUseCase _getFamilyMembersUseCase;
  final GetUserProfileUseCase _getUserProfileUseCase;
  final GetContextualPriceUseCase _getContextualPriceUseCase;
  final GetMemberTierUseCase _getMemberTierUseCase;
  final ProjectPointsUseCase _projectPointsUseCase;
  final GetChildReservationsUseCase _getChildReservationsUseCase;

  int _currentStep = 0;
  Activity? _selectedActivity;
  DateTime _selectedDate = DateTime.now();
  TimeSlot? _selectedSlot;
  String _paymentMethod = AppConstants.paymentMethodCardId;

  List<Activity> _activities = [];
  List<TimeSlot> _availableSlots = [];
  List<Reservation> _userBookings = [];
  List<FamilyMember> _familyMembers = [];
  FamilyMember? _selectedMember;
  bool _isFamilyAccount = false;
  MemberTier _memberTier = MemberTier.public;

  double? _contextualPrice;
  bool _isPricingLoading = false;
  bool _isLoading = false;

  String? _depositUrl;
  int? _depositPaymentId;
  String? _createdReservationId;

  bool _hasExistingBooking = false;
  String? _existingPaymentUrl;
  String? _availabilityErrorMessage;
  final Set<String> _unavailableSlotIds = {};
  int _slotCheckGeneration = 0;

  /// Creates a new [BookingViewModel] instance.
  BookingViewModel({
    required GetActivitiesUseCase getActivitiesUseCase,
    required GetTimeSlotsUseCase getTimeSlotsUseCase,
    required GetUserBookingsUseCase getUserBookingsUseCase,
    required CheckAvailabilityUseCase checkAvailabilityUseCase,
    required MakeReservationUseCase makeReservationUseCase,
    required CancelBookingUseCase cancelBookingUseCase,
    required GetFamilyMembersUseCase getFamilyMembersUseCase,
    required GetUserProfileUseCase getUserProfileUseCase,
    required GetContextualPriceUseCase getContextualPriceUseCase,
    required GetMemberTierUseCase getMemberTierUseCase,
    required ProjectPointsUseCase projectPointsUseCase,
    GetChildReservationsUseCase? getChildReservationsUseCase,
    Activity? initialActivity,
  }) : _getActivitiesUseCase = getActivitiesUseCase,
       _getTimeSlotsUseCase = getTimeSlotsUseCase,
       _getUserBookingsUseCase = getUserBookingsUseCase,
       _checkAvailabilityUseCase = checkAvailabilityUseCase,
       _makeReservationUseCase = makeReservationUseCase,
       _cancelBookingUseCase = cancelBookingUseCase,
       _getFamilyMembersUseCase = getFamilyMembersUseCase,
       _getUserProfileUseCase = getUserProfileUseCase,
       _getContextualPriceUseCase = getContextualPriceUseCase,
       _getMemberTierUseCase = getMemberTierUseCase,
       _projectPointsUseCase = projectPointsUseCase,
       _getChildReservationsUseCase =
           getChildReservationsUseCase ??
           locator<GetChildReservationsUseCase>(),
       _selectedActivity = initialActivity {
    loadUserBookings();
    _initializeFamilyContext();
  }

  /// Current step in the booking flow (0-2).
  int get currentStep => _currentStep;

  int get totalSteps => _isFamilyAccount ? 5 : 4;
  int get paymentStepIndex => totalSteps - 1;

  /// The activity selected for booking.
  Activity? get selectedActivity => _selectedActivity;

  List<FamilyMember> get familyMembers => _familyMembers;
  FamilyMember? get selectedMember => _selectedMember;
  bool get isFamilyAccount => _isFamilyAccount;

  /// The date selected for booking.
  DateTime get selectedDate => _selectedDate;

  /// The time slot selected for booking.
  TimeSlot? get selectedSlot => _selectedSlot;

  /// IDs of slots already reserved by this user for the selected
  /// activity and date. Used to render those tiles as disabled.
  Set<String> get reservedSlotIds {
    final activity = _selectedActivity;
    if (activity == null) return const {};
    final dateStr = _selectedDate.toIso8601String().split('T')[0];
    return _userBookings
        .where(
          (r) =>
              r.status != 'cancelled' &&
              r.activityId == activity.id &&
              r.date == dateStr &&
              r.activitySlotId != null &&
              (_selectedMember == null ||
                  r.memberId == _selectedMember!.id ||
                  (_selectedMember!.isPrimary && r.memberId == null)),
        )
        .map((r) => r.activitySlotId!)
        .toSet();
  }

  /// The selected payment method identifier.
  String get paymentMethod => _paymentMethod;

  /// List of all available activities.
  List<Activity> get activities => _activities;

  /// Available time slots for the selected activity and date.
  List<TimeSlot> get availableSlots => _availableSlots;

  /// List of bookings for the current user.
  List<Reservation> get userBookings => _userBookings;

  /// Whether data is currently loading.
  bool get isLoading => _isLoading;

  bool get isPricingLoading => _isPricingLoading;

  double get priceToPay =>
      _contextualPrice ?? _selectedActivity?.basePrice ?? 0;
  bool get hasContextualPrice => _contextualPrice != null;
  MemberTier get memberTier => _memberTier;

  /// The required deposit amount (10% of the full price).
  double get depositAmount => priceToPay * 0.10;

  String? get depositUrl => _depositUrl;
  int? get depositPaymentId => _depositPaymentId;
  String? get createdReservationId => _createdReservationId;
  bool get requiresDeposit => _depositUrl != null;

  bool get hasExistingBooking => _hasExistingBooking;
  String? get existingPaymentUrl => _existingPaymentUrl;
  String? get availabilityErrorMessage => _availabilityErrorMessage;
  Set<String> get unavailableSlotIds => _unavailableSlotIds;
  int get projectedPoints {
    if (_paymentMethod == AppConstants.paymentMethodWalletId) {
      return 0;
    }
    return _projectPointsUseCase(amount: priceToPay, tier: _memberTier);
  }

  /// Moves to the next step in the flow.
  void nextStep() {
    if (_currentStep < totalSteps - 1) {
      if (_currentStep == 0 && _isFamilyAccount && _selectedActivity != null) {
        _currentStep = 2;
      } else {
        _currentStep++;
      }
      notifyListeners();
    }
  }

  /// Moves to the previous step in the flow.
  void previousStep() {
    if (_currentStep > 0) {
      if (_currentStep == 2 && _isFamilyAccount && _selectedActivity != null) {
        _currentStep = 0;
      } else {
        _currentStep--;
      }
      notifyListeners();
    }
  }

  /// Whether the user can navigate back to a previous step.
  bool get canGoBack {
    if (_isFamilyAccount) {
      return _currentStep > 0;
    }
    if (_selectedActivity != null) {
      return _currentStep > 1;
    }
    return _currentStep > 0;
  }

  /// Selects an [activity] and moves to the detail step.
  void selectActivity(Activity activity) {
    _selectedActivity = activity;
    _currentStep = _isFamilyAccount ? 2 : 1;
    notifyListeners();
  }

  /// Confirms activity selection from detail view, loads slots and moves forward.
  void confirmActivitySelection() {
    _currentStep = _isFamilyAccount ? 3 : 2;
    _loadSlots();
    _loadContextualPrice();
    notifyListeners();
  }

  /// Selects a [date] and refreshes available slots.
  void selectDate(DateTime date) {
    _selectedDate = date;
    _selectedSlot = null;
    _loadSlots();
    notifyListeners();
  }

  /// Selects a specific [slot].
  void selectSlot(TimeSlot slot) {
    _selectedSlot = slot;
    notifyListeners();
  }

  void selectMember(FamilyMember member) {
    _selectedMember = member;
    _contextualPrice = null;
    _loadContextualPrice();
    loadUserBookings();
    // If selecting member is the first step, allow moving forward.
    notifyListeners();
  }

  /// Sets the [method] of payment.
  void setPaymentMethod(String method) {
    _paymentMethod = method;
    notifyListeners();
  }

  /// Fetches the list of bookings for the current user.
  Future<void> loadUserBookings() async {
    _isLoading = true;
    clearError();
    notifyListeners();

    final member = _selectedMember;
    if (member != null && !member.isPrimary) {
      final result = await _getChildReservationsUseCase(childId: member.id);
      result.when(
        success: (paginated) {
          _userBookings = paginated.data;
        },
        failure: (failure) {
          setErrorMessage('bookings_loading_failed');
          developer.log('Error loading child bookings: ${failure.message}');
        },
      );
    } else {
      final result = await _getUserBookingsUseCase();
      result.when(
        success: (bookings) {
          _userBookings = bookings;
        },
        failure: (failure) {
          setErrorMessage('bookings_loading_failed');
          developer.log('Error loading bookings: ${failure.message}');
        },
      );
    }

    _isLoading = false;
    notifyListeners();
  }

  /// Cancels an existing booking by its [id].
  Future<void> cancelBooking(String id) async {
    _isLoading = true;
    clearError();
    notifyListeners();

    final result = await _cancelBookingUseCase(id);
    result.when(
      success: (_) {
        loadUserBookings();
      },
      failure: (failure) {
        if (failure.message.toLowerCase().contains('paid')) {
          setErrorMessage('booking_already_paid');
        } else {
          setErrorMessage('booking_cancellation_failed');
        }
        developer.log('Error cancelling booking: ${failure.message}');
      },
    );

    _isLoading = false;
    notifyListeners();
  }

  /// Creates a new reservation based on the current selection.
  /// Returns [true] if the reservation was created (with or without deposit),
  /// and populates [depositUrl] if the backend returned a 10% deposit payment.
  Future<bool> makeReservation() async {
    final activity = _selectedActivity;
    final slot = _selectedSlot;
    final member = _selectedMember;

    if (activity == null || slot == null) {
      setErrorMessage('missing_selection');
      return false;
    }
    if (_isFamilyAccount && member == null) {
      setErrorMessage('missing_member');
      return false;
    }

    _isLoading = true;
    clearError();
    _depositUrl = null;
    _depositPaymentId = null;
    _createdReservationId = null;
    _hasExistingBooking = false;
    _existingPaymentUrl = null;
    _availabilityErrorMessage = null;
    notifyListeners();

    final dateStr = _selectedDate.toIso8601String().split('T')[0];

    // Pre-flight check — ensure the slot is available before creating a reservation
    final availability = slot.id != null
        ? await _checkAvailabilityUseCase(slot.id!, dateStr)
        : Result.success(true);
    final isAvailable = availability.fold(
      onSuccess: (available) => available,
      onFailure: (_) => true, // if check fails, proceed and let POST handle it
    );
    if (!isAvailable) {
      _availabilityErrorMessage = 'This slot is no longer available.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    final reservation = Reservation(
      id: '',
      activityId: activity.id,
      activitySlotId: slot.id,
      activityTitle: activity.category,
      memberId: member?.id,
      date: dateStr,
      time: slot.time,
      duration: activity.id == 'padel-1' ? '90 min' : '60 min',
      price: depositAmount,
      status: 'confirmed',
      paymentStatus: 'pending',
      qrCode: '',
    );

    final apiPaymentMethod =
        _paymentMethod == AppConstants.paymentMethodWalletId
        ? AppConstants.paymentMethodApiLoyalty
        : AppConstants.paymentMethodApiKonnect;

    final result = await _makeReservationUseCase(
      reservation,
      paymentMethod: apiPaymentMethod,
    );
    bool success = false;

    result.when(
      success: (data) {
        success = true;
        _createdReservationId = data.reservation.id;
        if (data.requiresDeposit) {
          _depositUrl = data.paymentUrl;
          _depositPaymentId = data.depositPaymentId;
        }
      },
      failure: (failure) {
        // Handle specific double-booking validation errors from the backend
        if (failure is ValidationFailure && failure.errors != null) {
          final errors = failure.errors!;
          final messages = errors['activity_session_id'] ?? [];
          final combined = messages.join(' ').toLowerCase();

          if (combined.contains('confirmed booking')) {
            _hasExistingBooking = true;
            setErrorMessage(
              'You already have a confirmed booking for this slot.',
            );
          } else if (combined.contains('pending reservation')) {
            _existingPaymentUrl = _depositUrl;
            setErrorMessage(
              'You have a pending reservation. Please complete payment first.',
            );
          } else {
            setErrorMessage(failure.message);
          }
        } else {
          setErrorMessage(failure.message);
        }
        developer.log('Error making reservation: ${failure.message}');
      },
    );

    _isLoading = false;
    notifyListeners();
    return success;
  }

  Future<void> _loadActivities() async {
    _isLoading = true;
    clearError();
    notifyListeners();

    final result = await _getActivitiesUseCase();
    result.when(
      success: (activities) {
        _activities = activities;
      },
      failure: (failure) {
        setErrorMessage('activities_loading_failed');
        developer.log('Error loading activities: ${failure.message}');
      },
    );

    _isLoading = false;
    notifyListeners();
  }

  Future<void> _loadSlots() async {
    final activity = _selectedActivity;
    if (activity == null) return;

    _isLoading = true;
    clearError();
    notifyListeners();

    try {
      developer.log(
        'BookingViewModel: Loading slots for activity: ${activity.id}',
      );

      final result = await _getTimeSlotsUseCase(activity.id);
      result.when(
        success: (slots) {
          _availableSlots = slots;
          developer.log(
            'BookingViewModel: Loaded ${_availableSlots.length} slots for ${activity.id}',
          );
          _checkSlotAvailability(slots);
        },
        failure: (failure) {
          setErrorMessage('slots_loading_failed');
          _availableSlots = [];
          developer.log('Error loading slots: ${failure.message}');
        },
      );
    } catch (e, stack) {
      developer.log(
        'BookingViewModel: Unexpected error loading slots: $e',
        error: e,
        stackTrace: stack,
      );
      setErrorMessage('slots_loading_failed');
      _availableSlots = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _checkSlotAvailability(List<TimeSlot> slots) async {
    final generation = ++_slotCheckGeneration;
    _unavailableSlotIds.clear();
    final selectedDow = _selectedDate.weekday % 7;
    final ids = slots
        .where((s) =>
            s.id != null &&
            (s.dayOfWeek == null || s.dayOfWeek == selectedDow))
        .map((s) => s.id!)
        .toList();
    if (ids.isEmpty) return;
    final dateStr = _selectedDate.toIso8601String().split('T')[0];
    final results = await Future.wait(
      ids.map((id) => _checkAvailabilityUseCase(id, dateStr)),
    );
    if (generation != _slotCheckGeneration) return;
    for (var i = 0; i < ids.length; i++) {
      final available = results[i].fold(
        onSuccess: (a) => a,
        onFailure: (_) => true,
      );
      if (!available) _unavailableSlotIds.add(ids[i]);
    }
    notifyListeners();
  }

  Future<void> _initializeFamilyContext() async {
    try {
      final userResult = await _getUserProfileUseCase();
      userResult.when(
        success: (user) {
          final prefs = user.preferences ?? {};
          _isFamilyAccount =
              (prefs['app']?['family_enabled'] as bool? ?? false) ||
                  user.isParentAccount ||
                  user.children.isNotEmpty;
          _memberTier = _getMemberTierUseCase(
            subscriptionLevel: user.subscriptionLevel,
          );
        },
        failure: (_) => _isFamilyAccount = false,
      );

      final membersResult = await _getFamilyMembersUseCase();
      membersResult.when(
        success: (members) {
          _familyMembers = members;
          if (_familyMembers.isEmpty) {
            _isFamilyAccount = false;
          } else {
            _selectedMember ??= members.isNotEmpty ? members.first : null;
            if (_familyMembers.length > 1) {
              _isFamilyAccount = true;
            }
          }
        },
        failure: (_) {
          _familyMembers = [];
          _isFamilyAccount = false;
        },
      );

      if (_selectedActivity != null) {
        _currentStep = _isFamilyAccount ? 0 : 1;
      } else {
        _currentStep = 0;
        _loadActivities();
      }
    } catch (_) {
      _isFamilyAccount = false;
      _loadActivities();
    } finally {
      if (_selectedMember != null) {
        await loadUserBookings();
      }
      notifyListeners();
    }
  }

  Future<void> _loadContextualPrice() async {
    final activity = _selectedActivity;
    final member = _selectedMember;
    if (activity == null) return;
    if (_isFamilyAccount && member == null) return;

    final memberId = member?.id;
    if (memberId == null) return;

    _isPricingLoading = true;
    notifyListeners();

    final result = await _getContextualPriceUseCase(
      activityId: activity.id,
      memberId: memberId,
    );

    result.when(
      success: (price) => _contextualPrice = price,
      failure: (_) => _contextualPrice = null,
    );

    _isPricingLoading = false;
    notifyListeners();
  }
}
