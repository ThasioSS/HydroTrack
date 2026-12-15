import 'package:material_ui/material_ui.dart';


class DashboardScreen extends StatelessWidget {
  final bool isConnected;
  final String deviceName;
  final int? batteryLevel;
  final int consumedTodayMl;
  final int dailyGoalMl;
  final String distanceRange;
  final double? distanceMeters;
  final VoidCallback onPairPressed;
  final VoidCallback onLocatePressed;

  const DashboardScreen({
    super.key,
    required this.isConnected,
    required this.deviceName,
    required this.batteryLevel,
    required this.consumedTodayMl,
    required this.dailyGoalMl,
    required this.distanceRange,
    required this.distanceMeters,
    required this.onPairPressed,
    required this.onLocatePressed,
  });

  @override
  Widget build(BuildContext context) {
    final progress = dailyGoalMl > 0
        ? (consumedTodayMl / dailyGoalMl).clamp(0.0, 1.0)
        : 0.0;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Card Status da Garrafa
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor:
                          Theme.of(context).colorScheme.primaryContainer,
                      child: const Icon(Icons.local_drink),
                    ),
                    title: Text(
                      isConnected ? deviceName : 'Nenhuma garrafa conectada',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      isConnected
                          ? 'Status: Conectado via BLE'
                          : 'Status: Desconectado',
                    ),
                    trailing: isConnected
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                batteryLevel != null
                                    ? Icons.battery_5_bar
                                    : Icons.battery_unknown,
                                color: batteryLevel != null
                                    ? Colors.green
                                    : Colors.grey,
                              ),
                              Text(
                                batteryLevel != null ? '$batteryLevel%' : '--%',
                              ),
                            ],
                          )
                        : null,
                  ),
                  if (!isConnected) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onPairPressed,
                        icon: const Icon(Icons.bluetooth_searching),
                        label: const Text('Parear Garrafa'),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Card Resumo Diário de Hidratação
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Resumo de Hoje',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 12),
                  LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('$consumedTodayMl ml bebidos'),
                      Text('Meta: $dailyGoalMl ml'),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Card Acesso Rápido (Localização)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Localização Rápida',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    !isConnected
                        ? 'Distância indisponível (garrafa offline)'
                        : distanceMeters != null
                            ? 'Distância estimada: $distanceRange (~${distanceMeters!.toStringAsFixed(1)} m)'
                            : 'Medindo distância via Bluetooth...',
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: onLocatePressed,
                      icon: const Icon(Icons.volume_up),
                      label: const Text('Localizar Garrafa'),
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
