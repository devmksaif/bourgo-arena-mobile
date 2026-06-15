import 'package:bourgo_arena_mobile/core/base/base_view_model.dart';
import 'package:bourgo_arena_mobile/core/translation/translatable.dart';
import 'package:bourgo_arena_mobile/core/utils/result.dart';
import 'package:bourgo_arena_mobile/data/repositories/api_plan_repository.dart';
import 'package:bourgo_arena_mobile/domain/core/app_error_code.dart';
import 'package:bourgo_arena_mobile/domain/core/failure.dart';
import 'package:bourgo_arena_mobile/domain/entities/plan.dart';
import 'package:bourgo_arena_mobile/domain/entities/subscription.dart';
import 'package:bourgo_arena_mobile/domain/repositories/user_repository.dart';
import 'package:bourgo_arena_mobile/domain/usecases/subscription/get_active_subscriptions_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/subscription/subscribe_to_plan_use_case.dart';
import 'package:bourgo_arena_mobile/domain/usecases/family/buy_child_subscription_use_case.dart';

class PlanDetailViewModel extends BaseViewModel with Translatable {
  final ApiPlanRepository _planRepository;
  final UserRepository _userRepository;
  final GetActiveSubscriptionsUseCase _getActiveSubscriptionsUseCase;
  final SubscribeToPlanUseCase _subscribeToPlanUseCase;
  final BuyChildSubscriptionUseCase _buyChildSubscriptionUseCase;

  Plan? _plan;
  bool _isLoading = true;
  String? _errorMessage;
  bool _isSubscribing = false;
  int _currentImageIndex = 0;
  String? _selectedChildId;
  bool _showFamilyFeatures = false;
  List<Subscription> _activeSubscriptions = [];
  Map<String, Subscription> _childSubscriptions = {};

  Plan? get plan => _plan;
  bool get isLoading => _isLoading;
  @override
  String? get errorMessage => _errorMessage;
  bool get isSubscribing => _isSubscribing;
  int get currentImageIndex => _currentImageIndex;
  String? get selectedChildId => _selectedChildId;
  bool get showFamilyFeatures => _showFamilyFeatures;
  List<Subscription> get activeSubscriptions => _activeSubscriptions;
  Map<String, Subscription> get childSubscriptions => _childSubscriptions;

  PlanDetailViewModel({
    required ApiPlanRepository planRepository,
    required UserRepository userRepository,
    required GetActiveSubscriptionsUseCase getActiveSubscriptionsUseCase,
    required SubscribeToPlanUseCase subscribeToPlanUseCase,
    required BuyChildSubscriptionUseCase buyChildSubscriptionUseCase,
  }) : _planRepository = planRepository,
       _userRepository = userRepository,
       _getActiveSubscriptionsUseCase = getActiveSubscriptionsUseCase,
       _subscribeToPlanUseCase = subscribeToPlanUseCase,
       _buyChildSubscriptionUseCase = buyChildSubscriptionUseCase;

  void setInitialChildId(String? childId) {
    _selectedChildId = childId;
  }

  void setCurrentImageIndex(int index) {
    _currentImageIndex = index;
    notifyListeners();
  }

  void setSelectedChildId(String? id) {
    _selectedChildId = id;
    notifyListeners();
  }

  List<String> get images {
    final images = _plan?.service?.images;
    if (images != null && images.isNotEmpty) return images;
    final imageUrl = _plan?.service?.imageUrl;
    if (imageUrl != null) return [imageUrl];
    return [];
  }

  Future<void> initialize(String planId, Plan? initialPlan) async {
    if (initialPlan != null) {
      _plan = initialPlan;
      _isLoading = false;
      notifyListeners();
    }
    await Future.wait([
      _loadUser(),
      _loadActiveSubscriptions(),
      if (initialPlan == null) _loadPlan(planId),
    ]);
  }

  Future<void> _loadActiveSubscriptions() async {
    final result = await _getActiveSubscriptionsUseCase.execute();
    result.when(
      success: (subs) => _activeSubscriptions = subs,
      failure: (_) {},
    );
    notifyListeners();
  }

  Future<void> _loadUser() async {
    final result = await _userRepository.getUserProfile();
    result.when(
      success: (user) {
        final prefs = user.preferences ?? {};
        final familyEnabled = prefs['app']?['family_enabled'] as bool? ?? false;
        final childSubs = <String, Subscription>{};
        for (final child in user.children) {
          if (child.hasActiveSubscription && child.activeSubscription != null) {
            childSubs[child.id] = child.activeSubscription!;
          }
        }
        _showFamilyFeatures =
            familyEnabled || user.isParentAccount || user.children.isNotEmpty;
        _childSubscriptions = childSubs;
      },
      failure: (_) {
        _showFamilyFeatures = false;
      },
    );
    notifyListeners();
  }

  Future<void> _loadPlan(String planId) async {
    final result = await _planRepository.getPlanDetails(planId);
    result.when(
      success: (plan) {
        _plan = plan;
        _isLoading = false;
        _translatePlan(plan);
      },
      failure: (failure) {
        _errorMessage = failure.message;
        _isLoading = false;
      },
    );
    notifyListeners();
  }

  Future<Result<Subscription, Failure>> subscribe() async {
    if (_plan == null || _isSubscribing) {
      return Result.failure(
        ValidationFailure(AppErrorCode.validationFailed, 'Plan not available'),
      );
    }
    _isSubscribing = true;
    notifyListeners();

    if (_selectedChildId != null) {
      final result = await _buyChildSubscriptionUseCase(
        childId: _selectedChildId!,
        planId: _plan!.id,
      );
      _isSubscribing = false;
      notifyListeners();
      return result;
    }

    final result = await _subscribeToPlanUseCase(_plan!.id);
    _isSubscribing = false;
    notifyListeners();
    return result;
  }

  bool isChildOnlyPlanError(Failure failure) {
    if (failure is! ValidationFailure) return false;
    final msg = failure.message.toLowerCase();
    return msg.contains('children only') || msg.contains('child only');
  }

  void _translatePlan(Plan plan) {
    final texts = <String>[];
    if (plan.name.isNotEmpty) texts.add(plan.name);
    final desc = plan.description;
    if (desc != null && desc.isNotEmpty) texts.add(desc);
    final billing = plan.billingCycle;
    if (billing != null && billing.isNotEmpty) texts.add(billing);
    final service = plan.service;
    if (service != null) {
      final sName = service.name;
      final sDesc = service.description;
      if (sName != null && sName.isNotEmpty) texts.add(sName);
      if (sDesc != null && sDesc.isNotEmpty) texts.add(sDesc);
    }
    translateFields(texts);
  }

  bool get isAlreadySubscribed {
    if (_plan == null) return false;
    if (_selectedChildId != null) {
      final childSub = _childSubscriptions[_selectedChildId];
      return childSub != null && childSub.plan?.id == _plan!.id;
    }
    return _activeSubscriptions.any((sub) => sub.plan?.id == _plan!.id);
  }
}
