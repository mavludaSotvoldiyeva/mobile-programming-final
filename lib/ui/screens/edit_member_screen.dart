import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../models/roommate.dart';
import 'add_member_screen.dart';

/// Screen 25: Validated form for updating a roommate's display name,
/// Telegram handle, room note or phone note.
/// Owned by Member 4 (Dilnavoz Sultonova).
class EditMemberScreen extends StatefulWidget {
  static const String routePath = '/groups/:groupId/members/:memberId/edit';

  final String groupId;
  final String memberId;
  final Roommate? initialRoommate;
  final ValueChanged<Roommate>? onMemberUpdated;

  /// Names of the OTHER roommates in this group (this roommate excluded).
  final List<String> otherNames;

  const EditMemberScreen({
    super.key,
    required this.groupId,
    required this.memberId,
    this.initialRoommate,
    this.onMemberUpdated,
    this.otherNames = const [],
  });

  @override
  State<EditMemberScreen> createState() => _EditMemberScreenState();
}

class _EditMemberScreenState extends State<EditMemberScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _telegramController;
  late final TextEditingController _roomNoteController;
  late final TextEditingController _phoneController;

  /// True once the fields show the roommate's saved values.
  bool _filled = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _telegramController = TextEditingController();
    _roomNoteController = TextEditingController();
    _phoneController = TextEditingController();
    _fillFields(widget.initialRoommate);
  }

  /// The roommate can arrive after the first build (e.g. the page was
  /// opened directly while roommates were still loading).
  @override
  void didUpdateWidget(EditMemberScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _fillFields(widget.initialRoommate);
  }

  /// Fills the fields once, so the user's typing is never overwritten.
  void _fillFields(Roommate? roommate) {
    if (_filled || roommate == null) return;
    _nameController.text = roommate.name;
    _telegramController.text = roommate.telegramUsername;
    _roomNoteController.text = roommate.roomNote;
    _phoneController.text = roommate.phoneNote;
    _filled = true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _telegramController.dispose();
    _roomNoteController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  String? _validateName(String? value) {
    final name = (value ?? '').trim();
    if (name.isEmpty) {
      return 'Display name is required';
    }
    if (name.length < 2) {
      return 'Name must be at least 2 characters';
    }
    if (isDuplicateName(name, widget.otherNames)) {
      return 'A roommate with this name already exists';
    }
    return null;
  }

  /// Same rule as Add Member, but an unchanged username is always accepted:
  /// account usernames from Sign Up may be shorter than 5 characters.
  String? _validateTelegram(String? value) {
    final unchanged = cleanTelegramUsername(value ?? '') ==
        (widget.initialRoommate?.telegramUsername ?? '');
    if (unchanged) return null;
    return validateTelegramUsername(value);
  }

  String? _validatePhone(String? value) {
    final phone = (value ?? '').trim();
    if (phone.isEmpty) {
      return null;
    }
    final digits = phone.replaceAll(RegExp(r'[\s\-+()]'), '');
    if (!RegExp(r'^\d{9,12}$').hasMatch(digits)) {
      return 'Enter a valid phone, e.g. +998 90 123 45 67';
    }
    return null;
  }

  void _saveChanges() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    final base = widget.initialRoommate ??
        Roommate(id: widget.memberId, groupId: widget.groupId, name: '');

    final updated = base.copyWith(
      name: _nameController.text.trim(),
      telegramUsername: cleanTelegramUsername(_telegramController.text),
      roomNote: _roomNoteController.text.trim(),
      phoneNote: _phoneController.text.trim(),
    );

    widget.onMemberUpdated?.call(updated);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${updated.name} updated')),
    );

    if (GoRouter.maybeOf(context) != null) {
      context.go('/groups/${widget.groupId}/members/${widget.memberId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Roommate'),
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
                    labelText: 'Display Name',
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
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.alternate_email),
                  ),
                  validator: _validateTelegram,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _roomNoteController,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Room / Bed Note (optional)',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.bed_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Phone Note (optional)',
                    hintText: '+998 90 123 45 67',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  validator: _validatePhone,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _saveChanges,
                  icon: const Icon(Icons.save_outlined),
                  label: const Padding(
                    padding: EdgeInsets.symmetric(vertical: 14),
                    child: Text('Save Changes'),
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
