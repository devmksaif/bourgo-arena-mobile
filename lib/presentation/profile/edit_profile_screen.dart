import 'package:bourgo_arena_mobile/core/di/locator.dart';
import 'package:bourgo_arena_mobile/core/theme/bourgo_theme.dart';
import '../common/widgets/app_toast.dart';
import 'package:bourgo_arena_mobile/domain/usecases/user/update_user_profile_use_case.dart';
import 'package:bourgo_arena_mobile/l10n/app_localizations.dart';
import 'package:bourgo_arena_mobile/presentation/auth/widgets/auth_text_field.dart';
import 'package:bourgo_arena_mobile/presentation/profile/edit_profile_view_model.dart';
import 'package:bourgo_arena_mobile/domain/repositories/auth_repository.dart';
import 'package:bourgo_arena_mobile/presentation/auth/auth_state_notifier.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:shimmer/shimmer.dart';

/// Screen for editing the user's profile information.
class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen>
    with SingleTickerProviderStateMixin {
  late final EditProfileViewModel _viewModel;
  late final TabController _tabController;
  final _formKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _birthDateController = TextEditingController();
  DateTime? _selectedBirthDate;
  String? _selectedGender;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _viewModel = EditProfileViewModel(
      updateUserProfileUseCase: locator<UpdateUserProfileUseCase>(),
      authRepository: locator<AuthRepository>(),
      authStateNotifier: locator<AuthStateNotifier>(),
    );
    _viewModel.addListener(_onViewModelChange);

    _firstNameController.addListener(_onFieldChanged);
    _lastNameController.addListener(_onFieldChanged);
    _emailController.addListener(_onFieldChanged);
    _phoneController.addListener(_onFieldChanged);

    _onViewModelChange();
  }

  void _onFieldChanged() {
    setState(() {});
  }

  @override
  void dispose() {
    _tabController.dispose();
    _viewModel.removeListener(_onViewModelChange);
    _firstNameController.removeListener(_onFieldChanged);
    _lastNameController.removeListener(_onFieldChanged);
    _emailController.removeListener(_onFieldChanged);
    _phoneController.removeListener(_onFieldChanged);
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _birthDateController.dispose();
    _viewModel.dispose();
    super.dispose();
  }

  void _onViewModelChange() {
    if (!_viewModel.isLoading &&
        _viewModel.user != null &&
        _firstNameController.text.isEmpty) {
      _firstNameController.text = _viewModel.user!.firstName;
      _lastNameController.text = _viewModel.user!.lastName;
      _emailController.text = _viewModel.user!.email;
      _phoneController.text = _viewModel.user!.phone ?? '';
      _selectedGender = _viewModel.user!.gender;
      if (_viewModel.user!.birthDate != null) {
        _selectedBirthDate = _viewModel.user!.birthDate;
        _birthDateController.text = DateFormat.yMMMd().format(
          _selectedBirthDate!,
        );
      }
    }
  }

  Future<void> _selectBirthDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedBirthDate ?? DateTime.now(),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
    );

    if (picked != null) {
      setState(() {
        _selectedBirthDate = picked;
        _birthDateController.text = DateFormat.yMMMd().format(picked);
      });
    }
  }

  void _showAvatarOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Theme.of(ctx).extension<AppColors>()!.bgElevated,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: SafeArea(
          child: Material(
            color: Colors.transparent,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 24),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      ctx,
                    ).colorScheme.onSurface.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Text(
                  AppLocalizations.of(context)!.editProfilePhotoTitle,
                  style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.2,
                  ),
                ),
                const SizedBox(height: 24),
                ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            ctx,
                          ).colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Symbols.camera_alt,
                          color: Theme.of(ctx).colorScheme.primary,
                          size: 22,
                        ),
                      ),
                      title: Text(
                        AppLocalizations.of(context)!.editProfileTakePhoto,
                        style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickAndUploadAvatar(ImageSource.camera);
                      },
                    )
                    .animate(delay: 100.ms)
                    .fade(duration: 400.ms)
                    .slideY(
                      begin: 0.15,
                      end: 0,
                      duration: 400.ms,
                      curve: Curves.easeOut,
                    ),
                const SizedBox(height: 4),
                ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(
                            ctx,
                          ).colorScheme.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Symbols.photo_library,
                          color: Theme.of(ctx).colorScheme.primary,
                          size: 22,
                        ),
                      ),
                      title: Text(
                        AppLocalizations.of(context)!.editProfileChoosePhoto,
                        style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      onTap: () {
                        Navigator.pop(ctx);
                        _pickAndUploadAvatar(ImageSource.gallery);
                      },
                    )
                    .animate(delay: 200.ms)
                    .fade(duration: 400.ms)
                    .slideY(
                      begin: 0.15,
                      end: 0,
                      duration: 400.ms,
                      curve: Curves.easeOut,
                    ),
                if (avatarUrl != null) ...[
                  const SizedBox(height: 4),
                  ListTile(
                        leading: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: Theme.of(
                              ctx,
                            ).colorScheme.error.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            Symbols.delete,
                            color: Theme.of(ctx).colorScheme.error,
                            size: 22,
                          ),
                        ),
                        title: Text(
                          AppLocalizations.of(context)!.editProfileDeletePhoto,
                          style: Theme.of(ctx).textTheme.labelLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Theme.of(ctx).colorScheme.error,
                          ),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                        onTap: () {
                          Navigator.pop(ctx);
                          _handleDeleteAvatar();
                        },
                      )
                      .animate(delay: 300.ms)
                      .fade(duration: 400.ms)
                      .slideY(
                        begin: 0.15,
                        end: 0,
                        duration: 400.ms,
                        curve: Curves.easeOut,
                      ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  String? get avatarUrl => _viewModel.user?.avatarUrl;

  Future<void> _pickAndUploadAvatar(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      imageQuality: 85,
      maxWidth: 1024,
      maxHeight: 1024,
    );
    if (picked == null) return;

    final bytes = kIsWeb ? await picked.readAsBytes() : null;

    if (!mounted) return;
    final success = await _viewModel.uploadAvatar(
      picked.path,
      fileBytes: bytes,
    );
    if (!mounted) return;
    AppToast.show(
      context,
      success
          ? AppLocalizations.of(context)!.editProfilePhotoUpdated
          : AppLocalizations.of(context)!.editProfilePhotoFailed,
      type: success ? AppToastType.success : AppToastType.error,
    );
  }

  Future<void> _handleDeleteAvatar() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          AppLocalizations.of(context)!.editProfileDeletePhoto,
          style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1),
        ),
        content: Text(
          AppLocalizations.of(context)!.editProfileDeletePhotoConfirm,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(AppLocalizations.of(context)!.commonCancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: Text(AppLocalizations.of(context)!.commonDelete),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    if (!mounted) return;
    final success = await _viewModel.deleteAvatar();
    if (!mounted) return;
    AppToast.show(
      context,
      success
          ? AppLocalizations.of(context)!.editProfilePhotoDeleted
          : AppLocalizations.of(context)!.editProfilePhotoDeleteFailed,
      type: success ? AppToastType.success : AppToastType.error,
    );
  }

  bool get _hasChanges {
    final user = _viewModel.user;
    if (user == null) return false;

    return _firstNameController.text.trim() != user.firstName ||
        _lastNameController.text.trim() != user.lastName ||
        _selectedBirthDate != user.birthDate ||
        _selectedGender != user.gender;
  }

  Future<void> _save() async {
    if (_formKey.currentState?.validate() ?? false) {
      final user = _viewModel.user;
      if (user == null) return;

      final success = await _viewModel.saveProfile(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        email: user.email,
        phone: user.phone ?? '',
        birthDate: _selectedBirthDate,
        gender: _selectedGender,
      );

      if (mounted) {
        if (success) {
          AppToast.show(
            context,
            AppLocalizations.of(context)!.profileUpdateSuccess,
            type: AppToastType.success,
          );
          context.pop();
        } else {
          AppToast.show(
            context,
            AppLocalizations.of(context)!.errorUpdatingProfile,
            type: AppToastType.error,
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appColors = theme.extension<AppColors>()!;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Navigator.pop(context),
          color: theme.colorScheme.onSurface,
        ),
        title: Text(
          l10n.profileEditTitle.toUpperCase(),
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          labelColor: theme.colorScheme.primary,
          unselectedLabelColor: theme.colorScheme.onSurface.withValues(
            alpha: 0.5,
          ),
          indicatorColor: theme.colorScheme.primary,
          indicatorWeight: 3,
          labelStyle: const TextStyle(
            fontWeight: FontWeight.bold,
            letterSpacing: 0.5,
          ),
          tabs: [
            Tab(text: AppLocalizations.of(context)!.editProfileTabPersonal),
            Tab(text: AppLocalizations.of(context)!.editProfileTabSecurity),
          ],
        ),
      ),
      body: ListenableBuilder(
        listenable: _viewModel,
        builder: (context, _) {
          if (_viewModel.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }

          final user = _viewModel.user!;

          return Form(
            key: _formKey,
            child: Column(
              children: [
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildPersonalInfoTab(
                        context,
                        appColors,
                        user.avatarUrl,
                        l10n,
                      ),
                      _buildSecurityInfoTab(context, appColors, l10n),
                    ],
                  ),
                ),
                _buildBottomBar(context, appColors, l10n),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildPersonalInfoTab(
    BuildContext context,
    AppColors appColors,
    String? avatarUrl,
    AppLocalizations l10n,
  ) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _AvatarSection(
            avatarUrl: avatarUrl,
            isUploading: _viewModel.isUploadingAvatar,
            onEditTap: _showAvatarOptions,
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: appColors.bgElevated,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: appColors.bgBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: AuthTextField(
                        label: l10n.authFirstNameLabel,
                        hint: l10n.authFirstNameHint,
                        leadingIcon: Symbols.person,
                        controller: _firstNameController,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: AuthTextField(
                        label: l10n.authLastNameLabel,
                        hint: l10n.authLastNameHint,
                        leadingIcon: Symbols.person,
                        controller: _lastNameController,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                AuthTextField(
                  label: l10n.authBirthDateLabel,
                  hint: l10n.authBirthDateHint,
                  leadingIcon: Symbols.calendar_today,
                  controller: _birthDateController,
                  readOnly: true,
                  onTap: _selectBirthDate,
                ),
                const SizedBox(height: 20),
                _buildGenderDropdown(context, appColors),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGenderDropdown(BuildContext context, AppColors appColors) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            AppLocalizations.of(context)!.editProfileGender,
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ),
        DropdownButtonFormField<String>(
          initialValue: _selectedGender,
          decoration: InputDecoration(
            prefixIcon: Icon(
              Symbols.wc,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            filled: true,
            fillColor: theme.colorScheme.surfaceContainer,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: theme.colorScheme.outlineVariant,
                width: 1.5,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide(
                color: theme.colorScheme.primary,
                width: 2,
              ),
            ),
          ),
          hint: Text(AppLocalizations.of(context)!.editProfileGenderHint),
          items: [
            DropdownMenuItem(
              value: 'male',
              child: Text(AppLocalizations.of(context)!.editProfileGenderMale),
            ),
            DropdownMenuItem(
              value: 'female',
              child: Text(
                AppLocalizations.of(context)!.editProfileGenderFemale,
              ),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _selectedGender = value;
            });
          },
        ),
      ],
    );
  }

  Widget _buildSecurityInfoTab(
    BuildContext context,
    AppColors appColors,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final user = _viewModel.user;
    if (user == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.2),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Symbols.security,
                  color: theme.colorScheme.primary,
                  size: 28,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    AppLocalizations.of(context)!.editProfileSecurityNotice,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurface,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: appColors.bgElevated,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: appColors.bgBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                AuthTextField(
                  label: l10n.authEmailLabel,
                  hint: AppLocalizations.of(context)!.editProfileEmailHint,
                  leadingIcon: Symbols.mail,
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  readOnly: true,
                ),
                const SizedBox(height: 24),
                AuthTextField(
                  label: l10n.authPhoneLabel,
                  hint: AppLocalizations.of(context)!.editProfilePhoneHint,
                  leadingIcon: Symbols.phone,
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  readOnly: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(
    BuildContext context,
    AppColors appColors,
    AppLocalizations l10n,
  ) {
    final theme = Theme.of(context);
    final hasChanges = _hasChanges;

    return Container(
      padding: const EdgeInsets.all(
        24,
      ).copyWith(bottom: MediaQuery.of(context).padding.bottom + 24),
      decoration: BoxDecoration(
        color: appColors.bgSurface,
        border: Border(top: BorderSide(color: appColors.bgBorder)),
      ),
      child: ElevatedButton(
        onPressed: (_viewModel.isSaving || !hasChanges) ? null : _save,
        style: ElevatedButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          backgroundColor: hasChanges ? theme.colorScheme.primary : null,
          foregroundColor: hasChanges ? theme.colorScheme.onPrimary : null,
        ),
        child: _viewModel.isSaving
            ? SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: theme.colorScheme.onPrimary,
                ),
              )
            : Text(
                l10n.profileSave.toUpperCase(),
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                  fontSize: 14,
                ),
              ),
      ),
    );
  }
}

class _AvatarSection extends StatefulWidget {
  final String? avatarUrl;
  final VoidCallback? onEditTap;
  final bool isUploading;

  const _AvatarSection({
    this.avatarUrl,
    this.onEditTap,
    this.isUploading = false,
  });

  @override
  State<_AvatarSection> createState() => _AvatarSectionState();
}

class _AvatarSectionState extends State<_AvatarSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didUpdateWidget(covariant _AvatarSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isUploading && !oldWidget.isUploading) {
      _pulseController.repeat(reverse: true);
    } else if (!widget.isUploading && oldWidget.isUploading) {
      _pulseController.stop();
      _pulseController.reset();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final avatarUrl = widget.avatarUrl;
    final isUploading = widget.isUploading;
    final onEditTap = widget.onEditTap;

    return Center(
      child: SizedBox(
        width: 132,
        height: 132,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox(
              width: 128,
              height: 128,
              child: _buildAvatarCore(theme, avatarUrl, isUploading),
            ),
            if (isUploading) _buildUploadOverlay(theme),
            _buildEditFAB(theme, isUploading, onEditTap),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarCore(
    ThemeData theme,
    String? avatarUrl,
    bool isUploading,
  ) {
    return Hero(
      tag: 'profile_avatar',
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: theme.colorScheme.primary.withValues(alpha: 0.2),
            width: 2,
          ),
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 500),
          switchInCurve: Curves.easeOut,
          switchOutCurve: Curves.easeIn,
          child: avatarUrl != null && avatarUrl.isNotEmpty
              ? _buildNetworkAvatar(theme, avatarUrl)
              : _buildPlaceholderAvatar(theme),
        ),
      ),
    );
  }

  Widget _buildNetworkAvatar(ThemeData theme, String url) {
    return ClipOval(
      key: const ValueKey('avatar_network'),
      child: Image.network(
        url,
        fit: BoxFit.cover,
        width: 120,
        height: 120,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return _buildShimmer(theme);
        },
        errorBuilder: (context, error, stackTrace) {
          return Container(
            color: theme.colorScheme.primary.withValues(alpha: 0.1),
            child: Icon(
              Symbols.person,
              size: 60,
              color: theme.colorScheme.primary,
            ),
          );
        },
      ),
    );
  }

  Widget _buildPlaceholderAvatar(ThemeData theme) {
    return CircleAvatar(
      key: const ValueKey('avatar_placeholder'),
      radius: 60,
      backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
      child: Icon(Symbols.person, size: 60, color: theme.colorScheme.primary),
    );
  }

  Widget _buildShimmer(ThemeData theme) {
    return Shimmer.fromColors(
      baseColor: theme.colorScheme.surfaceContainerHighest,
      highlightColor: theme.colorScheme.surfaceContainerHighest.withValues(
        alpha: 0.4,
      ),
      child: const CircleAvatar(radius: 60, backgroundColor: Colors.white),
    );
  }

  Widget _buildUploadOverlay(ThemeData theme) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, _) {
        final pulse = _pulseController.value;
        return IgnorePointer(
          child: Container(
            width: 128,
            height: 128,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.30 + 0.15 * pulse),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SizedBox(
                  width: 36,
                  height: 36,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: theme.colorScheme.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  "UPLOAD",
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                    fontSize: 9,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildEditFAB(
    ThemeData theme,
    bool isUploading,
    VoidCallback? onEditTap,
  ) {
    return Positioned(
      bottom: 0,
      right: 0,
      child:
          AnimatedScale(
                scale: isUploading ? 0.85 : 1.0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutBack,
                child: GestureDetector(
                  onTap: isUploading ? null : onEditTap,
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primary,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.scaffoldBackgroundColor,
                        width: 4,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: theme.colorScheme.primary.withValues(
                            alpha: 0.35,
                          ),
                          blurRadius: 14,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      Symbols.edit,
                      size: 18,
                      color: theme.colorScheme.onPrimary,
                    ),
                  ),
                ),
              )
              .animate(
                autoPlay: true,
                onInit: (controller) =>
                    controller.repeat(reverse: true, period: 3000.ms),
              )
              .shimmer(duration: 800.ms, delay: 1500.ms),
    );
  }
}
