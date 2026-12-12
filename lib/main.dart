import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

const _bg = Color(0xFF0C0C0F);

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: _bg,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: _bg,
    systemNavigationBarIconBrightness: Brightness.light,
  ));
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const KlipLabApp());
}

class KlipLabApp extends StatelessWidget {
  const KlipLabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KlipLab',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: _bg,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2EE6C5),
          brightness: Brightness.dark,
        ),
      ),
      home: const EditorPage(),
    );
  }
}

class EditorPage extends StatefulWidget {
  const EditorPage({super.key});

  @override
  State<EditorPage> createState() => _EditorPageState();
}

class _EditorPageState extends State<EditorPage> {
  late final WebViewController _web;
  IOSink? _sink;
  File? _out;

  @override
  void initState() {
    super.initState();
    _web = WebViewController(onPermissionRequest: _onPermission)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(_bg)
      ..addJavaScriptChannel('KlipSave',
          onMessageReceived: (m) => _onSaveMessage(m.message))
      ..loadFlutterAsset('assets/www/index.html');

    final platform = _web.platform;
    if (platform is AndroidWebViewController) {
      // Let the editor play video/audio without an extra tap.
      platform.setMediaPlaybackRequiresUserGesture(false);
      // Make <input type="file"> open the phone's picker.
      platform.setOnShowFileSelector(_pickFiles);
    }
  }

  /// Voiceover: the editor asks for the microphone.
  Future<void> _onPermission(WebViewPermissionRequest request) async {
    if (request.types.contains(WebViewPermissionResourceType.microphone)) {
      final status = await Permission.microphone.request();
      if (status.isGranted) {
        await request.grant();
        return;
      }
    }
    await request.deny();
  }

  Future<List<String>> _pickFiles(FileSelectorParams params) async {
    final accept = params.acceptTypes.join(',').toLowerCase();
    var type = FileType.any;
    if (accept.contains('audio')) {
      type = FileType.audio;
    } else if (accept.contains('video') && !accept.contains('image')) {
      type = FileType.video; // opens the Gallery, videos only
    } else if (accept.contains('image') || accept.contains('video')) {
      type = FileType.media;
    }
    final List<PlatformFile> files;
    if (params.mode == FileSelectorMode.openMultiple) {
      files = await FilePicker.pickFiles(type: type);
    } else {
      final one = await FilePicker.pickFile(type: type);
      files = one == null ? <PlatformFile>[] : [one];
    }
    return files
        .where((f) => f.path != null)
        .map((f) => File(f.path!).uri.toString())
        .toList();
  }

  /// The page sends the exported video in base64 chunks:
  /// {op:'begin', name} → {op:'chunk', data}… → {op:'end'}.
  /// After each step we call window.klipAck() so the next chunk is sent.
  Future<void> _onSaveMessage(String raw) async {
    try {
      final msg = jsonDecode(raw) as Map<String, dynamic>;
      switch (msg['op']) {
        case 'begin':
          final dir = await getTemporaryDirectory();
          final name = (msg['name'] as String? ?? 'kliplab.mp4')
              .replaceAll(RegExp(r'[^\w.\-]'), '_');
          _out = File('${dir.path}/$name');
          _sink = _out!.openWrite();
          await _ack();
          break;
        case 'chunk':
          _sink!.add(base64Decode(msg['data'] as String));
          await _ack();
          break;
        case 'end':
          await _sink!.flush();
          await _sink!.close();
          _sink = null;
          final path = _out!.path;
          final lower = path.toLowerCase();
          if (lower.endsWith('.png') || lower.endsWith('.jpg')) {
            await Gal.putImage(path, album: 'KlipLab');
            await _reply(true, 'Saved to your Gallery (KlipLab album).');
          } else if (lower.contains('-audio-')) {
            final bytes = await _out!.readAsBytes();
            final uri = await FilePicker.saveFile(
              fileName: path.split('/').last,
              bytes: bytes,
              dialogTitle: 'Save audio',
            );
            await _reply(uri != null, uri != null ? 'Audio saved.' : 'Save cancelled.');
          } else {
            await Gal.putVideo(path, album: 'KlipLab');
            await _reply(true, 'Saved to your Gallery (KlipLab album).');
          }
          break;
      }
    } catch (e) {
      try {
        await _sink?.close();
      } catch (_) {}
      _sink = null;
      await _reply(false, 'Could not save: $e');
    }
  }

  Future<void> _ack() =>
      _web.runJavaScript('window.klipAck && window.klipAck()');

  Future<void> _reply(bool ok, String text) => _web.runJavaScript(
      'window.klipSaved && window.klipSaved($ok, ${jsonEncode(text)})');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(child: WebViewWidget(controller: _web)),
    );
  }
}
