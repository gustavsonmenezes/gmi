import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../theme/gmi_theme.dart';

Future<DateTimeRange?> showGmiCompactDateRangePicker({
  required BuildContext context,
  DateTimeRange? initialRange,
}) async {
  return showDialog<DateTimeRange?>(
    context: context,
    builder: (context) => GmiCompactDateRangePickerDialog(
      initialRange: initialRange,
    ),
  );
}

class GmiCompactDateRangePickerDialog extends StatefulWidget {
  const GmiCompactDateRangePickerDialog({
    super.key,
    this.initialRange,
  });

  final DateTimeRange? initialRange;

  @override
  State<GmiCompactDateRangePickerDialog> createState() =>
      _GmiCompactDateRangePickerDialogState();
}

class _GmiCompactDateRangePickerDialogState
    extends State<GmiCompactDateRangePickerDialog> {
  final _dateFormat = DateFormat('dd/MM/yyyy');
  late DateTime _startDate;
  late DateTime _endDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _startDate = widget.initialRange?.start ?? DateTime(now.year, now.month, 1);
    _endDate = widget.initialRange?.end ?? now;
  }

  Future<void> _pickSingleDate({
    required DateTime initialDate,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null) {
      onSelected(picked);
    }
  }

  void _applyPreset(DateTime start, DateTime end) {
    setState(() {
      _startDate = start;
      _endDate = end;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final borderColor = isDark ? GmiColors.darkBorder : GmiColors.lightBorder;
    final now = DateTime.now();

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: GmiColors.primaryBlue.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.calendar_month_outlined,
              color: GmiColors.primaryBlue,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'Filtrar Período de Datas',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Escolha o intervalo ou selecione um atalho rápido:',
              style: TextStyle(fontSize: 13),
            ),
            const SizedBox(height: 14),

            // Atalhos rápidos
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('Este Mês'),
                  onPressed: () => _applyPreset(
                    DateTime(now.year, now.month, 1),
                    DateTime(now.year, now.month + 1, 0),
                  ),
                ),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('Mês Anterior'),
                  onPressed: () => _applyPreset(
                    DateTime(now.year, now.month - 1, 1),
                    DateTime(now.year, now.month, 0),
                  ),
                ),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('Últimos 30 Dias'),
                  onPressed: () => _applyPreset(
                    now.subtract(const Duration(days: 30)),
                    now,
                  ),
                ),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: const Text('Ano 2026'),
                  onPressed: () => _applyPreset(
                    DateTime(2026, 1, 1),
                    DateTime(2026, 12, 31),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),

            // Campos de Seleção de Data Inicial e Data Final
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: () => _pickSingleDate(
                      initialDate: _startDate,
                      onSelected: (d) => setState(() => _startDate = d),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Data Inicial',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 16, color: GmiColors.primaryBlue),
                              const SizedBox(width: 8),
                              Text(
                                _dateFormat.format(_startDate),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: InkWell(
                    onTap: () => _pickSingleDate(
                      initialDate: _endDate,
                      onSelected: (d) => setState(() => _endDate = d),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Data Final',
                            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 16, color: GmiColors.primaryBlue),
                              const SizedBox(width: 8),
                              Text(
                                _dateFormat.format(_endDate),
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop(
              DateTimeRange(start: _startDate, end: _endDate),
            );
          },
          child: const Text('Aplicar Filtro'),
        ),
      ],
    );
  }
}
