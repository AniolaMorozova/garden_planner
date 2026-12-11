import 'package:flutter_test/flutter_test.dart';
import 'package:garden_planner/data/models/plot.dart';
import 'package:garden_planner/data/repositories/mock_garden_repository.dart';
import 'package:garden_planner/features/auth/bloc/auth_form_bloc.dart';
import 'package:garden_planner/features/garden/bloc/garden_bloc.dart';

import 'fake_auth_repository.dart';

/// модульні тести BLoC: перевіряємо послідовність станів без інтерфейсу
void main() {
  group('GardenBloc', () {
    late GardenBloc bloc;

    setUp(() => bloc = GardenBloc(MockGardenRepository(delay: Duration.zero)));
    tearDown(() => bloc.close());

    test('завантаження: loading -> ready з даними', () async {
      final states = <GardenStatus>[];
      final sub = bloc.stream.listen((s) => states.add(s.status));

      bloc.add(GardenLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      // спочатку loading, коли прийдуть усі три колекції — ready
      expect(states.first, GardenStatus.loading);
      expect(states.last, GardenStatus.ready);
      expect(bloc.state.plots, isNotEmpty);
      await sub.cancel();
    });

    test('створення і видалення ділянки', () async {
      bloc.add(GardenLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      final before = bloc.state.plots.length;

      bloc.add(PlotSaved(const Plot(
        id: 'new',
        name: 'Нова грядка',
        area: 5,
        type: PlotType.garden,
        lighting: Lighting.sun,
      )));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.plots.length, before + 1);

      bloc.add(PlotDeleted('new'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.plots.length, before);
    });

    test('видалення ділянки видаляє її рослини', () async {
      bloc.add(GardenLoadRequested());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(bloc.state.plantsOf('p1'), isNotEmpty);

      bloc.add(PlotDeleted('p1'));
      await Future<void>.delayed(const Duration(milliseconds: 20));
      expect(bloc.state.plantsOf('p1'), isEmpty);
    });
  });

  group('AuthFormBloc', () {
    test('неправильний пароль: loading -> failure', () async {
      final bloc = AuthFormBloc(FakeAuthRepository());
      final states = <AuthFormState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(LoginSubmitted('anna@example.com', 'wrong'));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(states.first, isA<AuthFormLoading>());
      expect(states.last, isA<AuthFormFailure>());
      await sub.cancel();
      await bloc.close();
    });

    test('правильні дані: loading -> success', () async {
      final bloc = AuthFormBloc(FakeAuthRepository());
      final states = <AuthFormState>[];
      final sub = bloc.stream.listen(states.add);

      bloc.add(LoginSubmitted('anna@example.com', 'garden123'));
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(states.last, isA<AuthFormSuccess>());
      await sub.cancel();
      await bloc.close();
    });
  });
}
