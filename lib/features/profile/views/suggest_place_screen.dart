import 'package:flutter/material.dart';
import 'package:vietnam_trekking_mobile/core/widgets/cards/image_load_card.dart';

import '../../../core/widgets/app_bar/app_top_bar_with_back.dart';
import '../../../core/widgets/buttons/btn_login_style.dart';
import '../../../core/widgets/inputs/login_input_field.dart';
import '../../journey/data/models/contribution_model.dart';
import '../view_models/suggest_place_viewmodel.dart';
import '../../../l10n/app_localizations.dart';

class SuggestPlaceScreen extends StatefulWidget {
  final ContributionModel? editingContribution;

  const SuggestPlaceScreen({super.key, this.editingContribution});

  @override
  State<SuggestPlaceScreen> createState() => _SuggestPlaceScreenState();
}

class _SuggestPlaceScreenState extends State<SuggestPlaceScreen> {
  late final SuggestPlaceViewModel _viewModel;

  @override
  void initState() {
    super.initState();
    _viewModel = SuggestPlaceViewModel(
      editingContribution: widget.editingContribution,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final isEditing = widget.editingContribution != null;
    final adminNote = widget.editingContribution?.adminNote?.trim();

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: Column(
          children: [
            AppTopBarWithBack(
              title: isEditing ? l10n.contributionRevisionDirection : l10n.proposePlace,
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _viewModel,
                builder: (context, _) {
                  return SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (isEditing && adminNote != null && adminNote.isNotEmpty) ...[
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
                        if (_viewModel.error != null)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: Text(
                              _viewModel.error!,
                              style: TextStyle(
                                color: colorScheme.error,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        if (_viewModel.provinces.isEmpty)
                          TextButton(
                            onPressed: _viewModel.loadProvinces,
                            child: Text(l10n.loadProvinces),
                          ),
                        EditTextAuthCustom(
                          label: l10n.placeName,
                          hintText: l10n.enterPlaceName,
                          controller: _viewModel.placeNameController,
                        ),
                        const SizedBox(height: 16),
                        _buildDropdownField(
                          label: l10n.provinceCity,
                          value: _viewModel.selectedProvince,
                          items: _viewModel.provinces,
                          onChanged: _viewModel.setProvince,
                          colorScheme: colorScheme,
                        ),
                        const SizedBox(height: 16),
                        EditTextAuthCustom(
                          label: l10n.gpsCoordinates,
                          controller: _viewModel.gpsController,
                          labelTrailing: InkWell(
                            onTap: () => _viewModel.getCurrentLocation(),
                            borderRadius: BorderRadius.circular(12),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 2,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.location_on,
                                    size: 14,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    l10n.getCurrentLocation,
                                    style: TextStyle(
                                      color: colorScheme.primary,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: EditTextAuthCustom(
                                label: l10n.elevation,
                                controller: _viewModel.altitudeController,
                                keyboardType: TextInputType.number,
                              ),
                            ),
                            const SizedBox(width: 12),
                            //Difficulty
                            Expanded(
                              child: _buildDropdownField(
                                label: l10n.difficulty,
                                value: _viewModel.selectedDifficulty,
                                items: _viewModel.difficulties,
                                onChanged: _viewModel.setDifficulty,
                                colorScheme: colorScheme,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        EditTextAuthCustom(
                          label: l10n.placeDescription,
                          hintText: l10n.enterPlaceDescription,
                          controller: _viewModel.descriptionController,
                          maxLines: 4,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.addImages,
                          style: TextStyle(
                            color: colorScheme.onSurface,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 72,
                          child: Row(
                            children: [
                              InkWell(
                                onTap: () => _viewModel.pickMultiImages(),
                                borderRadius: BorderRadius.circular(12),
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    color: colorScheme.surfaceContainerHighest,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: colorScheme.onSurfaceVariant
                                          .withValues(alpha: 0.25),
                                    ),
                                  ),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.camera_alt_outlined,
                                        size: 24,
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        l10n.addPhoto,
                                        style: TextStyle(
                                          color: colorScheme.onSurfaceVariant,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: ListView.builder(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _viewModel.existingImageUrls.length +_viewModel.selectedImages.length,
                                  itemBuilder: (context, index) {
                                    final existingCount =_viewModel.existingImageUrls.length;
                                    if (index < existingCount) {
                                      return Padding(
                                        padding: const EdgeInsets.only(right: 10),
                                        child: _buildNetworkImageCard(
                                          _viewModel.existingImageUrls[index],
                                          () => _viewModel.removeExistingImage(index),
                                        ),
                                      );
                                    }
                                    final fileIndex = index - existingCount;
                                    return Padding(
                                      padding: const EdgeInsets.only(right: 10),
                                      child: ImageLoadCard(
                                        imageUrl:_viewModel.selectedImages[fileIndex],
                                        onTapRemove: () =>_viewModel.removeImage(fileIndex),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l10n.suggestionNotice,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant.withValues(
                              alpha: 0.7,
                            ),
                            fontSize: 12,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: SizedBox(
                width: double.infinity,
                child: ListenableBuilder(
                  listenable: _viewModel,
                  builder: (context, _) {
                    return BtnLoginPrimary(
                      text: l10n.submitPropose,
                      isLoading: _viewModel.isLoading,
                      onPressed: () async {
                        final success = await _viewModel.submit();
                        if (success && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(l10n.suggestPlaceSuccess),
                              backgroundColor: Colors.green,
                            ),
                          );
                          Navigator.pop(context, true);
                        }
                      },
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkImageCard(String url, VoidCallback onRemove) {
    return SizedBox(
      width: 72,
      height: 72,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(
              url,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(
                color: Colors.grey.shade300,
                child: const Icon(Icons.broken_image_outlined, size: 22),
              ),
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: onRemove,
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required ColorScheme colorScheme,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            color: colorScheme.onSurface,
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 48,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: colorScheme.onSurfaceVariant.withValues(alpha: 0.15),
              width: 1,
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
              value: value,
              isExpanded: true,
              dropdownColor: colorScheme.surfaceContainerHighest,
              icon: Icon(
                Icons.keyboard_arrow_down,
                color: colorScheme.onSurfaceVariant,
              ),
              style: TextStyle(color: colorScheme.onSurface, fontSize: 14),
              items: items.map((item) {
                return DropdownMenuItem<String>(value: item, child: Text(item));
              }).toList(),
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }
}
