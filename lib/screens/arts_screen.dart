import 'package:flutter/material.dart';

import '../widgets/site_navigation_header.dart';

class ArtsScreen extends StatelessWidget {
  const ArtsScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        extendBodyBehindAppBar: true,
        appBar: SiteNavigationHeader(title: 'Seni'),
        body: SizedBox.expand(),
      );
}
