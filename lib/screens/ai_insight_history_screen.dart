
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:file_saver/file_saver.dart';
import 'package:pdf/widgets.dart' as pw;
import 'dart:typed_data';

import '../services/ai_insight_history_service.dart';

class AiInsightHistoryScreen extends StatefulWidget {
  const AiInsightHistoryScreen({super.key});

  @override
  State<AiInsightHistoryScreen> createState() =>
      _AiInsightHistoryScreenState();
}

class _AiInsightHistoryScreenState
    extends State<AiInsightHistoryScreen> {
  static const bg = Color(0xFF07171E);
  static const surface = Color(0xFF10252D);
  static const emerald = Color(0xFF19C99B);
  static const white = Color(0xFFF5FFFC);
  static const muted = Color(0xFF94B2AE);
  static const border = Color(0xFF26434A);

  List<Map<String, dynamic>> _history = [];
  bool _loading = true;
  bool _exporting = false;

  final TextEditingController _searchController =
  TextEditingController();

  String _selectedFilter = 'All';

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    final records = await AiInsightHistoryService.getAll();

    if (!mounted) return;

    setState(() {
      _history = records;
      _loading = false;
    });
  }

  String _formatDate(dynamic timestamp) {
    final date =
    DateTime.fromMillisecondsSinceEpoch(timestamp as int);

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    final hour = date.hour % 12 == 0 ? 12 : date.hour % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = date.hour >= 12 ? 'PM' : 'AM';

    return '$day/$month/$year • $hour:$minute $period';
  }

  List<Map<String, dynamic>> get _filteredHistory {
    final query = _searchController.text.trim().toLowerCase();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    final weekStart =
    today.subtract(Duration(days: today.weekday - 1));

    return _history.where((item) {
      final text = (item['text'] ?? '').toString().toLowerCase();

      final matchesSearch =
          query.isEmpty || text.contains(query);

      final createdAt =
      DateTime.fromMillisecondsSinceEpoch(
        item['createdAt'] as int,
      );

      bool matchesDate = true;

      switch (_selectedFilter) {
        case 'Today':
          matchesDate = !createdAt.isBefore(today);

          break;

        case 'This Week':
          matchesDate = !createdAt.isBefore(weekStart);

          break;

        case 'This Month':
          matchesDate = createdAt.year == now.year &&
              createdAt.month == now.month;

          break;

        case 'All':
          matchesDate = true;

          break;
      }

      return matchesSearch && matchesDate;
    }).toList();
  }

  Future<void> _deleteEntry(String id) async {
    await AiInsightHistoryService.delete(id);
    await _loadHistory();
  }

  void _openResult(Map<String, dynamic> item) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _AiHistoryDetailScreen(
          text: item['text'] as String,
          date: _formatDate(item['createdAt']),
        ),
      ),
    );
  }

  Future<void> _exportTxt() async {
    if (_filteredHistory.isEmpty) {
      _showMessage('No AI history available to export.');
      return;
    }

    setState(() => _exporting = true);

    try {
      final buffer = StringBuffer();

      buffer.writeln('SMARTSPEND AI - INSIGHTS HISTORY');
      buffer.writeln('=' * 40);
      buffer.writeln();

      for (final item in _filteredHistory) {
        buffer.writeln('Generated: ${_formatDate(item['createdAt'])}');
        buffer.writeln('-' * 35);
        buffer.writeln(item['text']);
        buffer.writeln();
        buffer.writeln('=' * 40);
        buffer.writeln();
      }

      await FileSaver.instance.saveFile(
        name: 'SmartSpend_AI_History',
        bytes: Uint8List.fromList(
          utf8.encode(buffer.toString()),
        ),
        fileExtension: 'txt',
        mimeType: MimeType.text,
      );

      _showMessage('TXT export completed.');
    } catch (e) {
      _showMessage('TXT export failed: $e');
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  Future<void> _exportPdf() async {
    if (_filteredHistory.isEmpty) {
      _showMessage('No AI history available to export.');
      return;
    }

    setState(() => _exporting = true);

    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          build: (context) => [
            pw.Text(
              'SmartSpend AI',
              style: pw.TextStyle(
                fontSize: 24,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
            pw.SizedBox(height: 5),
            pw.Text(
              'AI Insights History',
              style: const pw.TextStyle(fontSize: 16),
            ),
            pw.SizedBox(height: 20),

            ..._filteredHistory.expand((item) => [
              pw.Text(
                'Generated: ${_formatDate(item['createdAt'])}',
                style: pw.TextStyle(
                  fontWeight: pw.FontWeight.bold,
                  fontSize: 11,
                ),
              ),
              pw.SizedBox(height: 8),
              pw.Text(
                item['text'].toString(),
                style: const pw.TextStyle(
                  fontSize: 11,
                ),
              ),
              pw.Divider(),
              pw.SizedBox(height: 12),
            ]),
          ],
        ),
      );

      final bytes = await pdf.save();

      await FileSaver.instance.saveFile(
        name: 'SmartSpend_AI_History',
        bytes: bytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );

      _showMessage('PDF export completed.');
    } catch (e) {
      _showMessage('PDF export failed: $e');
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: surface,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredHistory;

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        foregroundColor: white,
        title: const Text('AI Insights History'),
        actions: [
          PopupMenuButton<String>(
            icon: const Icon(Icons.download_rounded),
            tooltip: 'Export History',
            color: surface,
            onSelected: (value) {
              if (value == 'txt') {
                _exportTxt();
              } else if (value == 'pdf') {
                _exportPdf();
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'pdf',
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf,
                        color: emerald),
                    SizedBox(width: 10),
                    Text(
                      'Export as PDF',
                      style: TextStyle(color: white),
                    ),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'txt',
                child: Row(
                  children: [
                    Icon(Icons.description,
                        color: emerald),
                    SizedBox(width: 10),
                    Text(
                      'Export as TXT',
                      style: TextStyle(color: white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _loading
          ? const Center(
        child: CircularProgressIndicator(
          color: emerald,
        ),
      )
          : Column(
        children: [
          // SEARCH
          Padding(
            padding: const EdgeInsets.fromLTRB(
                16, 16, 16, 10),
            child: TextField(
              controller: _searchController,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(color: white),
              decoration: InputDecoration(
                hintText: 'Search AI insights...',
                hintStyle: const TextStyle(color: muted),
                prefixIcon: const Icon(
                  Icons.search,
                  color: emerald,
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(
                    Icons.close,
                    color: muted,
                  ),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {});
                  },
                )
                    : null,
                filled: true,
                fillColor: surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide:
                  const BorderSide(color: border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide:
                  const BorderSide(color: border),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(15),
                  borderSide:
                  const BorderSide(color: emerald),
                ),
              ),
            ),
          ),

          // DATE FILTER
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(
                  horizontal: 16),
              children: [
                'All',
                'Today',
                'This Week',
                'This Month',
              ].map((filter) {
                final selected =
                    _selectedFilter == filter;

                return Padding(
                  padding:
                  const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(filter),
                    selected: selected,
                    onSelected: (_) {
                      setState(() {
                        _selectedFilter = filter;
                      });
                    },
                    selectedColor: emerald,
                    backgroundColor: surface,
                    labelStyle: TextStyle(
                      color: selected ? bg : white,
                      fontWeight: FontWeight.w600,
                    ),
                    side: const BorderSide(
                        color: border),
                  ),
                );
              }).toList(),
            ),
          ),

          // HISTORY COUNT
          Padding(
            padding: const EdgeInsets.fromLTRB(
                18, 12, 18, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.auto_awesome,
                  color: emerald,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Text(
                  '${filtered.length} AI insight${filtered.length == 1 ? '' : 's'}',
                  style: const TextStyle(
                    color: muted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                if (_exporting)
                  const SizedBox(
                    width: 17,
                    height: 17,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: emerald,
                    ),
                  ),
              ],
            ),
          ),

          // HISTORY LIST
          Expanded(
            child: filtered.isEmpty
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.search_off_rounded,
                      size: 55,
                      color: muted,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'No matching AI insights',
                      style: TextStyle(
                        color: white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Try another search or date filter.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _selectedFilter = 'All';
                        });
                      },
                      child: const Text(
                        'Clear Filters',
                        style: TextStyle(
                          color: emerald,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
                : RefreshIndicator(
              color: emerald,
              onRefresh: _loadHistory,
              child: ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: filtered.length,
                itemBuilder: (context, index) {
                  final item = filtered[index];
                  final text =
                  item['text'] as String;
                  final id =
                  item['id'] as String;

                  return Container(
                    margin: const EdgeInsets.only(
                        bottom: 13),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius:
                      BorderRadius.circular(18),
                      border: Border.all(
                          color: border),
                    ),
                    child: ListTile(
                      contentPadding:
                      const EdgeInsets.all(16),
                      leading: const CircleAvatar(
                        backgroundColor:
                        Color(0xFF17483F),
                        child: Icon(
                          Icons.auto_awesome,
                          color: emerald,
                        ),
                      ),
                      title: const Text(
                        'Gemini AI Insights',
                        style: TextStyle(
                          color: white,
                          fontWeight:
                          FontWeight.bold,
                        ),
                      ),
                      subtitle: Padding(
                        padding:
                        const EdgeInsets.only(
                            top: 7),
                        child: Column(
                          crossAxisAlignment:
                          CrossAxisAlignment
                              .start,
                          children: [
                            Text(
                              _formatDate(
                                  item['createdAt']),
                              style: const TextStyle(
                                color: muted,
                                fontSize: 11,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              text,
                              maxLines: 2,
                              overflow:
                              TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: muted,
                                height: 1.4,
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Tap to read full result',
                              style: TextStyle(
                                color: emerald,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ),
                      trailing: IconButton(
                        tooltip: 'Delete',
                        icon: const Icon(
                          Icons.delete_outline,
                          color: Colors.redAccent,
                        ),
                        onPressed: () =>
                            _confirmDelete(id),
                      ),
                      onTap: () =>
                          _openResult(item),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(String id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: surface,
        title: const Text(
          'Delete AI insight?',
          style: TextStyle(color: white),
        ),
        content: const Text(
          'This saved AI result will be deleted.',
          style: TextStyle(color: muted),
        ),
        actions: [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.redAccent),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteEntry(id);
    }
  }
}

class _AiHistoryDetailScreen extends StatelessWidget {
  final String text;
  final String date;

  const _AiHistoryDetailScreen({
    required this.text,
    required this.date,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07171E),
      appBar: AppBar(
        backgroundColor: const Color(0xFF07171E),
        foregroundColor: const Color(0xFFF5FFFC),
        title: const Text('AI Insight Details'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFF10252D),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: const Color(0xFF26434A),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    color: Color(0xFF19C99B),
                  ),
                  SizedBox(width: 8),
                  Text(
                    'Generated by Gemini',
                    style: TextStyle(
                      color: Color(0xFF19C99B),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                date,
                style: const TextStyle(
                  color: Color(0xFF94B2AE),
                  fontSize: 12,
                ),
              ),
              const Divider(
                color: Color(0xFF26434A),
                height: 30,
              ),
              SelectableText(
                text,
                style: const TextStyle(
                  color: Color(0xFFF5FFFC),
                  fontSize: 15,
                  height: 1.7,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
