import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../catalog.dart';
import '../l10n/gen/serbia_strings.dart';
import 'theme.dart';

class ReferenceLanding extends StatelessWidget {
  const ReferenceLanding({super.key, required this.catalog});
  final SerbiaCatalog catalog;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return PageList(
      children: [
        PageTitle(strings.reference),
        const SizedBox(height: 17),
        IconTile(
          icon: Icons.traffic_outlined,
          title: strings.signs,
          subtitle: strings.signsDetail,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _SignsPage(signs: catalog.signs),
            ),
          ),
        ),
        const SizedBox(height: 9),
        IconTile(
          icon: Icons.add_road_outlined,
          title: strings.markings,
          subtitle: strings.markingsDetail,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _ReferenceTextPage(
                title: strings.markings,
                items: [
                  for (final (group, markings) in catalog.markup.entries.map(
                    (entry) => (entry.key, entry.value),
                  ))
                    _TextItem(
                      title: group,
                      content: markings
                          .map(
                            (marking) =>
                                '${marking.title}\n${marking.description}',
                          )
                          .join('\n\n'),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 9),
        IconTile(
          icon: Icons.gavel_rounded,
          title: strings.law,
          subtitle: strings.lawDetail,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => _ReferenceTextPage(
                title: strings.law,
                items: [
                  for (final section in catalog.lawSections)
                    _TextItem(title: section.title, content: section.content),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        IconTile(
          icon: Icons.info_outline,
          title: strings.sources,
          onTap: () => showSerbiaSources(context),
        ),
      ],
    );
  }
}

class _SignsPage extends StatefulWidget {
  const _SignsPage({required this.signs});
  final Map<String, List<SerbiaSign>> signs;

  @override
  State<_SignsPage> createState() => _SignsPageState();
}

class _SignsPageState extends State<_SignsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final groups = {
      for (final entry in widget.signs.entries)
        entry.key: entry.value
            .where(
              (sign) =>
                  '${sign.number} ${sign.title}'.toLowerCase().contains(_query),
            )
            .toList(),
    };
    return Scaffold(
      appBar: AppBar(title: Text(strings.signs)),
      body: PageList(
        children: [
          _Search(onChange: (value) => setState(() => _query = value)),
          const SizedBox(height: 8),
          if (groups.values.every((signs) => signs.isEmpty))
            EmptyState(
              icon: Icons.search_off_rounded,
              title: strings.noSearchResults,
            ),
          for (final entry in groups.entries)
            if (entry.value.isNotEmpty) ...[
              SectionTitle(entry.key),
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = (constraints.maxWidth / 118).floor().clamp(
                    2,
                    6,
                  );
                  final width =
                      (constraints.maxWidth - 8 * (columns - 1)) / columns;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final sign in entry.value)
                        SizedBox(
                          width: width,
                          child: Panel(
                            radius: 15,
                            padding: const EdgeInsets.all(8),
                            onTap: () => _showSign(context, sign),
                            child: Column(
                              children: [
                                _SignGraphic(sign, size: 46),
                                const SizedBox(height: 7),
                                Text(
                                  sign.title,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
        ],
      ),
    );
  }

  Future<void> _showSign(BuildContext context, SerbiaSign sign) {
    return showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 8, 22, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _SignGraphic(sign, size: 92),
              const SizedBox(height: 16),
              Text(
                '${sign.number} · ${sign.title}',
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10),
              Text(sign.description, textAlign: TextAlign.center),
            ],
          ),
        ),
      ),
    );
  }
}

class _SignGraphic extends StatelessWidget {
  const _SignGraphic(this.sign, {required this.size});
  final SerbiaSign sign;
  final double size;

  @override
  Widget build(BuildContext context) {
    Widget unavailable() => SizedBox.square(
      dimension: size,
      child: Icon(
        Icons.image_not_supported_outlined,
        color: context.scheme.onSurfaceVariant,
      ),
    );
    final path = sign.imageAsset;
    if (path.endsWith('.png')) {
      return Image.asset(
        path,
        width: size,
        height: size,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        errorBuilder: (_, _, _) => unavailable(),
      );
    }
    return SvgPicture.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      errorBuilder: (_, _, _) => unavailable(),
    );
  }
}

class _TextItem {
  const _TextItem({required this.title, required this.content});
  final String title;
  final String content;
}

class _ReferenceTextPage extends StatefulWidget {
  const _ReferenceTextPage({required this.title, required this.items});
  final String title;
  final List<_TextItem> items;

  @override
  State<_ReferenceTextPage> createState() => _ReferenceTextPageState();
}

class _ReferenceTextPageState extends State<_ReferenceTextPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final items = widget.items
        .where(
          (item) =>
              '${item.title} ${item.content}'.toLowerCase().contains(_query),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: PageList(
        children: [
          _Search(onChange: (value) => setState(() => _query = value)),
          const SizedBox(height: 10),
          if (items.isEmpty)
            EmptyState(
              icon: Icons.search_off_rounded,
              title: strings.noSearchResults,
            ),
          for (final item in items) ...[
            IconTile(
              icon: Icons.article_outlined,
              title: item.title,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => Scaffold(
                    appBar: AppBar(title: Text(widget.title)),
                    body: PageList(
                      maxWidth: 720,
                      children: [
                        PageTitle(item.title),
                        const SizedBox(height: 15),
                        Panel(
                          child: SelectableText(
                            item.content,
                            style: const TextStyle(height: 1.55, fontSize: 15),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 7),
          ],
        ],
      ),
    );
  }
}

class _Search extends StatelessWidget {
  const _Search({required this.onChange});
  final ValueChanged<String> onChange;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return TextField(
      onChanged: (value) => onChange(value.trim().toLowerCase()),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        prefixIcon: const Icon(Icons.search_rounded),
        hintText: strings.search,
      ),
    );
  }
}

Future<void> showSerbiaSources(BuildContext context) {
  return Navigator.of(context).push<void>(
    MaterialPageRoute(
      builder: (context) {
        final strings = SerbiaStrings.of(context);
        final links = {
          strings.sourceQuestions:
              'https://www.mup.gov.rs/wps/portal/sr/gradjani/dokumenta/vozacka+dozvola/ispitna+pitanja+i+ostala+dokumenta+za+osposobljavanje+kandidata',
          strings.sourceLaw:
              'https://pravno-informacioni-sistem.rs/viewAct/8b57d1e9-9b34-4fa0-9693-7ceb6da65486',
          strings.sourceExamRules:
              'https://pravno-informacioni-sistem.rs/eli/rep/sgrs/ministarstva/pravilnik/2017/63/5',
          strings.sourceSignRules:
              'https://www.mgsi.gov.rs/lat/dokumenti/bezbednost-saobracaja',
          strings.sourcePrivacy: 'https://rs.pdd-drive.online/privacy.html',
          strings.sourceTerms: 'https://rs.pdd-drive.online/terms.html',
        };
        return Scaffold(
          appBar: AppBar(title: Text(strings.sources)),
          body: PageList(
            children: [
              Panel(child: Text(strings.independentApp)),
              const SizedBox(height: 12),
              for (final link in links.entries) ...[
                IconTile(
                  icon: Icons.open_in_new_rounded,
                  title: link.key,
                  onTap: () => _openLink(context, link.value),
                ),
                const SizedBox(height: 7),
              ],
            ],
          ),
        );
      },
    ),
  );
}

Future<void> _openLink(BuildContext context, String url) async {
  var opened = false;
  try {
    opened = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    opened = false;
  }
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(SerbiaStrings.of(context).sourceError)),
    );
  }
}
