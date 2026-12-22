import '../l10n/l10n.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../components/iserv_login_form.dart';
import '../services/app_settings.dart';
import '../services/iserv_session.dart';
import '../services/session_manager.dart';
import 'legal_page.dart';

/// Anmeldeseite: zuerst Stundenplan verbinden (zwingend), dann optional IServ.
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
  bool _showIserv = false;
  bool _iservLoggedIn = false;
  bool _busy = false;
  final _iservUser = TextEditingController();
  final _iservPassword = TextEditingController();

  /// Meldung unter dem Formular.
  String? error;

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
        title: Text(context.l10n.authorization),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: <Widget>[
              Text(
                error ?? context.l10n.credentialsStoredEncrypted,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (!_showIserv) ...[
                // Schritt 1: Stundenplan verbinden (zwingend)
                SizedBox(
                  width: screenWidth - 32,
                  child: Form(
                    key: _formKey,
                    child: AutofillGroup(
                      child: Column(
                        children: <Widget>[
                          TextFormField(
                            decoration: InputDecoration(
                              labelText: context.l10n.email,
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
                                return context.l10n.enterEmail;
                              }
                              return null;
                            },
                            onSaved: (value) => _email = value!,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            decoration: InputDecoration(
                              labelText: context.l10n.studentCode,
                              border: OutlineInputBorder(),
                            ),
                            obscureText: true,
                            autofillHints: const [AutofillHints.password],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) => _submitForm(),
                            validator: (value) {
                              if (value == null || value.isEmpty) {
                                return context.l10n.enterPassword;
                              }
                              return null;
                            },
                            onSaved: (value) => _password = value!,
                          ),
                          const SizedBox(height: 16),
                          SizedBox(
                            width: screenWidth - 32,
                            height: 56,
                            child: FilledButton(
                              onPressed: _busy ? null : _submitForm,
                              child: _busy
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2),
                                    )
                                  : Text(context.l10n.authorize),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n.onlyTheTimetableWithoutTasks,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _showIserv = true;
                          error = null;
                        }),
                  child: Text(context.l10n.setupIservOptional),
                ),
              ] else ...[
                // Schritt 2: IServ verbinden (optional)
                SizedBox(
                  width: screenWidth - 32,
                  child: Column(
                    children: [
                      if (!_iservLoggedIn) ...[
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
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(context.l10n.signInWithIserv),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          context.l10n.withIservYouAlsoSee,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ] else ...[
                        _StepHeader(
                          icon: Icons.check_circle_outline,
                          title: context.l10n.signedIn,
                          text: context.l10n.yourTimetableIsConnected,
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: _busy
                      ? null
                      : () => setState(() {
                          _showIserv = false;
                          error = null;
                        }),
                  child: Text(context.l10n.setupTimetableTitle),
                ),
              ],
              const SizedBox(height: 16),
              TextButton(
                onPressed: () => openPrivacyPolicy(context),
                child: Text(context.l10n.privacyPolicy),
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
      setState(() => _iservLoggedIn = true);
      _busy = false;
      // Nach erfolgreichem IServ-Login direkt zum Stundenplan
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
      // Nach Stundenplan-Login IServ-Schritt anbieten
      setState(() {
        _showIserv = true;
        _busy = false;
        error = null;
      });
      return;
    }
    setState(() {
      _busy = false;
      error = context.l10n.loginFailed;
    });
  }
}

/// Kleines Hilfswidget für Erfolgsanzeige (wie in welcome_page.dart).
class _StepHeader extends StatelessWidget {
  const _StepHeader({
    required this.icon,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 48, color: theme.colorScheme.primary),
        const SizedBox(height: 8),
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(text, style: theme.textTheme.bodyMedium),
      ],
    );
  }
}