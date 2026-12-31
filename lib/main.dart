import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';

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
  final String title, authors, year, venue, abstract;
  final String? pdfUrl, doi, articleUrl;

  const Paper({
    required this.title,
    required this.authors,
    required this.year,
    required this.venue,
    required this.abstract,
    this.pdfUrl,
    this.doi,
    this.articleUrl,
  });
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _currentTab = 1;
  String _selectedCategory = 'Semua';
  bool _searchFocused = false;
  bool _loading = false;
  String? _error;
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _searchFocus = FocusNode();
  List<Paper> _results = [];
  final Map<String, List<Paper>> _resultCache = {};
  final Set<String> _inFlightSearches = {};
  final Set<Paper> _bookmarks = {};
  Timer? _searchDebounce;
  String? _activeSearchKey;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _search('research'));
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _ctrl.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  String _queryForSearch([String? override]) {
    final hint = _categories
        .firstWhere((c) => c.label == _selectedCategory)
        .queryHint;
    final raw = (override ?? _ctrl.text).trim();
    return raw.isEmpty
        ? (hint.isEmpty ? 'science' : hint)
        : '$raw $hint'.trim();
  }

  void _debounceSearch() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 450), () => _search());
  }

  Future<void> _search([String? override]) async {
    _searchDebounce?.cancel();
    final query = _queryForSearch(override);
    final key = '$_selectedCategory|${query.toLowerCase()}';
    final cached = _resultCache[key];
    if (cached != null) {
      setState(() {
        _activeSearchKey = key;
        _results = cached;
        _loading = false;
        _error = null;
      });
      return;
    }
    if (_inFlightSearches.contains(key)) {
      if (_activeSearchKey != key) {
        setState(() {
          _activeSearchKey = key;
          _loading = true;
          _error = null;
        });
      }
      return;
    }
    if (_inFlightSearches.isNotEmpty) {
      setState(() {
        _activeSearchKey = key;
        _loading = true;
        _error = null;
      });
      return;
    }
    _inFlightSearches.add(key);

    setState(() {
      _activeSearchKey = key;
      _loading = true;
      _error = null;
    });
    try {
      final uri = Uri.https(
        'api.semanticscholar.org',
        '/graph/v1/paper/search',
        {
          'query': query,
          'fields': 'paperId,title,abstract,year,authors,venue,externalIds,openAccessPdf',
          'limit': '20',
        },
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final response = jsonDecode(res.body) as Map<String, dynamic>;
        final data = response['data'] as List? ?? const [];
        final papers = data.map((value) {
          final paper = value as Map<String, dynamic>;
          final authors = (paper['authors'] as List? ?? const [])
              .map((author) => (author as Map)['name']?.toString() ?? '')
              .where((name) => name.isNotEmpty)
              .take(3)
              .join(', ');
          final externalIds = paper['externalIds'] as Map?;
          final doi = externalIds?['DOI']?.toString();
          final openAccessPdf = paper['openAccessPdf'] as Map?;
          final paperId = paper['paperId']?.toString();
          return Paper(
            title: paper['title']?.toString() ?? 'Tanpa Judul',
            authors: authors.isEmpty ? 'Penulis tidak diketahui' : authors,
            year: (paper['year'] ?? '').toString(),
            venue: paper['venue']?.toString() ?? '—',
            abstract:
                paper['abstract']?.toString() ?? 'Abstrak tidak tersedia.',
            pdfUrl: openAccessPdf?['url']?.toString(),
            doi: doi,
            articleUrl: paperId == null
                ? null
                : 'https://www.semanticscholar.org/paper/$paperId',
          );
        }).toList();
        _resultCache[key] = papers;
        if (mounted && _activeSearchKey == key) {
          setState(() {
            _results = papers;
            _error = null;
          });
        }
      } else if (res.statusCode == 429) {
        if (mounted && _activeSearchKey == key) {
          setState(() {
            _error = 'Terlalu banyak request, tunggu 10 detik lalu coba lagi.';
          });
        }
      } else {
        if (mounted && _activeSearchKey == key) {
          setState(() {
            _error = 'Server balas kode ${res.statusCode}.';
          });
        }
      }
    } catch (_) {
      if (mounted && _activeSearchKey == key) {
        setState(() {
          _error = 'Gak bisa connect. Cek internet lu.';
        });
      }
    } finally {
      _inFlightSearches.remove(key);
      if (mounted && _activeSearchKey == key) {
        setState(() => _loading = false);
      } else if (mounted && _activeSearchKey != null) {
        _search();
      }
    }
  }

  Future<void> _refresh() => _search();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: const Color(0xFFF6F7FB),
      body: IndexedStack(
        index: _currentTab,
        children: [
          _homePage(),
          SafeArea(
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
                            const Icon(
                              Icons.search_rounded,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                controller: _ctrl,
                                focusNode: _searchFocus,
                                onChanged: (_) => _debounceSearch(),
                                onSubmitted: (_) => _search(),
                                decoration: const InputDecoration(
                                  hintText: 'Cari jurnal, PKL, KKN, praktikum, PPT...',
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
                        style: TextStyle(
                          color: Colors.grey.shade500,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: _refresh,
                    color: scheme.primary,
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      children: [
                        if (_loading) const LinearProgressIndicator(),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Column(
                              children: [
                                Text(
                                  _error!,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey.shade600),
                                ),
                                TextButton(
                                  onPressed: _refresh,
                                  child: const Text('Coba lagi'),
                                ),
                              ],
                            ),
                          ),
                        if (_results.isEmpty && !_loading && _error == null)
                          Padding(
                            padding: const EdgeInsets.only(top: 60),
                            child: Center(
                              child: Text(
                                'Belum ada hasil.',
                                style: TextStyle(color: Colors.grey.shade600),
                              ),
                            ),
                          ),
                        ..._results.asMap().entries.map(
                          (entry) => _paperCard(entry.value, entry.key),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          _bookmarkPage(),
          _profilePage(),
        ],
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
            Row(
              children: [
                IconButton(
                  tooltip: _bookmarks.contains(p)
                      ? 'Hapus bookmark'
                      : 'Simpan bookmark',
                  onPressed: () => _toggleBookmark(p),
                  icon: Icon(
                    _bookmarks.contains(p)
                        ? Icons.bookmark
                        : Icons.bookmark_border,
                  ),
                ),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _openPaper(p),
                    icon: const Icon(Icons.open_in_new),
                    label: Text(
                      p.pdfUrl?.trim().isNotEmpty == true
                          ? 'Buka PDF'
                          : 'Buka Artikel',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _toggleBookmark(Paper paper) {
    setState(() {
      if (!_bookmarks.add(paper)) {
        _bookmarks.remove(paper);
      }
    });
    Navigator.of(context).maybePop();
  }

  Future<void> _openPaper(Paper paper) async {
    final links = <String?>[
      paper.pdfUrl,
      if (paper.doi?.isNotEmpty == true) 'https://doi.org/${paper.doi}',
      paper.articleUrl,
    ];
    final tried = <String>{};
    for (final link in links) {
      if (link == null || link.trim().isEmpty || !tried.add(link)) continue;
      final uri = Uri.tryParse(link.trim());
      if (uri == null ||
          (uri.scheme != 'https' && uri.scheme != 'http') ||
          uri.host.isEmpty) {
        continue;
      }
      try {
        if (await launchUrl(uri, mode: LaunchMode.externalApplication)) {
          return;
        }
      } catch (_) {
        // Continue to the next available paper link.
      }
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Link tidak tersedia untuk artikel ini')),
      );
    }
  }

  Widget _homePage() {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.auto_stories_rounded,
                size: 56,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 16),
              const Text(
                'Selamat datang di CodeBook',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Jelajahi literatur dan referensi untuk kebutuhan akademikmu.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () => setState(() => _currentTab = 1),
                icon: const Icon(Icons.explore_rounded),
                label: const Text('Mulai Jelajah'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bookmarkPage() {
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Text(
              'Bookmark',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
          ),
          Expanded(
            child: _bookmarks.isEmpty
                ? Center(
                    child: Text(
                      'Artikel yang disimpan akan muncul di sini.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    children: _bookmarks
                        .toList()
                        .asMap()
                        .entries
                        .map((entry) => _paperCard(entry.value, entry.key))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _profilePage() {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircleAvatar(
                radius: 36,
                backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                child: Icon(
                  Icons.person_rounded,
                  size: 42,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Profil CodeBook',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Ruang literatur dan referensi mahasiswa.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600),
              ),
            ],
          ),
        ),
      ),
    );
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
