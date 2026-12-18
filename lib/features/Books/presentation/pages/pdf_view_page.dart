import 'dart:io';
import 'package:arjun_guruji/features/Books/data/pdf_page_store.dart';
import 'package:arjun_guruji/features/Books/domain/entity/book.dart';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:dio/dio.dart';
import 'package:arjun_guruji/features/Books/data/datasource/books_local_ds.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

class PDFViewerPage extends StatefulWidget {
  final Book book;

  /// Where the last page is remembered. The app's own unless given (tests do).
  final PdfPageStore? pageStore;

  const PDFViewerPage({super.key, required this.book, this.pageStore});

  @override
  PdfViewerPageState createState() => PdfViewerPageState();
}

class PdfViewerPageState extends State<PDFViewerPage> {
  String? localFilePath;
  /// Table key of the message shown instead of the book (null while all is well).
  String? _errorKey;
  int _totalPages = 0;
  int _currentPage = 0;
  PDFViewController? _pdfController;
  final TextEditingController _jumpController = TextEditingController();
  double _downloadProgress = 0.0;
  bool _isDownloading = false;

  late final PdfPageStore _pageStore = widget.pageStore ?? PdfPageStore();

  /// The page the book was left on, 0-based. The view opens there.
  int _startPage = 0;

  /// True from opening until the view reports the saved page. Some platforms
  /// report page 0 first while they jump, which must not replace the saved one.
  bool _awaitingStart = false;

  @override
  void initState() {
    super.initState();
    _openAtSavedPage();
  }

  Future<void> _openAtSavedPage() async {
    final saved = await _pageStore.load(widget.book.title);
    if (!mounted) return;
    _startPage = saved;
    _awaitingStart = saved > 0;
    setState(() => _currentPage = saved);
    await showOrStreamPDF();
  }

  /// The view reports a page, from reading or from the slider. Remember it,
  /// except for a jump that has not reached the saved page yet.
  void _pageChanged(int page, int total) {
    setState(() {
      _currentPage = page;
      _totalPages = total;
    });
    if (_awaitingStart) {
      if (page != _startPage) return;
      _awaitingStart = false;
    }
    _pageStore.save(widget.book.title, page);
  }

  /// A page chosen by hand: from now on every page is remembered.
  void _goTo(int page) {
    _awaitingStart = false;
    _pdfController?.setPage(page);
  }

  @override
  void dispose() {
    _jumpController.dispose();
    super.dispose();
  }

  /// ✅ Generates a unique, safe filename from the book title
  String getFileName() {
    final safeTitle =
        widget.book.title.replaceAll(RegExp(r'[^A-Za-z0-9_]'), '_');
    return "$safeTitle.pdf";
  }

  /// ✅ Checks if the file already exists. If yes, loads it. If no, downloads it.
  Future<void> showOrStreamPDF() async {
    try {
      if (widget.book.pdfFilePath != null &&
          await File(widget.book.pdfFilePath!).exists()) {
        debugPrint('[PDF] Using local file: ${widget.book.pdfFilePath}');
        setState(() {
          localFilePath = widget.book.pdfFilePath;
          _errorKey = null;
        });
      } else if (widget.book.pdfUrl != null && widget.book.pdfUrl!.isNotEmpty) {
        final dir = await getApplicationDocumentsDirectory();
        final filePath = '${dir.path}/${getFileName()}';
        if (await File(filePath).exists()) {
          debugPrint('[PDF] Found local file: $filePath');
          setState(() {
            localFilePath = filePath;
            _errorKey = null;
          });
          await sl<BooksLocalDataSource>()
              .updatePdfFilePath(widget.book.title, filePath);
        } else {
          debugPrint(
              '[PDF] Downloading from remote URL: ${widget.book.pdfUrl}');
          setState(() {
            localFilePath = null;
            _errorKey = null;
          });
          await downloadAndSavePDF(filePath);
        }
      } else {
        debugPrint(
            '[PDF] No local file or remote URL available for this book.');
        setState(() => _errorKey = 'pdf.noUrl');
      }
    } catch (e) {
      setState(() => _errorKey = 'pdf.error');
    }
  }

  Future<void> downloadAndSavePDF(String filePath) async {
    try {
      final connectivityResult = await Connectivity().checkConnectivity();
      final isOffline = connectivityResult.isEmpty ||
          connectivityResult.first == ConnectivityResult.none;
      if (isOffline) {
        setState(() => _errorKey = 'pdf.noInternet');
        return;
      }
      if (widget.book.pdfUrl != null && widget.book.pdfUrl!.isNotEmpty) {
        setState(() {
          _isDownloading = true;
          _downloadProgress = 0.0;
        });
        await Dio().download(
          widget.book.pdfUrl!,
          filePath,
          onReceiveProgress: (received, total) {
            if (total != -1) {
              setState(() {
                _downloadProgress = received / total;
              });
            }
          },
        );
        debugPrint('[PDF] Downloaded and saved to: $filePath');
        setState(() {
          localFilePath = filePath;
          _errorKey = null;
          _isDownloading = false;
        });
        await sl<BooksLocalDataSource>()
            .updatePdfFilePath(widget.book.title, filePath);
      } else {
        debugPrint('[PDF] Error: Book PDF URL is null');
        throw Exception("Book PDF URL is null");
      }
    } catch (e) {
      debugPrint('[PDF] Error downloading PDF: $e');
      setState(() => _errorKey = 'pdf.downloadFailed');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.book.title),
      ),
      body: _errorKey != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Colors.red,
                      size: 64,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      context.tr(_errorKey!),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton.icon(
                      onPressed: () {
                        setState(() {
                          _errorKey = null;
                          localFilePath = null;
                        });
                        showOrStreamPDF();
                      },
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(context.tr('common.tryAgain')),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          : localFilePath == null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 20),
                      Text(
                        _isDownloading
                            ? context.tr('pdf.downloading', {'p': (_downloadProgress * 100).toStringAsFixed(0)})
                            : context.tr('pdf.loadingPdf'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.black87,
                        ),
                      ),
                      if (_isDownloading) ...[
                        const SizedBox(height: 12),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 48),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: _downloadProgress,
                              minHeight: 6,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                )
              : Column(
                  children: [
                    // Horizontal slider and controls at the top
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Slider(
                              min: 0,
                              max: (_totalPages > 0)
                                  ? (_totalPages - 1).toDouble()
                                  : 1,
                              value: _currentPage.toDouble().clamp(
                                  0,
                                  (_totalPages > 0 ? _totalPages - 1 : 1)
                                      .toDouble()),
                              onChanged: (value) {
                                _goTo(value.toInt());
                              },
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${_currentPage + 1} / ${_totalPages > 0 ? _totalPages : "-"}',
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 48,
                            child: TextField(
                              controller: _jumpController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                hintText: context.tr('pdf.pageHint'),
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(
                                    vertical: 4, horizontal: 4),
                              ),
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 4),
                          ElevatedButton(
                            onPressed: () {
                              final page = int.tryParse(_jumpController.text);
                              if (page != null &&
                                  page > 0 &&
                                  page <= _totalPages) {
                                _goTo(page - 1);
                              }
                            },
                            style: ElevatedButton.styleFrom(
                                minimumSize: const Size(40, 28),
                                padding: EdgeInsets.zero),
                            child: Text(context.tr('reader.go'),
                                style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                    ),
                    // PDF view
                    Expanded(
                      child: PDFView(
                        filePath: localFilePath!,
                        enableSwipe: true,
                        swipeHorizontal: false,
                        autoSpacing: true,
                        pageFling: true,
                        defaultPage: _startPage,
                        onRender: (pages) {
                          setState(() {
                            _totalPages = pages ?? 0;
                            // A book now shorter than the saved page opens on its last page.
                            if (_totalPages > 0 && _startPage >= _totalPages) {
                              _startPage = _totalPages - 1;
                            }
                          });
                        },
                        onViewCreated: (controller) {
                          _pdfController = controller;
                        },
                        onPageChanged: (page, total) =>
                            _pageChanged(page ?? 0, total ?? _totalPages),
                      ),
                    ),
                  ],
                ),
    );
  }
}
