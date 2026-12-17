import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/product.dart';
import '../../widgets/common.dart';

/// [ผู้ขาย] เพิ่ม/แก้ไขสินค้า (product == null → เพิ่มใหม่)
class ProductFormPage extends StatefulWidget {
  const ProductFormPage({super.key, required this.shopId, this.product});
  final int shopId;
  final Product? product;

  @override
  State<ProductFormPage> createState() => _ProductFormPageState();
}

class _ProductFormPageState extends State<ProductFormPage> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.product?.name);
  late final _price = TextEditingController(text: widget.product?.price.toStringAsFixed(0));
  late final _unit = TextEditingController(text: widget.product?.unitLabel ?? 'ชิ้น');
  late bool _active = widget.product?.isActive ?? true;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _price, _unit]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await Repo.instance.saveProduct(
        widget.shopId,
        Product(
          id: widget.product?.id ?? 0,
          shopId: widget.shopId,
          name: _name.text.trim(),
          price: double.parse(_price.text),
          unitLabel: _unit.text.trim(),
          isActive: _active,
        ),
      );
      if (!mounted) return;
      showMessage(context, 'บันทึกสินค้าแล้ว');
      Navigator.maybePop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.product == null ? 'เพิ่มสินค้า' : 'แก้ไขสินค้า')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'ชื่อสินค้า *'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อสินค้า' : null,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'ราคา (บาท) *'),
                    validator: (v) => (double.tryParse(v ?? '') ?? -1) < 0 ? 'ราคาไม่ถูกต้อง' : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextFormField(
                    controller: _unit,
                    decoration: const InputDecoration(labelText: 'หน่วย เช่น ไม้, แก้ว'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกหน่วย' : null,
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('แสดงในเมนู'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            const SizedBox(height: 16),
            FilledButton(onPressed: _saving ? null : _save, child: const Text('บันทึก')),
          ],
        ),
      ),
    );
  }
}
