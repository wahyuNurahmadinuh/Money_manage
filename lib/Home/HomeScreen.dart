import 'package:expense_tracker/CategoryManagementScreen.dart';
import 'package:expense_tracker/login.dart';
import 'package:expense_tracker/main.dart';
import 'package:expense_tracker/model/model.dart';
import 'package:expense_tracker/provider/provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key, required this.username, required this.password})
      : super(key: key);
  final String username;
  final String password;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  bool _isGroupByCategory = false;
  String _viewMode = 'weekly';
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      final context = navigatorKey.currentContext!;
      final categoryProvider =
      Provider.of<CategoryProvider>(context, listen: false);
      final expenseProvider =
      Provider.of<ExpenseProvider>(context, listen: false);

      categoryProvider.loadCategories();
      expenseProvider.loadExpenses(widget.username, widget.password);
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  DateTime get weekStart {
    final now = _selectedDate;
    return DateTime(now.year, now.month, now.day - now.weekday + 1);
  }

  DateTime get weekEnd {
    final now = _selectedDate;
    return DateTime(now.year, now.month, now.day - now.weekday + 7, 23, 59, 59);
  }

  DateTime get monthStart {
    final now = _selectedDate;
    return DateTime(now.year, now.month, 1);
  }

  DateTime get monthEnd {
    final now = _selectedDate;
    return DateTime(now.year, now.month + 1, 0);
  }

  String _formatDate(DateTime date) {
    return DateFormat('dd MMM').format(date);
  }

  Widget _buildChart() {
    if (_viewMode == 'weekly') {
      return _buildWeeklyChart();
    } else if (_viewMode == 'monthly') {
      return _buildMonthlyChart();
    } else {
      return _buildCategoryChart();
    }
  }

  Widget _buildWeeklyChart() {
    return Consumer<ExpenseProvider>(
      builder: (context, expenseProvider, _) {
        return FutureBuilder<List<Map<String, dynamic>>>(
          future: expenseProvider.getWeeklyExpenses(
              weekStart, weekEnd, widget.username, widget.password),
          builder: (context, snapshot) {
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(child: Text('No data available for this week'));
            }

            final data = snapshot.data!;
            final spots = <FlSpot>[];
            final days = <String>[];

            final Map<String, double> dailyExpenses = {};
            for (int i = 0; i < 7; i++) {
              final day = weekStart.add(Duration(days: i));
              final dayStr = DateFormat('yyyy-MM-dd').format(day);
              dailyExpenses[dayStr] = 0;
              days.add(DateFormat('EEE').format(day));
            }

            for (var item in data) {
              final day = item['day']?.toString() ?? '';
              final amount = (item['totalAmount'] ?? 0).toDouble();
              dailyExpenses[day] = amount;
            }

            int index = 0;
            dailyExpenses.forEach((day, amount) {
              spots.add(FlSpot(index.toDouble(), amount));
              index++;
            });

            return Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                children: [
                  Text(
                    'Weekly Expenses: ${_formatDate(weekStart)} - ${_formatDate(weekEnd)}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    height: 200,
                    child: LineChart(
                      LineChartData(
                        minX: 0,
                        maxX: 6,
                        gridData: FlGridData(show: true),
                        titlesData: FlTitlesData(
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: true, reservedSize: 50),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              interval: 1,
                              getTitlesWidget: (value, meta) {
                                if (value.toInt() >= 0 && value.toInt() < days.length) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      days[value.toInt()],
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  );
                                } else {
                                  return const SizedBox();
                                }
                              },
                            ),
                          ),
                          rightTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          topTitles: AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                        ),
                        borderData: FlBorderData(show: true),
                        lineBarsData: [
                          LineChartBarData(
                            spots: spots,
                            isCurved: true,
                            color: Theme.of(context).primaryColor,
                            barWidth: 4,
                            isStrokeCapRound: true,
                            dotData: FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              color: Theme.of(context).primaryColor.withOpacity(0.4),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMonthlyChart() {
    final expenseProvider = Provider.of<ExpenseProvider>(
        navigatorKey.currentContext!,
        listen: false);

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: expenseProvider.getMonthlyExpenses(_selectedDate.year, widget.username, widget.password),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No data available for this year'));
        }

        final monthlyData = List<double>.filled(12, 0);
        for (var item in snapshot.data!) {
          final month = int.parse(item['month'] as String) - 1;
          final amount = item['totalAmount'] as double;
          monthlyData[month] = amount;
        }

        final List<BarChartGroupData> barGroups = [];
        for (int i = 0; i < 12; i++) {
          barGroups.add(
            BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: monthlyData[i],
                  color: Theme.of(context).primaryColor,
                  width: 16,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(4),
                  ),
                ),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Text(
                'Monthly Expenses for ${_selectedDate.year}',
                style:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 200,
                child: BarChart(
                  BarChartData(
                    alignment: BarChartAlignment.spaceAround,
                    maxY: monthlyData
                        .reduce((curr, next) => curr > next ? curr : next) *
                        1.2,
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles:
                        SideTitles(showTitles: true, reservedSize: 50),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          getTitlesWidget: (value, meta) {
                            final month = DateFormat('MMM')
                                .format(DateTime(2021, value.toInt() + 1));
                            return Padding(
                              padding: const EdgeInsets.only(top: 8.0),
                              child: Text(month,
                                  style: const TextStyle(fontSize: 10)),
                            );
                          },
                        ),
                      ),
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                    ),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      getDrawingHorizontalLine: (value) {
                        return FlLine(
                          color: Colors.grey.withOpacity(0.4),
                          strokeWidth: 1,
                          dashArray: [5, 4],
                        );
                      },
                    ),
                    borderData: FlBorderData(show: true),
                    barGroups: barGroups,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildCategoryChart() {
    final expenseProvider = Provider.of<ExpenseProvider>(
        navigatorKey.currentContext!,
        listen: false);

    return FutureBuilder<List<Map<String, dynamic>>>(
      future: expenseProvider.getExpensesByCategory(monthStart, monthEnd, widget.username, widget.password),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return const Center(child: Text('No data available for categories'));
        }

        final data = snapshot.data!;
        final List<PieChartSectionData> sections = [];
        double total = 0;

        for (var item in data) {
          final amount = item['totalAmount'] as double;
          total += amount;
        }

        for (var item in data) {
          final categoryId = item['id'] as int;
          final categoryName = item['name'] as String;
          final amount = item['totalAmount'] as double;
          final color = Color(item['color'] as int);

          final percentage = (amount / total * 100).toStringAsFixed(1);

          sections.add(
            PieChartSectionData(
              value: amount,
              title: '$percentage%',
              color: color,
              radius: 100,
              titlePositionPercentageOffset: 0.5,
              titleStyle: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Text(
                'Expenses by Category: ${DateFormat('MMMM yyyy').format(monthStart)}',
                style:
                const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 40),
              SizedBox(
                height: 220,
                child: PieChart(
                  PieChartData(
                    sections: sections,
                    centerSpaceRadius: 40,
                    sectionsSpace: 0,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Column(
                children: data.map((item) {
                  final categoryName = item['name'] as String;
                  final amount = item['totalAmount'] as double;
                  final color = Color(item['color'] as int);

                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4.0),
                    child: Row(
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(child: Text(categoryName)),
                        Text(
                          NumberFormat.currency(
                            locale: 'id_ID',
                            symbol: 'Rp',
                            decimalDigits: 0,
                          ).format(amount),
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Tracker'),
        toolbarHeight: 50,
        actions: [
          IconButton(
            icon: const Icon(Icons.color_lens),
            onPressed: () => _showThemeSelector(context),
          ),
          IconButton(
            icon: const Icon(Icons.category),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => const CategoryManagementScreen(),
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (context) => AlertDialog(
                  title: const Text('Logout'),
                  content: const Text('Are you sure you want to logout?'),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: TextButton.styleFrom(foregroundColor: Colors.red),
                      child: const Text('Logout'),
                    ),
                  ],
                ),
              );

              if (confirm == true) {
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove('username');
                await prefs.remove('password');

                Navigator.pushAndRemoveUntil(
                  context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                      (route) => false,
                );
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'weekly', label: Text('Weekly')),
                ButtonSegment(value: 'monthly', label: Text('Monthly')),
                ButtonSegment(value: 'category', label: Text('Category')),
              ],
              selected: <String>{_viewMode},
              onSelectionChanged: (Set<String> selection) {
                setState(() {
                  _viewMode = selection.first;
                });
              },
            ),
          ),

          _buildChart(),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text('Group by Category:'),
                  Switch(
                    value: _isGroupByCategory,
                    onChanged: (value) {
                      setState(() {
                        _isGroupByCategory = value;
                      });
                    },
                  ),
                  const SizedBox(width: 8),
                  if (_viewMode == 'weekly') ...[
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () {
                        setState(() {
                          _selectedDate =
                              _selectedDate.subtract(const Duration(days: 7));
                        });
                      },
                    ),
                    Text(
                      '${DateFormat('MMM d').format(weekStart)} - ${DateFormat('MMM d').format(weekEnd)}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () {
                        setState(() {
                          _selectedDate =
                              _selectedDate.add(const Duration(days: 7));
                        });
                      },
                    ),
                  ] else if (_viewMode == 'monthly') ...[
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () {
                        setState(() {
                          _selectedDate = DateTime(
                              _selectedDate.year - 1, _selectedDate.month, 1);
                        });
                      },
                    ),
                    Text(
                      _selectedDate.year.toString(),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () {
                        setState(() {
                          _selectedDate = DateTime(
                              _selectedDate.year + 1, _selectedDate.month, 1);
                        });
                      },
                    ),
                  ] else if (_viewMode == 'category') ...[
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () {
                        setState(() {
                          _selectedDate = DateTime(
                              _selectedDate.year, _selectedDate.month - 1, 1);
                        });
                      },
                    ),
                    Text(
                      DateFormat('MMMM yyyy').format(_selectedDate),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () {
                        setState(() {
                          _selectedDate = DateTime(
                              _selectedDate.year, _selectedDate.month + 1, 1);
                        });
                      },
                    ),
                  ],
                ],
              ),
            ),
          ),

          Expanded(
            child: Column(
              children: [
                TabBar(
                  controller: _tabController,
                  tabs: const [
                    Tab(text: 'Expenses'),
                    Tab(text: 'Statistics'),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      _buildExpensesTab(),
                      _buildStatisticsTab(),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          final isDarkText =
              themeProvider.currentTheme.name == 'Forest' ||
                  themeProvider.currentTheme.name == 'Berry' ||
                  themeProvider.currentTheme.name == 'Classic';

          return FloatingActionButton(
            onPressed: () => _showAddExpenseDialog(context),
            backgroundColor: themeProvider.accentColor,
            child: Icon(
              Icons.add,
              color: isDarkText ? Colors.white : Colors.black,
            ),
          );
        },
      ),

    );
  }

  Widget _buildExpensesTab() {
    final categoryProvider =
    Provider.of<CategoryProvider>(navigatorKey.currentContext!);
    final now = DateTime.now();

    return Consumer<ExpenseProvider>(
      builder: (context, expenseProvider, _) {
        final Map<String, List<Expense>> expensesByMonth = {};
        for (var expense in expenseProvider.expenses) {
          final key = "${expense.date.year}-${expense.date.month}";
          expensesByMonth.putIfAbsent(key, () => []).add(expense);
        }

        final currentKey = "${now.year}-${now.month}";
        final currentMonthExpenses = expensesByMonth[currentKey] ?? [];

        currentMonthExpenses.sort((a, b) => b.date.compareTo(a.date));

        return ListView(
          children: [
            ..._buildExpensesByDate(currentMonthExpenses, categoryProvider),

            ...expensesByMonth.entries
                .where((entry) => entry.key != currentKey)
                .map((entry) {
              final parsedDate = DateTime(
                int.parse(entry.key.split('-')[0]),
                int.parse(entry.key.split('-')[1]),
              );
              final monthName = DateFormat('MMMM yyyy').format(parsedDate);

              final expenses = entry.value;
              expenses.sort((a, b) => b.date.compareTo(a.date));

              return ExpansionTile(
                title: Text("Arsip $monthName"),
                children: _buildExpensesByDate(expenses, categoryProvider),
              );
            }),
          ],
        );
      },
    );
  }

  List<Widget> _buildExpensesByDate(
      List<Expense> expenses, CategoryProvider categoryProvider) {
    final Map<String, List<Expense>> groupedByDay = {};
    for (var e in expenses) {
      final dateKey = DateFormat('yyyy-MM-dd').format(e.date);
      groupedByDay.putIfAbsent(dateKey, () => []).add(e);
    }

    final widgets = <Widget>[];

    final sortedKeys = groupedByDay.keys.toList()
      ..sort((a, b) => b.compareTo(a));

    for (var dateKey in sortedKeys) {
      final date = DateFormat('yyyy-MM-dd').parse(dateKey);
      final label = DateFormat('dd MMM yyyy').format(date);

      widgets.add(
        LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth * 0.05;

            return Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Row(
                children: [
                  const Expanded(
                    child: Divider(
                      color: Colors.grey,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      label,
                      style: const TextStyle(
                        color: Colors.black26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Expanded(
                    child: Divider(
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      );

      for (var expense in groupedByDay[dateKey]!) {
        widgets.add(_buildExpenseItem(expense));
      }
    }
    return widgets;
  }


  Widget _buildExpenseItem(Expense expense) {
    final categoryProvider = Provider.of<CategoryProvider>(
        navigatorKey.currentContext!,
        listen: false);
    final category = categoryProvider.getCategoryById(expense.categoryId);

    return ListTile(
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: category?.color ?? Colors.grey,
          shape: BoxShape.circle,
        ),
        child: Center(
          child: Text(
            category?.name.substring(0, 1).toUpperCase() ?? '?',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
      title: Text(expense.title),
      subtitle: Text(DateFormat('dd MMM yyyy').format(expense.date)),
      trailing: Text(
        NumberFormat.currency(
          locale: 'id_ID',
          symbol: 'Rp',
          decimalDigits: 0,
        ).format(expense.amount),
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 16,
        ),
      ),
      onTap: () {
        final ctx = navigatorKey.currentContext!;
        _showEditExpenseDialog(ctx, expense);
      },
    );
  }

  Widget _buildStatisticsTab() {
    return Consumer2<ExpenseProvider, CategoryProvider>(
      builder: (context, expenseProvider, categoryProvider, _) {
        if (expenseProvider.expenses.isEmpty) {
          return const Center(child: Text('No expenses to display'));
        }

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: expenseProvider.expenses
                .groupBy((e) => "${e.date.year}-${e.date.month}")
                .entries
                .map((entry) {
              final monthKey = entry.key;
              final expenses = entry.value;

              final dateParts = monthKey.split('-');
              final year = int.parse(dateParts[0]);
              final month = int.parse(dateParts[1]);

              final label =
              DateFormat('MMMM yyyy').format(DateTime(year, month));

              final total = expenses.fold<double>(0, (sum, e) => sum + e.amount);

              final Map<int, double> categoryTotals = {};
              for (var e in expenses) {
                categoryTotals[e.categoryId] =
                    (categoryTotals[e.categoryId] ?? 0) + e.amount;
              }

              int? highestCategoryId;
              double highestAmount = 0;
              categoryTotals.forEach((catId, amt) {
                if (amt > highestAmount) {
                  highestAmount = amt;
                  highestCategoryId = catId;
                }
              });

              final daysInMonth = DateTime(year, month + 1, 0).day;
              final avgDaily = total / daysInMonth;

              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Card(
                  elevation: 3,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Summary - $label',
                          style: const TextStyle(
                              fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const Divider(),
                        const SizedBox(height: 8),
                        StatisticItem(
                          title: 'Total Expenses',
                          value: NumberFormat.currency(
                            locale: 'id_ID',
                            symbol: 'Rp',
                            decimalDigits: 0,
                          ).format(total),
                        ),
                        const SizedBox(height: 16),
                        StatisticItem(
                          title: 'Highest Spending Category',
                          value: highestCategoryId != null
                              ? categoryProvider
                              .getCategoryById(highestCategoryId!)
                              ?.name ??
                              'Unknown'
                              : 'N/A',
                        ),
                        const SizedBox(height: 16),
                        StatisticItem(
                          title: 'Average Daily Spending',
                          value: NumberFormat.currency(
                            locale: 'id_ID',
                            symbol: 'Rp',
                            decimalDigits: 0,
                          ).format(avgDaily),
                        ),
                        const SizedBox(height: 16),
                        StatisticItem(
                          title: 'Total Categories',
                          value: categoryProvider.categories.length.toString(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }

  Future<void> _showAddExpenseDialog(BuildContext context) async {
    final categoryProvider =
    Provider.of<CategoryProvider>(context, listen: false);
    final expenseProvider =
    Provider.of<ExpenseProvider>(context, listen: false);

    String title = '';
    double amount = 0;
    int? selectedCategoryId = categoryProvider.categories.isNotEmpty
        ? categoryProvider.categories.first.id
        : null;
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Add Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(labelText: 'Title'),
                  onChanged: (value) {
                    title = value;
                  },
                ),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixText: 'Rp ',
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    amount = double.tryParse(value.replaceAll(',', '')) ?? 0;
                  },
                ),
                const SizedBox(height: 16),
                const Text('Category:'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: categoryProvider.categories.map((category) {
                    return ChoiceChip(
                      label: Text(category.name),
                      selected: selectedCategoryId == category.id,
                      backgroundColor: category.color.withOpacity(0.3),
                      selectedColor: category.color,
                      onSelected: (selected) {
                        setState(() {
                          selectedCategoryId = selected ? category.id : null;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('Date'),
                  subtitle:
                  Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        selectedDate = pickedDate;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (title.isEmpty ||
                    amount <= 0 ||
                    selectedCategoryId == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please fill all fields correctly')),
                  );
                  return;
                }

                expenseProvider.addExpense(
                  title,
                  amount,
                  selectedDate,
                  selectedCategoryId!,
                  widget.username,
                  widget.password,
                );

                Navigator.pop(context);
              },
              child: const Text('Add'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showEditExpenseDialog(
      BuildContext context, Expense expense) async {
    final categoryProvider =
    Provider.of<CategoryProvider>(context, listen: false);
    final expenseProvider =
    Provider.of<ExpenseProvider>(context, listen: false);

    String title = expense.title;
    double amount = expense.amount;
    int selectedCategoryId = expense.categoryId;
    DateTime selectedDate = expense.date;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Edit Expense'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  decoration: const InputDecoration(labelText: 'Title'),
                  controller: TextEditingController(text: title),
                  onChanged: (value) {
                    title = value;
                  },
                ),
                TextField(
                  decoration: const InputDecoration(
                    labelText: 'Amount',
                    prefixText: 'Rp ',
                  ),
                  controller: TextEditingController(text: amount.toString()),
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    amount = double.tryParse(value.replaceAll(',', '')) ?? 0;
                  },
                ),
                const SizedBox(height: 16),
                const Text('Category:'),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: categoryProvider.categories.map((category) {
                    return ChoiceChip(
                      label: Text(category.name),
                      selected: selectedCategoryId == category.id,
                      backgroundColor: category.color.withOpacity(0.3),
                      selectedColor: category.color,
                      onSelected: (selected) {
                        setState(() {
                          selectedCategoryId =
                          selected ? category.id! : expense.categoryId;
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                ListTile(
                  title: const Text('Date'),
                  subtitle:
                  Text(DateFormat('dd MMM yyyy').format(selectedDate)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final pickedDate = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime.now(),
                    );
                    if (pickedDate != null) {
                      setState(() {
                        selectedDate = pickedDate;
                      });
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () async {
                final expenseProvider =
                Provider.of<ExpenseProvider>(context, listen: false);
                await expenseProvider.deleteExpense(
                  expense.id!,
                  widget.username,
                  widget.password,
                );
                Navigator.pop(context);
              },
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text('Delete'),
            ),
            TextButton(
              onPressed: () {
                if (title.isEmpty || amount <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Please fill all fields correctly')),
                  );
                  return;
                }

                expenseProvider.updateExpense(
                  Expense(
                    id: expense.id,
                    title: title,
                    amount: amount,
                    date: selectedDate,
                    categoryId: selectedCategoryId,
                  ),
                );

                Navigator.pop(context);
              },
              child: const Text('Update'),
            ),
          ],
        ),
      ),
    );
  }

  void _showThemeSelector(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return AlertDialog(
            title: const Text('Select Theme'),
            content: StatefulBuilder(
              builder: (context, setState) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(
                    themeProvider.themeOptions.length,
                        (index) => RadioListTile<int>(
                      title: Text(themeProvider.themeOptions[index].name),
                      value: index,
                      groupValue: themeProvider.themeOptions
                          .indexOf(themeProvider.currentTheme),
                      onChanged: (value) async {
                        if (value != null) {
                          await themeProvider.setTheme(value);
                          setState(() {});
                        }
                      },
                      secondary: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: themeProvider.themeOptions[index].accentColor,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          );
        },
      ),
    );
  }
}