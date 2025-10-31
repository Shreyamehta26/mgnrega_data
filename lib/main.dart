import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:fl_chart/fl_chart.dart';

void main() {
  runApp(const MgnregaApp());
}

class MgnregaApp extends StatelessWidget {
  const MgnregaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'MGNREGA Data Viewer',
      theme: ThemeData(primarySwatch: Colors.deepPurple),
      home: const MgnregaScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class MgnregaScreen extends StatefulWidget {
  const MgnregaScreen({super.key});

  @override
  State<MgnregaScreen> createState() => _MgnregaScreenState();
}

class _MgnregaScreenState extends State<MgnregaScreen> {
  List records = [];
  bool loading = false;
  final TextEditingController stateController = TextEditingController(
    text: 'MAHARASHTRA',
  );

  Future<void> fetchData() async {
    setState(() => loading = true);
    final state = stateController.text.trim();
    final url = Uri.parse('http://localhost:8080/mgnrega?state=$state');
    ;

    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() => records = data['records'] ?? []);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: ${response.statusCode}')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to fetch: $e')));
    } finally {
      setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MGNREGA Dashboard'), centerTitle: true),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: stateController,
              decoration: InputDecoration(
                labelText: 'Enter State Name',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: fetchData,
              icon: const Icon(Icons.search),
              label: const Text('Fetch Data'),
            ),
            const SizedBox(height: 20),
            if (loading) const CircularProgressIndicator(),
            if (!loading && records.isNotEmpty) ...[
              Expanded(child: BarChartWidget(records: records)),
              const SizedBox(height: 20),
              Expanded(
                child: ListView.builder(
                  itemCount: records.length,
                  itemBuilder: (context, i) {
                    final r = records[i];
                    return Card(
                      elevation: 3,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      child: ListTile(
                        title: Text(r['district_name'] ?? 'Unknown'),
                        subtitle: Text("Total Exp: ${r['Total_Exp'] ?? 'N/A'}"),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class BarChartWidget extends StatelessWidget {
  final List records;
  const BarChartWidget({super.key, required this.records});

  @override
  Widget build(BuildContext context) {
    final bars =
        records.asMap().entries.map((entry) {
          final index = entry.key;
          final r = entry.value;
          final yValue = double.tryParse(r['Total_Exp'].toString()) ?? 0;
          return BarChartGroupData(
            x: index,
            barRods: [
              BarChartRodData(
                toY: yValue,
                width: 14,
                color: const Color.fromARGB(255, 150, 109, 220),
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          );
        }).toList();

    return BarChart(
      BarChartData(
        barGroups: bars,
        gridData: FlGridData(show: false),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 42,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();
                if (index < 0 || index >= records.length) {
                  return const SizedBox();
                }
                return Transform.rotate(
                  angle: -0.6,
                  child: Text(
                    records[index]['district_name'] ?? '',
                    style: const TextStyle(fontSize: 9),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
