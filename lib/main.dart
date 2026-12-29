import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

void main() => runApp(const CodeBookApp());

class CodeBookApp extends StatelessWidget {
  const CodeBookApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeBook',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF5C6BC0),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class Category {
  final String label;
  final IconData icon;
  final List<Color> gradient;
  final String queryHint; // kata yang ditambahkan ke search
  const Category(this.label, this.icon, this.gradient, this.queryHint);
}

const List<Category> _categories = [
  Category('Semua', Icons.grid_view_rounded, [
    Color(0xFF667eea),
    Color(0xFF764ba2),
  ], ''),
  Category('Jurnal', Icons.menu_book_rounded, [
    Color(0xFF4facfe),
    Color(0xFF00f2fe),
  ], 'journal article'),
  Category('Artikel', Icons.article_rounded, [
    Color(0xFF43e97b),
    Color(0xFF38f9d7),
  ], 'article'),
  Category('Makalah', Icons.description_rounded, [
    Color(0xFFfa709a),
    Color(0xFFfee140),
  ], 'paper'),
  Category('Skripsi', Icons.school_rounded, [
    Color(0xFF30cfd0),
    Color(0xFF330867),
  ], 'thesis'),
  Category('Preprint', Icons.science_rounded, [
    Color(0xFFa8edea),
    Color(0xFFfed6e3),
  ], 'preprint'),
  Category('PKL', Icons.engineering_rounded, [
    Color(0xFFFF9A44),
    Color(0xFFFC6076),
  ], 'internship report'),
  Category('KKN', Icons.groups_rounded, [
    Color(0xFF0ba360),
    Color(0xFF3cba92),
  ], 'community service'),
  Category('Praktikum', Icons.biotech_rounded, [
    Color(0xFF6a11cb),
    Color(0xFF2575fc),
  ], 'lab report'),
  Category('Luaran Digital', Icons.code_rounded, [
    Color(0xFF00c6ff),
    Color(0xFF0072ff),
  ], 'digital output'),
  Category('PPT', Icons.slideshow_rounded, [
    Color(0xFFf7971e),
    Color(0xFFffd200),
  ], 'presentation'),
  Category('Studi Kasus', Icons.psychology_rounded, [
    Color(0xFFe0c3fc),
    Color(0xFF8ec5fc),
  ], 'case study'),
  Category('Proposal', Icons.edit_note_rounded, [
    Color(0xFFf6d365),
    Color(0xFFfda085),
  ], 'research proposal'),
];

class NavItem {
  final IconData icon;
  final String label;
  const NavItem(this.icon, this.label);
}

const List<NavItem> _navItems = [
  NavItem(Icons.home_rounded, 'Beranda'),
  NavItem(Icons.explore_rounded, 'Jelajah'),
  NavItem(Icons.bookmark_rounded, 'Bookmark'),
  NavItem(Icons.person_rounded, 'Profil'),
];

class Paper {
  final String title, authors, year, venue, abstract, url;
  const Paper(
    this.title,
    this.authors,
    this.year,
    this.venue,
    this.abstract,
    this.url,
  );
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentTab = 0;
  String _selectedCategory = 'Semua';
  bool _searchFocused = false;
  bool _loading = false;
  String? _error;
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  List<Paper> _results = [];

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _search('research'));
  }

  @override
  void dispose() {
    _ctrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  Future<void> _search([String? override]) async {
    final hint = _categories
        .firstWhere((c) => c.label == _selectedCategory)
        .queryHint;
    final raw = (override ?? _ctrl.text).trim();
    final query = raw.isEmpty
        ? (hint.isEmpty ? 'science' : hint)
        : '$raw $hint'.trim();
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final uri = Uri.parse(
        'https://api.semanticscholar.org/graph/v1/paper/search'
        '?query=${Uri.encodeComponent(query)}'
        '&fields=title,abstract,year,authors,venue,externalIds&limit=20',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'] as List? ?? [];
        _results = data.map((p) {
          final auth = (p['authors'] as List? ?? [])
              .map((a) => a['name'] ?? '')
              .where((s) => s.isNotEmpty)
              .take(3)
              .join(', ');
          final ids = p['externalIds'] as Map?;
          final doi = ids?['DOI'];
          final url = doi != null
              ? 'https://doi.org/$doi'
              : 'https://www.semanticscholar.org/paper/${p['paperId']}';
          return Paper(
            p['title'] ?? 'Tanpa Judul',
            auth.isEmpty ? 'Penulis tidak diketahui' : auth,
            (p['year'] ?? '').toString(),
            p['venue'] ?? '—',
            p['abstract'] ?? 'Abstrak tidak tersedia.',
            url,
          );
        }).toList();
      } else if (res.statusCode == 429) {
        _error = 'Terlalu banyak request, tunggu 10 detik lalu coba lagi.';
        _results = [];
      } else {
        _error = 'Server balas kode ${res.statusCode}.';
        _results = [];
      }
    } catch (e) {
      _error = 'Gak bisa connect. Cek internet lu.';
      _results = [];
    }
    setState(() => _loading = false);
  }

  Future<void> _refresh() => _search();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [scheme.primary, const Color(0xFF764ba2)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(
                        Icons.auto_stories_rounded,
                        color: Colors.white,
                        size: 28,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'CodeBook',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Ruang literatur & referensi mahasiswa',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                  const SizedBox(height: 18),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: _searchFocused
                              ? scheme.primary.withOpacity(0.4)
                              : Colors.black.withOpacity(0.08),
                          blurRadius: _searchFocused ? 18 : 6,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, color: Colors.grey),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            focusNode: _searchFocus,
                            onSubmitted: (_) => _search(),
                            decoration: const InputDecoration(
                              hintText:
                                  'Cari jurnal, PKL, KKN, praktikum, PPT...',
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 14,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.arrow_forward_rounded),
                          onPressed: () => _search(),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 92,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: _categories.length,
                itemBuilder: (context, i) {
                  final cat = _categories[i];
                  final sel = _selectedCategory == cat.label;
                  return Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: GestureDetector(
                      onTap: () {
                        setState(() => _selectedCategory = cat.label);
                        _search();
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        width: 84,
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          gradient: sel
                              ? LinearGradient(
                                  colors: cat.gradient,
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                )
                              : null,
                          color: sel ? null : Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: sel
                                ? Colors.transparent
                                : Colors.grey.shade200,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: sel
                                  ? cat.gradient.last.withOpacity(0.4)
                                  : Colors.black.withOpacity(0.04),
                              blurRadius: sel ? 14 : 6,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              cat.icon,
                              color: sel ? Colors.white : scheme.primary,
                              size: 26,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              cat.label,
                              textAlign: TextAlign.center,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: sel
                                    ? Colors.white
                                    : Colors.grey.shade700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Hasil untuk: $_selectedCategory',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey.shade800,
                    ),
                  ),
                  Text(
                    '${_results.length} item',
                    style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
                  ),
                ],
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                color: scheme.primary,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _error != null
                    ? ListView(
                        children: [
                          const SizedBox(height: 60),
                          Icon(
                            Icons.wifi_off_rounded,
                            size: 50,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey.shade600),
                            ),
                          ),
                          Center(
                            child: TextButton(
                              onPressed: _refresh,
                              child: const Text('Coba lagi'),
                            ),
                          ),
                        ],
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        itemCount: _results.length,
                        itemBuilder: (context, i) => _paperCard(_results[i], i),
                      ),
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _bottomNav(scheme),
    );
  }

  Widget _paperCard(Paper p, int i) {
    final scheme = Theme.of(context).colorScheme;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 300 + i * 60),
      curve: Curves.easeOut,
      builder: (c, v, ch) => Transform.translate(
        offset: Offset(0, 20 * (1 - v)),
        child: Opacity(opacity: v, child: ch),
      ),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _showDetail(p),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _selectedCategory,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: scheme.onSecondaryContainer,
                        ),
                      ),
                    ),
                    const Spacer(),
                    Text(
                      p.year,
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  p.title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(
                  p.authors,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.grey.shade700,
                    fontStyle: FontStyle.italic,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  p.venue,
                  style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  p.abstract,
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showDetail(Paper p) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (c) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              p.title,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              '${p.authors} • ${p.year} • ${p.venue}',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Text(p.abstract, style: const TextStyle(height: 1.5)),
              ),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => _openLink(p.url),
                icon: const Icon(Icons.open_in_new),
                label: const Text('Buka / Download PDF'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openLink(String url) {
    // Nanti kita tambahin url_launcher buat buka browser. Sementara copy dulu.
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text('Link: $url')));
  }

  Widget _bottomNav(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: List.generate(_navItems.length, (i) {
            final sel = _currentTab == i;
            return Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _currentTab = i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(
                    vertical: 8,
                    horizontal: 4,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: sel ? scheme.primaryContainer : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _navItems[i].icon,
                        color: sel ? scheme.primary : Colors.grey.shade500,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _navItems[i].label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: sel ? FontWeight.bold : FontWeight.normal,
                          color: sel ? scheme.primary : Colors.grey.shade500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }
}
