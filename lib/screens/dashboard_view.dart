import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../widgets/components.dart';

class DashboardView extends StatelessWidget {
  const DashboardView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Dashboard',
            style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: FutureBuilder<List<dynamic>>(
              future: Supabase.instance.client
                  .from('experiments')
                  .select()
                  .order('created_at', ascending: false)
                  .limit(5),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator(color: Color(0xFF00E5FF)));
                }

                if (snapshot.hasError) {
                  return const Center(child: Text('Error loading dashboard data', style: TextStyle(color: Colors.red)));
                }

                final recentExperiments = snapshot.data ?? [];

                return GridView.count(
                  crossAxisCount: MediaQuery.of(context).size.width > 800 ? 3 : 1,
                  crossAxisSpacing: 24,
                  mainAxisSpacing: 24,
                  childAspectRatio: 1.5,
                  children: [
                    _buildStatCard(
                      'Total Experiments', 
                      recentExperiments.length.toString(), 
                      Icons.science
                    ),
                    _buildStatCard(
                      'Processing', 
                      recentExperiments.where((e) => e['status'] == 'processing').length.toString(), 
                      Icons.sync
                    ),
                    _buildStatCard(
                      'Completed', 
                      recentExperiments.where((e) => e['status'] == 'completed').length.toString(), 
                      Icons.check_circle
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return GlassCard(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 48, color: const Color(0xFF00E5FF)),
          const SizedBox(height: 16),
          Text(value, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontSize: 16, color: Colors.white70)),
        ],
      ),
    );
  }
}
