import 'package:flutter/material.dart';

/// Screen 35: interactive guide to equal splitting in Uzbek soums.
class AboutAndGuideScreen extends StatefulWidget {
  static const routePath = '/about';
  const AboutAndGuideScreen({super.key});
  @override
  State<AboutAndGuideScreen> createState() => _AboutAndGuideScreenState();
}

class _AboutAndGuideScreenState extends State<AboutAndGuideScreen> {
  final _amount = TextEditingController(text: '200000');
  final _people = TextEditingController(text: '4');
  final _form = GlobalKey<FormState>();
  String _result = '50,000 UZS each';
  @override
  void dispose() {
    _amount.dispose();
    _people.dispose();
    super.dispose();
  }

  String? _positive(String? text) {
    final value = int.tryParse(text ?? '');
    return value == null || value <= 0 ? 'Enter a positive whole number' : null;
  }

  void _calculate() {
    if (!_form.currentState!.validate()) return;
    final amount = int.parse(_amount.text);
    final people = int.parse(_people.text);
    final base = amount ~/ people;
    final remainder = amount % people;
    setState(() => _result = remainder == 0 ? '$base UZS each' : '$remainder people pay ${base + 1} UZS; ${people - remainder} pay $base UZS.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('About & Guide')),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
      Text('SplitSplit (RoomSplit)', style: Theme.of(context).textTheme.headlineSmall),
      const Text('Track shared apartment expenses in Uzbek soums. No real money transfers.'),
      const SizedBox(height: 16),
      const ListTile(leading: Icon(Icons.groups), title: Text('Create a group and add roommates')),
      const ListTile(leading: Icon(Icons.receipt_long), title: Text('Record an expense and select participants')),
      const ListTile(leading: Icon(Icons.balance), title: Text('Review balances and record repayments')),
      const Divider(),
      Text('Equal-split calculator', style: Theme.of(context).textTheme.titleLarge),
      Form(key: _form, child: Column(children: [
        TextFormField(controller: _amount, decoration: const InputDecoration(labelText: 'Total (UZS)'), keyboardType: TextInputType.number, validator: _positive),
        TextFormField(controller: _people, decoration: const InputDecoration(labelText: 'Roommates'), keyboardType: TextInputType.number, validator: _positive),
        const SizedBox(height: 12),
        FilledButton(onPressed: _calculate, child: const Text('Calculate')),
      ])),
      Card(child: Padding(padding: const EdgeInsets.all(20), child: Text(_result, style: Theme.of(context).textTheme.titleLarge))),
      const SizedBox(height: 16),
      const Text('Team Winx • Mobile Programming\nKomil Q., Mavluda S., Nurlan M., Dilnavoz S. and Member 5.'),
    ])),
  );
}
