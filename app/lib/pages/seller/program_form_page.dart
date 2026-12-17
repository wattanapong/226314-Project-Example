import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/program.dart';
import '../../widgets/common.dart';

/// [ผู้ขาย] ตั้งกติกา/อัตราแลกแต้มเอง
/// ตัวอย่าง: หมาล่าไม้ละ 5 บาท ซื้อครบ 20 ไม้ แถม 1 ไม้ → unit, หน่วย "ไม้", ครบ 20, รางวัล "หมาล่า 1 ไม้"
class ProgramFormPage extends StatefulWidget {
  const ProgramFormPage({super.key, required this.shopId, this.program});
  final int shopId;
  final Program? program;

  @override
  State<ProgramFormPage> createState() => _ProgramFormPageState();
}

class _ProgramFormPageState extends State<ProgramFormPage> {
  final _formKey = GlobalKey<FormState>();
  late EarnMode _mode = widget.program?.earnMode ?? EarnMode.unit;
  late final _name = TextEditingController(text: widget.program?.name);
  late final _unit = TextEditingController(text: widget.program?.unitLabel ?? 'แต้ม');
  late final _perPoint = TextEditingController(text: widget.program?.amountPerPoint?.toStringAsFixed(0) ?? '50');
  late final _required = TextEditingController(text: '${widget.program?.pointsRequired ?? 10}');
  late final _reward = TextEditingController(text: widget.program?.rewardName);
  late bool _active = widget.program?.isActive ?? true;
  bool _saving = false;

  @override
  void dispose() {
    for (final c in [_name, _unit, _perPoint, _required, _reward]) {
      c.dispose();
    }
    super.dispose();
  }

  /// กติกาที่กำลังกรอก (ใช้ทั้งพรีวิวและบันทึก)
  Program get _draft => Program(
        id: widget.program?.id ?? 0,
        shopId: widget.shopId,
        name: _name.text.trim(),
        earnMode: _mode,
        unitLabel: _unit.text.trim().isEmpty ? 'แต้ม' : _unit.text.trim(),
        amountPerPoint: _mode == EarnMode.amount ? double.tryParse(_perPoint.text) : null,
        pointsRequired: int.tryParse(_required.text) ?? 1,
        rewardName: _reward.text.trim(),
        isActive: _active,
      );

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      await Repo.instance.saveProgram(widget.shopId, _draft);
      if (!mounted) return;
      showMessage(context, 'บันทึกกติกาแล้ว');
      Navigator.maybePop(context, true);
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String? _positiveInt(String? v) => (int.tryParse(v ?? '') ?? 0) < 1 ? 'ต้องเป็นจำนวนเต็มตั้งแต่ 1' : null;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.program == null ? 'เพิ่มกติกา' : 'แก้ไขกติกา')),
      body: Form(
        key: _formKey,
        onChanged: () => setState(() {}), // อัปเดตพรีวิวทุกครั้งที่พิมพ์
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'ชื่อกติกา *', hintText: 'ซื้อครบ 20 ไม้ แถม 1 ไม้'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกชื่อกติกา' : null,
            ),
            const SizedBox(height: 16),
            const Text('นับแต้มจาก'),
            const SizedBox(height: 8),
            SegmentedButton<EarnMode>(
              segments: const [
                ButtonSegment(value: EarnMode.unit, label: Text('จำนวนชิ้น'), icon: Icon(Icons.numbers)),
                ButtonSegment(value: EarnMode.amount, label: Text('ยอดเงิน'), icon: Icon(Icons.payments_outlined)),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() => _mode = s.first),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _unit,
                    decoration: const InputDecoration(labelText: 'หน่วยแต้ม', hintText: 'ไม้ / แก้ว / แต้ม'),
                  ),
                ),
                if (_mode == EarnMode.amount) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _perPoint,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'กี่บาท = 1 แต้ม'),
                      validator: (v) => (double.tryParse(v ?? '') ?? 0) <= 0 ? 'ต้องมากกว่า 0' : null,
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _required,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'สะสมครบกี่แต้มจึงแลกได้ *'),
              validator: _positiveInt,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _reward,
              decoration: const InputDecoration(labelText: 'ของรางวัล *', hintText: 'หมาล่าหมู 1 ไม้'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'กรุณากรอกของรางวัล' : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('เปิดใช้งาน'),
              value: _active,
              onChanged: (v) => setState(() => _active = v),
            ),
            Card(
              color: scheme.secondaryContainer,
              child: ListTile(
                leading: const Icon(Icons.visibility_outlined),
                title: const Text('ลูกค้าจะเห็นว่า'),
                subtitle: Text(_draft.ruleText),
              ),
            ),
            const SizedBox(height: 24),
            FilledButton(onPressed: _saving ? null : _save, child: const Text('บันทึกกติกา')),
          ],
        ),
      ),
    );
  }
}
