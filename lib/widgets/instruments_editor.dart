import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:insafehands/config/app_theme.dart';
import 'package:insafehands/models/work_permit_form_state.dart';
import 'package:insafehands/widgets/app_snack.dart';

/// Add / list tools & instruments for a work permit — mirrors MobileWeb card.
class InstrumentsEditor extends StatefulWidget {
  const InstrumentsEditor({
    super.key,
    required this.instruments,
    required this.onChanged,
  });

  final List<WorkPermitInstrument> instruments;
  final VoidCallback onChanged;

  @override
  State<InstrumentsEditor> createState() => _InstrumentsEditorState();
}

class _InstrumentsEditorState extends State<InstrumentsEditor> {
  final _nameController = TextEditingController();
  final _qtyController = TextEditingController(text: '0');

  @override
  void dispose() {
    _nameController.dispose();
    _qtyController.dispose();
    super.dispose();
  }

  void _add() {
    final name = _nameController.text.trim();
    final qty = int.tryParse(_qtyController.text.trim()) ?? 0;
    if (name.isEmpty || qty <= 0) {
      AppSnack.error(
        context,
        'Enter instrument name and quantity',
        title: 'Required',
      );
      return;
    }
    widget.instruments.add(
      WorkPermitInstrument(instrumentName: name, qty: qty),
    );
    _nameController.clear();
    _qtyController.text = '0';
    widget.onChanged();
    setState(() {});
  }

  void _remove(int index) {
    widget.instruments.removeAt(index);
    widget.onChanged();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade300),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Instrument Name *',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.brandBlue,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              hintText: 'Instrument Name',
              filled: true,
              fillColor: AppColors.inputFill,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Quantity of instruments *',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: AppColors.brandBlue,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _qtyController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    hintText: '0',
                    filled: true,
                    fillColor: AppColors.inputFill,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Material(
                color: const Color(0xFF2E7D32),
                borderRadius: BorderRadius.circular(10),
                child: InkWell(
                  onTap: _add,
                  borderRadius: BorderRadius.circular(10),
                  child: const SizedBox(
                    width: 48,
                    height: 48,
                    child: Icon(Icons.add, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          if (widget.instruments.isNotEmpty) ...[
            const SizedBox(height: 16),
            ...List.generate(widget.instruments.length, (index) {
              final item = widget.instruments[index];
              return Container(
                width: double.infinity,
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.inputFill,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey.shade300),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.blue.shade200),
                          ),
                          child: Text(
                            'Qty: ${item.qty}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: () => _remove(index),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.danger,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.instrumentName,
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
