import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/filter_chip_item.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/section_app_bar.dart';
import '../../../data/models/plant.dart';
import '../../garden/bloc/garden_bloc.dart';
import '../../garden/garden_actions.dart';
import '../../garden/widgets/garden_status_view.dart';
import '../widgets/plant_card.dart';

/// як сортувати рослини
enum PlantSort {
  name('За назвою'),
  newest('Спочатку нові'),
  oldest('Спочатку старі');

  const PlantSort(this.label);
  final String label;
}

/// розділ «Рослини» (FR-07): список карток з пошуком, фільтром
/// за статусом і сортуванням
class PlantsScreen extends StatefulWidget {
  const PlantsScreen({super.key});

  @override
  State<PlantsScreen> createState() => _PlantsScreenState();
}

class _PlantsScreenState extends State<PlantsScreen> {
  String _query = '';
  PlantStatus? _statusFilter; // null — усі статуси
  PlantSort _sort = PlantSort.name;

  List<Plant> _filterAndSort(List<Plant> plants) {
    final result = plants
        .where((p) => _statusFilter == null || p.status == _statusFilter)
        .where((p) => p.name.toLowerCase().contains(_query.toLowerCase()))
        .toList();
    // рослини без дати посадки — в кінці
    final far = DateTime(1900);
    switch (_sort) {
      case PlantSort.name:
        result.sort((a, b) => a.name.compareTo(b.name));
      case PlantSort.newest:
        result.sort((a, b) => (b.plantedAt ?? far).compareTo(a.plantedAt ?? far));
      case PlantSort.oldest:
        final future = DateTime(3000);
        result.sort((a, b) =>
            (a.plantedAt ?? future).compareTo(b.plantedAt ?? future));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SectionAppBar(title: 'Рослини'),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_plant',
        tooltip: 'Нова рослина',
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.plantForm),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
                AppSpacing.medium, AppSpacing.xs, AppSpacing.small, AppSpacing.small),
            child: Row(
              children: [
                Expanded(
                  child: SearchField(
                    hintText: 'Пошук рослин',
                    onChanged: (value) => setState(() => _query = value),
                  ),
                ),
                // меню сортування
                PopupMenuButton<PlantSort>(
                  tooltip: 'Сортування',
                  icon: const Icon(Icons.sort),
                  initialValue: _sort,
                  onSelected: (value) => setState(() => _sort = value),
                  itemBuilder: (_) => [
                    for (final s in PlantSort.values)
                      PopupMenuItem(value: s, child: Text(s.label)),
                  ],
                ),
              ],
            ),
          ),
          // фільтр за статусом
          SizedBox(
            height: 44,
            // SingleChildScrollView + Row: усі чипи створюються одразу,
            // тому при прокручуванні вбік жоден не зникає з дерева
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
              child: Row(children: [
                _chip('Усі', null),
                for (final status in PlantStatus.values) _chip(status.label, status),
              ]),
            ),
          ),
          Expanded(
            child: BlocBuilder<GardenBloc, GardenState>(
              builder: (context, state) => GardenStatusView(
                state: state,
                childBuilder: () => _buildList(context, state),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _chip(String label, PlantStatus? status) => FilterChipItem(
        label: label,
        selected: _statusFilter == status,
        onSelected: () => setState(() => _statusFilter = status),
      );

  Widget _buildList(BuildContext context, GardenState state) {
    final plants = _filterAndSort(state.plants);
    if (plants.isEmpty) {
      return const EmptyState(
        icon: Icons.eco_outlined,
        message: 'Рослин не знайдено',
      );
    }
    // ListView.separated: список карток, як на макеті лаби 2
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.medium, AppSpacing.small, AppSpacing.medium, 96),
      itemCount: plants.length,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.normal),
      itemBuilder: (context, index) {
        final plant = plants[index];
        return PlantCard(
          plant: plant,
          plotName: state.plotName(plant.plotId),
          onTap: () => Navigator.of(context)
              .pushNamed(AppRoutes.plantForm, arguments: plant),
          onDelete: () => GardenActions.deletePlant(context, plant),
        );
      },
    );
  }
}
