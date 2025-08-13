import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:ndef/ndef.dart' as ndef;

class HybreakNfcPage extends StatefulWidget {
  const HybreakNfcPage({super.key});

  @override
  State<HybreakNfcPage> createState() => _HybreakNfcPageState();
}

class _HybreakNfcPageState extends State<HybreakNfcPage> {
  final TextEditingController _minPressureController = TextEditingController();
  final TextEditingController _maxPressureController = TextEditingController();
  final TextEditingController _maxDiffController = TextEditingController();
  final TextEditingController _minLockPressureController = TextEditingController();
  final TextEditingController _lockDurationController = TextEditingController();

  String _statusText = 'Idle';
  String _outputText = '';
  bool _isBusy = false;

  @override
  void dispose() {
    _minPressureController.dispose();
    _maxPressureController.dispose();
    _maxDiffController.dispose();
    _minLockPressureController.dispose();
    _lockDurationController.dispose();
    super.dispose();
  }

  Future<void> _readNdef() async {
    if (_isBusy) return;
    setState(() {
      _isBusy = true;
      _statusText = 'Reading tag...';
      _outputText = '';
    });

    try {
      await FlutterNfcKit.poll(
        timeout: const Duration(seconds: 20),
        iosAlertMessage: 'Hold your NFC tag near the phone',
      );

      final records = await FlutterNfcKit.readNDEFRecords();

      final buffer = StringBuffer();
      buffer.writeln('Found ${records.length} record${records.length == 1 ? '' : 's'}');
      for (var i = 0; i < records.length; i++) {
        final r = records[i];
        buffer.writeln('• Record ${i + 1}');
        final decoded = _decodeRecord(r);
        buffer.writeln('  $decoded');
        buffer.writeln();
      }

      setState(() {
        _statusText = 'Read successful';
        _outputText = buffer.toString();
      });
    } catch (e) {
      await FlutterNfcKit.finish(iosErrorMessage: 'Read error');
      setState(() {
        _statusText = 'Error: $e';
      });
    } finally {
      try {
        await FlutterNfcKit.finish(iosAlertMessage: 'Done');
      } catch (_) {}
      setState(() {
        _isBusy = false;
      });
    }
  }

  Future<void> _writeConfig() async {
    if (_isBusy) return;

    final minPres = _minPressureController.text;
    final maxPres = _maxPressureController.text;
    final maxDiff = _maxDiffController.text;
    final minLock = _minLockPressureController.text;
    final lockDur = _lockDurationController.text;
    final text = 'minpres=$minPres,maxpres=$maxPres,maxdiff=$maxDiff,minlocpres=$minLock,locdur=$lockDur';

    setState(() {
      _isBusy = true;
      _statusText = 'Writing tag...';
      _outputText = '';
    });

    try {
      final tag = await FlutterNfcKit.poll(
        timeout: const Duration(seconds: 20),
        iosAlertMessage: 'Hold your NFC tag near the phone',
      );

      if (tag.ndefWritable != true) {
        setState(() {
          _statusText = 'Tag not writable';
        });
        await FlutterNfcKit.finish();
        return;
      }

      final record = ndef.TextRecord(language: 'en', text: text);
      await FlutterNfcKit.writeNDEFRecords(<ndef.NDEFRecord>[record]);
      await FlutterNfcKit.finish(iosAlertMessage: 'Write done');
      setState(() {
        _statusText = 'Write successful';
      });
    } catch (e) {
      try {
        await FlutterNfcKit.finish(iosErrorMessage: 'Write error');
      } catch (_) {}
      setState(() {
        _statusText = 'Error: $e';
      });
    } finally {
      setState(() {
        _isBusy = false;
      });
    }
  }

  String _decodeRecord(dynamic r) {
    if (r is ndef.TextRecord) {
      return 'Text: ${r.text}';
    }
    if (r is ndef.UriRecord) {
      return 'URI: ${r.uriString}';
    }
    try {
      final payload = (r.payload as List<int>?);
      if (payload == null) return 'Unknown record';
      return 'Raw: ${base64.encode(payload)}';
    } catch (_) {
      return 'Unknown record';
    }
  }

  String _bytesToAscii(List<int>? data) {
    if (data == null || data.isEmpty) return '';
    return ascii.decode(data, allowInvalid: true);
  }

  Widget _buildField(String label, TextEditingController controller) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: TextField(
          controller: controller,
          decoration: InputDecoration(
            labelText: label,
            filled: true,
            fillColor: Colors.indigo.shade50,
          ),
          keyboardType: TextInputType.number,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.nfc),
            SizedBox(width: 12),
            Text('Hybreak NFC', style: TextStyle(fontSize: 20)),
          ],
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    Row(children: [
                      _buildField('Min Pressure', _minPressureController),
                      _buildField('Max Pressure', _maxPressureController),
                    ]),
                    const SizedBox(height: 8),
                    Row(children: [
                      _buildField('Max Diff', _maxDiffController),
                      _buildField('Min Lock Pres', _minLockPressureController),
                      _buildField('Lock Dur', _lockDurationController),
                    ]),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton.icon(
                  onPressed: _isBusy ? null : _readNdef,
                  icon: const Icon(Icons.nfc),
                  label: const Text('Read'),
                ),
                ElevatedButton.icon(
                  onPressed: _isBusy ? null : _writeConfig,
                  icon: const Icon(Icons.save),
                  label: const Text('Write'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('Status: $_statusText', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Expanded(
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: SingleChildScrollView(
                  child: Text(
                    _outputText.isEmpty ? 'No data yet.' : _outputText,
                    style: const TextStyle(fontFamily: 'Courier'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


