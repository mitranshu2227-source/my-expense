import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_strings.dart';
import '../providers/settings_provider.dart';

enum PinMode { unlock, set, verify }

class PinScreen extends StatefulWidget {
  final PinMode mode;
  const PinScreen({super.key, required this.mode});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  static const int _len = 4;
  String _entry = '';
  String? _first;
  String? _errorKey;
  bool _busy = false;

  String get _titleKey {
    switch (widget.mode) {
      case PinMode.unlock:
        return 'enter_pin';
      case PinMode.verify:
        return 'enter_current_pin';
      case PinMode.set:
        return _first == null ? 'create_pin' : 'confirm_pin';
    }
  }

  void _onDigit(String d) {
    if (_busy || _entry.length >= _len) return;
    setState(() {
      _entry += d;
      _errorKey = null;
    });
    if (_entry.length == _len) _submit();
  }

  void _onBackspace() {
    if (_busy || _entry.isEmpty) return;
    setState(() => _entry = _entry.substring(0, _entry.length - 1));
  }

  void _fail(String key) {
    HapticFeedback.vibrate();
    setState(() {
      _entry = '';
      _errorKey = key;
      _busy = false;
    });
  }

  Future<void> _submit() async {
    _busy = true;
    final settings = context.read<SettingsProvider>();
    final entry = _entry;
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;

    switch (widget.mode) {
      case PinMode.unlock:
        if (settings.verifyPin(entry)) {
          settings.unlock();
          return;
        }
        _fail('wrong_pin');
        break;
      case PinMode.verify:
        if (settings.verifyPin(entry)) {
          Navigator.of(context).pop(true);
          return;
        }
        _fail('wrong_pin');
        break;
      case PinMode.set:
        if (_first == null) {
          setState(() {
            _first = entry;
            _entry = '';
            _busy = false;
          });
          return;
        }
        if (_first == entry) {
          await settings.setPin(entry);
          if (!mounted) return;
          Navigator.of(context).pop(true);
          return;
        }
        _first = null;
        _fail('pin_mismatch');
        break;
    }
  }

  Widget _key(String label) {
    if (label.isEmpty) return const SizedBox(width: 76, height: 76);
    final isBack = label == 'back';
    return SizedBox(
      width: 76,
      height: 76,
      child: FilledButton.tonal(
        style: FilledButton.styleFrom(
          shape: const CircleBorder(),
          padding: EdgeInsets.zero,
        ),
        onPressed: () => isBack ? _onBackspace() : _onDigit(label),
        child: isBack
            ? const Icon(Icons.backspace_outlined)
            : Text(label,
                style:
                    const TextStyle(fontSize: 28, fontWeight: FontWeight.w600)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', 'back'],
    ];

    return Scaffold(
      appBar: widget.mode == PinMode.unlock
          ? null
          : AppBar(title: Text(context.tr('pin_lock'))),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_rounded, size: 52, color: cs.primary),
                const SizedBox(height: 16),
                Text(
                  context.tr(_titleKey),
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 22,
                  child: Text(
                    _errorKey == null ? '' : context.tr(_errorKey!),
                    style: TextStyle(color: cs.error),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(_len, (i) {
                    final filled = i < _entry.length;
                    return Container(
                      margin: const EdgeInsets.symmetric(horizontal: 8),
                      width: 16,
                      height: 16,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: filled ? cs.primary : Colors.transparent,
                        border: Border.all(color: cs.primary, width: 2),
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 32),
                for (final row in rows)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final k in row)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 9),
                            child: _key(k),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
