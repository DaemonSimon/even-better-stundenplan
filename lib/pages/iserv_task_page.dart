import '../l10n/l10n.dart';
import '../utils/platform.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';
import 'package:url_launcher/url_launcher.dart';

import '../services/iserv_offline_store.dart';
import '../services/iserv_session.dart';
import '../services/iserv_task_detail.dart';
import '../utils/open_iserv_in_browser.dart';

/// Eigene Detailseite einer IServ-Aufgabe: Titel, Lehrkraft, Termine,
/// Beschreibung, Dateien und Abgabestatus – im Stil der App statt der
/// IServ-Weboberfläche.
class IservTaskPage extends StatefulWidget {
  const IservTaskPage({
    super.key,
    required this.url,
    required this.session,
    this.title,
    this.loader,
    this.offlineStore,
  });

  /// Offline-Ablage für die "Cached"-Markierung (Standard: App-weit).
  final IservOfflineStore? offlineStore;

  final String url;
  final IservSession session;

  /// Titel, bis die Details geladen sind.
  /// Titel, bis die Aufgabe geladen ist (sonst "Aufgabe").
  final String? title;

  /// Nur für Tests: liefert die Details ohne Netzwerk.
  final Future<IservTaskDetail> Function()? loader;

  @override
  State<IservTaskPage> createState() => _IservTaskPageState();
}

class _IservTaskPageState extends State<IservTaskPage> {
  late Future<IservTaskDetail> _detail = _load();
  String? _downloading;

  /// URLs der Anhänge, die offline gespeichert sind.
  Set<String> _cachedUrls = const {};

  Future<IservTaskDetail> _load() async {
    final detail =
        await (widget.loader?.call() ??
            fetchTaskDetail(widget.session, widget.url));
    // Markierung nachträglich ergänzen, Seite nicht darauf warten lassen.
    unawaited(_checkCached(detail));
    return detail;
  }

  Future<void> _checkCached(IservTaskDetail detail) async {
    final store = widget.offlineStore ?? IservOfflineStore.instance;
    final cached = <String>{};
    for (final attachment in detail.attachments) {
      if (await store.cachedAttachment(attachment) != null) {
        cached.add(attachment.url);
      }
    }
    if (mounted && cached.isNotEmpty) setState(() => _cachedUrls = cached);
  }

  void _openInIserv() => openIservInBrowser(context, widget.url);

  Future<void> _openAttachment(IservAttachment attachment) async {
    setState(() => _downloading = attachment.url);
    try {
      final file = await downloadAttachment(widget.session, attachment);
      if (isDesktop) {
        // Desktop: Standardprogramm des Systems (open_filex gibt es dort
        // nicht).
        final opened = await launchUrl(Uri.file(file.path));
        if (!opened && mounted) {
          _showMessage(context.l10n.noAppToOpen(file.path));
        }
      } else {
        final result = await OpenFilex.open(file.path);
        if (result.type != ResultType.done && mounted) {
          _showMessage(context.l10n.noAppToOpen(result.message));
        }
      }
    } catch (error) {
      if (mounted) _showMessage(context.l10n.fileLoadFailed('$error'));
    } finally {
      if (mounted) setState(() => _downloading = null);
    }
  }

  void _showMessage(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.l10n.task),
        actions: [
          IconButton(
            tooltip: context.l10n.openInIserv,
            icon: const Icon(Icons.open_in_browser),
            onPressed: _openInIserv,
          ),
        ],
      ),
      body: FutureBuilder<IservTaskDetail>(
        future: _detail,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(context.l10n.taskLoadFailed),
                    const SizedBox(height: 12),
                    FilledButton.tonal(
                      onPressed: () => setState(() => _detail = _load()),
                      child: Text(context.l10n.retry),
                    ),
                  ],
                ),
              ),
            );
          }
          return _buildDetail(context, snapshot.data!);
        },
      ),
    );
  }

  Widget _buildDetail(BuildContext context, IservTaskDetail detail) {
    final theme = Theme.of(context);
    final finished = detail.status.isNotEmpty;
    return ListView(
      padding: EdgeInsets.fromLTRB(
        16,
        8,
        16,
        32 + MediaQuery.paddingOf(context).bottom,
      ),
      children: [
        Text(
          detail.title.isEmpty
              ? (widget.title ?? context.l10n.task)
              : detail.title,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        if (finished) ...[
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerLeft,
            child: Chip(
              avatar: const Icon(Icons.check_circle_outline, size: 18),
              label: Text(detail.status),
              visualDensity: VisualDensity.compact,
            ),
          ),
        ],
        const SizedBox(height: 12),
        Card(
          margin: EdgeInsets.zero,
          child: Column(
            children: [
              if (detail.author.isNotEmpty)
                _InfoRow(
                  icon: Icons.person_outline,
                  label: context.l10n.createdBy,
                  value: detail.author,
                ),
              if (detail.start.isNotEmpty)
                _InfoRow(
                  icon: Icons.play_circle_outline,
                  label: context.l10n.start,
                  value: detail.start,
                ),
              if (detail.due.isNotEmpty)
                _InfoRow(
                  icon: Icons.event,
                  label: context.l10n.dueLabel,
                  value: detail.due,
                  extra: _remaining(detail.dueDate),
                  highlight: !finished,
                ),
            ],
          ),
        ),
        if (detail.description.isNotEmpty) ...[
          _Heading(context.l10n.description),
          SelectableText(detail.description, style: theme.textTheme.bodyLarge),
        ],
        if (detail.attachments.isNotEmpty) ...[
          _Heading(context.l10n.filesCount(detail.attachments.length)),
          for (final attachment in detail.attachments)
            _AttachmentTile(
              attachment: attachment,
              cached: _cachedUrls.contains(attachment.url),
              loading: _downloading == attachment.url,
              onTap: _downloading == null
                  ? () => _openAttachment(attachment)
                  : null,
            ),
        ],
        _Heading(context.l10n.submission),
        if (detail.submittedFiles.isNotEmpty)
          for (final file in detail.submittedFiles)
            _AttachmentTile(
              attachment: file,
              loading: _downloading == file.url,
              onTap: _downloading == null ? () => _openAttachment(file) : null,
            )
        else
          Text(
            detail.submissionStatus.isEmpty
                ? (finished
                      ? context.l10n.noSubmissionInfo
                      : context.l10n.nothingSubmitted)
                : detail.submissionStatus,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        if (!finished) ...[
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _openInIserv,
            icon: const Icon(Icons.upload_file),
            label: Text(context.l10n.submitInIserv),
          ),
        ],
      ],
    );
  }

  /// "in 29 Tagen" / "heute" / "vor 3 Tagen".
  static String? _remaining(DateTime? due) {
    if (due == null) return null;
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dueDay = DateTime(due.year, due.month, due.day);
    final days = dueDay.difference(today).inDays;
    if (days == 0) return L10n.current.relToday;
    if (days == 1) return L10n.current.relTomorrow;
    if (days > 1) return L10n.current.relInDays(days);
    if (days == -1) return L10n.current.relYesterday;
    return L10n.current.relDaysAgo(-days);
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.extra,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? extra;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon),
      title: Text(label, style: theme.textTheme.bodySmall),
      subtitle: Text(
        extra == null ? value : '$value · $extra',
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: highlight ? FontWeight.bold : null,
        ),
      ),
    );
  }
}

class _AttachmentTile extends StatelessWidget {
  const _AttachmentTile({
    required this.attachment,
    required this.loading,
    this.cached = false,
    this.onTap,
  });

  final IservAttachment attachment;
  final bool loading;

  /// Offline gespeichert: grüne "Cached"-Pille anzeigen.
  final bool cached;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isPdf = attachment.name.toLowerCase().endsWith('.pdf');
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        leading: Icon(
          isPdf
              ? Icons.picture_as_pdf_outlined
              : Icons.insert_drive_file_outlined,
        ),
        title: Text(attachment.name),
        subtitle: attachment.size.isEmpty ? null : Text(attachment.size),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (cached) ...[const _CachedPill(), const SizedBox(width: 8)],
            loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}

/// Kleine grüne Markierung für offline gespeicherte Dateien.
class _CachedPill extends StatelessWidget {
  const _CachedPill();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF2E7D32),
        borderRadius: BorderRadius.circular(999),
      ),
      child: const Text(
        'Cached',
        style: TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
