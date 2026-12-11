import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Ein Absatz der Beschreibung: normaler Text oder ein Listenpunkt.
class DescriptionBlock {
  const DescriptionBlock(this.text, {this.bullet = false});

  final String text;
  final bool bullet;

  @override
  bool operator ==(Object other) =>
      other is DescriptionBlock && other.text == text && other.bullet == bullet;

  @override
  int get hashCode => Object.hash(text, bullet);

  @override
  String toString() => bullet ? '• $text' : text;
}

final RegExp _bulletStart = RegExp(r'^\s*[•·▪◦*\-–]\s+');

/// Trennstriche am Zeilenende, wie Lehrkräfte sie in IServ setzen
/// ("Verzugszinsen berechnen  ---").
final RegExp _trailingDashes = RegExp(r'\s*-{2,}\s*$');

/// Zerlegt eine IServ-Beschreibung in Absätze und Listenpunkte.
///
/// Zeilenumbrüche bleiben erhalten. Steht eine Zeile ohne Punkt direkt
/// unter einem Listenpunkt, gehört sie zu ihm (in IServ oft aus einem PDF
/// kopiert und hart umbrochen).
List<DescriptionBlock> parseDescription(String source) {
  final blocks = <DescriptionBlock>[];
  var previousWasBullet = false;
  for (final raw in source.replaceAll('\r\n', '\n').split('\n')) {
    final line = raw.replaceFirst(_trailingDashes, '').trim();
    if (line.isEmpty || RegExp(r'^-+$').hasMatch(line)) {
      previousWasBullet = false;
      continue;
    }
    if (_bulletStart.hasMatch(line)) {
      blocks.add(
        DescriptionBlock(line.replaceFirst(_bulletStart, ''), bullet: true),
      );
      previousWasBullet = true;
    } else if (previousWasBullet) {
      final last = blocks.removeLast();
      blocks.add(DescriptionBlock('${last.text} $line', bullet: true));
    } else {
      blocks.add(DescriptionBlock(line));
    }
  }
  return blocks;
}

/// Zeigt eine Beschreibung aus IServ mit Absätzen, Listenpunkten und
/// antippbaren Links. Der Text lässt sich markieren und kopieren.
class EventDescription extends StatefulWidget {
  const EventDescription({super.key, required this.text});

  final String text;

  @override
  State<EventDescription> createState() => _EventDescriptionState();
}

class _EventDescriptionState extends State<EventDescription> {
  static final RegExp _url = RegExp(r'https?://[^\s<>"]+');
  final List<TapGestureRecognizer> _recognizers = [];

  @override
  void dispose() {
    _disposeRecognizers();
    super.dispose();
  }

  void _disposeRecognizers() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }

  List<InlineSpan> _spans(String text, TextStyle linkStyle) {
    final spans = <InlineSpan>[];
    var index = 0;
    for (final match in _url.allMatches(text)) {
      if (match.start > index) {
        spans.add(TextSpan(text: text.substring(index, match.start)));
      }
      final url = match.group(0)!.replaceFirst(RegExp(r'[.,;:!?)]+$'), '');
      final recognizer = TapGestureRecognizer()
        ..onTap = () =>
            launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
      _recognizers.add(recognizer);
      spans.add(TextSpan(text: url, style: linkStyle, recognizer: recognizer));
      index = match.start + url.length;
    }
    if (index < text.length) spans.add(TextSpan(text: text.substring(index)));
    return spans;
  }

  @override
  Widget build(BuildContext context) {
    _disposeRecognizers();
    final theme = Theme.of(context);
    final style = theme.textTheme.bodyLarge;
    final linkStyle = TextStyle(
      color: theme.colorScheme.primary,
      decoration: TextDecoration.underline,
    );
    final blocks = parseDescription(widget.text);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final block in blocks)
          Padding(
            padding: EdgeInsets.only(bottom: block.bullet ? 6 : 10),
            child: block.bullet
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(left: 4, right: 10),
                        child: Text('•', style: style),
                      ),
                      Expanded(
                        child: SelectableText.rich(
                          TextSpan(
                            style: style,
                            children: _spans(block.text, linkStyle),
                          ),
                        ),
                      ),
                    ],
                  )
                : SelectableText.rich(
                    TextSpan(
                      style: style,
                      children: _spans(block.text, linkStyle),
                    ),
                  ),
          ),
      ],
    );
  }
}
