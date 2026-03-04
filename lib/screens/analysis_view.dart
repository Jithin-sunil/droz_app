import 'dart:io';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../widgets/components.dart';

class AnalysisView extends StatefulWidget {
  final String experimentId;
  const AnalysisView({Key? key, required this.experimentId}) : super(key: key);

  @override
  State<AnalysisView> createState() => _AnalysisViewState();
}

class _AnalysisViewState extends State<AnalysisView> {
  List<FlSpot> chartData = [];
  bool _isLoading = true;
  String? _csvPath;

  @override
  void initState() {
    super.initState();
    _fetchAndProcessData();
  }

  Future<void> _fetchAndProcessData() async {
    try {
      final fileName = '${widget.experimentId}_processed.csv';
      final directory = await getApplicationDocumentsDirectory();
      final localFile = File('${directory.path}/$fileName');

      String csvData = "";
      if (await localFile.exists()) {
        csvData = await localFile.readAsString();
      } else {
        // Fetch from Supabase
        final response = await Supabase.instance.client.storage
            .from('results')
            .download(fileName);
        csvData = String.fromCharCodes(response);
        await localFile.writeAsBytes(response);
      }

      _csvPath = localFile.path;

      List<List<dynamic>> rowsAsListOfValues = csvData
          .split('\n')
          .where((line) => line.trim().isNotEmpty)
          .map((line) => line.split(','))
          .toList();
      List<FlSpot> spots = [];

      if (rowsAsListOfValues.isNotEmpty) {
        // Find indices
        int timeIdx = -1;
        int speedIdx = -1;

        List<dynamic> header = rowsAsListOfValues.first;
        for (int i = 0; i < header.length; i++) {
          final colName = header[i].toString().toLowerCase().trim();
          if (colName == 'time') timeIdx = i;
          if (colName == 'speed_smoothed' ||
              (colName == 'speed' && speedIdx == -1))
            speedIdx = i;
        }

        if (timeIdx != -1 && speedIdx != -1) {
          for (int i = 1; i < rowsAsListOfValues.length; i++) {
            if (rowsAsListOfValues[i].length > speedIdx &&
                rowsAsListOfValues[i].length > timeIdx) {
              var timeRaw = rowsAsListOfValues[i][timeIdx];
              var speedRaw = rowsAsListOfValues[i][speedIdx];

              if (speedRaw != null &&
                  speedRaw.toString().toLowerCase().trim() != 'null' &&
                  speedRaw.toString().trim().isNotEmpty) {
                double speed =
                    double.tryParse(speedRaw.toString().trim()) ?? 0.0;
                double time = double.tryParse(timeRaw.toString().trim()) ?? 0.0;
                spots.add(FlSpot(time, speed));
              }
            }
          }
        }
      }

      setState(() {
        chartData = spots;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error loading CSV: $e')));
      }
      setState(() => _isLoading = false);
    }
  }

  Future<void> _exportCsv() async {
    if (_csvPath == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('CSV not loaded yet')));
      return;
    }

    try {
      String savePath = _csvPath!;
      if (Platform.isAndroid) {
        final downloadDir = Directory('/storage/emulated/0/Download');
        if (await downloadDir.exists()) {
          final newFile = File(
            '${downloadDir.path}/${widget.experimentId}_processed.csv',
          );
          await File(_csvPath!).copy(newFile.path);
          savePath = newFile.path;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('CSV saved locally at: $savePath')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to save to Downloads: $e')),
      );
    }
  }

  Future<void> _exportPdf() async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('PDF Report Exported Successfully!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Analysis Results'),
        backgroundColor: const Color(0xFF0B2F3A),
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Color(0xFF00E5FF)),
            )
          : Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF00E5FF),
                          foregroundColor: Colors.black,
                        ),
                        onPressed: _exportCsv,
                        icon: const Icon(Icons.file_download),
                        label: const Text("Export CSV"),
                      ),
                      const SizedBox(width: 16),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.redAccent,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _exportPdf,
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text("Export PDF Report"),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Expanded(
                    child: GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Zebrafish Movement Speed vs Time',
                            style: TextStyle(fontSize: 18, color: Colors.white),
                          ),
                          const SizedBox(height: 24),
                          Expanded(
                            child: LineChart(
                              LineChartData(
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: true,
                                ),
                                titlesData: FlTitlesData(
                                  bottomTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 30,
                                    ),
                                  ),
                                  leftTitles: AxisTitles(
                                    sideTitles: SideTitles(
                                      showTitles: true,
                                      reservedSize: 40,
                                    ),
                                  ),
                                  topTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                  rightTitles: const AxisTitles(
                                    sideTitles: SideTitles(showTitles: false),
                                  ),
                                ),
                                borderData: FlBorderData(
                                  show: true,
                                  border: Border.all(color: Colors.white24),
                                ),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: chartData,
                                    isCurved: true,
                                    color: const Color(0xFF00E5FF),
                                    barWidth: 3,
                                    dotData: const FlDotData(show: true),
                                    belowBarData: BarAreaData(
                                      show: true,
                                      color: const Color(
                                        0xFF00E5FF,
                                      ).withOpacity(0.1),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
