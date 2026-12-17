import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/roommate.dart';

/// Screen 23: Validated form for adding a new roommate to a group.
/// Owned by Member 4 (Dilnavoz Sultonova).
class AddMemberScreen extends StatefulWidget {
  static const String routePath = '/groups/:groupId/members/add';

  final String groupId;
  final ValueChanged<Roommate>? onMemberAdded;

  /// Names already used in this group, so the same person is not added twice.
  final List<String> existingNames;

  const AddMemberScreen({
    super.key,
    required this.groupId,
    this.onMemberAdded,
    this.existingNames = const [],
  });

  @override
  State<AddMemberScreen> createState() => _AddMemberScreenState();
}

class _AddMemberScreenState extends State<AddMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _telegramController = TextEditingController();
  final _roomNoteController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _telegramController.dispose();
    _roomNoteController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) {
      return 'Roommate name is required';
    }
    if (name.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (isDuplicateName(name, widget.existingNames)) {
      return 'A roommate with this name already exists';
    }
    return null;
  }

  String? _validateTelegram(String? value) {
    return validateTelegramUsername(value);
  }

  void _saveMember() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final newRoommate = Roommate(
      id: 'member-${DateTime.now().millisecondsSinceEpoch}',
      groupId: widget.groupId,
      name: _nameController.text.trim(),
      telegramUsername: cleanTelegramUsername(_telegramController.text),
      roomNote: _roomNoteController.text.trim(),
    );

    widget.onMemberAdded?.call(newRoommate);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${newRoommate.name} added to the group')),
    );

    if (GoRouter.maybeOf(context) != null) {
      context.go('/groups/${widget.groupId}/members');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add Roommate'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Roommate Name',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: _validateName,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _telegramController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Telegram Username (optional)',
                    hintText: 'e.g. dilnavoz_s',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                  validator: _validateTelegram,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _roomNoteController,
                  decoration: const InputDecoration(
                    labelText: 'Room / Bed Note (optional)',
                    hintText: 'e.g. Room B, top bunk',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.bed_outlined),
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _saveMember,
                  icon: const Icon(Icons.person_add_alt_1),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('Add Roommate'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// True when [name] matches one of [existingNames], ignoring case and spaces.
bool isDuplicateName(String name, List<String> existingNames) {
  final wanted = name.trim().toLowerCase();
  return existingNames.any((other) => other.trim().toLowerCase() == wanted);
}

/// Removes a leading "@" and surrounding spaces from a Telegram handle.
String cleanTelegramUsername(String raw) {
  final trimmed = raw.trim();
  return trimmed.startsWith('@') ? trimmed.substring(1) : trimmed;
}

/// Telegram usernames are optional, but when given they must be
/// 5–32 characters of letters, digits or underscores.
String? validateTelegramUsername(String? value) {
  final username = cleanTelegramUsername(value ?? '');
  if (username.isEmpty) {
    return null;
  }
  final validPattern = RegExp(r'^[A-Za-z0-9_]{5,32}$');
  if (!validPattern.hasMatch(username)) {
    return 'Use 5-32 letters, digits or underscores';
  }
  return null;
}
