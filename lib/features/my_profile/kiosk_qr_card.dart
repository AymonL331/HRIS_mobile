import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../shared/tokens.dart';

/// MY KIOSK QR (server migration 141, web MyKioskQr / KioskQrCard): show it to
/// the camera of any branch's kiosk, then clock in or out with the face. The QR
/// is drawn here from the signed `code` the server sends — black on white in
/// both themes, because a kiosk camera reads dark-on-light. Tap to enlarge.
class MyKioskQr extends StatefulWidget {
  final Future<Map<String, dynamic>> Function() load;

  const MyKioskQr({super.key, required this.load});

  @override
  State<MyKioskQr> createState() => _MyKioskQrState();
}

class _MyKioskQrState extends State<MyKioskQr> {
  Map<String, dynamic>? _data;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final d = await widget.load();
      if (mounted) setState(() => _data = d);
    } catch (_) {
      if (mounted) setState(() => _error = 'Could not load your QR code.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _enlarge(String code, String name, String idText) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.white,
        insetPadding: const EdgeInsets.all(HrisSpace.s4),
        child: InkWell(
          onTap: () => Navigator.of(ctx).pop(),
          child: Padding(
            padding: const EdgeInsets.all(HrisSpace.s4),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                QrImageView(
                  key: const Key('kiosk_qr_large'),
                  data: code,
                  // As big as the phone allows, leaving room for the name below.
                  size: math.min(MediaQuery.of(ctx).size.width - 96, MediaQuery.of(ctx).size.height * 0.55),
                  backgroundColor: Colors.white,
                  semanticsLabel: 'Kiosk QR code of $name, enlarged',
                ),
                const SizedBox(height: HrisSpace.s2),
                Text(name, style: const TextStyle(color: Colors.black, fontSize: 18, fontWeight: FontWeight.w600)),
                if (idText.isNotEmpty) Text(idText, style: const TextStyle(color: Colors.black54)),
                const SizedBox(height: HrisSpace.s2),
                const Text('Tap to close', style: TextStyle(color: Colors.black54, fontSize: 12)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = HrisTokens.of(context);
    if (_loading) {
      return const Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    final code = '${_data?['code'] ?? ''}';
    if (_error != null || code.isEmpty) {
      return Row(
        children: [
          Expanded(
            child: Text(_error ?? 'No QR code yet.', style: TextStyle(fontSize: HrisType.sm, color: t.text2)),
          ),
          TextButton(onPressed: _fetch, child: const Text('Try again')),
        ],
      );
    }
    final e = (_data?['employee'] as Map?)?.cast<String, dynamic>() ?? const {};
    final name = '${e['first_name'] ?? ''} ${e['last_name'] ?? ''}'.trim();
    final idText = '${e['id_card_no'] ?? e['employee_code'] ?? ''}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Semantics(
          button: true,
          label: 'Enlarge the QR code',
          child: InkWell(
            key: const Key('kiosk_qr'),
            onTap: () => _enlarge(code, name, idText),
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(6),
              child: QrImageView(data: code, size: 132, backgroundColor: Colors.white, semanticsLabel: 'Kiosk QR code of $name'),
            ),
          ),
        ),
        const SizedBox(width: HrisSpace.s3),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: TextStyle(fontSize: HrisType.md, fontWeight: HrisType.semibold, color: t.text)),
              if (idText.isNotEmpty) Text(idText, style: TextStyle(fontSize: HrisType.sm, color: t.text2)),
              const SizedBox(height: HrisSpace.s1),
              Text('Tap the code to make it bigger.', style: TextStyle(fontSize: HrisType.xs, color: t.text2)),
            ],
          ),
        ),
      ],
    );
  }
}
