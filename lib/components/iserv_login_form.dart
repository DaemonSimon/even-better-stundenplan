import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../pages/microsoft_login_page.dart';
import '../services/app_settings.dart';
import '../services/iserv_session.dart';
import '../services/session_manager.dart';

/// Baut die Seite, die nach der IServ-Prüfung den Stundenplan anmeldet.
/// Für Tests austauschbar (sonst eine echte Web-Ansicht).
typedef TimetableLoginPageBuilder =
    Widget Function(
      BuildContext context,
      SessionManager sessionManager,
      String username,
      String password,
    );

Widget defaultTimetableLoginPage(
  BuildContext context,
  SessionManager sessionManager,
  String username,
  String password,
) => MicrosoftLoginPage(
  sessionManager: sessionManager,
  iservUsername: username,
  iservPassword: password,
);

/// Die einzige normale Anmeldung: prüft die IServ-Zugangsdaten, speichert
/// sie (im verschlüsselten Speicher, über [IservSession.login]) und meldet
/// damit automatisch auch am Stundenplan an. Schaltet "Nur Stundenplan" aus.
///
/// Liefert null bei Erfolg, sonst eine Fehlermeldung.
Future<String?> loginWithIserv(
  BuildContext context, {
  required SessionManager sessionManager,
  required String username,
  required String password,
  IservSession? iserv,
  TimetableLoginPageBuilder? pageBuilder,
}) async {
  final navigator = Navigator.of(context);
  try {
    final ok = await (iserv ?? IservSession()).login(username, password);
    if (!ok) {
      return 'Anmeldung fehlgeschlagen. Zugangsdaten prüfen.';
    }
  } on IservException catch (exc) {
    return exc.message;
  } catch (exc) {
    return 'Anmeldung fehlgeschlagen: $exc';
  }
  TextInput.finishAutofillContext();
  final trimmed = username.trim();
  final loggedIn = await navigator.push<bool>(
    MaterialPageRoute(
      builder: (ctx) => (pageBuilder ?? defaultTimetableLoginPage)(
        ctx,
        sessionManager,
        trimmed,
        password,
      ),
    ),
  );
  if (loggedIn != true) {
    return 'Die Anmeldung beim Stundenplan hat nicht geklappt.';
  }
  await AppSettingsStore().setTimetableOnly(false);
  return null;
}

/// Felder für IServ-Benutzername und Passwort (mit Autofill-Hinweisen).
class IservCredentialFields extends StatelessWidget {
  const IservCredentialFields({
    super.key,
    required this.userController,
    required this.passwordController,
    this.onSubmitted,
  });

  final TextEditingController userController;
  final TextEditingController passwordController;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    return AutofillGroup(
      child: Column(
        children: [
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: userController,
            builder: (context, value, child) => TextField(
              controller: userController,
              decoration: InputDecoration(
                labelText: 'IServ-Account der BBS Papenburg',
                hintText: 'max.mustermann',
                helperText: 'Der Name vor dem @ reicht.',
                suffixText: value.text.contains('@')
                    ? null
                    : '@$kIservMailDomain',
                prefixIcon: const Icon(Icons.person_outline),
              ),
              autocorrect: false,
              autofillHints: const [AutofillHints.username],
              textInputAction: TextInputAction.next,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: passwordController,
            decoration: const InputDecoration(
              labelText: 'Passwort',
              prefixIcon: Icon(Icons.key_outlined),
            ),
            obscureText: true,
            autofillHints: const [AutofillHints.password],
            textInputAction: TextInputAction.done,
            onSubmitted: onSubmitted == null ? null : (_) => onSubmitted!(),
          ),
        ],
      ),
    );
  }
}

/// Eigene Seite für "Mit IServ anmelden" (z. B. aus "Nur Stundenplan").
/// Pop mit `true` nach erfolgreicher Anmeldung.
class IservLoginPage extends StatefulWidget {
  const IservLoginPage({
    super.key,
    required this.sessionManager,
    this.iservSession,
    this.pageBuilder,
  });

  final SessionManager sessionManager;
  final IservSession? iservSession;
  final TimetableLoginPageBuilder? pageBuilder;

  @override
  State<IservLoginPage> createState() => _IservLoginPageState();
}

class _IservLoginPageState extends State<IservLoginPage> {
  final _user = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _user.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final navigator = Navigator.of(context);
    final error = await loginWithIserv(
      context,
      sessionManager: widget.sessionManager,
      username: _user.text,
      password: _password.text,
      iserv: widget.iservSession,
      pageBuilder: widget.pageBuilder,
    );
    if (!mounted) return;
    if (error == null) {
      navigator.pop(true);
    } else {
      setState(() {
        _busy = false;
        _error = error;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Mit IServ anmelden')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(
            'Mit IServ siehst du auch Aufgaben, Klausuren und die Mensa. '
            'Die Zugangsdaten bleiben verschlüsselt auf dem Gerät.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 24),
          IservCredentialFields(
            userController: _user,
            passwordController: _password,
            onSubmitted: _submit,
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(
                _error!,
                style: TextStyle(color: theme.colorScheme.error),
              ),
            ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _submit,
            child: _busy
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Anmelden'),
          ),
        ],
      ),
    );
  }
}
