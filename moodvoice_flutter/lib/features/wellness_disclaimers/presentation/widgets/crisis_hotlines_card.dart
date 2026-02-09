import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/domain/models/crisis_hotline.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/providers/wellness_disclaimers_providers.dart';
import 'package:url_launcher/url_launcher.dart';

/// Expandable card showing crisis resources (Story 1.7, Task 4)
/// Per AC #4: Crisis hotline numbers visible (1 tap away via expandable section)
/// Per Crisis Resources Design: Always accessible, phone numbers tappable for immediate action
class CrisisHotlinesCard extends ConsumerStatefulWidget {
  const CrisisHotlinesCard({
    super.key,
    this.initiallyExpanded = false,
  });

  /// Whether the card starts expanded
  final bool initiallyExpanded;

  @override
  ConsumerState<CrisisHotlinesCard> createState() => _CrisisHotlinesCardState();
}

class _CrisisHotlinesCardState extends ConsumerState<CrisisHotlinesCard> {
  late bool _isExpanded;

  @override
  void initState() {
    super.initState();
    _isExpanded = widget.initiallyExpanded;
  }

  void _toggleExpanded() {
    setState(() {
      _isExpanded = !_isExpanded;
    });
  }

  Future<void> _launchHotline(CrisisHotline hotline) async {
    final uri = hotline.phoneUri;
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      // Handle launch failure gracefully
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Could not open ${hotline.isTextLine ? "SMS" : "phone"} app. '
              'Please dial ${hotline.phoneNumber} manually.',
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hotlines = ref.watch(crisisHotlinesProvider);

    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Header (always visible, tappable to toggle)
          InkWell(
            onTap: _toggleExpanded,
            child: Semantics(
              button: true,
              label: 'Crisis Resources. ${_isExpanded ? "Collapse" : "Expand"}',
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(
                      Icons.emergency,
                      color: AppColors.warning,
                      size: 24,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Crisis Resources',
                        style:
                            Theme.of(context).textTheme.titleMedium?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                      ),
                    ),
                    Icon(
                      _isExpanded ? Icons.expand_less : Icons.expand_more,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Expandable content - only render when expanded
          if (_isExpanded) _buildHotlinesList(hotlines),
        ],
      ),
    );
  }

  Widget _buildHotlinesList(List<CrisisHotline> hotlines) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Divider(color: AppColors.divider, height: 1),
          const SizedBox(height: 12),
          ...hotlines.map(_buildHotlineItem),
        ],
      ),
    );
  }

  Widget _buildHotlineItem(CrisisHotline hotline) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: InkWell(
        onTap: () => _launchHotline(hotline),
        borderRadius: BorderRadius.circular(8),
        child: Semantics(
          button: true,
          label: '${hotline.name}. ${hotline.isTextLine ? "Text" : "Call"} '
              '${hotline.phoneNumber}. ${hotline.description}',
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                // Phone/SMS icon
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    hotline.isTextLine ? Icons.sms : Icons.phone,
                    color: AppColors.primary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),

                // Hotline info
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        hotline.name,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        hotline.description,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textSecondary,
                            ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),

                // Phone number
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.primary,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    hotline.phoneNumber,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
