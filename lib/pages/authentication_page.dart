import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../services/session_manager.dart';
import 'legal_page.dart';
import 'microsoft_login_page.dart';

class AuthenticationPage extends StatefulWidget {
  const AuthenticationPage({super.key, required this.sessionManager});

  final SessionManager sessionManager;

  @override
  State<AuthenticationPage> createState() => _AuthenticationPageState();
}

class _AuthenticationPageState extends State<AuthenticationPage> {
  final _formKey = GlobalKey<FormState>();
  String _email = '';
  String _password = '';
  String error =
      'Deine Zugangsdaten werden verschlüsselt auf deinem Gerät gespeichert.';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) trySavedCredentials();
    });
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
              const SizedBox(height: 8),
              OutlinedButton.icon(
                key: const Key('microsoftLoginButton'),
                icon: const Icon(Icons.login),
                label: const Text('Mit IServ (Microsoft) anmelden'),
                onPressed: _microsoftLogin,
              ),
              const SizedBox(height: 16),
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

  Future<void> _microsoftLogin() async {
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            MicrosoftLoginPage(sessionManager: widget.sessionManager),
      ),
    );
    if (ok == true && mounted) context.pushReplacement('/');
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
