import 'package:flutter/material.dart';

class QRScannerScreen extends StatelessWidget {
  const QRScannerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('QR Scanner')),
      body: const Center(child: Text('QR Scanner Screen - To be implemented')),
    );
  }
}

class QRDisplayScreen extends StatelessWidget {
  final String touristId;
  final String qrData;

  const QRDisplayScreen({
    super.key,
    required this.touristId,
    required this.qrData,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Digital ID')),
      body: const Center(child: Text('QR Display Screen - To be implemented')),
    );
  }
}
