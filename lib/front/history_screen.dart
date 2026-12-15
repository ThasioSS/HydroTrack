import 'package:hydrotrack/components/gole_struct.dart';
import 'package:hydrotrack/servicos/hydration_controller.dart';
import 'package:material_ui/material_ui.dart';

class HistoryScreen extends StatefulWidget {
  final List<SipRecord> records;
  final ValueChanged<SipRecord>? onDeleteRecord;

  const HistoryScreen({
    super.key,
    required this.records,
    this.onDeleteRecord,
  });

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  HistoryFilter _selectedFilter = HistoryFilter.today;

  List<SipRecord> _applyFilter() {
    final now = DateTime.now();
    return widget.records.where((record) {
      switch (_selectedFilter) {
        case HistoryFilter.today:
          return record.isToday(now);
        case HistoryFilter.yesterday:
          return record.isYesterday(now);
        case HistoryFilter.last7Days:
          return record.isWithinLast7Days(now);
      }
    }).toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final filteredRecords = _applyFilter();

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: HistoryFilter.values.map((filter) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(filter.label),
                  selected: _selectedFilter == filter,
                  onSelected: (_) => setState(() => _selectedFilter = filter),
                ),
              );
            }).toList(),
          ),
        ),
        Expanded(
          child: filteredRecords.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.water_drop_outlined,
                        size: 48,
                        color: Colors.grey,
                      ),
                      SizedBox(height: 8),
                      Text('Nenhum gole registrado neste período'),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: filteredRecords.length,
                  itemBuilder: (context, index) {
                    final item = filteredRecords[index];
                    return Card(
                      child: ListTile(
                        leading: const Icon(
                          Icons.water_drop,
                          color: Color(0xFF0288D1),
                        ),
                        title: Text('${item.volumeMl} ml'),
                        subtitle: Text(item.periodLabel()),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              item.formattedTime,
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            if (widget.onDeleteRecord != null) ...[
                              const SizedBox(width: 4),
                              IconButton(
                                tooltip: 'Remover registro',
                                icon: const Icon(Icons.delete_outline, size: 20),
                                onPressed: () => widget.onDeleteRecord!(item),
                              ),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
