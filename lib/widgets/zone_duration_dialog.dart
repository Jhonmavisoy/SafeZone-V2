import 'package:flutter/material.dart';
import '../models/zone_model.dart';

class ZoneDurationDialog extends StatefulWidget {
  final int initialValue;
  final DurationUnit initialUnit;

  const ZoneDurationDialog({
    super.key,
    required this.initialValue,
    required this.initialUnit,
  });

  @override
  State<ZoneDurationDialog> createState() => _ZoneDurationDialogState();
}

class _ZoneDurationDialogState extends State<ZoneDurationDialog> {
  late int _value;
  late DurationUnit _unit;

  @override
  void initState() {
    super.initState();
    _value = widget.initialValue;
    _unit = widget.initialUnit;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar Duración'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  initialValue: _value.toString(),
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Valor'),
                  onChanged: (val) {
                    setState(() {
                      _value = int.tryParse(val) ?? _value;
                    });
                  },
                ),
              ),
              const SizedBox(width: 16),
              DropdownButton<DurationUnit>(
                value: _unit,
                items: DurationUnit.values
                    .map((u) => DropdownMenuItem(
                          value: u,
                          child: Text(u == DurationUnit.hours ? 'Horas' : 'Días'),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _unit = val);
                  }
                },
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        ElevatedButton(
          onPressed: () {
            // Need the result class
            Navigator.of(context).pop(DurationResult(_value, _unit));
          },
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}

class DurationResult {
  final int value;
  final DurationUnit unit;
  DurationResult(this.value, this.unit);
}
