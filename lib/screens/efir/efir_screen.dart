import 'package:flutter/material.dart';

class EFIRScreen extends StatelessWidget {
  const EFIRScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('E-FIR')),
      body: const Center(child: Text('E-FIR Screen - To be implemented')),
    );
  }
}

class EFIRFormScreen extends StatelessWidget {
  final String? reportType;
  final Map<String, dynamic>? initialData;

  const EFIRFormScreen({
    super.key,
    this.reportType,
    this.initialData,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('File E-FIR')),
      body: const Center(child: Text('E-FIR Form Screen - To be implemented')),
    );
  }
}
