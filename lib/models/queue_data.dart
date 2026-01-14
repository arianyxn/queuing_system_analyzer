class QueueData {
  final DateTime time;
  final int serviceDuration;
  final double amount;
  final String serviceType;

  QueueData({
    required this.time,
    required this.serviceDuration,
    required this.amount,
    required this.serviceType,
  });

  static QueueData fromExcelRow(List<dynamic> row) {
    dynamic extractValue(dynamic cell) {
      if (cell == null) return '';
      
      if (cell.toString().contains('Data(')) {
        String cellStr = cell.toString();
        
        try {
          int start = cellStr.indexOf('(') + 1;
          int end = cellStr.indexOf(',', start);
          if (end == -1) end = cellStr.indexOf(')', start);
          
          String value = cellStr.substring(start, end).trim();
          
          if (value.startsWith('"') && value.endsWith('"')) {
            value = value.substring(1, value.length - 1);
          } else if (value.startsWith("'") && value.endsWith("'")) {
            value = value.substring(1, value.length - 1);
          }
          
          return value;
        } catch (e) {
          return cellStr;
        }
      }
      
      return cell;
    }

    try {
      dynamic timeValue = extractValue(row[0]);
      dynamic durationValue = extractValue(row[1]);
      dynamic amountValue = extractValue(row[2]);
      dynamic typeValue = extractValue(row[3]);
      
      DateTime parsedTime;
      if (timeValue is DateTime) {
        parsedTime = timeValue;
      } else if (timeValue is String) {
        String timeStr = timeValue.toString().trim();
        
        if (timeStr.contains(':')) {
          List<String> parts = timeStr.split(':');
          int hour = int.tryParse(parts[0]) ?? 9;
          int minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
          
          parsedTime = DateTime.now().copyWith(
            hour: hour,
            minute: minute,
            second: 0,
            millisecond: 0,
            microsecond: 0,
          );
        } else {
          try {
            double excelTime = double.parse(timeStr);
            int totalSeconds = (excelTime * 86400).round();
            int hour = totalSeconds ~/ 3600;
            int minute = (totalSeconds % 3600) ~/ 60;
            
            parsedTime = DateTime.now().copyWith(
              hour: hour,
              minute: minute,
              second: 0,
            );
          } catch (_) {
            parsedTime = DateTime.now().copyWith(hour: 9, minute: 0);
          }
        }
      } else {
        parsedTime = DateTime.now().copyWith(hour: 9, minute: 0);
      }
      
      int parsedDuration = 0;
      if (durationValue is num) {
        parsedDuration = durationValue.toInt();
      } else if (durationValue is String) {
        parsedDuration = int.tryParse(durationValue) ?? 0;
      }
      
      double parsedAmount = 0.0;
      if (amountValue is num) {
        parsedAmount = amountValue.toDouble();
      } else if (amountValue is String) {
        String amountStr = amountValue.replaceAll(',', '.');
        parsedAmount = double.tryParse(amountStr) ?? 0.0;
      }
      
      String parsedServiceType = typeValue.toString().trim();
      if (parsedServiceType.isEmpty) {
        parsedServiceType = "Неизвестно";
      }
      
      return QueueData(
        time: parsedTime,
        serviceDuration: parsedDuration,
        amount: parsedAmount,
        serviceType: parsedServiceType,
      );
      
    } catch (e) {
      print('Ошибка парсинга строки: $e');
      return QueueData(
        time: DateTime.now(),
        serviceDuration: 0,
        amount: 0.0,
        serviceType: "Ошибка",
      );
    }
  }
}