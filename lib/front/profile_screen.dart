import 'package:material_ui/material_ui.dart';

class ProfileScreen extends StatelessWidget {
  final String userName;
  final int dailyGoalMl;
  final String deviceName;
  final bool isConnected;
  final bool muteAllNotifications;
  final bool hydrationReminder;
  final bool distanceAndDisconnectNotif;
  final bool lowBatteryNotif;

  final ValueChanged<String> onEditName;
  final ValueChanged<int> onEditGoal;
  final VoidCallback onUnpairOrSearch;
  final ValueChanged<bool> onToggleMuteAll;
  final ValueChanged<bool> onToggleHydration;
  final ValueChanged<bool> onToggleDistance;
  final ValueChanged<bool> onToggleBattery;

  const ProfileScreen({
    super.key,
    required this.userName,
    required this.dailyGoalMl,
    required this.deviceName,
    required this.isConnected,
    required this.muteAllNotifications,
    required this.hydrationReminder,
    required this.distanceAndDisconnectNotif,
    required this.lowBatteryNotif,
    required this.onEditName,
    required this.onEditGoal,
    required this.onUnpairOrSearch,
    required this.onToggleMuteAll,
    required this.onToggleHydration,
    required this.onToggleDistance,
    required this.onToggleBattery,
  });

  void _showEditDialog({
    required BuildContext context,
    required String title,
    required String initialValue,
    required bool isNumeric,
    required ValueChanged<String> onConfirm,
  }) {
    final controller = TextEditingController(text: initialValue);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: TextField(
          controller: controller,
          keyboardType: isNumeric ? TextInputType.number : TextInputType.text,
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              if (controller.text.trim().isNotEmpty) {
                onConfirm(controller.text.trim());
              }
              Navigator.pop(context);
            },
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Card Dados do Usuário
        Card(
          child: Column(
            children: [
              ListTile(
                leading: CircleAvatar(
                  child: Text(userName.isNotEmpty ? userName[0] : 'U'),
                ),
                title: Text(userName),
                subtitle: const Text('Perfil do usuário'),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _showEditDialog(
                    context: context,
                    title: 'Editar Nome',
                    initialValue: userName,
                    isNumeric: false,
                    onConfirm: onEditName,
                  ),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: const Text('Meta Diária de Hidratação'),
                subtitle: Text('$dailyGoalMl ml por dia'),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _showEditDialog(
                    context: context,
                    title: 'Meta Diária (ml)',
                    initialValue: dailyGoalMl.toString(),
                    isNumeric: true,
                    onConfirm: (val) {
                      final parsed = int.tryParse(val);
                      if (parsed != null && parsed > 0) {
                        onEditGoal(parsed);
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // Card Dispositivos Pareados
        Card(
          child: ListTile(
            leading: const Icon(Icons.bluetooth),
            title: Text(isConnected ? deviceName : 'Nenhum dispositivo ativo'),
            subtitle: Text(isConnected ? 'Pareado e conectado' : 'Desconectado'),
            trailing: TextButton(
              onPressed: onUnpairOrSearch,
              child: Text(isConnected ? 'Desconectar' : 'Buscar'),
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Card Notificações (chaves liga/desliga sem conflito)
        Card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(
                  'Notificações',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
              SwitchListTile(
                title: const Text('Desativar todas as notificações'),
                value: muteAllNotifications,
                onChanged: onToggleMuteAll,
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: const Text('Lembrete de hidratação'),
                value: !muteAllNotifications && hydrationReminder,
                onChanged: muteAllNotifications ? null : onToggleHydration,
              ),
              SwitchListTile(
                title: const Text('Alertas de distância e desconexão'),
                value: !muteAllNotifications && distanceAndDisconnectNotif,
                onChanged: muteAllNotifications ? null : onToggleDistance,
              ),
              SwitchListTile(
                title: const Text('Aviso de bateria baixa'),
                value: !muteAllNotifications && lowBatteryNotif,
                onChanged: muteAllNotifications ? null : onToggleBattery,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
