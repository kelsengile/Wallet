import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../core/screens/settings.dart';
import '../core/themes.dart';
import '../features/finance.dart';

/// Keeps the home screen widget in the app's colors and opens the
/// add pop-up that was tapped on it.
class HomeWidgetLink extends StatefulWidget {
  final Widget child;
  const HomeWidgetLink({super.key, required this.child});

  @override
  State<HomeWidgetLink> createState() => _HomeWidgetLinkState();
}

class _HomeWidgetLinkState extends State<HomeWidgetLink> {
  static const _channel = MethodChannel('wallet/widget');
  static final bool _supported = Platform.isAndroid || Platform.isIOS;

  @override
  void initState() {
    super.initState();
    if (!_supported) return;
    AppSettings.instance.addListener(_queueColors);
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'open') await _openPending();
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _openPending());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Theme.of(context); // run again when the theme changes
    _queueColors();
  }

  @override
  void dispose() {
    if (_supported) {
      AppSettings.instance.removeListener(_queueColors);
      _channel.setMethodCallHandler(null);
    }
    super.dispose();
  }

  void _queueColors() {
    if (!_supported) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _pushColors());
  }

  Future<void> _pushColors() async {
    if (!mounted) return;
    final accent = AppTheme.accentOf(context);
    await _channel.invokeMethod('colors', {
      'bg': accent.background.toARGB32(),
      'fg': accent.foreground.toARGB32(),
      // Same blend as the small buttons above the + button.
      for (final type in TransactionColorType.values)
        type.name: Color.alphaBlend(
          AppSettings.instance.transactionColor(type).withValues(alpha: 0.3),
          accent.background,
        ).toARGB32(),
    });
  }

  Future<void> _openPending() async {
    final name = await _channel.invokeMethod<String>('takeAction');
    if (name == null || !mounted) return;
    for (final type in TransactionColorType.values) {
      if (type.name == name) showTransactionSheet(context, type);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}