import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

class TrailerPlayerScreen extends StatelessWidget {
  final String videoId;

  const TrailerPlayerScreen({super.key, required this.videoId});

  @override
  Widget build(BuildContext context) {
    final embedUrl = "https://www.youtube.com/embed/$videoId?autoplay=1";

    final controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(embedUrl));

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text("Trailer"),
        backgroundColor: Colors.black,
      ),
      body: WebViewWidget(controller: controller),
    );
  }
}
