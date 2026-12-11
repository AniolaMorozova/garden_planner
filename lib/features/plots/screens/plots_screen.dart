import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/router/app_routes.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/filter_chip_item.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/section_app_bar.dart';
import '../../../data/models/plot.dart';
import '../../garden/bloc/garden_bloc.dart';
import '../../garden/garden_actions.dart';
import '../../garden/widgets/garden_status_view.dart';
import '../widgets/plot_card.dart';

/// розділ «Ділянки» (FR-06): список з пошуком і фільтром за типом
class PlotsScreen extends StatefulWidget {
  const PlotsScreen({super.key});

  @override
  State<PlotsScreen> createState() => _PlotsScreenState();
}

class _PlotsScreenState extends State<PlotsScreen> {
  // ефемерний стан цього екрана: пошук і вибраний фільтр
  String _query = '';
  PlotType? _typeFilter; // null — усі типи

  /// фільтрація захардкоджених даних: пошук за назвою + тип
  List<Plot> _filter(List<Plot> plots) => plots
      .where((p) => _typeFilter == null || p.type == _typeFilter)
      .where((p) => p.name.toLowerCase().contains(_query.toLowerCase()))
      .toList()
    ..sort((a, b) => a.name.compareTo(b.name));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const SectionAppBar(title: 'Ділянки'),
      floatingActionButton: FloatingActionButton(
        heroTag: 'add_plot',
        tooltip: 'Нова ділянка',
        onPressed: () => Navigator.of(context).pushNamed(AppRoutes.plotForm),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.medium, AppSpacing.xs, AppSpacing.medium, AppSpacing.small),
            child: SearchField(
              hintText: 'Пошук ділянок',
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          // горизонтальний ряд фільтрів за типом
          SizedBox(
            height: 44,
            // SingleChildScrollView + Row: усі чипи створюються одразу,
            // тому при прокручуванні вбік жоден не зникає з дерева
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.medium),
              child: Row(children: [
                _chip('Усі', null),
                for (final type in PlotType.values) _chip(type.label, type),
              ]),
            ),
          ),
          Expanded(
            // BlocBuilder перебудовує список, коли змінюється стан GardenBloc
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

  Widget _chip(String label, PlotType? type) => FilterChipItem(
        label: label,
        selected: _typeFilter == type,
        onSelected: () => setState(() => _typeFilter = type),
      );

  Widget _buildList(BuildContext context, GardenState state) {
    final plots = _filter(state.plots);
    if (plots.isEmpty) {
      return const EmptyState(
        icon: Icons.grid_off_outlined,
        message: 'Ділянок не знайдено',
      );
    }
    // ListView.separated будує картки ліниво і додає відступ між ними
    return RefreshIndicator(
      onRefresh: () async =>
          context.read<GardenBloc>().add(GardenLoadRequested()),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.medium, AppSpacing.small, AppSpacing.medium, 96),
        itemCount: plots.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.normal),
        itemBuilder: (context, index) {
          final plot = plots[index];
          return PlotCard(
            plot: plot,
            plantsCount: state.plantsOf(plot.id).length,
            onTap: () => Navigator.of(context)
                .pushNamed(AppRoutes.plotDetails, arguments: plot.id),
            onEdit: () => Navigator.of(context)
                .pushNamed(AppRoutes.plotForm, arguments: plot),
            onDelete: () => GardenActions.deletePlot(context, plot),
          );
        },
      ),
    );
  }
}
