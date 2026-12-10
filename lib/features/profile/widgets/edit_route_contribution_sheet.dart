import 'package:flutter/material.dart';

import '../../../core/network/api_error_handler.dart';
import '../../../core/widgets/buttons/btn_login_style.dart';
import '../../../core/widgets/inputs/login_input_field.dart';
import '../../../core/widgets/sheet/app_draggable_sheet.dart';
import '../../../l10n/app_localizations.dart';
import '../../journey/data/models/contribution_model.dart';
import '../../journey/data/repositories/journey_repository.dart';

class EditRouteContributionSheet extends StatefulWidget {
  final ContributionModel contribution;
  final JourneyRepository? repository;

  const EditRouteContributionSheet({
    super.key,
    required this.contribution,
    this.repository,
  });

  static Future<bool?> show(
    BuildContext context, {
    required ContributionModel contribution,
    JourneyRepository? repository,
  }) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EditRouteContributionSheet(
        contribution: contribution,
        repository: repository,
      ),
    );
  }

  @override
  State<EditRouteContributionSheet> createState() =>
      _EditRouteContributionSheetState();
}

class _EditRouteContributionSheetState extends State<EditRouteContributionSheet> {
  late final JourneyRepository _repository;
  late final TextEditingController _nameCtrl;
  late final TextEditingController _descCtrl;
  late final TextEditingController _notesCtrl;

  bool _isLoading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? JourneyRepository();
    _nameCtrl = TextEditingController(text: widget.contribution.proposedName ?? '');
    _descCtrl = TextEditingController(text: widget.contribution.description ?? '');
    _notesCtrl = TextEditingController(text: widget.contribution.notes ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    final name = _nameCtrl.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Tên đóng góp cần tối thiểu 2 ký tự.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      await _repository.resubmitContribution(
        widget.contribution.contributionId,
        {
          'proposedName': name,
          'description': _descCtrl.text.trim(),
          'notes': _notesCtrl.text.trim(),
        },
      );
      if (mounted) {
        Navigator.pop(context, true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = ApiErrorHandler.handle(e));
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final adminNote = widget.contribution.adminNote?.trim();
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: AppDraggableSheet(
        title: l10n.contributionRevisionDirection,
        initialChildSize: 0.5,
        minChildSize: 0.3,
        maxChildSize: 0.9,
        contentBuilder: (context, scrollController) {
          return Column(
            children: [
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  children: [
                    if (adminNote != null && adminNote.isNotEmpty) ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: colorScheme.primary.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.reviews_outlined,
                              size: 18,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                adminNote,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontStyle: FontStyle.italic,
                                  color: colorScheme.onSurface,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    if (_error != null) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          _error!,
                          style: TextStyle(
                            color: colorScheme.error,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                    EditTextAuthCustom(
                      label: l10n.contributionTypeRoute,
                      hintText: l10n.enterPlaceName,
                      controller: _nameCtrl,
                    ),
                    const SizedBox(height: 16),
                    EditTextAuthCustom(
                      label: l10n.placeDescription,
                      hintText: l10n.enterPlaceDescription,
                      controller: _descCtrl,
                      maxLines: 4,
                    ),
                    const SizedBox(height: 16),
                    EditTextAuthCustom(
                      label: 'Ghi chú đường đi',
                      hintText: 'Nhập lưu ý, cảnh báo hoặc mô tả cập nhật theo yêu cầu Admin...',
                      controller: _notesCtrl,
                      maxLines: 3,
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: BtnLoginPrimary(
                    text: l10n.submitPropose,
                    isLoading: _isLoading,
                    onPressed: _submit,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
