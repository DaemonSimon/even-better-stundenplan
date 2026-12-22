import '../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../components/app_bottom_nav.dart';
import '../services/mensa_service.dart';

/// Mensa: Speiseplan, Bestellung und QR-Code der SmartMensa – nativ, ohne
/// Browser.
class MensaPage extends StatefulWidget {
  const MensaPage({
    super.key,
    this.service,
    this.embedded = false,
    this.onLogin,
  });

  /// Nur für Tests injizierbar.
  final MensaService? service;

  /// Als Tab der Startseite: kein Zurück-Pfeil, Platz für die untere Leiste.
  final bool embedded;

  /// Öffnet die IServ-Anmeldung. Ohne Callback geht es zurück.
  final VoidCallback? onLogin;

  @override
  State<MensaPage> createState() => _MensaPageState();
}

class _MensaPageState extends State<MensaPage> {
  late final MensaService _service = widget.service ?? MensaClient();
  MensaData? _data;
  bool _loading = true;
  bool _offline = false;
  bool _needsLogin = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final cached = await MensaData.readCache();
    if (!mounted) return;
    if (cached != null) setState(() => _data = cached);
    await _load();
  }

  Future<void> _load([Future<MensaData> Function()? action]) async {
    setState(() {
      _loading = true;
      _error = null;
      _needsLogin = false;
    });
    try {
      final data = await (action ?? _service.fetch)();
      if (!mounted) return;
      setState(() {
        _data = data;
        _offline = false;
      });
    } on MensaNoCredentialsException {
      if (mounted) setState(() => _needsLogin = true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        if (_data != null) {
          _offline = true;
        } else {
          _error = e is MensaException
              ? e.message
              : context.l10n.theCafeteriaCouldNotBe;
        }
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<bool> _confirm(String text, String action) async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(context.l10n.cancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(action),
            ),
          ],
        ),
      ) ??
      false;

  Future<void> _order(MensaMeal meal) async {
    if (!await _confirm(context.l10n.bookNowBinding, context.l10n.book)) return;
    await _load(() => _service.submit(meal.orderForm!));
  }

  Future<void> _cancel(MensaMeal meal) async {
    if (!await _confirm(
      context.l10n.reallyCancelTheOrder,
      context.l10n.cancelOrder,
    )) {
      return;
    }
    await _load(() => _service.submit(meal.cancelForm!));
  }

  void _showLegend() {
    final d = _data;
    if (d == null) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        builder: (_, scroll) => ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          children: [
            Text(
              context.l10n.legend,
              style: Theme.of(ctx).textTheme.titleLarge,
            ),
            for (final (title, items) in [
              (context.l10n.allergens, d.allergens),
              (context.l10n.additives, d.additives),
            ]) ...[
              Padding(
                padding: const EdgeInsets.only(top: 16, bottom: 4),
                child: Text(
                  title,
                  style: Theme.of(ctx).textTheme.titleSmall?.copyWith(
                    color: Theme.of(ctx).colorScheme.primary,
                  ),
                ),
              ),
              for (final a in items)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                        width: 36,
                        child: Text(
                          a.code,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Expanded(child: Text(a.name)),
                    ],
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surfaceDim,
        automaticallyImplyLeading: !widget.embedded,
        title: Text(context.l10n.cafeteria),
        actions: [
          IconButton(
            key: const Key('mensaLegend'),
            tooltip: context.l10n.legend,
            icon: const Icon(Icons.info_outline),
            onPressed: _data == null ? null : _showLegend,
          ),
        ],
      ),
      body: RefreshIndicator(onRefresh: _load, child: _body(theme)),
    );
  }

  Widget _body(ThemeData theme) {
    final data = _data;
    if (_needsLogin && data == null) {
      return _Message(
        icon: Icons.lock_outline,
        text: context.l10n.youNeedYourIservSign,
        action: FilledButton.icon(
          key: const Key('mensaLogin'),
          onPressed: widget.onLogin ?? () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.login),
          label: Text(context.l10n.signInWithIserv),
        ),
      );
    }
    if (data == null) {
      if (_loading) {
        return _Message(loading: true, text: context.l10n.loadingMenu);
      }
      return _Message(
        icon: Icons.cloud_off,
        text: _error ?? context.l10n.noData,
        action: FilledButton(onPressed: _load, child: Text(context.l10n.retry)),
      );
    }

    final days = <String, List<MensaMeal>>{};
    for (final m in data.meals) {
      days.putIfAbsent(m.day, () => []).add(m);
    }
    final orders = data.orders;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        32 + (widget.embedded ? glassNavInset(context) : 0),
      ),
      children: [
        if (_loading) const LinearProgressIndicator(),
        if (_offline)
          _Banner(
            context.l10n.offlineAsOfP0(_stamp(data.fetchedAt)),
            key: const Key('mensaOffline'),
          ),
        if (_needsLogin) _Banner(context.l10n.iservSignInMissingShowing),
        if (orders.isNotEmpty) ...[
          _Heading(
            orders.length == 1
                ? context.l10n.yourOrder
                : context.l10n.yourOrders,
          ),
          for (final m in orders) _OrderCard(meal: m),
        ],
        if (data.meals.isEmpty)
          Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: Text(context.l10n.thereIsNoMenuAt)),
          ),
        for (final e in days.entries) ...[
          _Heading(e.key),
          for (final m in e.value)
            _MealCard(
              meal: m,
              onOrder: m.orderForm == null ? null : () => _order(m),
              onCancel: m.cancelForm == null ? null : () => _cancel(m),
            ),
        ],
      ],
    );
  }

  static String _stamp(DateTime? t) {
    if (t == null) return 'unbekannt';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(t.day)}.${two(t.month)}. ${two(t.hour)}:${two(t.minute)}';
  }
}

class _Message extends StatelessWidget {
  const _Message({
    this.icon,
    required this.text,
    this.action,
    this.loading = false,
  });
  final IconData? icon;
  final String text;
  final Widget? action;
  final bool loading;

  @override
  Widget build(BuildContext context) => ListView(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(32),
    children: [
      const SizedBox(height: 80),
      Center(
        child: loading
            ? const CircularProgressIndicator()
            : Icon(icon, size: 48, color: Theme.of(context).disabledColor),
      ),
      const SizedBox(height: 16),
      Text(text, textAlign: TextAlign.center),
      if (action != null) ...[
        const SizedBox(height: 16),
        Center(child: action),
      ],
    ],
  );
}

class _Banner extends StatelessWidget {
  const _Banner(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      color: cs.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(Icons.cloud_off, size: 18, color: cs.onSecondaryContainer),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: cs.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 16, bottom: 8),
    child: Text(
      text,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: Theme.of(context).colorScheme.primary,
        fontWeight: FontWeight.bold,
      ),
    ),
  );
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.meal});
  final MensaMeal meal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      key: const Key('mensaOrder'),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(
              meal.name,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            Text(meal.day, style: theme.textTheme.bodySmall),
            const SizedBox(height: 12),
            if (meal.qrCode != null)
              Container(
                color: Colors.white,
                padding: const EdgeInsets.all(12),
                child: QrImageView(
                  key: const Key('mensaQr'),
                  data: meal.qrCode!,
                  size: 220,
                  backgroundColor: Colors.white,
                ),
              )
            else
              Text(context.l10n.noQrCodeAvailable),
          ],
        ),
      ),
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({required this.meal, this.onOrder, this.onCancel});
  final MensaMeal meal;
  final VoidCallback? onOrder;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (meal.imageUrl != null)
            Image.network(
              meal.imageUrl!,
              height: 140,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meal.name, style: theme.textTheme.titleMedium),
                if (meal.vegetarian)
                  Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Chip(
                      avatar: Icon(Icons.eco, size: 16),
                      label: Text(context.l10n.vegetarian),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                if (meal.additives.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        for (final a in meal.additives)
                          Tooltip(
                            message: a.name,
                            triggerMode: TooltipTriggerMode.tap,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                border: Border.all(color: cs.outlineVariant),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                a.code,
                                style: theme.textTheme.labelSmall,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (meal.description.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      meal.description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    if (meal.price != null)
                      Text(
                        meal.price!,
                        style: theme.textTheme.titleLarge?.copyWith(
                          color: cs.primary,
                        ),
                      ),
                    const Spacer(),
                    if (meal.ordered) ...[
                      Chip(
                        avatar: Icon(Icons.check, size: 16),
                        label: Text(context.l10n.ordered),
                        visualDensity: VisualDensity.compact,
                      ),
                      if (onCancel != null)
                        TextButton(
                          onPressed: onCancel,
                          style: TextButton.styleFrom(
                            foregroundColor: cs.error,
                          ),
                          child: Text(context.l10n.cancelOrder),
                        ),
                    ] else if (onOrder != null)
                      FilledButton(
                        onPressed: onOrder,
                        child: Text(context.l10n.book),
                      )
                    else if (meal.status != null)
                      Text(
                        meal.status!,
                        style: TextStyle(color: cs.onSurfaceVariant),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
