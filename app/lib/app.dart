import 'package:flutter/material.dart';

import 'pages/dev/page_gallery_page.dart';
import 'theme.dart';

class LoyaltyApp extends StatelessWidget {
  const LoyaltyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Loyalty Shop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      home: const PageGalleryPage(), // บท 4 เปลี่ยนเป็น MaterialApp.router
    );
  }
}
