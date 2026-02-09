import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/notification_tier.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';
import 'package:moodvoice_flutter/features/trusted_circle/presentation/widgets/notification_tier_selector.dart';

/// Bottom sheet for adding or editing a trusted contact (Story 1.6, Task 4)
/// Per AC #2, #3: Manual entry or import from contacts
/// Per AC #4: Configure notification tier
class AddContactBottomSheet extends StatefulWidget {
  const AddContactBottomSheet({
    this.existingContact,
    this.existingContacts = const [],
    this.onPickFromContacts,
    super.key,
  });

  /// If provided, editing existing contact instead of adding new
  final TrustedContact? existingContact;

  /// Existing contacts for duplicate phone validation
  final List<TrustedContact> existingContacts;

  /// Callback to pick from device contacts (null if not available)
  final Future<({String name, String phone})?> Function()? onPickFromContacts;

  @override
  State<AddContactBottomSheet> createState() => _AddContactBottomSheetState();
}

class _AddContactBottomSheetState extends State<AddContactBottomSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late String _selectedRelationship;
  late NotificationTier _selectedTier;

  bool get _isEditing => widget.existingContact != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(
      text: widget.existingContact?.name ?? '',
    );
    _phoneController = TextEditingController(
      text: widget.existingContact?.phoneNumber ?? '',
    );
    _selectedRelationship =
        widget.existingContact?.relationship ?? ContactRelationship.family;
    _selectedTier =
        widget.existingContact?.notificationTier ?? NotificationTier.tier2ImOkayFirst;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _onSave() {
    if (!_formKey.currentState!.validate()) return;

    final contact = _isEditing
        ? widget.existingContact!.copyWith(
            name: _nameController.text.trim(),
            phoneNumber: _phoneController.text.trim(),
            relationship: _selectedRelationship,
            notificationTier: _selectedTier,
          )
        : TrustedContact.create(
            name: _nameController.text.trim(),
            phoneNumber: _phoneController.text.trim(),
            relationship: _selectedRelationship,
            notificationTier: _selectedTier,
          );

    Navigator.of(context).pop(contact);
  }

  Future<void> _onPickFromContacts() async {
    if (widget.onPickFromContacts == null) return;

    final picked = await widget.onPickFromContacts!();
    if (picked != null) {
      setState(() {
        _nameController.text = picked.name;
        _phoneController.text = picked.phone;
      });
    }
  }

  String? _validatePhoneNumber(String? value) {
    final baseValidation = TrustedContactValidation.validatePhoneNumber(value);
    if (baseValidation != null) return baseValidation;

    // Check for duplicates (excluding current contact if editing)
    if (TrustedContactValidation.isDuplicatePhoneNumber(
      value!,
      widget.existingContacts,
      excludeId: widget.existingContact?.id,
    )) {
      return 'This phone number is already added';
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.9,
      ),
      decoration: const BoxDecoration(
        color: AppColors.backgroundElevated,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.textTertiary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          // Header
          Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      _isEditing ? 'Edit Contact' : 'Add a Contact',
                      style: AppTypography.titleLarge.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                  color: AppColors.textSecondary,
                  tooltip: 'Cancel',
                ),
              ],
            ),
          ),
          // Content
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Pick from contacts button (if available and not editing)
                    if (widget.onPickFromContacts != null && !_isEditing) ...[
                      OutlinedButton.icon(
                        onPressed: _onPickFromContacts,
                        icon: const Icon(Icons.contacts),
                        label: const Text('Choose from Contacts'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: const BorderSide(color: AppColors.primary),
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        children: [
                          const Expanded(child: Divider(color: AppColors.border)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              'or enter manually',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textTertiary,
                              ),
                            ),
                          ),
                          const Expanded(child: Divider(color: AppColors.border)),
                        ],
                      ),
                      const SizedBox(height: 20),
                    ],
                    // Name field
                    TextFormField(
                      controller: _nameController,
                      validator: TrustedContactValidation.validateName,
                      decoration: _inputDecoration('Name', 'Enter their name'),
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Phone field
                    TextFormField(
                      controller: _phoneController,
                      validator: _validatePhoneNumber,
                      decoration: _inputDecoration('Phone Number', '+1 555 123 4567'),
                      keyboardType: TextInputType.phone,
                      textInputAction: TextInputAction.done,
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Relationship dropdown
                    DropdownButtonFormField<String>(
                      value: _selectedRelationship,
                      onChanged: (value) {
                        if (value != null) {
                          setState(() => _selectedRelationship = value);
                        }
                      },
                      validator: TrustedContactValidation.validateRelationship,
                      decoration: _inputDecoration('Relationship', null),
                      dropdownColor: AppColors.surface,
                      style: AppTypography.bodyLarge.copyWith(
                        color: AppColors.textPrimary,
                      ),
                      items: ContactRelationship.all
                          .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                          .toList(),
                    ),
                    const SizedBox(height: 24),
                    // Notification tier selector
                    NotificationTierSelector(
                      selectedTier: _selectedTier,
                      onTierChanged: (tier) {
                        setState(() => _selectedTier = tier);
                      },
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
          // Bottom buttons
          Container(
            padding: const EdgeInsets.all(20),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textSecondary,
                        side: const BorderSide(color: AppColors.border),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Cancel',
                        style: AppTypography.buttonLarge.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: SizedBox(
                    height: 56,
                    child: ElevatedButton(
                      onPressed: _onSave,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.textPrimary,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        _isEditing ? 'Save Changes' : 'Add Contact',
                        style: AppTypography.buttonLarge.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Safe area bottom padding
          SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, String? hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: AppTypography.bodyMedium.copyWith(
        color: AppColors.textSecondary,
      ),
      hintStyle: AppTypography.bodyMedium.copyWith(
        color: AppColors.textTertiary,
      ),
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
    );
  }
}

/// Show the add contact bottom sheet
/// Returns the created/edited TrustedContact, or null if cancelled
Future<TrustedContact?> showAddContactBottomSheet({
  required BuildContext context,
  TrustedContact? existingContact,
  List<TrustedContact> existingContacts = const [],
  Future<({String name, String phone})?> Function()? onPickFromContacts,
}) {
  return showModalBottomSheet<TrustedContact>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => AddContactBottomSheet(
      existingContact: existingContact,
      existingContacts: existingContacts,
      onPickFromContacts: onPickFromContacts,
    ),
  );
}
