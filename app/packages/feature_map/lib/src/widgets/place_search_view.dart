import 'package:core_ui/core_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../models/trip_place.dart';
import '../providers/place_search_provider.dart';

/// Debounced place search field with results list.
/// Must be placed where it receives a bounded height (e.g. inside `Expanded`).
class PlaceSearchView extends ConsumerStatefulWidget {
  const PlaceSearchView({
    super.key,
    required this.onSelected,
    this.autofocus = true,
  });

  final ValueChanged<TripPlace> onSelected;
  final bool autofocus;

  @override
  ConsumerState<PlaceSearchView> createState() => _PlaceSearchViewState();
}

class _PlaceSearchViewState extends ConsumerState<PlaceSearchView> {
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(placeSearchProvider);
    final notifier = ref.read(placeSearchProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
          child: TextField(
            controller: _textController,
            autofocus: widget.autofocus,
            style: NavTypography.bodyMedium,
            textInputAction: TextInputAction.search,
            onChanged: notifier.search,
            decoration: InputDecoration(
              hintText: 'Search town, landmark or address',
              hintStyle: NavTypography.bodyMedium.copyWith(color: NavColors.sepiaInkFaint),
              prefixIcon: const Icon(Icons.search, color: NavColors.sepiaInk),
              suffixIcon: state.query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear',
                      onPressed: () {
                        _textController.clear();
                        notifier.clear();
                      },
                      icon: const Icon(Icons.close, color: NavColors.sepiaInkSoft, size: 20),
                    ),
              filled: true,
              fillColor: NavColors.parchment.withValues(alpha: 0.8),
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: NavColors.inkLineStrong, width: 1.3),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: NavColors.sepiaInk, width: 1.8),
              ),
            ),
          ),
        ),
        if (state.loading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: ClipRRect(
              borderRadius: BorderRadius.all(Radius.circular(3)),
              child: LinearProgressIndicator(
                minHeight: 3,
                color: NavColors.rust,
                backgroundColor: NavColors.inkLine,
              ),
            ),
          ),
        Expanded(child: _buildResults(state)),
      ],
    );
  }

  Widget _buildResults(PlaceSearchState state) {
    if (state.error != null) {
      return _SearchMessage(icon: Icons.cloud_off_outlined, text: state.error!);
    }
    if (state.query.trim().length < 2) {
      return const _SearchMessage(
        icon: Icons.travel_explore,
        text: 'Type at least two characters to search.',
      );
    }
    if (state.results.isEmpty && !state.loading) {
      return const _SearchMessage(
        icon: Icons.search_off,
        text: 'No places found. Try a nearby town or landmark.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 22),
      itemCount: state.results.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final place = state.results[index];
        return FadeSlideIn(
          delay: Duration(milliseconds: 35 * (index.clamp(0, 6))),
          child: Material(
            color: NavColors.parchment.withValues(alpha: 0.72),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: const BorderSide(color: NavColors.inkLineStrong, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.fromLTRB(12, 4, 8, 4),
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: NavColors.rust.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.place_outlined, color: NavColors.rust, size: 21),
              ),
              title: Text(
                place.name,
                style: NavTypography.bodyLarge,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: place.address == null
                  ? null
                  : Text(
                      place.address!,
                      style: NavTypography.caption,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
              trailing: const Icon(Icons.chevron_right, color: NavColors.sepiaInkSoft),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              onTap: () => widget.onSelected(place),
            ),
          ),
        );
      },
    );
  }
}

class _SearchMessage extends StatelessWidget {
  const _SearchMessage({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: NavColors.sepiaInk.withValues(alpha: 0.06),
              ),
              child: Icon(icon, size: 30, color: NavColors.sepiaInkFaint),
            ),
            const SizedBox(height: 12),
            Text(text, textAlign: TextAlign.center, style: NavTypography.bodySmall),
          ],
        ),
      ),
    );
  }
}
