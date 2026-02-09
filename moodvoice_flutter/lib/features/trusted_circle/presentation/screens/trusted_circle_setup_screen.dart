import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';
import 'package:moodvoice_flutter/features/trusted_circle/presentation/widgets/add_contact_bottom_sheet.dart';
import 'package:moodvoice_flutter/features/trusted_circle/presentation/widgets/contact_card.dart';
import 'package:moodvoice_flutter/features/trusted_circle/providers/trusted_circle_providers.dart';

/// Trusted Circle setup screen for onboarding (Story 1.6)
/// Per FR36: Users can set up emergency contacts during onboarding
/// Per AC #1: Purpose explained (protective, not intrusive)
/// Per AC #5: User can skip but is encouraged to complete
/// Per AC #7: Screen reader compatibility
class TrustedCircleSetupScreen extends ConsumerStatefulWidget {
  const TrustedCircleSetupScreen({
    required this.onBack,
    required this.onComplete,
    required this.onSkip,
    super.key,
  });

  final VoidCallback onBack;
  final void Function(List<TrustedContact> contacts) onComplete;
  final VoidCallback onSkip;

  @override
  ConsumerState<TrustedCircleSetupScreen> createState() =>
      _TrustedCircleSetupScreenState();
}

class _TrustedCircleSetupScreenState
    extends ConsumerState<TrustedCircleSetupScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  // Local list of contacts being configured
  final List<TrustedContact> _contacts = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Honor reduced motion preference (AC #7)
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _animationController.value = 1.0;
    } else {
      _animationController.forward();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  bool get _canAddContact =>
      _contacts.length < TrustedContactValidation.maxContacts;

  Future<void> _onAddContact() async {
    final contact = await showAddContactBottomSheet(
      context: context,
      existingContacts: _contacts,
      onPickFromContacts: _pickFromContacts,
    );

    if (contact != null && mounted) {
      setState(() {
        _contacts.add(contact);
      });
    }
  }

  Future<void> _onEditContact(int index) async {
    final contact = await showAddContactBottomSheet(
      context: context,
      existingContact: _contacts[index],
      existingContacts: _contacts,
      onPickFromContacts: _pickFromContacts,
    );

    if (contact != null && mounted) {
      setState(() {
        _contacts[index] = contact;
      });
    }
  }

  Future<void> _onRemoveContact(int index) async {
    final contact = _contacts[index];

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.backgroundElevated,
        title: Text(
          'Remove ${contact.name}?',
          style: AppTypography.titleLarge.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'They will no longer be part of your Trusted Circle.',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(
              'Cancel',
              style: AppTypography.buttonLarge.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              'Remove',
              style: AppTypography.buttonLarge.copyWith(
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );

    if ((confirmed ?? false) && mounted) {
      setState(() {
        _contacts.removeAt(index);
      });
    }
  }

  Future<({String name, String phone})?> _pickFromContacts() async {
    final service = ref.read(contactPickerServiceProvider);
    final picked = await service.pickContact();

    if (picked != null) {
      return (name: picked.name, phone: picked.phoneNumber);
    }
    return null;
  }

  Future<void> _onContinue() async {
    if (_contacts.isEmpty) {
      // No contacts - treat as skip
      await _onSkipPressed();
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await ref.read(saveTrustedContactsProvider(_contacts).future);
      if (mounted) {
        widget.onComplete(_contacts);
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save contacts: $e'),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  Future<void> _onSkipPressed() async {
    setState(() => _isSubmitting = true);

    try {
      await ref.read(markSetupSkippedProvider.future);
      if (mounted) {
        widget.onSkip();
      }
    } on Exception catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save: $e'),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 32),

                        // Title with semantic header (AC #7)
                        Semantics(
                          header: true,
                          child: Text(
                            'Build Your Safety Net',
                            style: AppTypography.displaySmall.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Intro text - frame as protective, not intrusive
                        Text(
                          'Your Trusted Circle are people who care about you.',
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 12),

                        Text(
                          "They'll only be contacted if you're having a difficult time and choose not to respond to a check-in.",
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 24),

                        // Control explanation
                        _buildControlExplanation(),

                        const SizedBox(height: 24),

                        // Contact list or empty state
                        if (_contacts.isEmpty)
                          EmptyContactsCard(onAddContact: _onAddContact)
                        else
                          _buildContactList(),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),

                // Button section
                _buildButtonSection(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildControlExplanation() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'You choose:',
            style: AppTypography.titleSmall.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _buildBulletPoint('Who they are (up to 3 people)'),
          _buildBulletPoint("When they're contacted"),
          _buildBulletPoint('How much control you keep'),
        ],
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '\u2022 ',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.primary,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Contact cards
        ..._contacts.asMap().entries.map((entry) {
          final index = entry.key;
          final contact = entry.value;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ContactCard(
              contact: contact,
              onEdit: () => _onEditContact(index),
              onRemove: () => _onRemoveContact(index),
            ),
          );
        }),

        // Add contact button (if can add more)
        if (_canAddContact)
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: _onAddContact,
              icon: const Icon(Icons.add),
              label: const Text('Add Another Contact'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: AppColors.primary),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildButtonSection() {
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Continue/Skip buttons - equally accessible (no dark patterns)
          Row(
            children: [
              // Continue button
              Expanded(
                child: SizedBox(
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _isSubmitting ? null : _onContinue,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.textPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                      disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
                    ),
                    child: _isSubmitting
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textPrimary,
                            ),
                          )
                        : Text(
                            _contacts.isEmpty ? 'Skip for Now' : 'Continue',
                            style: AppTypography.buttonLarge.copyWith(
                              color: AppColors.textPrimary,
                            ),
                          ),
                  ),
                ),
              ),
              // Skip button (only show if contacts exist - otherwise Continue = Skip)
              if (_contacts.isNotEmpty) ...[
                const SizedBox(width: 16),
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      onPressed: _isSubmitting ? null : _onSkipPressed,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(
                          color: AppColors.textSecondary,
                          width: 1.5,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Skip for Now',
                        style: AppTypography.buttonLarge.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),

          const SizedBox(height: 16),

          // Settings reminder
          Text(
            'You can always add contacts later in Settings.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textTertiary,
            ),
            textAlign: TextAlign.center,
          ),

          const SizedBox(height: 8),

          // Back button
          TextButton(
            onPressed: _isSubmitting ? null : widget.onBack,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.textSecondary,
              minimumSize: const Size(48, 48),
            ),
            child: Text(
              'Back',
              style: AppTypography.buttonLarge.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
