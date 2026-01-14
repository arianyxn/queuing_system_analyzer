import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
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
            Card(
              color: Colors.blue.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Text(
                      'Файл: ${provider.fileName ?? "Неизвестный"}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Записей: ${rawData.length} | Время работы: ${results['basic']?['timeRange'] ?? "Н/Д"}',
                      style: const TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Основные метрики
            const Text(
              'Основные показатели',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.5,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              children: [
                _buildMetricCard(
                  'Среднее время ожидания',
                  '${(results['simulation']?['avgWaitTime'] ?? 0).toStringAsFixed(1)} мин',
                  Icons.timer,
                  Colors.orange,
                ),
                _buildMetricCard(
                  'Максимальная очередь',
                  '${results['simulation']?['maxQueueLength'] ?? 0} чел.',
                  Icons.people,
                  Colors.red,
                ),
                _buildMetricCard(
                  'Средний чек',
                  '${(results['basic']?['avgAmount'] ?? 0).toStringAsFixed(0)} тг',
                  Icons.attach_money,
                  Colors.green,
                ),
                _buildMetricCard(
                  'Среднее время обслуживания',
                  '${(results['basic']?['avgServiceTime'] ?? 0).toStringAsFixed(1)} мин',
                  Icons.speed,
                  Colors.purple,
                ),
              ],
            ),

            const SizedBox(height: 20),

            // График очереди
            const Text(
              'Динамика очереди',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  height: 200,
                  child: _buildQueueChart(results['simulation']?['queueLengthData'] ?? {}),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Детальный анализ проблем бизнеса
            const Text(
              'Детальный анализ',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            Card(
              color: Colors.grey.shade50,
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: _buildDetailedAnalysis(results, rawData),
              ),
            ),

            const SizedBox(height: 20),

            // Рекомендации
            const Text(
              'Рекомендации для бизнеса',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            ..._buildRecommendations(results['recommendations'] ?? {}),

            const SizedBox(height: 20),

            // Статистика по услугам
            const Text(
              'Статистика по услугам',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.blue),
            ),
            const SizedBox(height: 10),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: _buildServiceTypeStats(results['serviceTypes'] ?? {}),
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Кнопка возврата
            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.arrow_back),
                label: const Text('Загрузить другой файл'),
                onPressed: () {
                  provider.clearData();
                  Navigator.pop(context);
                },
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                ),
              ),
            ),
            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 30),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 5),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQueueChart(Map<int, int> queueData) {
    List<FlSpot> spots = [];
    int step = queueData.length ~/ 50;
    step = step < 1 ? 1 : step;
    
    for (int i = 0; i < queueData.length; i += step) {
      if (queueData.containsKey(i)) {
        spots.add(FlSpot(i.toDouble(), queueData[i]!.toDouble()));
      }
    }

    return LineChart(
      LineChartData(
        gridData: FlGridData(show: false),
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(
          show: true,
          border: Border.all(color: Colors.grey.shade300!, width: 1),
        ),
        lineBarsData: [
          LineChartBarData(
            spots: spots,
            isCurved: true,
            color: Colors.blue,
            barWidth: 2,
            belowBarData: BarAreaData(show: false),
            dotData: FlDotData(show: false),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailedAnalysis(Map<String, dynamic> results, List<QueueData> rawData) {
    final sim = results['simulation'] ?? {};
    final basic = results['basic'] ?? {};
    final serviceTypes = results['serviceTypes'] ?? {};
    final segments = results['segments'] ?? {};
    
    final avgWaitTime = sim['avgWaitTime'] as double? ?? 0;
    final maxQueue = sim['maxQueueLength'] as int? ?? 0;
    final avgAmount = basic['avgAmount'] as double? ?? 0;
    final avgServiceTime = basic['avgServiceTime'] as double? ?? 0;
    final avgWaitBySegment = segments['avgWait'] as List<double>? ?? [];
    
    // Рассчитаем общий доход
    double totalRevenue = 0;
    try {
      totalRevenue = rawData.fold(0, (double sum, QueueData item) => sum + item.amount);
    } catch (e) {
      totalRevenue = 0;
    }
    
    // Анализ эффективности
    String efficiencyText = '';
    if (avgWaitTime > 10) {
      efficiencyText = 'Критически высокое время ожидания клиентов (${avgWaitTime.toStringAsFixed(1)} мин). Это свидетельствует о серьезных проблемах в организации обслуживания и приводит к потере клиентов.';
    } else if (avgWaitTime > 5) {
      efficiencyText = 'Повышенное время ожидания (${avgWaitTime.toStringAsFixed(1)} мин) указывает на недостаточную пропускную способность системы. Клиенты могут испытывать неудобства, что влияет на их лояльность.';
    } else {
      efficiencyText = 'Время ожидания находится в пределах нормы (${avgWaitTime.toStringAsFixed(1)} мин), что свидетельствует о сбалансированной работе системы обслуживания.';
    }
    
    // Анализ очереди
    String queueText = '';
    if (maxQueue > 5) {
      queueText = 'Образование значительных очередей (до $maxQueue человек) создает негативное впечатление у клиентов и может отпугивать потенциальных посетителей.';
    } else if (maxQueue > 3) {
      queueText = 'Наблюдается образование небольших очередей (до $maxQueue человек), что требует внимания к организации обслуживания в пиковые периоды.';
    } else {
      queueText = 'Очереди практически отсутствуют, что говорит об оптимальной организации обслуживания клиентов.';
    }
    
    // Анализ временных промежутков
    String timeAnalysisText = '';
    if (avgWaitBySegment.length >= 3) {
      timeAnalysisText = 'Анализ по времени работы показывает следующие тенденции: в начале дня среднее время ожидания составляет ${avgWaitBySegment[0].toStringAsFixed(1)} мин, в середине дня - ${avgWaitBySegment[1].toStringAsFixed(1)} мин, к концу дня - ${avgWaitBySegment[2].toStringAsFixed(1)} мин. ';
      
      if (avgWaitBySegment[1] > avgWaitBySegment[0] + 3) {
        timeAnalysisText += 'Наблюдается значительный рост нагрузки в обеденное время.';
      } else if (avgWaitBySegment[1] > avgWaitBySegment[0]) {
        timeAnalysisText += 'Наблюдается умеренный рост нагрузки в середине дня.';
      } else {
        timeAnalysisText += 'Распределение нагрузки в течение дня равномерное.';
      }
    }
    
    // Финансовый анализ
    String financialText = '';
    if (avgServiceTime > 0 && avgAmount > 0) {
      double hourlyRevenue = avgAmount * (60 / avgServiceTime);
      double revenuePerMinute = avgAmount / avgServiceTime;
      
      financialText = 'Средний чек составляет ${avgAmount.toStringAsFixed(0)} тг при среднем времени обслуживания ${avgServiceTime.toStringAsFixed(1)} мин. '
          'Теоретическая доходность системы: примерно ${hourlyRevenue.toStringAsFixed(0)} тг в час или ${revenuePerMinute.toStringAsFixed(0)} тг в минуту. '
          'Общий доход за анализируемый период составил ${totalRevenue.toStringAsFixed(0)} тг.';
    } else {
      financialText = 'Средний чек: ${avgAmount.toStringAsFixed(0)} тг. Общий доход: ${totalRevenue.toStringAsFixed(0)} тг.';
    }
    
    // Анализ услуг
    String servicesText = '';
    if (serviceTypes is Map<String, List<int>> && serviceTypes.isNotEmpty) {
      List<MapEntry<String, List<int>>> sortedServices = serviceTypes.entries.toList()
        ..sort((a, b) => b.value[0].compareTo(a.value[0]));
      
      if (sortedServices.isNotEmpty) {
        servicesText = 'Наиболее востребованная услуга: "${sortedServices.first.key}" (${sortedServices.first.value[0]} обращений). ';
        
        // Находим самую прибыльную услугу
        var mostProfitable = sortedServices.reduce((a, b) => a.value[2] > b.value[2] ? a : b);
        if (mostProfitable.key != sortedServices.first.key) {
          servicesText += 'Наибольший доход приносит услуга "${mostProfitable.key}" (${mostProfitable.value[2]} тг). ';
        } else {
          servicesText += 'Данная услуга также приносит наибольший доход (${mostProfitable.value[2]} тг). ';
        }
        
        servicesText += 'Всего зафиксировано ${sortedServices.length} различных типов услуг.';
      }
    }
    
    // Формируем итоговый текст
    String finalAnalysis = '$efficiencyText $queueText $timeAnalysisText $financialText $servicesText';
    
    return Text(
      finalAnalysis,
      style: const TextStyle(
        fontSize: 14,
        height: 1.6,
        color: Colors.black87,
      ),
      textAlign: TextAlign.justify,
    );
  }

  List<Widget> _buildRecommendations(Map<String, String> recommendations) {
    return recommendations.entries.map((entry) {
      String cleanValue = entry.value
          .replaceAll('⚠️', '')
          .replaceAll('✅', '')
          .replaceAll('📈', '')
          .replaceAll('🔥', '')
          .replaceAll('📊', '')
          .trim();
      
      return Card(
        margin: const EdgeInsets.only(bottom: 10),
        color: entry.value.contains('⚠️') ? Colors.orange[50] : 
               entry.value.contains('✅') ? Colors.green[50] : Colors.blue[50],
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                entry.value.contains('⚠️') ? Icons.warning :
                entry.value.contains('✅') ? Icons.check_circle : Icons.lightbulb,
                color: entry.value.contains('⚠️') ? Colors.orange :
                       entry.value.contains('✅') ? Colors.green : Colors.blueGrey,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.key,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      cleanValue,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }).toList();
  }

  List<Widget> _buildServiceTypeStats(Map<String, dynamic> serviceTypes) {
    if (serviceTypes is! Map<String, List<int>>) {
      return [const Text('Нет данных по услугам')];
    }

    if (serviceTypes.isEmpty) {
      return [const Text('Нет данных по услугам')];
    }

    List<Widget> widgets = [];
    serviceTypes.forEach((key, value) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  key,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Text('${value[0]} раз'),
              Text('${(value[2] / value[0]).toStringAsFixed(0)} тг ср.'),
            ],
          ),
        ),
      );
    });
    return widgets;
  }
}