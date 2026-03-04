import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/components.dart';
import 'analysis_view.dart';

class HistoryView extends StatefulWidget {
  const HistoryView({Key? key}) : super(key: key);

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<HistoryView> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Experiment History',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _searchController,
            onChanged: (val) {
              setState(() {
                _searchQuery = val;
              });
            },
            decoration: InputDecoration(
              labelText: 'Search Experiments',
              prefixIcon: const Icon(Icons.search, color: Color(0xFF00E5FF)),
              filled: true,
              fillColor: Colors.white.withOpacity(0.1),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: StreamBuilder<List<Map<String, dynamic>>>(
              stream: Supabase.instance.client
                  .from('experiments')
                  .stream(primaryKey: ['id'])
                  .order('created_at', ascending: false),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)));
                }

                var experiments = snapshot.data!;
                if (_searchQuery.isNotEmpty) {
                  experiments = experiments.where((e) {
                    final name = (e['experiment_name'] ?? '').toString().toLowerCase();
                    return name.contains(_searchQuery.toLowerCase());
                  }).toList();
                }

                if (experiments.isEmpty) {
                  return const Center(child: Text('No experiments found.', style: TextStyle(color: Colors.white54)));
                }

                return ListView.builder(
                  itemCount: experiments.length,
                  itemBuilder: (context, index) {
                    final exp = experiments[index];
                    final isComplete = exp['status'] == 'completed';

                    return Card(
                      color: const Color(0xFF0B2F3A),
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ListTile(
                        leading: Icon(
                          isComplete ? Icons.check_circle : Icons.sync,
                          color: isComplete ? const Color(0xFF00E5FF) : Colors.orangeAccent,
                        ),
                        title: Text(exp['experiment_name'] ?? 'Unknown', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Status: ${exp['status']} | Date: ${exp['created_at'].toString().split('T')[0]}'),
                        trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
                        onTap: () {
                          if (isComplete) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => AnalysisView(experimentId: exp['id'].toString()),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Experiment is still processing.')),
                            );
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
