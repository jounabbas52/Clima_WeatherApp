import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'weather.dart';

const local = MethodChannel('clima/local');

class Profile {
  final String email;
  final List<City> cities = [];
  bool fahrenheit = false;
  Profile(this.email, String json) {
    final data = jsonDecode(json);
    fahrenheit = data['f'] ?? false;
    for (final c in data['cities'] ?? []) {
      cities.add((
        name: c[0] as String,
        region: c[1] as String,
        lat: c[2] as num,
        lon: c[3] as num,
      ));
    }
  }
  Future<void> save() => local.invokeMethod<void>(
    'save',
    jsonEncode({
      'f': fahrenheit,
      'cities': [
        for (final c in cities) [c.name, c.region, c.lat, c.lon],
      ],
    }),
  );
}

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});
  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final email = TextEditingController(),
      password = TextEditingController(),
      confirm = TextEditingController();
  bool create = false, hidden = true, busy = false;
  String? error;
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    confirm.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    if (busy) return;
    final address = email.text.trim().toLowerCase();
    final secret = password.text;
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(address)) {
      setState(() => error = 'Enter a valid email address.');
      return;
    }
    if (secret.length < 8) {
      setState(() => error = 'Use at least 8 characters.');
      return;
    }
    if (create && secret != confirm.text) {
      setState(() => error = 'Passwords do not match.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final result = await local.invokeMethod<String>(
        create ? 'signup' : 'login',
        {'email': address, 'password': secret},
      );
      if (!mounted) return;
      if (result == 'exists') {
        error = 'Account already exists on this phone. Try logging in.';
      } else if (result == 'invalid') {
        error = 'Incorrect email or password.';
      } else {
        Navigator.pop(context, Profile(address, result!));
      }
    } catch (_) {
      error = 'Could not open this account. Please try again.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = create ? 'Sign up' : 'Log in';
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: const Text('Clima account')),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Icon(
                      Icons.cloud_outlined,
                      size: 64,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      create ? 'Create your account' : 'Welcome back',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Your account, saved cities and units stay on this phone. Clearing app data removes them.',
                    ),
                    const SizedBox(height: 24),
                    TextField(
                      controller: email,
                      enabled: !busy,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      autocorrect: false,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: password,
                      enabled: !busy,
                      obscureText: hidden,
                      autocorrect: false,
                      enableSuggestions: false,
                      textInputAction: create
                          ? TextInputAction.next
                          : TextInputAction.done,
                      onSubmitted: (_) {
                        if (!create) submit();
                      },
                      decoration: InputDecoration(
                        labelText: 'Password',
                        helperText: 'At least 8 characters',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          tooltip: hidden ? 'Show password' : 'Hide password',
                          onPressed: () => setState(() => hidden = !hidden),
                          icon: Icon(
                            hidden ? Icons.visibility : Icons.visibility_off,
                          ),
                        ),
                      ),
                    ),
                    if (create) ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: confirm,
                        enabled: !busy,
                        obscureText: true,
                        onSubmitted: (_) => submit(),
                        decoration: const InputDecoration(
                          labelText: 'Confirm password',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                    if (error != null)
                      Text(
                        error!,
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.error,
                        ),
                      ),
                    const SizedBox(height: 16),
                    if (busy)
                      const LinearProgressIndicator()
                    else ...[
                      FilledButton(onPressed: submit, child: Text(title)),
                      TextButton(
                        onPressed: () => setState(() {
                          create = !create;
                          error = null;
                          password.clear();
                          confirm.clear();
                          hidden = true;
                        }),
                        child: Text(
                          create
                              ? 'Already registered? Log in'
                              : 'New here? Sign up',
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
