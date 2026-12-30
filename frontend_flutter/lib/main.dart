import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:frontend_flutter/screens/authScreen.dart';
import 'package:frontend_flutter/screens/homeScreen.dart';

void main() {
  runApp(const EpiquityApp());
}

class EpiquityApp extends StatefulWidget {
  const EpiquityApp({Key? key}) : super(key: key);
  @override
  State<EpiquityApp> createState() => _EpiquityAppState();
}

class _EpiquityAppState extends State<EpiquityApp> {
  final Future<String?> _token = const FlutterSecureStorage().read(key: 'token');

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Epiquity',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.blue,
        primaryColor: const Color.fromARGB(255, 227, 137, 19),
        secondaryHeaderColor: const Color.fromARGB(255, 227, 137, 19),
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: FutureBuilder<String?>(
        future: _token,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(backgroundColor: Colors.black);
          }
          return snapshot.data == null ? const AuthScreen() : const HomeScreen();
        },
      ),
    );
  }
}
