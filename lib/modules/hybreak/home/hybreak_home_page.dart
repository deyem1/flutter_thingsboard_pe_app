import 'package:flutter/material.dart';
import 'package:thingsboard_app/core/context/tb_context.dart';
import 'package:thingsboard_app/core/context/tb_context_widget.dart';

class HybreakHomePage extends TbContextWidget {
  HybreakHomePage(TbContext tbContext, {super.key}) : super(tbContext);

  @override
  State<StatefulWidget> createState() => _HybreakHomePageState();
}

class _HybreakHomePageState extends TbContextState<HybreakHomePage> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hybreak')),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: MediaQuery.of(context).size.width < 600 ? 2 : 3,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        children: [
          _card(context, Icons.nfc, 'NFC Read/Write', () => navigateTo('/hybreak/nfc')),
          _card(context, Icons.qr_code_scanner, 'Scan QR Code', () => navigateTo('/qrCodeScan')),
          _card(context, Icons.speed, 'Test Valve', () {}),
          _card(context, Icons.settings, 'Commission Valve', () {}),
        ],
      ),
    );
  }

  Widget _card(BuildContext context, IconData icon, String title, VoidCallback onTap) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 40),
              const SizedBox(height: 8),
              Text(title, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}


