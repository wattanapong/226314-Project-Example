import 'package:flutter/material.dart';

import '../../data/loyalty_repository.dart';
import '../../models/program.dart';
import '../../models/results.dart';
import '../../widgets/async_view.dart';
import '../../widgets/common.dart';
import '../../widgets/stamp_progress.dart';

/// [ผู้ขาย] หลังสแกน QR: ให้แต้มตามการซื้อ (grant) หรือ แลกรางวัล
class GrantPage extends StatefulWidget {
  const GrantPage({super.key, required this.shopId, required this.memberCode});
  final int shopId;
  final String memberCode;

  @override
  State<GrantPage> createState() => _GrantPageState();
}

class _GrantPageState extends State<GrantPage> {
  int _version = 0;

  Future<void> _openEarn(ProgramBalance b) async {
    final result = await showModalBottomSheet<PointResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _EarnSheet(shopId: widget.shopId, memberCode: widget.memberCode, program: b.program),
    );
    if (result != null && mounted) {
      showMessage(context, result.message);
      setState(() => _version++);
    }
  }

  Future<void> _redeem(ProgramBalance b) async {
    final ok = await confirmDialog(context,
        title: 'แลกรางวัล', message: 'มอบ ${b.program.rewardName} 1 สิทธิ์\nใช้ ${b.program.pointsRequired} ${b.program.unitLabel}', ok: 'แลก');
    if (!ok) return;
    try {
      final r = await Repo.instance.redeem(widget.shopId, memberCode: widget.memberCode, programId: b.program.id);
      if (!mounted) return;
      showMessage(context, r.message);
      setState(() => _version++);
    } catch (e) {
      if (mounted) showMessage(context, '$e', error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ให้แต้ม / แลกรางวัล')),
      body: AsyncView<MemberLookup>(
        key: ValueKey(_version),
        load: () => Repo.instance.lookupMember(widget.shopId, widget.memberCode),
        builder: (context, m, reload) {
          final text = Theme.of(context).textTheme;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text(m.customerName.characters.first)),
                  title: Text(m.customerName, style: text.titleMedium),
                  subtitle: Text('รหัสสมาชิก ${m.memberCode}'),
                ),
              ),
              const SizedBox(height: 8),
              if (m.balances.isEmpty) const EmptyView(icon: Icons.loyalty_outlined, message: 'ร้านยังไม่มีกติกาที่เปิดใช้'),
              for (final b in m.balances)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(b.program.name, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                          Text(b.program.ruleText, style: text.bodySmall),
                          const SizedBox(height: 12),
                          StampProgress(
                            pointsInRound: b.points % b.program.pointsRequired,
                            pointsRequired: b.program.pointsRequired,
                            size: 20,
                          ),
                          const SizedBox(height: 8),
                          Text('สะสม ${b.points} ${b.program.unitLabel} · แลกได้ ${b.rewardsAvailable} สิทธิ์'),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: FilledButton.icon(
                                  onPressed: () => _openEarn(b),
                                  icon: const Icon(Icons.add),
                                  label: const Text('ให้แต้ม'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: b.rewardsAvailable > 0 ? () => _redeem(b) : null,
                                  icon: const Icon(Icons.card_giftcard),
                                  label: const Text('แลกรางวัล'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// แผ่นกรอกจำนวน/ยอดเงิน แล้วยืนยันให้แต้ม
class _EarnSheet extends StatefulWidget {
  const _EarnSheet({required this.shopId, required this.memberCode, required this.program});
  final int shopId;
  final String memberCode;
  final Program program;

  @override
  State<_EarnSheet> createState() => _EarnSheetState();
}

class _EarnSheetState extends State<_EarnSheet> {
  final _value = TextEditingController(text: '1');
  bool _saving = false;

  bool get _isAmount => widget.program.earnMode == EarnMode.amount;
  int get _points => widget.program.pointsFor(
        qty: _isAmount ? null : int.tryParse(_value.text),
        amount: _isAmount ? double.tryParse(_value.text) : null,
      );

  @override
  void dispose() {
    _value.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    setState(() => _saving = true);
    try {
      final r = await Repo.instance.earn(
        widget.shopId,
        memberCode: widget.memberCode,
        programId: widget.program.id,
        qty: _isAmount ? null : int.tryParse(_value.text),
        amount: _isAmount ? double.tryParse(_value.text) : null,
      );
      if (mounted) Navigator.pop(context, r);
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        showMessage(context, '$e', error: true);
      }
    }
  }

  void _step(int delta) {
    final v = (int.tryParse(_value.text) ?? 0) + delta;
    setState(() => _value.text = '${v < 1 ? 1 : v}');
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.program;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('ให้แต้ม: ${p.name}', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Row(
            children: [
              if (!_isAmount) IconButton.filledTonal(onPressed: () => _step(-1), icon: const Icon(Icons.remove)),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _value,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  keyboardType: TextInputType.numberWithOptions(decimal: _isAmount),
                  style: Theme.of(context).textTheme.headlineSmall,
                  decoration: InputDecoration(labelText: _isAmount ? 'ยอดซื้อ (บาท)' : 'จำนวน (${p.unitLabel})'),
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 8),
              if (!_isAmount) IconButton.filledTonal(onPressed: () => _step(1), icon: const Icon(Icons.add)),
            ],
          ),
          const SizedBox(height: 12),
          Text('ลูกค้าจะได้ +$_points ${p.unitLabel}', textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: (_points > 0 && !_saving) ? _confirm : null,
            child: Text(_saving ? 'กำลังบันทึก...' : 'ยืนยันให้แต้ม'),
          ),
        ],
      ),
    );
  }
}
