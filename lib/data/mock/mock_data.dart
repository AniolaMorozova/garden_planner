import '../models/garden_task.dart';
import '../models/plant.dart';
import '../models/plot.dart';

/// захардкоджені дані саду (до підключення Cloud Firestore)
/// дати робіт рахуються від сьогодні, щоб у календарі завжди були дані
abstract final class MockData {
  static const List<Plot> plots = [
    Plot(id: 'p1', name: 'Теплиця', area: 18, type: PlotType.greenhouse,
        lighting: Lighting.sun, notes: 'Полікарбонат, крапельний полив'),
    Plot(id: 'p2', name: 'Город', area: 120, type: PlotType.garden,
        lighting: Lighting.sun, notes: 'Грядки з овочами'),
    Plot(id: 'p3', name: 'Квітник', area: 12, type: PlotType.flowerbed,
        lighting: Lighting.partialShade, notes: 'Біля входу в будинок'),
    Plot(id: 'p4', name: 'Ділянка №2', area: 60, type: PlotType.orchard,
        lighting: Lighting.sun, notes: 'Ягідні кущі'),
    Plot(id: 'p5', name: 'Старий сад', area: 200, type: PlotType.orchard,
        lighting: Lighting.partialShade),
    Plot(id: 'p6', name: 'Газон за будинком', area: 80, type: PlotType.lawn,
        lighting: Lighting.shade),
  ];

  static final List<Plant> plants = [
    Plant(id: 'r1', plotId: 'p1', name: 'Томат «Бичаче серце»',
        status: PlantStatus.fruiting, plantedAt: _ago(70)),
    Plant(id: 'r2', plotId: 'p1', name: 'Огірок «Конкурент»',
        status: PlantStatus.blooming, plantedAt: _ago(45)),
    Plant(id: 'r3', plotId: 'p1', name: 'Перець солодкий',
        status: PlantStatus.planted, plantedAt: _ago(30)),
    Plant(id: 'r4', plotId: 'p2', name: 'Картопля «Лілея»',
        status: PlantStatus.planted, plantedAt: _ago(60)),
    Plant(id: 'r5', plotId: 'p2', name: 'Морква «Нантська»',
        status: PlantStatus.planted, plantedAt: _ago(40)),
    Plant(id: 'r6', plotId: 'p2', name: 'Цибуля ріпчаста',
        status: PlantStatus.finished, plantedAt: _ago(120)),
    Plant(id: 'r7', plotId: 'p2', name: 'Часник озимий',
        status: PlantStatus.planned),
    Plant(id: 'r8', plotId: 'p3', name: 'Троянда «Глорія Дей»',
        status: PlantStatus.blooming, plantedAt: _ago(400)),
    Plant(id: 'r9', plotId: 'p3', name: 'Півонія',
        status: PlantStatus.planted, plantedAt: _ago(300)),
    Plant(id: 'r10', plotId: 'p3', name: 'Тюльпани',
        status: PlantStatus.planned),
    Plant(id: 'r11', plotId: 'p4', name: 'Малина ремонтантна',
        status: PlantStatus.fruiting, plantedAt: _ago(500)),
    Plant(id: 'r12', plotId: 'p4', name: 'Смородина чорна',
        status: PlantStatus.planted, plantedAt: _ago(600)),
    Plant(id: 'r13', plotId: 'p4', name: 'Аґрус',
        status: PlantStatus.planted, plantedAt: _ago(650)),
    Plant(id: 'r14', plotId: 'p5', name: 'Яблуня «Голден»',
        status: PlantStatus.fruiting, plantedAt: _ago(2000)),
    Plant(id: 'r15', plotId: 'p5', name: 'Груша «Конференція»',
        status: PlantStatus.planted, plantedAt: _ago(1500)),
    Plant(id: 'r16', plotId: 'p5', name: 'Слива «Угорка»',
        status: PlantStatus.blooming, plantedAt: _ago(1800)),
    Plant(id: 'r17', plotId: 'p5', name: 'Вишня «Шпанка»',
        status: PlantStatus.planted, plantedAt: _ago(1200)),
    Plant(id: 'r18', plotId: 'p6', name: 'Газонна трава',
        status: PlantStatus.planted, plantedAt: _ago(900)),
  ];

  static final List<GardenTask> tasks = [
    // сьогодні
    GardenTask(id: 't1', title: 'Полив томатів', type: TaskType.watering,
        plotId: 'p1', plantId: 'r1', dateTime: _at(0, 7, 0), isDone: true,
        repeat: RepeatRule.daily),
    GardenTask(id: 't2', title: 'Підживлення троянд', type: TaskType.feeding,
        plotId: 'p3', plantId: 'r8', dateTime: _at(0, 10, 0),
        reminderMinutes: 30),
    GardenTask(id: 't3', title: 'Обрізання малини', type: TaskType.pruning,
        plotId: 'p4', plantId: 'r11', dateTime: _at(0, 14, 0)),
    GardenTask(id: 't4', title: 'Прополювання грядок', type: TaskType.other,
        plotId: 'p2', dateTime: _at(0, 17, 30)),
    // інші дні
    GardenTask(id: 't5', title: 'Збір огірків', type: TaskType.harvesting,
        plotId: 'p1', plantId: 'r2', dateTime: _at(1, 9, 0)),
    GardenTask(id: 't6', title: 'Полив газону', type: TaskType.watering,
        plotId: 'p6', dateTime: _at(2, 19, 0), repeat: RepeatRule.weekly),
    GardenTask(id: 't7', title: 'Посадка часнику', type: TaskType.planting,
        plotId: 'p2', plantId: 'r7', dateTime: _at(3, 11, 0),
        reminderMinutes: 60),
    GardenTask(id: 't8', title: 'Підживлення яблуні', type: TaskType.feeding,
        plotId: 'p5', plantId: 'r14', dateTime: _at(5, 8, 30),
        repeat: RepeatRule.monthly),
    GardenTask(id: 't9', title: 'Збір яблук', type: TaskType.harvesting,
        plotId: 'p5', plantId: 'r14', dateTime: _at(7, 10, 0)),
    GardenTask(id: 't10', title: 'Обрізання смородини', type: TaskType.pruning,
        plotId: 'p4', plantId: 'r12', dateTime: _at(9, 15, 0)),
    GardenTask(id: 't11', title: 'Посадка тюльпанів', type: TaskType.planting,
        plotId: 'p3', plantId: 'r10', dateTime: _at(12, 12, 0)),
    GardenTask(id: 't12', title: 'Полив перцю', type: TaskType.watering,
        plotId: 'p1', plantId: 'r3', dateTime: _at(-1, 7, 30), isDone: true),
    GardenTask(id: 't13', title: 'Збір картоплі', type: TaskType.harvesting,
        plotId: 'p2', plantId: 'r4', dateTime: _at(-3, 9, 0), isDone: true),
    GardenTask(id: 't14', title: 'Обрізання груші', type: TaskType.pruning,
        plotId: 'p5', plantId: 'r15', dateTime: _at(-6, 16, 0), isDone: true),
  ];

  /// дата «n днів тому»
  static DateTime _ago(int days) =>
      DateTime.now().subtract(Duration(days: days));

  /// сьогодні + dayOffset днів, о годині hour:minute
  static DateTime _at(int dayOffset, int hour, int minute) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day + dayOffset, hour, minute);
  }
}
