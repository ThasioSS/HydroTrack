import 'dart:math' as math;

import 'package:hydrotrack/components/gole_struct.dart';
import 'package:material_ui/material_ui.dart';

class HydrationScreen extends StatelessWidget {
  final int consumedTodayMl;
  final int dailyGoalMl;
  final List<DailyConsumption> weeklyData;
  final ValueChanged<int> onAddSip;

  const HydrationScreen({
    super.key,
    required this.consumedTodayMl,
    required this.dailyGoalMl,
    required this.weeklyData,
    required this.onAddSip,
  });

  void _showCustomSipDialog(BuildContext context) {
    final controller = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Registrar consumo (ml)'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'Ex: 350',
            suffixText: 'ml',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final parsed = int.tryParse(controller.text.trim());
              if (parsed != null && parsed > 0) {
                onAddSip(parsed);
                Navigator.pop(dialogContext);
              }
            },
            child: const Text('Registrar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = dailyGoalMl > 0
        ? (consumedTodayMl / dailyGoalMl).clamp(0.0, 1.0)
        : 0.0;
    final remaining = (dailyGoalMl - consumedTodayMl).clamp(0, dailyGoalMl);

    final maxWeekMl = weeklyData.fold<int>(
      dailyGoalMl,
      (maxVal, item) => math.max(maxVal, item.totalMl),
    );
    final chartScaleMax = maxWeekMl > 0 ? maxWeekMl : 2000;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // Stack de Progresso Circular
          SizedBox(
            height: 200,
            width: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  height: 180,
                  width: 180,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 14,
                    backgroundColor:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$consumedTodayMl ml',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'de $dailyGoalMl ml',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              FilledButton.tonalIcon(
                onPressed: () => onAddSip(200),
                icon: const Icon(Icons.water_drop_outlined, size: 18),
                label: const Text('+200 ml'),
              ),
              FilledButton.icon(
                onPressed: () => onAddSip(250),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('+250 ml'),
              ),
              FilledButton.tonalIcon(
                onPressed: () => onAddSip(500),
                icon: const Icon(Icons.local_drink_outlined, size: 18),
                label: const Text('+500 ml'),
              ),
              OutlinedButton.icon(
                onPressed: () => _showCustomSipDialog(context),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: const Text('Outro'),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Row com Métricas do Dia
          Row(
            children: [
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text('Total Ingerido'),
                        const SizedBox(height: 4),
                        Text(
                          '$consumedTodayMl ml',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        const Text('Falta para Meta'),
                        const SizedBox(height: 4),
                        Text(
                          '$remaining ml',
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Card Gráfico Semanal (dados reais)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Consumo na Semana',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    height: 140,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: weeklyData.map((item) {
                        final ml = item.totalMl;
                        final heightFactor =
                            ml == 0 ? 0.05 : (ml / chartScaleMax).clamp(0.1, 1.0);
                        return Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text(
                              '${(ml / 1000).toStringAsFixed(1)}L',
                              style: const TextStyle(fontSize: 10),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 22,
                              height: 95 * heightFactor,
                              decoration: BoxDecoration(
                                color: item.isToday
                                    ? Theme.of(context).colorScheme.primary
                                    : Theme.of(context)
                                        .colorScheme
                                        .primary
                                        .withValues(alpha: 0.4),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: item.isToday
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
