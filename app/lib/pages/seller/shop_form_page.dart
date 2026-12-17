import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/results.dart';
import '../../models/shop.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';

/// [ลูกค้า/ผู้ขาย] ฟอร์มร้าน: shopId == null → ขอเปิดร้านใหม่, มีค่า → แก้ไขร้าน
class ShopFormPage extends StatelessWidget {
  const ShopFormPage({super.key, this.shopId});
  final int? shopId;

  @override
  Widget build(BuildContext context) {
    final isNew = shopId == null;
    return Scaffold(
      appBar: AppBar(title: Text(isNew ? 'ขอเปิดร้าน' : 'ข้อมูลร้าน')),
      body: isNew
          ? const _ShopForm()
          : AsyncView<ShopDetail>(
              load: () => Repo.instance.getShop(shopId!),
              builder: (context, d, _) => _ShopForm(shop: d.shop),
            ),
    );
  }
}

class _ShopForm extends StatefulWidget {
  const _ShopForm({this.shop});
  final Shop? shop;

  @override
  State<_ShopForm> createState() => _ShopFormState();
}

class _ShopFormState extends State<_ShopForm> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.shop?.name);
  late final _desc = TextEditingController(text: widget.shop?.description);
  late final _phone = TextEditingController(text: widget.shop?.phone);
  late final _address = TextEditingController(text: widget.shop?.address);
  late String _category = widget.shop?.category ?? shopCategories.first;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _desc, _phone, _address]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final draft = Shop(
      id: widget.shop?.id ?? 0,
      name: _name.text.trim(),
      description: _desc.text.trim(),
      category: _category,
      phone: _phone.text.trim().isEmpty ? null : _phone.text.trim(),
      address: _address.text.trim().isEmpty ? null : _address.text.trim(),
    );
    try {
      if (widget.shop == null) {
        await Repo.instance.openShop(draft);
        if (mounted) showMessage(context, 'ส่งคำขอแล้ว รอผู้ดูแลระบบอนุมัติ');
      } else {
        await Repo.instance.updateShop(widget.shop!.id, draft);
        if (mounted) showMessage(context, 'บันทึกแล้ว');
      }
      if (mounted) Navigator.maybePop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextFormField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'ชื่อร้าน *'),
            validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อร้าน' : null,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(labelText: 'หมวดหมู่'),
            items: [for (final c in shopCategories) DropdownMenuItem(value: c, child: Text(c))],
            onChanged: (v) => setState(() => _category = v ?? _category),
          ),
          const SizedBox(height: 12),
          TextFormField(controller: _desc, maxLines: 3, decoration: const InputDecoration(labelText: 'รายละเอียดร้าน')),
          const SizedBox(height: 12),
          TextFormField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'เบอร์โทร')),
          const SizedBox(height: 12),
          TextFormField(controller: _address, decoration: const InputDecoration(labelText: 'ที่ตั้งร้าน')),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _save,
            child: Text(widget.shop == null ? 'ส่งคำขอเปิดร้าน' : 'บันทึก'),
          ),
        ],
      ),
    );
  }
}
