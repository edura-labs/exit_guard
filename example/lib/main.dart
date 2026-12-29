// ignore_for_file: deprecated_member_use

import 'package:exit_guard/exit_guard.dart';
import 'package:flutter/material.dart';

void main() => runApp(
      MaterialApp(
        title: 'exit_guard',
        theme: ThemeData(colorSchemeSeed: Colors.indigo),
        darkTheme: ThemeData(colorSchemeSeed: Colors.indigo, brightness: Brightness.dark),
        home: const HomePage(),
      ),
    );

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('exit_guard')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            spacing: 12,
            children: [
              FilledButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const ProfilePage())),
                child: const Text('Edit profile'),
              ),
              OutlinedButton(
                onPressed: () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true,
                  enableDrag: false, // dragging a sheet down would close it without asking
                  builder: (_) => const NoteSheet(),
                ),
                child: const Text('Write a note'),
              ),
            ],
          ),
        ),
      );
}

/// Text fields and a switch, with a save that stays on the page.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _guard = GlobalKey<ExitGuardState>();
  final _name = TextEditingController(text: 'Ada Lovelace');
  final _email = TextEditingController(text: 'ada@example.com');
  bool _news = true;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  void _save() {
    _guard.currentState!.markSaved();
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Saved')));
  }

  @override
  Widget build(BuildContext context) => ExitGuard(
        key: _guard,
        listenable: Listenable.merge([_name, _email]),
        value: () => (_name.text, _email.text, _news),
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Edit profile'),
            actions: [TextButton(onPressed: _save, child: const Text('Save'))],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              TextField(
                controller: _name,
                decoration: const InputDecoration(labelText: 'Name'),
              ),
              TextField(
                controller: _email,
                decoration: const InputDecoration(labelText: 'Email'),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Send me news'),
                value: _news,
                onChanged: (news) => setState(() => _news = news),
              ),
            ],
          ),
        ),
      );
}

/// A sheet with its own words for the question, and a save that closes it.
class NoteSheet extends StatefulWidget {
  const NoteSheet({super.key});

  @override
  State<NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends State<NoteSheet> {
  final _note = TextEditingController();

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExitGuard(
        listenable: _note,
        value: () => _note.text,
        confirm: (context) => showDiscardDialog(context, title: 'Throw this note away?', discardLabel: 'Throw away'),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(context).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 12,
            children: [
              TextField(
                controller: _note,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Note'),
              ),
              FilledButton(onPressed: () => Navigator.pop(context), child: const Text('Save')),
            ],
          ),
        ),
      );
}
