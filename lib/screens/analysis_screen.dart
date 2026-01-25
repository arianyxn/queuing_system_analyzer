import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/queue_provider.dart';
import '../models/queue_data.dart';

class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<QueueProvider>(context);
    final results = provider.analysisResults;
    final rawData = provider.rawData;

    if (provider.isLoading) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Анализ...'),
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text('Выполняется анализ данных...'),
            ],
          ),
        ),
      );
    }

    double avgServiceTime = (results['basic']?['avgServiceTime'] as double? ?? 0);
    int customersPerHourPerCashier = avgServiceTime > 0 ? (60 / avgServiceTime).round() : 0;
    if (customersPerHourPerCashier < 1) customersPerHourPerCashier = 1;
    
    int requiredCashiers = _calculateRequiredCashiers(results, rawData);
    Map<int, int> hourDistribution = _getHourDistribution(rawData);
    int peakHour = 0;
    int peakCustomers = 0;
    
    if (hourDistribution.isNotEmpty) {
      List<MapEntry<int, int>> sorted = hourDistribution.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      peakHour = sorted[0].key;
      peakCustomers = sorted[0].value;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Результаты анализа'),
        centerTitle: true,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              provider.clearData();
              Navigator.pop(context);
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.description, color: Colors.blue.shade700, size: 30),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          provider.fileName ?? "Неизвестный файл",
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.blue.shade800,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildInfoItem(Icons.people, '${rawData.length} клиентов'),
                      _buildInfoItem(Icons.access_time, results['basic']?['timeRange'] ?? "Н/Д"),
                      _buildInfoItem(Icons.attach_money, '${(results['basic']?['avgAmount'] ?? 0).round()} тг'),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Основные показатели',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              children: [
                _buildMetricCard(
                  'Среднее время ожидания',
                  '${((results['simulation']?['avgWaitTime'] ?? 0).round())} мин',
                  Icons.timer,
                  Colors.orange,
                ),
                _buildMetricCard(
                  'Максимальная очередь',
                  '${results['simulation']?['maxQueueLength'] ?? 0} чел',
                  Icons.people,
                  Colors.red,
                ),
                _buildMetricCard(
                  'Среднее время обслуживания',
                  '${avgServiceTime.round()} мин',
                  Icons.speed,
                  Colors.purple,
                ),
                _buildMetricCard(
                  'Клиентов в час (1 касса)',
                  '$customersPerHourPerCashier чел',
                  Icons.calculate,
                  Colors.green,
                ),
              ],
            ),

            const SizedBox(height: 20),

            const Text(
              'Пропускная способность',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: _buildCapacityAnalysis(results, rawData, customersPerHourPerCashier, avgServiceTime),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Главный вывод',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              color: _getMainConclusionColor(results, rawData),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: _buildMainConclusion(results, rawData, customersPerHourPerCashier),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Расчет количества касс',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: _buildCashiersCalculation(results, rawData, customersPerHourPerCashier, requiredCashiers),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Анализ пиковых нагрузок',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: _buildPeakHoursAnalysis(hourDistribution, results, customersPerHourPerCashier),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Финансовые потери',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              color: Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: _buildFinancialLossAnalysis(results, rawData),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              'Статистика по услугам',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: _buildServiceTypeStats(results['serviceTypes'] ?? {}),
                ),
              ),
            ),

            const SizedBox(height: 20),

            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.refresh),
                label: const Text('Загрузить другой файл'),
                onPressed: () {
                  provider.clearData();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String text) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue.shade700, size: 24),
        const SizedBox(height: 5),
        Text(
          text,
          style: TextStyle(
            color: Colors.blue.shade800,
            fontWeight: FontWeight.w500,
            fontSize: 11,
          ),
          textAlign: TextAlign.center,
          maxLines: 2,
        ),
      ],
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.grey,
                height: 1.2,
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                height: 1.2,
              ),
              maxLines: 2,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCapacityAnalysis(Map<String, dynamic> results, List<QueueData> rawData, int customersPerHourPerCashier, double avgServiceTime) {
    if (rawData.isEmpty) return const Text('Нет данных для анализа');
    
    int totalCustomers = rawData.length;
    
    DateTime first = rawData.first.time;
    DateTime last = rawData.last.time;
    double totalHours = last.difference(first).inMinutes / 60;
    int actualCustomersPerHour = totalHours > 0 ? (totalCustomers / totalHours).round() : 0;
    int actualHours = totalHours.round();
    
    String analysis = 'РАСЧЕТ ПРОПУСКНОЙ СПОСОБНОСТИ\n\n';
    
    analysis += '1. Производительность 1 кассы:\n';
    analysis += '   • Среднее время на клиента: ${avgServiceTime.round()} минут\n';
    analysis += '   • За час может обслужить: $customersPerHourPerCashier клиентов\n\n';
    
    analysis += '2. Фактическая нагрузка:\n';
    analysis += '   • Клиентов в час: $actualCustomersPerHour\n';
    analysis += '   • Клиентов за весь день: $totalCustomers\n';
    analysis += '   • Время работы: $actualHours часов\n\n';
    
    analysis += '3. Сравнение:\n';
    analysis += '   • Производительность кассы: $customersPerHourPerCashier клиентов/час\n';
    analysis += '   • Фактический приток: $actualCustomersPerHour клиентов/час\n';
    
    double busyTimePerHour = actualCustomersPerHour * avgServiceTime;
    double busyPercent = (busyTimePerHour / 60) * 100;
    int busyPercentRounded = busyPercent.round();
    
    analysis += '   • Загрузка кассы: $busyPercentRounded% времени\n\n';
    
    if (busyPercentRounded > 100) {
      int neededCashiers = (busyPercentRounded / 100).ceil();
      analysis += '⚠️ КРИТИЧЕСКАЯ ПЕРЕГРУЗКА!\n';
      analysis += 'Касса не успевает обслуживать клиентов\n';
      analysis += 'Нужно как минимум $neededCashiers касс${neededCashiers > 1 ? 'ы' : 'а'}\n';
    } else if (busyPercentRounded > 90) {
      analysis += '⚠️ ВЫСОКАЯ ЗАГРУЗКА\n';
      analysis += 'Касса работает почти без перерыва ($busyPercentRounded%)\n';
      analysis += 'Рекомендуется добавить вторую кассу в пиковые часы\n';
    } else if (busyPercentRounded > 70) {
      analysis += '✅ ОПТИМАЛЬНАЯ ЗАГРУЗКА\n';
      analysis += 'Касса эффективно работает ($busyPercentRounded%)\n';
      analysis += 'Есть небольшой запас на случай наплыва клиентов\n';
    } else if (busyPercentRounded > 40) {
      analysis += '✅ НОРМАЛЬНАЯ ЗАГРУЗКА\n';
      analysis += 'Касса работает в комфортном режиме ($busyPercentRounded%)\n';
      analysis += 'Есть хороший запас мощности\n';
    } else {
      analysis += '✅ НИЗКАЯ ЗАГРУЗКА\n';
      analysis += 'Касса простаивает ($busyPercentRounded% загрузки)\n';
      analysis += 'Можно сократить время работы или совместить с другими обязанностями\n';
    }
    
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Text(
        analysis,
        style: const TextStyle(fontSize: 14, height: 1.5),
      ),
    );
  }

  Widget _buildMainConclusion(Map<String, dynamic> results, List<QueueData> rawData, int customersPerHourPerCashier) {
    if (rawData.isEmpty) return const Text('Нет данных для анализа');
    
    double avgWaitTime = (results['simulation']?['avgWaitTime'] as double? ?? 0);
    int maxQueue = results['simulation']?['maxQueueLength'] ?? 0;
    double systemLoad = _calculateSystemLoad(results, rawData);
    int requiredCashiers = _calculateRequiredCashiers(results, rawData);
    
    String conclusion = '';
    
    if (avgWaitTime == 0 && maxQueue <= 1) {
      conclusion += 'ХОРОШИЙ РЕЗУЛЬТАТ\n\n';
      conclusion += 'Клиенты почти не ждут (0 минут ожидания)\n';
      conclusion += 'Очередь небольшая (максимум $maxQueue человек)\n\n';
      
      if (systemLoad > 80) {
        conclusion += 'НО ЕСТЬ НЮАНС:\n';
        conclusion += 'Касса работает на ${systemLoad.round()}% загрузки\n';
        conclusion += 'Это значит, что касса почти всегда занята\n';
        conclusion += 'Нет запаса на случай наплыва клиентов!\n\n';
        
        conclusion += 'РЕКОМЕНДАЦИЯ:\n';
        if (requiredCashiers > 1) {
          conclusion += 'Рассмотрите возможность добавить ещё ${requiredCashiers - 1} кассу\n';
          conclusion += 'Особенно в пиковые часы\n';
        }
      } else {
        conclusion += 'СИСТЕМА РАБОТАЕТ ЭФФЕКТИВНО\n';
        conclusion += 'Загрузка оптимальная: ${systemLoad.round()}%\n';
      }
    } else if (avgWaitTime > 0) {
      conclusion += 'ВНИМАНИЕ: ПРОБЛЕМЫ С ОЧЕРЕДЯМИ\n\n';
      conclusion += 'Клиенты ждут ${avgWaitTime.round()} минут\n';
      conclusion += 'Максимальная очередь: $maxQueue человек\n\n';
      
      conclusion += 'НУЖНО СДЕЛАТЬ:\n';
      conclusion += '1. Добавить кассы: нужно $requiredCashiers касс${requiredCashiers > 1 ? 'ы' : 'а'}\n';
      if (avgWaitTime > 5) {
        conclusion += '2. Ускорить обслуживание\n';
        conclusion += '3. Ввести электронную очередь\n';
      }
    }
    
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Text(
        conclusion,
        style: const TextStyle(fontSize: 14, height: 1.5),
      ),
    );
  }

  Widget _buildCashiersCalculation(Map<String, dynamic> results, List<QueueData> rawData, int customersPerHourPerCashier, int requiredCashiers) {
    if (rawData.isEmpty) return const Text('Нет данных для анализа');
    
    double avgServiceTime = (results['basic']?['avgServiceTime'] as double? ?? 0);
    Map<int, int> hourDistribution = _getHourDistribution(rawData);
    
    String calculation = 'РАСЧЕТ КОЛИЧЕСТВА КАСС\n\n';
    
    calculation += 'ИСХОДНЫЕ ДАННЫЕ:\n';
    calculation += '• Среднее время обслуживания: ${avgServiceTime.round()} минут\n';
    calculation += '• Одна касса обслуживает: $customersPerHourPerCashier клиентов/час\n';
    calculation += '• Клиентов за день: ${rawData.length}\n\n';
    
    List<MapEntry<int, int>> busyHours = hourDistribution.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    if (busyHours.isNotEmpty) {
      calculation += 'АНАЛИЗ ПИКОВЫХ ЧАСОВ:\n';
      for (int i = 0; i < 2 && i < busyHours.length; i++) {
        int hour = busyHours[i].key;
        int customers = busyHours[i].value;
        double requiredForThisHour = customers / customersPerHourPerCashier;
        int cashiersNeeded = requiredForThisHour.ceil();
        
        calculation += '• ${hour}:00 - $customers клиентов\n';
        calculation += '  Нужно касс: $cashiersNeeded\n';
      }
      calculation += '\n';
    }
    
    calculation += 'ИТОГОВАЯ РЕКОМЕНДАЦИЯ:\n';
    
    if (requiredCashiers == 1) {
      calculation += 'Можно работать 1 кассой\n';
      calculation += 'Система справляется с нагрузкой\n';
    } else {
      calculation += 'Нужно работать $requiredCashiers касс${requiredCashiers > 1 ? 'ами' : 'ой'}\n\n';
      
      calculation += 'ОБОСНОВАНИЕ:\n';
      calculation += '1. В пиковый час не хватает мощности\n';
      calculation += '2. Клиенты начинают ждать в очереди\n';
      calculation += '3. Возможны потери клиентов\n';
    }
    
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Text(
        calculation,
        style: const TextStyle(fontSize: 14, height: 1.5),
      ),
    );
  }

  Widget _buildPeakHoursAnalysis(Map<int, int> hourDistribution, Map<String, dynamic> results, int customersPerHourPerCashier) {
    if (hourDistribution.isEmpty) return const Text('Нет данных');
    
    double avgServiceTime = (results['basic']?['avgServiceTime'] as double? ?? 0);
    
    List<MapEntry<int, int>> sorted = hourDistribution.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    
    String analysis = 'РАСПРЕДЕЛЕНИЕ КЛИЕНТОВ ПО ЧАСАМ\n\n';
    
    for (var entry in sorted) {
      int hour = entry.key;
      int customers = entry.value;
      double requiredCashiers = customers / customersPerHourPerCashier;
      int cashiersNeeded = requiredCashiers.ceil();
      
      analysis += '${hour.toString().padLeft(2, '0')}:00 - ';
      analysis += '${customers.toString().padLeft(2)} клиентов';
      
      if (cashiersNeeded > 1) {
        analysis += ' ⚠️ нужно $cashiersNeeded касс';
      } else {
        analysis += ' ✓ хватит 1 кассы';
      }
      
      analysis += '\n';
    }
    
    int totalCustomers = hourDistribution.values.fold(0, (sum, count) => sum + count);
    int avgCustomersPerHour = (totalCustomers / hourDistribution.length).round();
    int avgRequiredCashiers = (avgCustomersPerHour / customersPerHourPerCashier).round();
    
    analysis += '\nСТАТИСТИКА:\n';
    analysis += '• Среднее за час: $avgCustomersPerHour клиентов\n';
    analysis += '• Среднее нужно касс: $avgRequiredCashiers';
    
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Text(
        analysis,
        style: const TextStyle(fontSize: 14, height: 1.5),
      ),
    );
  }

  Widget _buildFinancialLossAnalysis(Map<String, dynamic> results, List<QueueData> rawData) {
    if (rawData.isEmpty) return const Text('Нет данных для анализа');
    
    double avgAmount = (results['basic']?['avgAmount'] as double? ?? 0);
    double avgWaitTime = (results['simulation']?['avgWaitTime'] as double? ?? 0);
    int totalCustomers = rawData.length;
    
    String analysis = 'ФИНАНСОВЫЙ АНАЛИЗ\n\n';
    
    int dailyRevenue = (totalCustomers * avgAmount).round();
    analysis += 'Выручка за день: $dailyRevenue тг\n\n';
    
    analysis += 'ПОТЕРИ ИЗ-ЗА ОЧЕРЕДЕЙ:\n';
    
    if (avgWaitTime == 0) {
      analysis += 'Очередей нет - потери минимальны\n';
      analysis += 'Поддерживайте текущее качество обслуживания\n';
    } else if (avgWaitTime <= 3) {
      int dailyLoss = (dailyRevenue * 0.03).round();
      analysis += 'Небольшие очереди (${avgWaitTime.round()} мин)\n';
      analysis += 'Примерные потери: $dailyLoss тг в день\n';
      analysis += 'Можно улучшить, добавив кассу в пиковые часы\n';
    } else {
      int dailyLoss = (dailyRevenue * 0.1).round();
      int monthlyLoss = dailyLoss * 30;
      analysis += 'Серьезные проблемы (${avgWaitTime.round()} мин ожидания)\n';
      analysis += 'Потери в день: $dailyLoss тг\n';
      analysis += 'Потери в месяц: $monthlyLoss тг\n';
      analysis += 'Срочно решайте проблему с очередями!\n';
    }
    
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: Text(
        analysis,
        style: const TextStyle(fontSize: 14, height: 1.5),
      ),
    );
  }

  List<Widget> _buildServiceTypeStats(Map<String, dynamic> serviceTypes) {
    if (serviceTypes is! Map<String, List<int>>) {
      return [const Text('Нет данных по услугам', style: TextStyle(fontSize: 14))];
    }

    if (serviceTypes.isEmpty) {
      return [const Text('Нет данных по услугам', style: TextStyle(fontSize: 14))];
    }

    List<MapEntry<String, List<int>>> sorted = serviceTypes.entries.toList()
      ..sort((a, b) => b.value[0].compareTo(a.value[0]));

    List<Widget> widgets = [];
    
    widgets.add(const Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Text(
        'Наиболее популярные услуги:',
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
      ),
    ));

    for (var entry in sorted) {
      String service = entry.key;
      List<int> stats = entry.value;
      int count = stats[0];
      int avgAmount = stats[0] > 0 ? (stats[2] / stats[0]).round() : 0;
      int totalTime = stats[1];
      int avgTime = count > 0 ? (totalTime / count).round() : 0;

      widgets.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 6.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Text(
                service,
                style: const TextStyle(fontSize: 14),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Text('$count раз', style: const TextStyle(fontSize: 14)),
            Text('$avgAmount тг', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
          ],
        ),
      ));
    }
    
    return widgets;
  }

  double _calculateSystemLoad(Map<String, dynamic> results, List<QueueData> rawData) {
    if (rawData.isEmpty) return 0;
    
    double avgServiceTime = (results['basic']?['avgServiceTime'] as double? ?? 0);
    
    DateTime first = rawData.first.time;
    DateTime last = rawData.last.time;
    int totalMinutes = last.difference(first).inMinutes;
    
    double totalServiceMinutes = rawData.length * avgServiceTime;
    
    double load = (totalServiceMinutes / totalMinutes) * 100;
    
    return load.clamp(0, 100);
  }

  Map<int, int> _getHourDistribution(List<QueueData> rawData) {
    Map<int, int> distribution = {};
    for (var data in rawData) {
      int hour = data.time.hour;
      distribution[hour] = (distribution[hour] ?? 0) + 1;
    }
    return distribution;
  }

  int _calculateRequiredCashiers(Map<String, dynamic> results, List<QueueData> rawData) {
    if (rawData.isEmpty) return 1;
    
    Map<int, int> hourDistribution = _getHourDistribution(rawData);
    double avgServiceTime = (results['basic']?['avgServiceTime'] as double? ?? 0);
    
    if (avgServiceTime == 0) return 1;
    
    int customersPerHourPerCashier = (60 / avgServiceTime).round();
    if (customersPerHourPerCashier < 1) customersPerHourPerCashier = 1;
    
    int maxCustomers = 0;
    hourDistribution.forEach((hour, count) {
      if (count > maxCustomers) maxCustomers = count;
    });
    
    double requiredForPeak = maxCustomers / customersPerHourPerCashier;
    int requiredCashiers = requiredForPeak.ceil();
    
    return requiredCashiers.clamp(1, 5);
  }

  Color _getMainConclusionColor(Map<String, dynamic> results, List<QueueData> rawData) {
    double avgWaitTime = (results['simulation']?['avgWaitTime'] as double? ?? 0);
    int maxQueue = results['simulation']?['maxQueueLength'] ?? 0;
    double systemLoad = _calculateSystemLoad(results, rawData);
    
    if (avgWaitTime == 0 && maxQueue <= 1 && systemLoad <= 80) {
      return Colors.green.shade50;
    } else if (avgWaitTime == 0 && systemLoad > 80) {
      return Colors.orange.shade50;
    } else if (avgWaitTime > 3) {
      return Colors.red.shade50;
    } else {
      return Colors.yellow.shade50;
    }
  }
}