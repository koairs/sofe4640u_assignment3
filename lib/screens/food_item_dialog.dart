import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../models/food_item.dart';

/// Dialog for adding a new food item or editing an existing one.
/// Returns the new or updated FoodItem, or null if cancelled.
class FoodItemDialog extends StatefulWidget {
  final FoodItem? item; // null = adding, otherwise editing this item

  const FoodItemDialog({super.key, this.item});

  @override
  State<FoodItemDialog> createState() => _FoodItemDialogState();
}

class _FoodItemDialogState extends State<FoodItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _costController;

  bool get _isEditing => widget.item != null;

  @override
  void initState() {
    super.initState();
    // Pre-fill the fields when editing.
    _nameController = TextEditingController(text: widget.item?.name ?? '');
    _costController = TextEditingController(
      text: widget.item?.cost.toStringAsFixed(2) ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _costController.dispose();
    super.dispose();
  }

  void _save() {
    // Runs every validator; stops if any field is invalid.
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      FoodItem(
        id: widget.item?.id, // keeps the same id when editing
        name: _nameController.text.trim(),
        cost: double.parse(_costController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(_isEditing ? 'Edit Item' : 'Add Item'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Name',
                border: OutlineInputBorder(),
              ),
              validator: (value) => (value == null || value.trim().isEmpty)
                  ? 'Name is required'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _costController,
              keyboardType:
              const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
              ],
              decoration: const InputDecoration(
                labelText: 'Cost',
                prefixText: '\$ ',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final cost = double.tryParse(value?.trim() ?? '');
                if (cost == null || cost <= 0) return 'Enter a cost above 0';
                return null;
              },
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(_isEditing ? 'Save' : 'Add'),
        ),
      ],
    );
  }
}