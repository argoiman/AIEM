
import 'package:flutter/material.dart';

class AIEMApp extends StatelessWidget {
  const AIEMApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AIEM - All In Event Management',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
      ),
      home: const Scaffold(
        body: Center(
          child: Text(
            'AIEM - All In Event Management',
          ),
        ),
      ),
    );
  }
}
