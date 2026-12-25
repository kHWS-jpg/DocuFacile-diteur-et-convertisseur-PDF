import 'package:flutter/material.dart';
import 'src/home_page.dart';
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DocuFacileApp());
}
class DocuFacileApp extends StatelessWidget {
  const DocuFacileApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'DocuFacile',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2457C5)), useMaterial3: true),
    home: const HomePage(),
  );
}
