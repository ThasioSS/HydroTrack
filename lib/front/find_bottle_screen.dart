import 'package:material_ui/material_ui.dart';

class FindBottleScreen extends StatelessWidget {
  final bool isConnected;
  final String distanceRange;
  final double? distanceMeters;
  final VoidCallback onPlayBuzzer;
  final VoidCallback onRefreshSignal;
  final VoidCallback onOpenAlertSettings;

  const FindBottleScreen({
    super.key,
    required this.isConnected,
    required this.distanceRange,
    required this.distanceMeters,
    required this.onPlayBuzzer,
    required this.onRefreshSignal,
    required this.onOpenAlertSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Ícone ilustrativo devidamente espaçado acima do texto
          Column(
            children: [
              CircleAvatar(
                radius: 48,
                backgroundColor:
                    Theme.of(context).colorScheme.primaryContainer,
                child: Icon(
                  Icons.local_drink,
                  size: 48,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Caminhe pelo ambiente observando o medidor de sinal ou acione o alerta sonoro para localizar sua garrafa.',
                textAlign: TextAlign.center,
              ),
            ],
          ),

          // Card Medidor de Distância
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text('Proximidade Estimada'),
                  const SizedBox(height: 8),
                  Text(
                    isConnected ? distanceRange : 'Desconectado',
                    style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    !isConnected
                        ? 'Conecte-se à garrafa para medir o sinal'
                        : distanceMeters != null
                            ? 'Aproximadamente ${distanceMeters!.toStringAsFixed(1)} metros'
                            : 'Medindo intensidade do sinal BLE...',
                  ),
                  if (isConnected) ...[
                    const SizedBox(height: 8),
                    TextButton.icon(
                      onPressed: onRefreshSignal,
                      icon: const Icon(Icons.refresh, size: 18),
                      label: const Text('Atualizar sinal'),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Botões de ação
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FilledButton.icon(
                onPressed: onPlayBuzzer,
                icon: const Icon(Icons.volume_up),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Tocar Buzzer'),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: onOpenAlertSettings,
                icon: const Icon(Icons.tune),
                label: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Configurar Alertas de Distância'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
