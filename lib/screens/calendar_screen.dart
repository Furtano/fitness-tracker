import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../database/database_helper.dart';
import '../l10n/app_localizations.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  final _db = DatabaseHelper();
  Set<DateTime> _trainingDays = {};
  late DateTime _currentMonth;

  @override
  void initState() {
    super.initState();
    _currentMonth = DateTime(DateTime.now().year, DateTime.now().month);
    _loadTrainingDays();
  }

  Future<void> _loadTrainingDays() async {
    final days = await _db.getTrainingDays();
    setState(() => _trainingDays = days);
  }

  void _previousMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _currentMonth = DateTime(_currentMonth.year, _currentMonth.month + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final monthName = DateFormat(
      'MMMM yyyy',
      strings.dateLocale,
    ).format(_currentMonth);
    final today = DateTime.now();
    final todayNorm = DateTime(today.year, today.month, today.day);

    final firstDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month,
      1,
    );
    final lastDayOfMonth = DateTime(
      _currentMonth.year,
      _currentMonth.month + 1,
      0,
    );
    final startWeekday = firstDayOfMonth.weekday; // 1=Mon

    final daysInMonth = lastDayOfMonth.day;
    final totalCells = ((startWeekday - 1) + daysInMonth);
    final rows = (totalCells / 7).ceil();

    final trainedCount =
        _trainingDays
            .where(
              (d) =>
                  d.month == _currentMonth.month &&
                  d.year == _currentMonth.year,
            )
            .length;

    return Scaffold(
      appBar: AppBar(
        title: Text(strings.trainingCalendar),
        actions: const [
          ThemeModeMenuButton(),
          ThemeMenuButton(),
          LanguageMenuButton(),
        ],
      ),
      body: Column(
        children: [
          // Month navigation
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left),
                  onPressed: _previousMonth,
                ),
                Text(
                  monthName[0].toUpperCase() + monthName.substring(1),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right),
                  onPressed: _nextMonth,
                ),
              ],
            ),
          ),
          // Weekday headers
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children:
                  strings.weekdays
                      .map(
                        (d) => Expanded(
                          child: Center(
                            child: Text(
                              d,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      )
                      .toList(),
            ),
          ),
          const SizedBox(height: 4),
          // Calendar grid
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              children: List.generate(rows, (row) {
                return Row(
                  children: List.generate(7, (col) {
                    final cellIndex = row * 7 + col;
                    final dayNum = cellIndex - (startWeekday - 1) + 1;

                    if (dayNum < 1 || dayNum > daysInMonth) {
                      return const Expanded(child: SizedBox(height: 48));
                    }

                    final date = DateTime(
                      _currentMonth.year,
                      _currentMonth.month,
                      dayNum,
                    );
                    final isTrained = _trainingDays.contains(date);
                    final isToday = date == todayNorm;

                    return Expanded(
                      child: Container(
                        height: 48,
                        margin: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color:
                              isTrained
                                  ? colorScheme.primary
                                  : isToday
                                  ? colorScheme.primaryContainer
                                  : null,
                          borderRadius: BorderRadius.circular(8),
                          border:
                              isToday && !isTrained
                                  ? Border.all(
                                    color: colorScheme.primary,
                                    width: 2,
                                  )
                                  : null,
                        ),
                        child: Center(
                          child: Text(
                            '$dayNum',
                            style: TextStyle(
                              color:
                                  isTrained
                                      ? colorScheme.onPrimary
                                      : isToday
                                      ? colorScheme.primary
                                      : null,
                              fontWeight:
                                  isTrained || isToday ? FontWeight.bold : null,
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
                );
              }),
            ),
          ),
          const SizedBox(height: 16),
          // Summary
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.fitness_center, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    Text(
                      strings.trainingDaysThisMonth(trainedCount),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
