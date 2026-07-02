import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:printing/printing.dart';
import '../../config/theme.dart';

class PdfPreviewScreen extends StatefulWidget {
  final Uint8List pdfBytes;
  final String title;
  final String filename;

  const PdfPreviewScreen({
    super.key,
    required this.pdfBytes,
    required this.title,
    this.filename = 'report.pdf',
  });

  @override
  State<PdfPreviewScreen> createState() => _PdfPreviewScreenState();
}

class _PdfPreviewScreenState extends State<PdfPreviewScreen> {
  String? _filePath;
  int _totalPages = 0;
  int _currentPage = 0;
  bool _isLoading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _saveToTemp();
  }

  Future<void> _saveToTemp() async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/${widget.filename}');
    await file.writeAsBytes(widget.pdfBytes);
    setState(() {
      _filePath = file.path;
      _isLoading = false;
    });
  }

  Future<void> _share() async {
    if (_filePath == null) return;
    await SharePlus.instance.share(
      ShareParams(files: [XFile(_filePath!)], text: 'MoneyLens - ${widget.title}'),
    );
  }

  Future<void> _printPdf() async {
    await Printing.layoutPdf(
      onLayout: (_) => widget.pdfBytes,
      name: widget.title,
    );
  }

  Future<void> _download() async {
    setState(() => _saving = true);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final reportsDir = Directory('${dir.path}/MoneyLens/Reports');
      if (!await reportsDir.exists()) {
        await reportsDir.create(recursive: true);
      }
      final file = File('${reportsDir.path}/${widget.filename}');
      await file.writeAsBytes(widget.pdfBytes);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('PDF saved to Reports folder'),
            backgroundColor: AppTheme.mintGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving PDF: $e'), backgroundColor: AppTheme.red),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(icon: const Icon(Icons.share), tooltip: 'Share', onPressed: _share),
          IconButton(icon: const Icon(Icons.print), tooltip: 'Print', onPressed: _printPdf),
        ],
      ),
      body: _isLoading || _filePath == null
        ? const Center(child: CircularProgressIndicator())
        : Column(
            children: [
              Expanded(
                child: PDFView(
                  filePath: _filePath!,
                  enableSwipe: true,
                  swipeHorizontal: false,
                  autoSpacing: true,
                  pageFling: true,
                  onRender: (pages) => setState(() => _totalPages = pages ?? 0),
                  onViewCreated: (PDFViewController vc) {},
                  onPageChanged: (page, total) => setState(() {
                    _currentPage = page ?? 0;
                    _totalPages = total ?? 0;
                  }),
                ),
              ),
              if (_totalPages > 0)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    'Page ${_currentPage + 1} of $_totalPages',
                    style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
                  ),
                ),
            ],
          ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _saving ? null : _download,
              icon: _saving
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.download),
              label: Text(_saving ? 'Saving...' : 'Download PDF'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.mintGreen,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
