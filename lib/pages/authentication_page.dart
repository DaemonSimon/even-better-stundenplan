import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../components/iserv_login_form.dart';
import '../services/app_settings.dart';
import '../services/iserv_session.dart';
import '../services/session_manager.dart';
import 'legal_page.dart';

class AuthenticationPage extends StatefulWidget {
  const AuthenticationPage({
    super.key,
    required this.sessionManager,
    this.iservSession,
    this.loginPageBuilder,
  });

  final SessionManager sessionManager;

  /// Für Tests austauschbar.
  final IservSession? iservSession;
  final TimetableLoginPageBuilder? loginPageBuilder;

  @override
  State<AuthenticationPage> createState() => _AuthenticationPageState();
}

class _AuthenticationPageState extends State<AuthenticationPage> {
  final _formKey = GlobalKey<FormState>();
  String _email = '';
  String _password = '';
  bool _timetableOnlyForm = false;
  bool _busy = false;
  final _iservUser = TextEditingController();
  final _iservPassword = TextEditingController();
  String error =
      'Deine Zugangsdaten werden verschlüsselt auf deinem Gerät gespeichert.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) trySavedCredentials();
    });
  }

  @override
  void dispose() {
    _iservUser.dispose();
    _iservPassword.dispose();
    super.dispose();
  }

  void trySavedCredentials() async {
    final success = await widget.sessionManager.tryReAuthenticate();
    if (success && mounted) context.pushReplacement('/');
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.sizeOf(context).width;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        title: const Text("Autorisierung"),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Text(
                error,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (_timetableOnlyForm) ...[
                SizedBox(
                  width: screenWidth - 32,
                  // AutofillGroup: Passwortmanager erkennen E-Mail + Passwort
                  // als zusammengehöriges Login und bieten Ausfüllen/Speichern an.
                  child: Form(
                    key: _formKey,
                    child: AutofillGroup(
                      child: Column(
                        children: <Widget>[
                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'E-Mail',
                              border: OutlineInputBorder(),
                            ),
                            autofillHints: const [
                              AutofillHints.email,
                              AutofillHints.username,
                            ],
                            keyboardType: TextInputType.emailAddress,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Bitte geben Sie eine E-Mail-Adresse ein';
                              }
                              return null;
                            },
                            onSaved: (value) => _email = value!,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            decoration: const InputDecoration(
                              labelText: 'Passwort',
                              border: OutlineInputBorder(),
                            ),
                            obscureText: true,
                            autofillHints: const [AutofillHints.password],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submitForm(),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return 'Bitte geben Sie ein Passwort ein';
                              }
                              return null;
                            },
                            onSaved: (value) => _password = value!,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: screenWidth - 32,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _submitForm,
                              style: ElevatedButton.styleFrom(
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                backgroundColor: Theme.of(
                                  context,
                                ).colorScheme.inversePrimary,
                                elevation: 0,
                                padding: const EdgeInsets.all(0),
                              ),
                              child: const Text('Autorisieren'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _timetableOnlyForm = false),
                  child: const Text('Mit IServ anmelden'),
                ),
              ] else ...[
                SizedBox(
                  width: screenWidth - 32,
                  child: Column(
                    children: [
                      IservCredentialFields(
                        userController: _iservUser,
                        passwordController: _iservPassword,
                        onSubmitted: _submitIserv,
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        width: screenWidth - 32,
                        height: 56,
                        child: FilledButton(
                          onPressed: _busy ? null : _submitIserv,
                          child: _busy
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Text('Mit IServ anmelden'),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                TextButton(
                  key: const Key('timetableOnlyButton'),
                  onPressed: () => setState(() {
                    _timetableOnlyForm = true;
                    error = 'Nur der Stundenplan, ohne Aufgaben und Mensa.';
                  }),
                  child: const Text('Nur Stundenplan'),
                ),
              ],
              const SizedBox(height: 16),
              if (_timetableOnlyForm)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Mit "Autorisieren" speichert die App E-Mail und Schülercode '
                    'verschlüsselt auf diesem Gerät und sendet sie an '
                    'virtueller-stundenplan.org, um dich anzumelden.',
                    textAlign: TextAlign.center,
                  ),
                ),
              TextButton(
                onPressed: () => openPrivacyPolicy(context),
                child: const Text('Datenschutzerklärung'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submitIserv() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      error = '';
    });
    final message = await loginWithIserv(
      context,
      sessionManager: widget.sessionManager,
      username: _iservUser.text,
      password: _iservPassword.text,
      iserv: widget.iservSession,
      pageBuilder: widget.loginPageBuilder,
    );
    if (!mounted) return;
    if (message == null) {
      context.pushReplacement('/');
    } else {
      setState(() {
        _busy = false;
        error = message;
      });
    }
  }

  void _submitForm() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    _formKey.currentState!.save();
    var success = await widget.sessionManager.login(
      email: _email,
      password: _password,
    );
    if (success) {
      await AppSettingsStore().setTimetableOnly(true);
      // Login hat geklappt: Passwortmanager darf die Daten speichern.
      TextInput.finishAutofillContext();
      if (!mounted) return;
      context.pushReplacement('/');
      return;
    }
    setState(() {
      error = 'Anmeldung fehlgeschlagen :/';
    });
  }
}
