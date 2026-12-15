import 'package:material_ui/material_ui.dart';

class AlertSettingsScreen extends StatefulWidget {
  final bool distanceAlertEnabled;
  final bool disconnectAlertEnabled;
  final double alertRadiusMeters;
  final void Function(bool distAlert, bool discAlert, double radius) onSave;

  const AlertSettingsScreen({
    super.key,
    required this.distanceAlertEnabled,
    required this.disconnectAlertEnabled,
    required this.alertRadiusMeters,
    required this.onSave,
  });

  @override
  State<AlertSettingsScreen> createState() => _AlertSettingsScreenState();
}
class _AlertSettingsScreenState extends State<AlertSettingsScreen> {
  late bool _distAlert;
  late bool _discAlert;
  late double _radius;

  @override
  void initState() {
    super.initState();
    _distAlert = widget.distanceAlertEnabled;
    _discAlert = widget.disconnectAlertEnabled;
    _radius = widget.alertRadiusMeters;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Configurações de Alerta'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Banner informativo ajustado
          Card(
            color: Theme.of(context).colorScheme.secondaryContainer,
            child: const ListTile(
              leading: Icon(Icons.info_outline),
              title: Text(
                'A distância por Bluetooth é uma estimativa e pode variar conforme paredes, móveis ou posição do celular.',
                style: TextStyle(fontSize: 13),
              ),
            ),
          ),
          const SizedBox(height: 12),

          SwitchListTile(
            title: const Text('Alerta de Distância'),
            subtitle: const Text('Notificar ao ultrapassar o raio configurado'),
            value: _distAlert,
            onChanged: (val) => setState(() => _distAlert = val),
          ),
          SwitchListTile(
            title: const Text('Alerta de Desconexão'),
            subtitle: const Text('Avisar quando o sinal Bluetooth cair'),
            value: _discAlert,
            onChanged: (val) => setState(() => _discAlert = val),
          ),
          const SizedBox(height: 12),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Raio de Alerta: ${_radius.round()} metros',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Slider(
                    value: _radius,
                    min: 2,
                    max: 15,
                    divisions: 13,
                    label: '${_radius.round()} m',
                    onChanged: _distAlert
                        ? (val) => setState(() => _radius = val)
                        : null,
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        widget.onSave(_distAlert, _discAlert, _radius);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content:
                                Text('Configurações gravadas na garrafa!'),
                          ),
                        );
                        Navigator.pop(context);
                      },
                      child: const Text('Salvar na Garrafa'),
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
