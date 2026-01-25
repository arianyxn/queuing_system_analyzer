import 'dart:io';
import 'package:excel/excel.dart';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import '../models/queue_data.dart';

class QueueProvider extends ChangeNotifier {
  List<QueueData> _rawData = [];
  List<QueueData> _analyzedData = [];
  String? _fileName;
  Map<String, dynamic> _analysisResults = {};
  bool _isLoading = false;
  String? _errorMessage;

  List<QueueData> get rawData => _rawData;
  List<QueueData> get analyzedData => _analyzedData;
  String? get fileName => _fileName;
  Map<String, dynamic> get analysisResults => _analysisResults;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> pickAndParseExcel() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['xlsx', 'xls'],
      );

      if (result == null) {
        _errorMessage = "Файл не выбран";
        return;
      }

      _fileName = result.files.single.name;
      File file = File(result.files.single.path!);
      var bytes = await file.readAsBytes();
      var excel = Excel.decodeBytes(bytes);

      if (excel.tables.isEmpty) {
        _errorMessage = "В файле нет таблиц";
        return;
      }

      var sheet = excel.tables.keys.first;
      var rows = excel.tables[sheet]!.rows;

      _rawData = [];
      
      for (int i = 1; i < rows.length && i <= 1000; i++) {
        var row = rows[i];
        if (row.length >= 4) {
          try {
            _rawData.add(QueueData.fromExcelRow(row));
          } catch (e) {
            print('Ошибка парсинга строки $i: $e');
          }
        }
      }

      if (_rawData.isEmpty) {
        _errorMessage = "Не удалось загрузить данные. Проверьте формат файла.";
        return;
      }

      _performAnalysis();
      
    } catch (e) {
      _errorMessage = "Ошибка при загрузке файла: $e";
      print('Ошибка: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

void _performAnalysis() {
  _rawData.sort((a, b) => a.time.compareTo(b.time));
  _analyzedData = List.from(_rawData);

  List<Map<String, dynamic>> simulation = [];
  DateTime? currentServiceEnd;
  int totalWaitTime = 0;
  int totalTimeInSystem = 0;
  int maxQueueLength = 0;
  int currentQueueLength = 0;
  Map<int, int> queueLengthByIndex = {};

  // Список времени окончания обслуживания для каждой кассы
  List<DateTime> cashierEndTimes = [];
  int cashierCount = 1;

  for (int i = 0; i < _analyzedData.length; i++) {
    QueueData request = _analyzedData[i];
    DateTime startService;
    int waitTime = 0;

    // Находим самую раннюю доступную кассу
    DateTime? earliestAvailable = null;
    if (cashierEndTimes.isNotEmpty) {
      earliestAvailable = cashierEndTimes.reduce((a, b) => a.isBefore(b) ? a : b);
    }

    // Определяем время начала обслуживания
    if (earliestAvailable == null || request.time.isAfter(earliestAvailable)) {
      startService = request.time;
      currentQueueLength = 0;
    } else {
      waitTime = earliestAvailable.difference(request.time).inMinutes;
      startService = earliestAvailable;
      
      // Рассчитываем текущую длину очереди
      currentQueueLength = 0;
      for (int j = 0; j < cashierEndTimes.length; j++) {
        if (cashierEndTimes[j].isAfter(request.time)) {
          currentQueueLength++;
        }
      }
    }

    DateTime endService = startService.add(Duration(minutes: request.serviceDuration));
    
    // Обновляем время окончания для этой кассы
    if (earliestAvailable == null || request.time.isAfter(earliestAvailable)) {
      // Если есть свободная касса, используем ее
      int cashierIndex = cashierEndTimes.indexWhere((endTime) => endTime.isBefore(request.time) || endTime.isAtSameMomentAs(request.time));
      if (cashierIndex != -1) {
        cashierEndTimes[cashierIndex] = endService;
      } else {
        cashierEndTimes.add(endService);
      }
    } else {
      // Используем кассу, которая освободилась раньше всех
      int cashierIndex = cashierEndTimes.indexOf(earliestAvailable);
      cashierEndTimes[cashierIndex] = endService;
    }

    int timeInSystem = endService.difference(request.time).inMinutes;

    simulation.add({
      'index': i,
      'waitTime': waitTime,
      'timeInSystem': timeInSystem,
      'queueLength': currentQueueLength,
    });

    totalWaitTime += waitTime;
    totalTimeInSystem += timeInSystem;
    maxQueueLength = currentQueueLength > maxQueueLength ? currentQueueLength : maxQueueLength;
    queueLengthByIndex[i] = currentQueueLength;
  }

  int segmentSize = _analyzedData.length ~/ 3;
  List<double> avgWaitBySegment = [];
  List<double> avgSystemTimeBySegment = [];

  for (int seg = 0; seg < 3; seg++) {
    int startIdx = seg * segmentSize;
    int endIdx = (seg == 2) ? _analyzedData.length : (seg + 1) * segmentSize;

    int segWaitSum = 0;
    int segSystemSum = 0;
    int count = 0;

    for (int i = startIdx; i < endIdx && i < simulation.length; i++) {
      Map<String, dynamic> simResult = simulation[i];
      segWaitSum += simResult['waitTime'] as int;
      segSystemSum += simResult['timeInSystem'] as int;
      count++;
    }

    avgWaitBySegment.add(count > 0 ? segWaitSum / count : 0);
    avgSystemTimeBySegment.add(count > 0 ? segSystemSum / count : 0);
  }

  Map<String, List<int>> serviceTypeStats = {};
  for (QueueData data in _analyzedData) {
    serviceTypeStats.putIfAbsent(data.serviceType, () => [0, 0, 0]);
    List<int> stats = serviceTypeStats[data.serviceType]!;
    stats[0]++; 
    stats[1] += data.serviceDuration; 
    stats[2] += data.amount.toInt(); 
  }

  // Исправлено: округляем все числа
  _analysisResults = {
    'basic': {
      'totalRequests': _analyzedData.length,
      'avgServiceTime': (_analyzedData.map((e) => e.serviceDuration).reduce((a, b) => a + b) / _analyzedData.length).roundToDouble(),
      'avgAmount': (_analyzedData.map((e) => e.amount).reduce((a, b) => a + b) / _analyzedData.length).roundToDouble(),
      'timeRange': '${_analyzedData.first.time.hour}:${_analyzedData.first.time.minute.toString().padLeft(2, '0')} - '
          '${_analyzedData.last.time.hour}:${_analyzedData.last.time.minute.toString().padLeft(2, '0')}',
    },
    'simulation': {
      'avgWaitTime': (totalWaitTime / _analyzedData.length).roundToDouble(),
      'avgTimeInSystem': (totalTimeInSystem / _analyzedData.length).roundToDouble(),
      'maxQueueLength': maxQueueLength,
      'immediateServiceCount': simulation.where((s) => (s['waitTime'] as int) == 0).length,
      'waitingServiceCount': simulation.where((s) => (s['waitTime'] as int) > 0).length,
      'queueLengthData': queueLengthByIndex,
    },
    'segments': {
      'avgWait': avgWaitBySegment,
      'avgSystemTime': avgSystemTimeBySegment,
    },
    'serviceTypes': serviceTypeStats,
    'recommendations': _generateRecommendations(
      avgWaitTime: totalWaitTime / _analyzedData.length,
      maxQueueLength: maxQueueLength,
      serviceTypeStats: serviceTypeStats,
      segmentAnalysis: avgWaitBySegment,
    ),
  };
}

  Map<String, String> _generateRecommendations({
    required double avgWaitTime,
    required int maxQueueLength,
    required Map<String, List<int>> serviceTypeStats,
    required List<double> segmentAnalysis,
  }) {
    Map<String, String> recs = {};

    if (avgWaitTime > 10) {
      recs['Касса'] = '⚠️ Срочно откройте дополнительную кассу! Среднее время ожидания ${avgWaitTime.round()} мин.';
    } else if (avgWaitTime > 5) {
      recs['Касса'] = 'Рассмотрите увеличение штата. Среднее ожидание ${avgWaitTime.round()} мин.';
    } else {
      recs['Касса'] = '✅ Текущее количество касс оптимально. Среднее ожидание ${avgWaitTime.round()} мин.';
    }

    if (maxQueueLength > 5) {
      recs['Очередь'] = '⚠️ Максимальная очередь $maxQueueLength человек. Введите электронную очередь.';
    } else if (maxQueueLength > 3) {
      recs['Очередь'] = 'Максимальная очередь $maxQueueLength человека. Увеличьте скорость обслуживания.';
    } else {
      recs['Очередь'] = '✅ Очередь управляемая. Максимум $maxQueueLength человек.';
    }

    if (segmentAnalysis[1] - segmentAnalysis[0] > 5) {
      recs['Время работы'] = '📈 Пик нагрузки в середине дня. Добавьте сотрудников с 12:00 до 15:00.';
    }

    String mostPopular = '';
    int maxCount = 0;
    serviceTypeStats.forEach((key, value) {
      if (value[0] > maxCount) {
        maxCount = value[0];
        mostPopular = key;
      }
    });
    
    recs['Услуги'] = '🔥 Самая популярная услуга: "$mostPopular" ($maxCount раз)';

    recs['Общее'] = '📊 Проанализируйте часы пик для услуги "$mostPopular" и выделите отдельного сотрудника.';

    return recs;
  }

  void clearData() {
    _rawData = [];
    _analyzedData = [];
    _fileName = null;
    _analysisResults = {};
    _errorMessage = null;
    notifyListeners();
  }
}