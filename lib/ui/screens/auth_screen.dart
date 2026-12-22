import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/group.dart';
import '../../models/roommate.dart';
import '../../state/auth_provider.dart';

/// Authentication screen supporting Sign In and Sign Up when Supabase is active.
class AuthScreen extends ConsumerStatefulWidget {
  static const String routePath = '/login';

  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _displayNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isSignUp = false;
  bool _hidePassword = true;
  bool _submitting = false;
  String? _error;
  String? _infoMessage;

  @override
  void dispose() {
    _displayNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _submitting = true;
      _error = null;
      _infoMessage = null;
    });

    try {
      final notifier = ref.read(authProvider.notifier);
      if (_isSignUp) {
        final result = await notifier.signUp(
          email: _emailController.text.trim(),
          password: _passwordController.text,
          username: _usernameController.text.trim(),
          displayName: _displayNameController.text.trim(),
        );
        if (!mounted) return;
        if (result.needsEmailConfirmation) {
          setState(() {
            _isSignUp = false;
            _infoMessage =
                'Account created! Check your email to confirm, then sign in.';
          });
        }
      } else {
        await notifier.signIn(
          email: _emailController.text.trim(),
          password: _passwordController.text,
        );
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
      });
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  String? _validateUsername(String? value) {
    final cleaned = (value ?? '').trim().replaceFirst(RegExp(r'^@+'), '');
    if (cleaned.isEmpty) return 'Username is required';
    if (!RegExp(r'^[a-zA-Z0-9_]{3,24}$').hasMatch(cleaned)) {
      return 'Use 3-24 letters, numbers, or underscores';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SplitSplit'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Icon(
                          Icons.apartment_rounded,
                          size: 48,
                          color: colorScheme.primary,
                        ),
                        const SizedBox(height: 12),
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                              value: false,
                              label: Text('Sign In'),
                            ),
                            ButtonSegment(
                              value: true,
                              label: Text('Sign Up'),
                            ),
                          ],
                          selected: {_isSignUp},
                          onSelectionChanged: _submitting
                              ? null
                              : (selection) => setState(() {
                                    _isSignUp = selection.first;
                                    _error = null;
                                    _infoMessage = null;
                                  }),
                        ),
                        const SizedBox(height: 20),
                        if (_infoMessage != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _infoMessage!,
                              style: TextStyle(
                                color: colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (_error != null) ...[
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              _error!,
                              style: TextStyle(
                                color: colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (_isSignUp) ...[
                          TextFormField(
                            controller: _displayNameController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'Full Name',
                              prefixIcon: Icon(Icons.person_outline),
                              border: OutlineInputBorder(),
                            ),
                            validator: (value) {
                              if (!_isSignUp) return null;
                              if (value == null || value.trim().isEmpty) {
                                return 'Name is required';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _usernameController,
                            textInputAction: TextInputAction.next,
                            autocorrect: false,
                            decoration: const InputDecoration(
                              labelText: 'Username',
                              hintText: 'e.g. komil_q',
                              prefixIcon: Icon(Icons.alternate_email),
                              border: OutlineInputBorder(),
                            ),
                            validator: _isSignUp ? _validateUsername : null,
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextFormField(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          decoration: const InputDecoration(
                            labelText: 'Email',
                            prefixIcon: Icon(Icons.email_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final email = (value ?? '').trim();
                            if (email.isEmpty || !email.contains('@')) {
                              return 'Enter a valid email address';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _passwordController,
                          obscureText: _hidePassword,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _submitting ? null : _submit(),
                          decoration: InputDecoration(
                            labelText: 'Password',
                            prefixIcon: const Icon(Icons.lock_outline),
                            border: const OutlineInputBorder(),
                            suffixIcon: IconButton(
                              icon: Icon(
                                _hidePassword
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () =>
                                  setState(() => _hidePassword = !_hidePassword),
                            ),
                          ),
                          validator: (value) {
                            if (value == null || value.length < 6) {
                              return 'Password must be at least 6 characters';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _submitting ? null : _submit,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: _submitting
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(_isSignUp ? 'Create Account' : 'Sign In'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Prompts the user for a 6-character invite code and joins that group.
Future<Group?> showJoinGroupDialog(BuildContext context, WidgetRef ref) {
  return showDialog<Group>(
    context: context,
    builder: (_) => _JoinGroupDialog(ref: ref),
  );
}

class _JoinGroupDialog extends StatefulWidget {
  final WidgetRef ref;

  const _JoinGroupDialog({required this.ref});

  @override
  State<_JoinGroupDialog> createState() => _JoinGroupDialogState();
}

class _JoinGroupDialogState extends State<_JoinGroupDialog> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = _controller.text.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() => _error = 'Enter the group invite code');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final group =
          await widget.ref.read(authProvider.notifier).joinGroupByCode(code);
      if (!mounted) return;
      Navigator.pop(context, group);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Join Group by Code'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _controller,
            textCapitalization: TextCapitalization.characters,
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Invite Code',
              hintText: 'e.g. A7K9M2',
              border: const OutlineInputBorder(),
              errorText: _error,
            ),
            onSubmitted: (_) => _submitting ? null : _submit(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Join'),
        ),
      ],
    );
  }
}

/// Prompts the group owner for a roommate's username and adds them.
Future<Roommate?> showAddMemberByUsernameDialog(
  BuildContext context,
  WidgetRef ref, {
  required String groupId,
}) {
  return showDialog<Roommate>(
    context: context,
    builder: (_) => _AddMemberByUsernameDialog(ref: ref, groupId: groupId),
  );
}

class _AddMemberByUsernameDialog extends StatefulWidget {
  final WidgetRef ref;
  final String groupId;

  const _AddMemberByUsernameDialog({
    required this.ref,
    required this.groupId,
  });

  @override
  State<_AddMemberByUsernameDialog> createState() =>
      _AddMemberByUsernameDialogState();
}

class _AddMemberByUsernameDialogState
    extends State<_AddMemberByUsernameDialog> {
  final _controller = TextEditingController();
  bool _submitting = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final username =
        _controller.text.trim().replaceFirst(RegExp(r'^@+'), '');
    if (username.isEmpty) {
      setState(() => _error = 'Enter a username');
      return;
    }
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      final member = await widget.ref
          .read(authProvider.notifier)
          .addMemberByUsername(groupId: widget.groupId, username: username);
      if (!mounted) return;
      Navigator.pop(context, member);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.toString().replaceFirst('Exception: ', '');
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add Member by Username'),
      content: TextField(
        controller: _controller,
        autocorrect: false,
        autofocus: true,
        decoration: InputDecoration(
          labelText: 'Username',
          hintText: '@username',
          prefixIcon: const Icon(Icons.alternate_email),
          border: const OutlineInputBorder(),
          errorText: _error,
        ),
        onSubmitted: (_) => _submitting ? null : _submit(),
      ),
      actions: [
        TextButton(
          onPressed: _submitting ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submitting ? null : _submit,
          child: _submitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Add'),
        ),
      ],
    );
  }
}
