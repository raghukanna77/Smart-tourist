import 'package:flutter/material.dart';

class UserTypeSelectionScreen extends StatelessWidget {
  final void Function(String userType) onUserTypeSelected;
  const UserTypeSelectionScreen({Key? key, required this.onUserTypeSelected}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Select User Type')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton.icon(
              icon: Icon(Icons.person),
              label: Text('Tourist'),
              onPressed: () => onUserTypeSelected('tourist'),
            ),
            SizedBox(height: 24),
            ElevatedButton.icon(
              icon: Icon(Icons.local_police),
              label: Text('Police'),
              onPressed: () => onUserTypeSelected('police'),
            ),
          ],
        ),
      ),
    );
  }
}
