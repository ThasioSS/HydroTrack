/// Representa um registro real de ingestão de água.
class SipRecord {
  final int volumeMl;
  final DateTime timestamp;

  SipRecord({
    required this.volumeMl,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now() {
    if (volumeMl <= 0) {
      throw ArgumentError.value(
        volumeMl,
        'volumeMl',
        'O volume do gole deve ser maior que zero.',
      );
    }
  }

  /// Horário formatado no padrão HH:mm.
  String get formattedTime {
    final hour = timestamp.hour.toString().padLeft(2, '0');
    final minute = timestamp.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  /// Verifica se o registro ocorreu na mesma data de [reference].
  bool isSameDay(DateTime reference) {
    return timestamp.year == reference.year &&
        timestamp.month == reference.month &&
        timestamp.day == reference.day;
  }

  bool isToday([DateTime? reference]) => isSameDay(reference ?? DateTime.now());

  bool isYesterday([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    return isSameDay(yesterday);
  }

  bool isWithinLast7Days([DateTime? reference]) {
    final now = reference ?? DateTime.now();
    final startOfWindow = DateTime(now.year, now.month, now.day - 6);
    final endOfToday = DateTime(now.year, now.month, now.day, 23, 59, 59, 999);
    return !timestamp.isBefore(startOfWindow) && !timestamp.isAfter(endOfToday);
  }

  /// Rótulo legível do período ('Hoje', 'Ontem' ou 'dd/MM').
  String periodLabel([DateTime? reference]) {
    if (isToday(reference)) return 'Hoje';
    if (isYesterday(reference)) return 'Ontem';
    final day = timestamp.day.toString().padLeft(2, '0');
    final month = timestamp.month.toString().padLeft(2, '0');
    return '$day/$month';
  }

  Map<String, dynamic> toJson() => {
        'volumeMl': volumeMl,
        'timestamp': timestamp.toIso8601String(),
      };

  factory SipRecord.fromJson(Map<String, dynamic> json) {
    final volume = json['volumeMl'];
    final rawTimestamp = json['timestamp'];
    if (volume is! int || rawTimestamp is! String) {
      throw const FormatException('Formato inválido para SipRecord.');
    }
    return SipRecord(
      volumeMl: volume,
      timestamp: DateTime.parse(rawTimestamp),
    );
  }
}

/// Resumo diário de consumo usado nos gráficos semanais.
class DailyConsumption {
  final DateTime date;
  final String label;
  final int totalMl;
  final bool isToday;

  const DailyConsumption({
    required this.date,
    required this.label,
    required this.totalMl,
    required this.isToday,
  });
}
