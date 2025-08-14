import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_nfc_kit/flutter_nfc_kit.dart';
import 'package:ndef/ndef.dart' as ndef;
import 'package:lottie/lottie.dart';
import 'package:thingsboard_app/modules/hybreak/shared/hybreak_theme.dart';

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
  String _lastReadText = '';
  String _currentReadText = '';
  bool _isBusy = false;
  _ReadState _readState = _ReadState.idle;
  _WriteState _writeState = _WriteState.idle;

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
      _readState = _ReadState.searching;
    });

    try {
      await FlutterNfcKit.poll(
        timeout: const Duration(seconds: 20),
        iosAlertMessage: 'Hold your NFC tag near the phone',
      );

      final records = await FlutterNfcKit.readNDEFRecords();

      final buffer = StringBuffer();
      buffer.writeln('Found ${records.length} record${records.length == 1 ? '' : 's'}');
      String? firstText;
      for (var i = 0; i < records.length; i++) {
        final r = records[i];
        final decoded = _decodeRecord(r);
        if (firstText == null && r is ndef.TextRecord) {
          firstText = r.text;
        }
        buffer.writeln('• $decoded');
      }

      setState(() {
        _statusText = 'Read successful';
        _lastReadText = _currentReadText;
        _currentReadText = firstText ?? '';
        _outputText = buffer.toString();
        _readState = _ReadState.success;
      });
    } catch (e) {
      await FlutterNfcKit.finish(iosErrorMessage: 'Read error');
      setState(() {
        _statusText = 'Error: $e';
        _readState = _ReadState.fail;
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

    final minPres = _minPressureController.text.trim();
    final maxPres = _maxPressureController.text.trim();
    final maxDiff = _maxDiffController.text.trim();
    final minLock = _minLockPressureController.text.trim();
    final lockDur = _lockDurationController.text.trim();
    final text = 'I1=$minPres,I2=$maxPres,I3=$maxDiff,I4=$minLock,I5=$lockDur';

    setState(() {
      _isBusy = true;
      _statusText = 'Writing tag...';
      _outputText = '';
      _writeState = _WriteState.writing;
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
        _writeState = _WriteState.success;
      });
    } catch (e) {
      try {
        await FlutterNfcKit.finish(iosErrorMessage: 'Write error');
      } catch (_) {}
      setState(() {
        _statusText = 'Error: $e';
        _writeState = _WriteState.fail;
      });
    } finally {
      setState(() {
        _isBusy = false;
      });
    }
  }

  void _validateForm() {
    final minPres = double.tryParse(_minPressureController.text.trim());
    final maxPres = double.tryParse(_maxPressureController.text.trim());
    final maxDiff = double.tryParse(_maxDiffController.text.trim());
    final minLock = double.tryParse(_minLockPressureController.text.trim());
    final lockDur = int.tryParse(_lockDurationController.text.trim());

    List<String> errors = [];
    if (minPres == null || minPres < 0) errors.add('I1 Min Pressure must be >= 0');
    if (maxPres == null || (minPres != null && maxPres < minPres)) errors.add('I2 Max Pressure must be >= I1');
    if (maxDiff == null || maxDiff < 0) errors.add('I3 Max Diff must be >= 0');
    if (minLock == null || minLock < 0) errors.add('I4 Min Lock Pres must be >= 0');
    if (lockDur == null || lockDur < 0) errors.add('I5 Lock Dur must be >= 0');

    if (errors.isEmpty) {
      _showSnack('Validation passed');
    } else {
      _showSnack(errors.join('\n'));
    }
  }

  void _copyToClipboard(String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    _showSnack('$label copied');
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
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

  Widget _vField(String label, TextEditingController controller, {bool number = false}) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        filled: true,
        fillColor: Colors.indigo.shade50,
      ),
      keyboardType: number ? TextInputType.number : const TextInputType.numberWithOptions(decimal: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Row(children: [Icon(Icons.nfc), SizedBox(width: 12), Text('Hybreak NFC', style: TextStyle(fontSize: 20))]),
          bottom: const TabBar(tabs: [Tab(text: 'Read'), Tab(text: 'Write')]),
        ),
        body: TabBarView(
          children: [
            // Read tab
            SingleChildScrollView(
              padding: const EdgeInsets.all(HybreakTheme.gapLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _ReadAnimation(state: _readState),
                  const SizedBox(height: HybreakTheme.gapLg),
                  Wrap(
                    spacing: HybreakTheme.gapSm,
                    alignment: WrapAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        style: HybreakTheme.primaryButton(context),
                        onPressed: _isBusy ? null : _readNdef,
                        icon: const Icon(Icons.nfc),
                        label: const Text('Read Tag'),
                      ),
                    ],
                  ),
                  const SizedBox(height: HybreakTheme.gapLg),
                  Text('Before', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: HybreakTheme.gapSm),
                  _GlassCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SelectableText(
                            _lastReadText.isEmpty ? '—' : _lastReadText,
                            style: const TextStyle(fontFamily: 'Courier'),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy',
                          icon: const Icon(Icons.copy),
                          onPressed: _lastReadText.isEmpty ? null : () => _copyToClipboard(_lastReadText, 'Before text'),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: HybreakTheme.gapLg),
                  Text('After', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: HybreakTheme.gapSm),
                  _GlassCard(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: SelectableText(
                            _currentReadText.isEmpty ? '—' : _currentReadText,
                            style: const TextStyle(fontFamily: 'Courier'),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy',
                          icon: const Icon(Icons.copy),
                          onPressed: _currentReadText.isEmpty ? null : () => _copyToClipboard(_currentReadText, 'After text'),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: HybreakTheme.gapLg),
                  Text('Raw', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: HybreakTheme.gapSm),
                  _GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SingleChildScrollView(
                          scrollDirection: Axis.vertical,
                          child: SelectableText(
                            _outputText.isEmpty ? 'No data yet.' : _outputText,
                            style: const TextStyle(fontFamily: 'Courier'),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: _outputText.isEmpty ? null : () => _copyToClipboard(_outputText, 'Raw'),
                            icon: const Icon(Icons.copy),
                            label: const Text('Copy'),
                          ),
                        )
                      ],
                    ),
                  ),
                ],
              ),
            ),
            // Write tab
            SingleChildScrollView(
              padding: const EdgeInsets.all(HybreakTheme.gapLg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Icon(
                        switch (_writeState) {
                          _WriteState.writing => Icons.sync,
                          _WriteState.success => Icons.check_circle,
                          _WriteState.fail => Icons.error,
                          _ => Icons.radio_button_unchecked,
                        },
                        color: switch (_writeState) {
                          _WriteState.success => Colors.green,
                          _WriteState.fail => Colors.red,
                          _ => Colors.grey,
                        },
                      ),
                      const SizedBox(width: HybreakTheme.gapSm),
                      Text(_statusText),
                    ],
                  ),
                  const SizedBox(height: HybreakTheme.gapLg),
                  _GlassCard(
                    child: Column(
                      children: [
                        _vField('I1 • Min Pressure (mbar)', _minPressureController),
                        const SizedBox(height: HybreakTheme.gapSm),
                        _vField('I2 • Max Pressure (mbar)', _maxPressureController),
                        const SizedBox(height: HybreakTheme.gapSm),
                        _vField('I3 • Max Differential (mbar)', _maxDiffController),
                        const SizedBox(height: HybreakTheme.gapSm),
                        _vField('I4 • Min Lock Pressure (mbar)', _minLockPressureController),
                        const SizedBox(height: HybreakTheme.gapSm),
                        _vField('I5 • Lock Duration (s)', _lockDurationController, number: true),
                      ],
                    ),
                  ),
                  const SizedBox(height: HybreakTheme.gapLg),
                  Wrap(
                    spacing: HybreakTheme.gapSm,
                    runSpacing: HybreakTheme.gapSm,
                    alignment: WrapAlignment.center,
                    children: [
                      ElevatedButton.icon(
                        style: HybreakTheme.primaryButton(context),
                        onPressed: _isBusy ? null : _writeConfig,
                        icon: const Icon(Icons.save),
                        label: const Text('Write to Tag'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _isBusy ? null : _validateForm,
                        icon: const Icon(Icons.verified_outlined),
                        label: const Text('Validate'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _ReadState { idle, searching, success, fail }
enum _WriteState { idle, writing, success, fail }

class _ReadAnimation extends StatelessWidget {
  const _ReadAnimation({required this.state});

  final _ReadState state;

  @override
  Widget build(BuildContext context) {
    final String? url = switch (state) {
      _ReadState.searching => 'https://lottie.host/7809b48b-b525-4071-a973-e9cb69b7250e/08Ibw1twUg.lottie',
      _ReadState.success => 'https://lottie.host/a54d203e-cdb8-4fd6-a5df-c0955efc7ae7/GVI8IxCP4h.lottie',
      _ReadState.fail => 'https://lottie.host/276a04e2-7138-4e65-b482-bdb481ec25c0/9pr62y48vi.lottie',
      _ReadState.idle => null,
    };

    if (url == null) return const SizedBox.shrink();

    return SizedBox(
      height: 140,
      child: Lottie.network(url),
    );
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.8),
        borderRadius: BorderRadius.circular(HybreakTheme.radiusLg),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
        border: Border.all(color: Colors.black12),
      ),
      padding: const EdgeInsets.all(HybreakTheme.gapLg),
      child: child,
    );
  }
}


