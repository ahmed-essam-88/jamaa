import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String appName = 'JAMAA';
const String appTagline = 'Split group costs and see who owes who';
const String appDesc = 'Everyone writes what they paid on a trip or an outing, and the app works out the balance for each person and who should pay whom.';
const String appDescAr = 'كل واحد يكتب دفع إيه في رحلة أو خروجة، والتطبيق يحسب رصيد كل واحد ومين يدفع لمين.';
const String developer = 'احمد عصام محمد توفيق حسن';
const Color seed = Color(0xFF35E0B8);

void main() => runApp(const App());

class App extends StatelessWidget {
  const App({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: appName,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: seed, useMaterial3: true, brightness: Brightness.dark),
        home: const HomePage(),
      );
}

/// Tiny JSON store on the device. Nothing leaves the phone.
class Store {
  static Future<List<Map<String, dynamic>>> load(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);
    if (raw == null || raw.isEmpty) return <Map<String, dynamic>>[];
    try {
      return (jsonDecode(raw) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return <Map<String, dynamic>>[];
    }
  }

  static Future<void> save(String key, List<Map<String, dynamic>> items) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(items));
  }

  static Future<String> getStr(String key, [String fallback = '']) async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(key) ?? fallback;
  }

  static Future<void> setStr(String key, String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, value);
  }
}

void showAbout(BuildContext context) {
  showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text(appName),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Text(appDesc),
            const SizedBox(height: 10),
            Text(appDescAr, textDirection: TextDirection.rtl, style: const TextStyle(height: 1.7)),
            const Divider(height: 26),
            const Text('DEVELOPER', style: TextStyle(fontSize: 11, letterSpacing: 1.4)),
            const SizedBox(height: 4),
            const Text(developer, textDirection: TextDirection.rtl, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            const SizedBox(height: 8),
            const Text('Free, works offline, no account, no ads.', style: TextStyle(fontSize: 12)),
          ],
        ),
      ),
      actions: <Widget>[TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Close'))],
    ),
  );
}

Widget panel(String title, Widget child, {String? note}) => Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            const SizedBox(height: 10),
            child,
            if (note != null) ...<Widget>[
              const SizedBox(height: 8),
              Text(note, style: const TextStyle(fontSize: 12, color: Colors.white60)),
            ],
          ],
        ),
      ),
    );

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
List<Map<String, dynamic>> people = <Map<String, dynamic>>[];
List<Map<String, dynamic>> costs = <Map<String, dynamic>>[];
bool ready = false;
static const String peopleKey = 'jamaa_people';
static const String costsKey = 'jamaa_costs';

@override
void initState() {
  super.initState();
  _load();
}

Future<void> _load() async {
  final List<Map<String, dynamic>> p = await Store.load(peopleKey);
  final List<Map<String, dynamic>> c = await Store.load(costsKey);
  setState(() {
    people = p;
    costs = c;
    ready = true;
  });
}

Future<void> _persist() async {
  await Store.save(peopleKey, people);
  await Store.save(costsKey, costs);
}

Future<void> _addPerson() async {
  final TextEditingController c = TextEditingController();
  await showDialog<void>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('Add a person'),
      content: TextField(controller: c, autofocus: true, decoration: const InputDecoration(labelText: 'Name')),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            if (c.text.trim().isEmpty) return;
            setState(() => people.add(<String, dynamic>{'name': c.text.trim()}));
            Navigator.of(ctx).pop();
            _persist();
          },
          child: const Text('Add'),
        ),
      ],
    ),
  );
}

Future<void> _addCost() async {
  if (people.isEmpty) return;
  final TextEditingController label = TextEditingController();
  final TextEditingController amount = TextEditingController();
  String payer = '${people.first['name']}';
  await showDialog<void>(
    context: context,
    builder: (BuildContext ctx) => AlertDialog(
      title: const Text('What was paid?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          TextField(controller: label, autofocus: true, decoration: const InputDecoration(labelText: 'For what')),
          const SizedBox(height: 8),
          TextField(controller: amount, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Amount')),
          const SizedBox(height: 8),
          StatefulBuilder(
            builder: (BuildContext c2, StateSetter setLocal) => DropdownButtonFormField<String>(
              value: payer,
              decoration: const InputDecoration(labelText: 'Who paid'),
              items: <DropdownMenuItem<String>>[
                for (final Map<String, dynamic> p in people) DropdownMenuItem<String>(value: '${p['name']}', child: Text('${p['name']}')),
              ],
              onChanged: (String? v) => setLocal(() => payer = v ?? '${people.first['name']}'),
            ),
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(onPressed: () => Navigator.of(ctx).pop(), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final double? v = double.tryParse(amount.text);
            if (v == null || label.text.trim().isEmpty) return;
            setState(() => costs.add(<String, dynamic>{'label': label.text.trim(), 'amount': v, 'payer': payer}));
            Navigator.of(ctx).pop();
            _persist();
          },
          child: const Text('Add'),
        ),
      ],
    ),
  );
}

@override
Widget build(BuildContext context) {
  double total = 0;
  for (final Map<String, dynamic> c in costs) {
    total += (c['amount'] as num?)?.toDouble() ?? 0;
  }
  final double share = people.isEmpty ? 0 : total / people.length;
  final Map<String, double> balance = <String, double>{};
  for (final Map<String, dynamic> p in people) {
    balance['${p['name']}'] = -share;
  }
  for (final Map<String, dynamic> c in costs) {
    final String payer = '${c['payer']}';
    balance[payer] = (balance[payer] ?? 0) + ((c['amount'] as num?)?.toDouble() ?? 0);
  }
  return Scaffold(
    appBar: AppBar(
      title: const Text(appName),
      actions: <Widget>[
        IconButton(onPressed: _addPerson, icon: const Icon(Icons.person_add_alt)),
        IconButton(onPressed: () => showAbout(context), icon: const Icon(Icons.info_outline)),
      ],
    ),
    floatingActionButton: FloatingActionButton(onPressed: _addCost, child: const Icon(Icons.receipt_long)),
    body: !ready
        ? const Center(child: CircularProgressIndicator())
        : ListView(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 90),
            children: <Widget>[
              panel('The group', Text('$total paid by ${people.length} people · ${share.toStringAsFixed(2)} each', style: const TextStyle(fontSize: 15)),
                  note: 'Everyone counts for an equal share. Add people first, then what each one paid.'),
              for (final MapEntry<String, double> e in balance.entries)
                Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    dense: true,
                    title: Text(e.key),
                    trailing: Text(
                      e.value >= 0 ? 'gets ${e.value.toStringAsFixed(2)}' : 'owes ${(-e.value).toStringAsFixed(2)}',
                      style: TextStyle(fontWeight: FontWeight.w700, color: e.value >= 0 ? Colors.greenAccent : Colors.orangeAccent),
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              for (final Map<String, dynamic> c in costs)
                Card(
                  margin: const EdgeInsets.only(bottom: 6),
                  child: ListTile(
                    dense: true,
                    title: Text('${c['label']}'),
                    subtitle: Text('paid by ${c['payer']}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(((c['amount'] as num?)?.toDouble() ?? 0).toStringAsFixed(2)),
                        IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            setState(() => costs.remove(c));
                            _persist();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
  );
}
}
