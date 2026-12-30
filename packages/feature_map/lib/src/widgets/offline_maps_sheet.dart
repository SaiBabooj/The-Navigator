import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../format.dart';
import '../providers/map_providers.dart';
import '../providers/offline_regions_provider.dart';
import 'nav_snack.dart';
import 'parchment_sheet.dart';

class OfflineMapsSheet extends ConsumerStatefulWidget {
  const OfflineMapsSheet({super.key});

  @override
  ConsumerState<OfflineMapsSheet> createState() => _OfflineMapsSheetState();
}

class _OfflineMapsSheetState extends ConsumerState<OfflineMapsSheet> {
  final _nameController = TextEditingController();
  bool _starting = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _downloadVisibleArea() async {
    if (_starting) return;
    setState(() => _starting = true);
    try {
      final bounds = await ref.read(mapViewControllerProvider).visibleBounds();
      if (!mounted) return;
      if (bounds == null) {
        showNavSnack(
          context,
          'The map is still settling — try again in a moment.',
          error: true,
        );
        return;
      }
      await ref.read(offlineRegionsProvider.notifier).downloadRegion(
            name: _nameController.text,
            bounds: bounds,
          );
      _nameController.clear();
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(offlineRegionsProvider);
    final totalBytes = state.regions.fold<int>(0, (sum, r) => sum + r.sizeBytes);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const ParchmentSheetHeader(
          title: 'Offline maps',
          caption: 'Carry the map where the signal ends',
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
            children: [
              const Text(
                'Frame the area you want on screen, name it, then download it '
                'so it stays available without network.',
                style: NavTypography.bodySmall,
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameController,
                maxLength: 60,
                style: NavTypography.bodyMedium,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Area name',
                  labelStyle: NavTypography.caption,
                  hintText: 'e.g. Coorg weekend ride',
                  hintStyle: NavTypography.caption,
                  counterText: '',
                  filled: true,
                  fillColor: NavColors.parchment,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: const BorderSide(color: NavColors.sepiaInkSoft, width: 1.4),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(4),
                    borderSide: const BorderSide(color: NavColors.sepiaInk, width: 2),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              NavButton(
                label: 'Download this area',
                icon: Icons.download_for_offline_outlined,
                onPressed: _starting ? null : () => _downloadVisibleArea(),
              ),
              const SizedBox(height: 18),
              const EngravedDivider(width: double.infinity),
              const SizedBox(height: 14),
              if (state.error != null) ...[
                Text(
                  state.error!,
                  style: NavTypography.bodySmall.copyWith(color: NavColors.rust),
                ),
                const SizedBox(height: 12),
              ],
              if (state.loading)
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator(color: NavColors.rust)),
                )
              else if (state.regions.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'No offline areas yet. Download the view above before your next ride.',
                    style: NavTypography.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                )
              else ...[
                for (final region in state.regions)
                  _RegionTile(
                    key: ValueKey('${region.name}-${region.id}'),
                    region: region,
                    onDelete: () => _confirmDelete(region),
                  ),
                if (totalBytes > 0) ...[
                  const SizedBox(height: 2),
                  Text(
                    'STORED ON THIS DEVICE: ${formatBytes(totalBytes)}',
                    style: NavTypography.caption,
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(OfflineRegionEntry region) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: NavColors.parchmentLight,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(6),
          side: const BorderSide(color: NavColors.sepiaInk, width: 1.6),
        ),
        title: const Text('Delete area?', style: NavTypography.accentTitle),
        content: Text(
          '“${region.name}” and its stored map tiles will be removed from this device.',
          style: NavTypography.bodyMedium,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('KEEP'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: NavColors.rust),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await ref.read(offlineRegionsProvider.notifier).deleteRegion(region.id);
  }
}

class _RegionTile extends StatelessWidget {
  const _RegionTile({super.key, required this.region, required this.onDelete});

  final OfflineRegionEntry region;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final Widget status;
    if (region.failed) {
      status = Row(
        children: [
          const Icon(Icons.error_outline, size: 16, color: NavColors.rust),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              region.message ?? 'Download failed',
              style: NavTypography.caption.copyWith(color: NavColors.rust),
            ),
          ),
        ],
      );
    } else if (region.complete) {
      status = Row(
        children: [
          const Icon(Icons.check_circle_outline, size: 16, color: NavColors.forest),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              'Ready offline · ${formatBytes(region.sizeBytes)}',
              style: NavTypography.caption.copyWith(color: NavColors.forest),
            ),
          ),
        ],
      );
    } else {
      final percent = (region.progress * 100).clamp(0, 100).round();
      status = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(2),
            child: LinearProgressIndicator(
              value: region.progress,
              minHeight: 6,
              color: NavColors.rust,
              backgroundColor: NavColors.inkLine,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Downloading $percent% · ${formatBytes(region.sizeBytes)}',
            style: NavTypography.caption,
          ),
        ],
      );
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
      decoration: BoxDecoration(
        color: NavColors.parchment,
        border: Border.all(color: NavColors.inkLineStrong, width: 1.2),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  region.name,
                  style: NavTypography.labelLarge,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Padding(padding: const EdgeInsets.only(right: 10), child: status),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Delete area',
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, color: NavColors.rust),
          ),
        ],
      ),
    );
  }
}
