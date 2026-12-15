import 'dart:convert';

import 'package:html/dom.dart';
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'demo_mode.dart';
import 'iserv_session.dart';

/// Startseite der SmartMensa (Vorbestellung).
final Uri mensaIndexUrl = Uri.parse(
  'https://smartmensa.bbs-papenburg.de/index.php',
);

const String mensaCacheKey = 'mensa_cache_v1';

/// Ein Zusatz- oder Allergenkürzel mit Bedeutung.
class MensaAdditive {
  const MensaAdditive(this.code, this.name);
  final String code;
  final String name;

  Map<String, dynamic> toJson() => {'code': code, 'name': name};
  factory MensaAdditive.fromJson(Map<String, dynamic> j) =>
      MensaAdditive(j['code'] as String, j['name'] as String);
}

/// Formular der Seite (Bestellen oder Stornieren): alle Felder werden
/// unverändert zurückgeschickt.
class MensaForm {
  const MensaForm({required this.action, required this.fields});
  final String action;
  final Map<String, String> fields;

  Map<String, dynamic> toJson() => {'action': action, 'fields': fields};
  factory MensaForm.fromJson(Map<String, dynamic> j) => MensaForm(
    action: j['action'] as String,
    fields: Map<String, String>.from(j['fields'] as Map),
  );
}

class MensaMeal {
  const MensaMeal({
    required this.name,
    required this.day,
    this.description = '',
    this.price,
    this.imageUrl,
    this.vegetarian = false,
    this.additives = const [],
    this.orderForm,
    this.cancelForm,
    this.qrCode,
    this.ordered = false,
    this.status,
  });

  final String name;

  /// Tag so, wie die Seite ihn zeigt ("Dienstag, 15.12.").
  final String day;
  final String description;
  final String? price;
  final String? imageUrl;
  final bool vegetarian;
  final List<MensaAdditive> additives;

  /// Gesetzt, wenn die Mahlzeit gerade bestellbar ist.
  final MensaForm? orderForm;
  final MensaForm? cancelForm;
  final String? qrCode;
  final bool ordered;

  /// Text eines deaktivierten Knopfs, z. B. "Zu spät".
  final String? status;

  Map<String, dynamic> toJson() => {
    'name': name,
    'day': day,
    'description': description,
    'price': price,
    'imageUrl': imageUrl,
    'vegetarian': vegetarian,
    'additives': [for (final a in additives) a.toJson()],
    'orderForm': orderForm?.toJson(),
    'cancelForm': cancelForm?.toJson(),
    'qrCode': qrCode,
    'ordered': ordered,
    'status': status,
  };

  factory MensaMeal.fromJson(Map<String, dynamic> j) => MensaMeal(
    name: j['name'] as String,
    day: j['day'] as String,
    description: j['description'] as String? ?? '',
    price: j['price'] as String?,
    imageUrl: j['imageUrl'] as String?,
    vegetarian: j['vegetarian'] as bool? ?? false,
    additives: [
      for (final a in (j['additives'] as List? ?? const []))
        MensaAdditive.fromJson(Map<String, dynamic>.from(a as Map)),
    ],
    orderForm: j['orderForm'] == null
        ? null
        : MensaForm.fromJson(Map<String, dynamic>.from(j['orderForm'] as Map)),
    cancelForm: j['cancelForm'] == null
        ? null
        : MensaForm.fromJson(Map<String, dynamic>.from(j['cancelForm'] as Map)),
    qrCode: j['qrCode'] as String?,
    ordered: j['ordered'] as bool? ?? false,
    status: j['status'] as String?,
  );
}

class MensaData {
  const MensaData({
    required this.meals,
    this.allergens = const [],
    this.additives = const [],
    this.fetchedAt,
  });

  final List<MensaMeal> meals;
  final List<MensaAdditive> allergens;
  final List<MensaAdditive> additives;
  final DateTime? fetchedAt;

  List<MensaMeal> get orders => [
    for (final m in meals)
      if (m.ordered) m,
  ];

  Map<String, dynamic> toJson() => {
    'meals': [for (final m in meals) m.toJson()],
    'allergens': [for (final a in allergens) a.toJson()],
    'additives': [for (final a in additives) a.toJson()],
    'fetchedAt': fetchedAt?.toIso8601String(),
  };

  factory MensaData.fromJson(Map<String, dynamic> j) {
    List<MensaAdditive> list(String k) => [
      for (final a in (j[k] as List? ?? const []))
        MensaAdditive.fromJson(Map<String, dynamic>.from(a as Map)),
    ];
    return MensaData(
      meals: [
        for (final m in (j['meals'] as List? ?? const []))
          MensaMeal.fromJson(Map<String, dynamic>.from(m as Map)),
      ],
      allergens: list('allergens'),
      additives: list('additives'),
      fetchedAt: DateTime.tryParse(j['fetchedAt'] as String? ?? ''),
    );
  }

  static Future<MensaData?> readCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(mensaCacheKey);
      if (raw == null) return null;
      return MensaData.fromJson(
        Map<String, dynamic>.from(jsonDecode(raw) as Map),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> writeCache() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(mensaCacheKey, jsonEncode(toJson()));
  }
}

String _clean(String? s) => (s ?? '').replaceAll(RegExp(r'\s+'), ' ').trim();

MensaForm _readForm(Element form, Uri base) {
  final fields = <String, String>{};
  for (final i in form.querySelectorAll('input[name]')) {
    final type = (i.attributes['type'] ?? 'text').toLowerCase();
    if ((type == 'checkbox' || type == 'radio') &&
        !i.attributes.containsKey('checked')) {
      continue;
    }
    if (type == 'submit' || type == 'button') continue;
    fields[i.attributes['name']!] = i.attributes['value'] ?? '';
  }
  final raw = form.attributes['action'] ?? '';
  final action = raw.isEmpty ? base : base.resolve(raw);
  return MensaForm(action: action.toString(), fields: fields);
}

List<MensaAdditive> _legend(Document doc, String heading) {
  for (final h in doc.querySelectorAll('h6')) {
    if (_clean(h.text).toLowerCase() != heading.toLowerCase()) continue;
    final ul = h.parent?.querySelector('ul');
    if (ul == null) continue;
    return [
      for (final li in ul.querySelectorAll('li'))
        if (li.children.length >= 2)
          MensaAdditive(
            _clean(li.children[0].text),
            _clean(li.children[1].text),
          ),
    ];
  }
  return const [];
}

/// Liest die SmartMensa-Seite (index.php) in Datenobjekte.
MensaData parseMensaPage(String html, {Uri? base, DateTime? now}) {
  final site = base ?? mensaIndexUrl;
  final doc = html_parser.parse(html);
  final meals = <MensaMeal>[];
  var headerDay = '';
  for (final e in doc.querySelectorAll('.badge.glass, .meal-card')) {
    if (!e.classes.contains('meal-card')) {
      var inCard = false;
      for (Element? p = e.parent; p != null; p = p.parent) {
        if (p.classes.contains('meal-card')) inCard = true;
      }
      if (!inCard) headerDay = _clean(e.text);
      continue;
    }
    final name = _clean(e.querySelector('.card-body h5')?.text);
    if (name.isEmpty) continue;
    final day = _clean(e.querySelector('.badge.glass')?.text);
    final img = e.querySelector('img.meal-img') ?? e.querySelector('img');
    final src = img?.attributes['src'];

    MensaForm? order;
    MensaForm? cancel;
    for (final f in e.querySelectorAll('form')) {
      final form = _readForm(f, site);
      if (form.fields.containsKey('order_meal_plan_id')) {
        order = form;
      } else {
        cancel = form;
      }
    }
    final qr = e.querySelector('.qr-code[data-code]');
    final qrCode = qr?.attributes['data-code'];
    final disabled = e.querySelector('button[disabled]');

    meals.add(
      MensaMeal(
        name: name,
        day: day.isNotEmpty ? day : headerDay,
        description: _clean(e.querySelector('p.text-muted.small')?.text),
        price: _clean(e.querySelector('.fw-bold.fs-4')?.text).isEmpty
            ? null
            : _clean(e.querySelector('.fw-bold.fs-4')?.text),
        imageUrl: src == null || src.isEmpty
            ? null
            : site.resolve(src).toString(),
        vegetarian: e.querySelector('.veg-badge') != null,
        additives: [
          for (final b in e.querySelectorAll('button.zusatz-badge'))
            MensaAdditive(_clean(b.text), _clean(b.attributes['title'])),
        ],
        orderForm: order,
        cancelForm: cancel,
        qrCode: qrCode == null || qrCode.isEmpty ? null : qrCode,
        ordered: qr != null || cancel != null,
        status: disabled == null ? null : _clean(disabled.text),
      ),
    );
  }
  return MensaData(
    meals: meals,
    allergens: _legend(doc, 'Allergene'),
    additives: _legend(doc, 'Zusatzstoffe'),
    fetchedAt: now ?? DateTime.now(),
  );
}

/// Ziel einer `<meta http-equiv="refresh" content="0;url=...">`-Weiterleitung.
Uri? metaRefreshTarget(Document doc, Uri base) {
  for (final meta in doc.querySelectorAll('meta')) {
    final equiv = meta.attributes['http-equiv']?.toLowerCase();
    if (equiv != 'refresh') continue;
    final content = meta.attributes['content'] ?? '';
    final match = RegExp(
      r'''url\s*=\s*['"]?([^'"]+)''',
      caseSensitive: false,
    ).firstMatch(content);
    if (match != null) return base.resolve(match.group(1)!.trim());
  }
  return null;
}

/// Wählt aus der SmartMensa-Login-Seite den IServ-Link der Schule des
/// gespeicherten Accounts. Benutzername ohne "@" gehört zur BBS Technik
/// (bbs-papenburg.eu); sonst zählt die Domain hinter dem "@".
Uri? findSchoolLoginUrl(String html, Uri base, {String? iservUser}) {
  if (iservUser == null || iservUser.trim().isEmpty) return null;
  final user = iservUser.trim().toLowerCase();
  final domain = user.contains('@') ? user.split('@').last : kIservMailDomain;
  final technik = domain == kIservMailDomain || domain == 'bbs-papenburg.de';
  final re = RegExp(r'''href\s*=\s*["']([^"']+)["']''', caseSensitive: false);
  for (final m in re.allMatches(html)) {
    final uri = base.resolve(m.group(1)!.replaceAll('&amp;', '&').trim());
    if (!uri.path.contains('/iserv/oauth/v2/auth')) continue;
    final isTechnik = uri.host.toLowerCase() == kIservMailDomain;
    if (isTechnik == technik) return uri;
  }
  return null;
}

class MensaException implements Exception {
  const MensaException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Kein IServ-Zugang gespeichert.
class MensaNoCredentialsException extends MensaException {
  const MensaNoCredentialsException()
    : super('Für die Mensa ist eine IServ-Anmeldung nötig.');
}

/// Schnittstelle der Mensa-Seite (in Tests ersetzbar).
abstract class MensaService {
  Future<MensaData> fetch();
  Future<MensaData> submit(MensaForm form);
}

/// Meldet sich ohne Browser per HTTP über IServ-OAuth an der SmartMensa an.
class MensaClient implements MensaService {
  MensaClient({
    http.Client? client,
    Future<({String username, String password})?> Function()? readCredentials,
  }) : _client = client ?? DemoAwareClient(),
       _readCredentials =
           readCredentials ?? (() => IservCredentialStore().read());

  final http.Client _client;
  final Future<({String username, String password})?> Function()
  _readCredentials;
  final Map<String, Map<String, String>> _cookies = {};

  static const _ua =
      'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 '
      '(KHTML, like Gecko) Chrome/143.0.0.0 Mobile Safari/537.36';

  void _capture(Uri uri, String? header) {
    if (header == null || header.isEmpty) return;
    final jar = _cookies.putIfAbsent(uri.host, () => {});
    for (final block in header.split(RegExp(r',(?=\s*[^;,=\s]+=)'))) {
      final pair = block.split(';').first;
      final i = pair.indexOf('=');
      if (i <= 0) continue;
      final name = pair.substring(0, i).trim();
      final value = pair.substring(i + 1).trim();
      if (value.isEmpty || value == 'deleted') {
        jar.remove(name);
      } else {
        jar[name] = value;
      }
    }
  }

  /// Sendet eine Anfrage und folgt Weiterleitungen von Hand.
  Future<({Uri url, String body})> _request(
    String method,
    Uri uri, {
    Map<String, String>? form,
  }) async {
    var current = uri;
    var m = method;
    var f = form;
    for (var i = 0; i < 15; i++) {
      final req = http.Request(m, current)
        ..followRedirects = false
        ..headers['user-agent'] = _ua
        ..headers['accept'] =
            'text/html,application/xhtml+xml,application/xml;q=0.9,'
            '*/*;q=0.8'
        ..headers['accept-language'] = 'de-DE,de;q=0.9';
      final jar = _cookies[current.host];
      if (jar != null && jar.isNotEmpty) {
        req.headers['cookie'] = jar.entries
            .map((e) => '${e.key}=${e.value}')
            .join('; ');
      }
      if (f != null) {
        req.headers['content-type'] = 'application/x-www-form-urlencoded';
        req.bodyFields = f;
      }
      final res = await http.Response.fromStream(await _client.send(req));
      _capture(current, res.headers['set-cookie']);
      final loc = res.headers['location'];
      if (res.statusCode >= 300 && res.statusCode < 400 && loc != null) {
        current = current.resolve(loc);
        if (res.statusCode != 307 && res.statusCode != 308) {
          m = 'GET';
          f = null;
        }
        continue;
      }
      if (res.statusCode >= 400) {
        throw MensaException(
          'Die Mensa antwortet mit Fehler ${res.statusCode}.',
        );
      }
      return (
        url: current,
        body: utf8.decode(res.bodyBytes, allowMalformed: true),
      );
    }
    throw const MensaException('Zu viele Weiterleitungen.');
  }

  static bool _isLoginPage(Uri url) => url.path.endsWith('login.php');

  static bool _isMensaHost(Uri url) => url.host == mensaIndexUrl.host;

  static Element? _formWithField(Document doc, String field) {
    for (final f in doc.querySelectorAll('form')) {
      if (f.querySelector('input[name="$field"]') != null) return f;
    }
    return null;
  }

  Future<({Uri url, String body})> _login(
    String loginHtml,
    Uri loginUrl,
  ) async {
    final creds = await _readCredentials();
    if (creds == null) throw const MensaNoCredentialsException();
    final target = findSchoolLoginUrl(
      loginHtml,
      loginUrl,
      iservUser: creds.username,
    );
    if (target == null) {
      throw const MensaException('IServ-Anmeldung der Mensa nicht gefunden.');
    }
    var page = await _request('GET', target);
    for (var step = 0; step < 6; step++) {
      if (_isMensaHost(page.url) && !_isLoginPage(page.url)) return page;
      final doc = html_parser.parse(page.body);
      final loginForm = _formWithField(doc, '_password');
      if (loginForm != null) {
        if (step > 0) {
          throw const MensaException(
            'IServ hat die Anmeldedaten abgelehnt. Bitte neu anmelden.',
          );
        }
        final data = _readForm(loginForm, page.url);
        data.fields['_username'] = iservAccountName(creds.username);
        data.fields['_password'] = creds.password;
        page = await _request(
          'POST',
          Uri.parse(data.action),
          form: data.fields,
        );
        continue;
      }
      // IServ leitet nach dem Login per <meta http-equiv="refresh"> zur
      // Mensa zurück (callback.php) – das macht sonst nur ein Browser.
      final refresh = metaRefreshTarget(doc, page.url);
      if (refresh != null) {
        page = await _request('GET', refresh);
        continue;
      }
      // Zustimmungsseite beim ersten Mal.
      Element? consent;
      for (final f in doc.querySelectorAll('form')) {
        if (RegExp(
          r'autoris|zulassen|erlauben',
          caseSensitive: false,
        ).hasMatch(f.text)) {
          consent = f;
        }
      }
      if (consent == null) break;
      final data = _readForm(consent, page.url);
      // Der "Zulassen"-Knopf trägt oft selbst einen Namen.
      for (final b in consent.querySelectorAll(
        'button[name], input[type=submit][name]',
      )) {
        if (RegExp(
          r'zulassen|erlauben|autoris',
          caseSensitive: false,
        ).hasMatch('${b.text} ${b.attributes['value'] ?? ''}')) {
          data.fields[b.attributes['name']!] = b.attributes['value'] ?? '';
        }
      }
      page = await _request('POST', Uri.parse(data.action), form: data.fields);
    }
    return page;
  }

  @override
  Future<MensaData> fetch() async {
    var page = await _request('GET', mensaIndexUrl);
    if (_isLoginPage(page.url) || !_isMensaHost(page.url)) {
      await _login(page.body, page.url);
      page = await _request('GET', mensaIndexUrl);
      if (_isLoginPage(page.url)) {
        throw const MensaException('Anmeldung an der Mensa fehlgeschlagen.');
      }
    }
    final data = parseMensaPage(page.body, base: page.url);
    await data.writeCache();
    return data;
  }

  /// Schickt ein Formular der Seite (Buchen/Stornieren) ab und lädt neu.
  @override
  Future<MensaData> submit(MensaForm form) async {
    await _request('POST', Uri.parse(form.action), form: form.fields);
    return fetch();
  }
}
