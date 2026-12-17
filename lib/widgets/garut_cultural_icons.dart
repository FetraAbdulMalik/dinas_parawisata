import 'package:flutter/material.dart';

class GarutCulturalIcons extends StatelessWidget {
  const GarutCulturalIcons({super.key});

  static const _items = <_CulturalIconItem>[
    _CulturalIconItem(
      title: 'Dodol Garut',
      imageAsset: 'assets/images/ikon_dodol_garut.png',
    ),
    _CulturalIconItem(
      title: 'Kerajinan Kulit Sukaregang',
      imageAsset: 'assets/images/ikon_kulit_sukaregang.png',
    ),
    _CulturalIconItem(
      title: 'Batik Garutan',
      imageAsset: 'assets/images/ikon_batik_garutan.png',
    ),
    _CulturalIconItem(
      title: 'Domba Garut',
      imageAsset: 'assets/images/ikon_domba_garut.png',
    ),
    _CulturalIconItem(
      title: 'Burayot',
      imageAsset: 'assets/images/ikon_burayot.png',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 850;
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 18),
          child: isWide ? _wideLayout() : _compactLayout(constraints.maxWidth),
        );
      },
    );
  }

  Widget _wideLayout() => Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Expanded(
            flex: 3,
            child: Padding(
              padding: EdgeInsets.only(right: 20),
              child: _SectionHeading(),
            ),
          ),
          Expanded(
            flex: 7,
            child: Column(
              children: [
                SizedBox(
                  height: 172,
                  child: Row(
                    children: [
                      Expanded(child: _CulturalIconCard(item: _items[0])),
                      const SizedBox(width: 10),
                      Expanded(
                        flex: 2,
                        child: _CulturalIconCard(item: _items[2]),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 190,
                  child: Row(
                    children: [
                      Expanded(
                        flex: 2,
                        child: _CulturalIconCard(item: _items[1]),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: _CulturalIconCard(item: _items[3])),
                      const SizedBox(width: 10),
                      Expanded(child: _CulturalIconCard(item: _items[4])),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );

  Widget _compactLayout(double width) {
    final cardWidth = (width - 42) / 2;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _SectionHeading(),
        const SizedBox(height: 14),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: cardWidth,
              child: Column(
                children: [
                  SizedBox(
                    height: 150,
                    child: _CulturalIconCard(item: _items[0]),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 190,
                    child: _CulturalIconCard(item: _items[2]),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 150,
                    child: _CulturalIconCard(item: _items[4]),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            SizedBox(
              width: cardWidth,
              child: Column(
                children: [
                  SizedBox(
                    height: 180,
                    child: _CulturalIconCard(item: _items[1]),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 160,
                    child: _CulturalIconCard(item: _items[3]),
                  ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading();

  @override
  Widget build(BuildContext context) => const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '5 IKON BUDAYA',
            style: TextStyle(
              color: Color(0xFF55715A),
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.3,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Ikon Budaya\nGarut',
            style: TextStyle(
              color: Color(0xFF202820),
              fontSize: 29,
              height: 1.12,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 9),
          Text(
            'Cita rasa, karya, dan tradisi kebanggaan daerah.',
            style: TextStyle(
              color: Color(0xFF70766F),
              fontSize: 13,
              height: 1.5,
            ),
          ),
        ],
      );
}

class _CulturalIconCard extends StatelessWidget {
  const _CulturalIconCard({required this.item});

  final _CulturalIconItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
      decoration: BoxDecoration(
        color: const Color(0xFF123B70),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33123B70),
            blurRadius: 12,
            spreadRadius: 1,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.title.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.25,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Image.asset(
                item.imageAsset,
                fit: BoxFit.contain,
                semanticLabel: item.title,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CulturalIconItem {
  const _CulturalIconItem({
    required this.title,
    required this.imageAsset,
  });

  final String title;
  final String imageAsset;
}
