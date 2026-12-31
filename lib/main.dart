import 'dart:convert';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const CodeBookApp());

class CodeBookApp extends StatefulWidget {
  const CodeBookApp({super.key});

  @override
  State<CodeBookApp> createState() => _CodeBookAppState();
}

class _CodeBookAppState extends State<CodeBookApp> {
  bool _darkMode = false;
  bool _themeChanged = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    final preferences = await SharedPreferences.getInstance();
    if (mounted && !_themeChanged) {
      setState(() => _darkMode = preferences.getBool('dark_mode') ?? false);
    }
  }

  Future<void> _setDarkMode(bool value) async {
    _themeChanged = true;
    setState(() => _darkMode = value);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('dark_mode', value);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CodeBook',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF5C6BC0),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorSchemeSeed: const Color(0xFF5C6BC0),
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: HomePage(
        darkMode: _darkMode,
        onDarkModeChanged: _setDarkMode,
      ),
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
  NavItem(Icons.history_rounded, 'Riwayat'),
  NavItem(Icons.person_rounded, 'Profil'),
];

class Paper {
  final String id, title, authors, year, venue, abstract;
  final String? pdfUrl, articleUrl;

  const Paper({
    required this.id,
    required this.title,
    required this.authors,
    required this.year,
    required this.venue,
    required this.abstract,
    this.pdfUrl,
    this.articleUrl,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'authors': authors,
    'year': year,
    'venue': venue,
    'abstract': abstract,
    'pdfUrl': pdfUrl,
    'articleUrl': articleUrl,
  };

  factory Paper.fromJson(Map<String, dynamic> json) => Paper(
    id: json['id'] as String,
    title: json['title'] as String,
    authors: json['authors'] as String,
    year: json['year'] as String,
    venue: json['venue'] as String,
    abstract: json['abstract'] as String,
    pdfUrl: json['pdfUrl'] as String?,
    articleUrl: json['articleUrl'] as String?,
  );
}

class HomePage extends StatefulWidget {
  final bool darkMode;
  final ValueChanged<bool> onDarkModeChanged;

  const HomePage({
    super.key,
    required this.darkMode,
    required this.onDarkModeChanged,
  });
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
  final Map<String, Paper> _bookmarks = {};
  final Map<String, Paper> _history = {};
  String _profileName = 'Rizky Maulana';
  int _downloadCount = 0;
  Timer? _searchDebounce;
  String? _activeSearchKey;

  @override
  void initState() {
    super.initState();
    _searchFocus.addListener(() {
      setState(() => _searchFocused = _searchFocus.hasFocus);
    });
    _loadLocalData();
    WidgetsBinding.instance.addPostFrameCallback((_) => _search('research'));
  }

  Future<void> _loadLocalData() async {
    final preferences = await SharedPreferences.getInstance();
    final bookmarks = _decodePapers(preferences.getString('bookmarks'));
    final history = _decodePapers(preferences.getString('history'));
    if (!mounted) return;
    setState(() {
      _profileName = preferences.getString('profile_name') ?? 'Rizky Maulana';
      _bookmarks
        ..clear()
        ..addEntries(bookmarks.map((paper) => MapEntry(paper.id, paper)));
      _history
        ..clear()
        ..addEntries(history.map((paper) => MapEntry(paper.id, paper)));
      _downloadCount = preferences.getInt('download_count') ?? 0;
    });
  }

  List<Paper> _decodePapers(String? value) {
    if (value == null) return [];
    final decoded = jsonDecode(value) as List<dynamic>;
    return decoded
        .map((item) => Paper.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> _savePapers(String key, Iterable<Paper> papers) async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString(
      key,
      jsonEncode(papers.map((paper) => paper.toJson()).toList()),
    );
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

  String? _typeFilterForCategory() {
    if (_selectedCategory == 'Jurnal' || _selectedCategory == 'Artikel') {
      return 'type:article';
    }
    if (_selectedCategory == 'Makalah' || _selectedCategory == 'Skripsi') {
      return 'type:dissertation';
    }
    return null;
  }

  void _debounceSearch() {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 450), () => _search());
  }

  Future<void> _search([String? override]) async {
    _searchDebounce?.cancel();
    final query = _queryForSearch(override);
    final filter = _typeFilterForCategory();
    final key = '$_selectedCategory|$filter|${query.toLowerCase()}';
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
      final parameters = <String, String>{
        'search': query,
        'per-page': '20',
        'select':
            'id,doi,title,authorships,publication_year,primary_location,best_oa_location,open_access,type,abstract_inverted_index',
        'mailto': 'codebook@example.com',
        if (filter case final String value) 'filter': value,
      };
      final uri = Uri.https('api.openalex.org', '/works', parameters);
      final res = await http.get(uri).timeout(const Duration(seconds: 15));
      if (res.statusCode == 200) {
        final response = jsonDecode(res.body) as Map<String, dynamic>;
        final data = response['results'] as List? ?? const [];
        final papers = data.map((value) {
          final paper = value as Map<String, dynamic>;
          final authors = (paper['authorships'] as List? ?? const [])
              .map(
                (authorship) =>
                    ((authorship as Map)['author'] as Map?)?['display_name']
                        ?.toString() ??
                    '',
              )
              .where((name) => name.isNotEmpty)
              .take(3)
              .join(', ');
          final primaryLocation = paper['primary_location'] as Map?;
          final source = primaryLocation?['source'] as Map?;
          final bestLocation = paper['best_oa_location'] as Map?;
          final abstract = _reconstructAbstract(
            paper['abstract_inverted_index'] as Map?,
          );
          final doi = paper['doi']?.toString();
          final paperId = paper['id']?.toString();
          final oaLink = bestLocation?['pdf_url']?.toString();
          final landingPage = bestLocation?['landing_page_url']?.toString();
          return Paper(
            id: paperId ?? doi ?? (paper['title']?.toString() ?? ''),
            title: paper['title']?.toString() ?? 'Tanpa Judul',
            authors: authors.isEmpty ? 'Penulis tidak diketahui' : authors,
            year: (paper['publication_year'] ?? '').toString(),
            venue: source?['display_name']?.toString() ?? '—',
            abstract: abstract.isEmpty
                ? 'Abstrak tidak tersedia'
                : abstract,
            pdfUrl: oaLink?.isNotEmpty == true ? oaLink : landingPage,
            articleUrl: doi?.isNotEmpty == true ? doi : paperId,
          );
        }).toList();
        _resultCache[key] = papers;
        if (mounted && _activeSearchKey == key) {
          setState(() {
            _results = papers;
            _error = null;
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

  String _reconstructAbstract(Map? invertedIndex) {
    if (invertedIndex == null || invertedIndex.isEmpty) return '';
    final words = <int, String>{};
    for (final entry in invertedIndex.entries) {
      final positions = entry.value as List? ?? const [];
      for (final position in positions) {
        if (position is int) words[position] = entry.key.toString();
      }
    }
    if (words.isEmpty) return '';
    final positions = words.keys.toList()..sort();
    return positions.map((position) => words[position]!).join(' ');
  }

  Future<void> _refresh() => _search();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isWide = MediaQuery.sizeOf(context).width > 800;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: Row(
        children: [
          if (isWide) _navigationRail(scheme),
          Expanded(
            child: IndexedStack(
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
                          color: scheme.surface,
                          borderRadius: BorderRadius.circular(16),
                          boxShadow: [
                            BoxShadow(
                              color: _searchFocused
                                  ? scheme.primary.withValues(alpha: 0.4)
                                  : Colors.black.withValues(alpha: 0.08),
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
                              color: sel ? null : scheme.surface,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: sel
                                    ? Colors.transparent
                                    : Colors.grey.shade200,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: sel
                                      ? cat.gradient.last.withValues(alpha: 0.4)
                                      : Colors.black.withValues(alpha: 0.04),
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
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              final children = <Widget>[
                                if (_loading)
                                  const LinearProgressIndicator(),
                                if (_error != null)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                    child: Column(
                                      children: [
                                        Text(
                                          _error!,
                                          textAlign: TextAlign.center,
                                          style: TextStyle(
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                        TextButton(
                                          onPressed: _refresh,
                                          child: const Text('Coba lagi'),
                                        ),
                                      ],
                                    ),
                                  ),
                                if (_results.isEmpty &&
                                    !_loading &&
                                    _error == null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 60),
                                    child: Center(
                                      child: Text(
                                        'Belum ada hasil.',
                                        style: TextStyle(
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ),
                                  ),
                                ..._results.asMap().entries.map(
                                  (entry) =>
                                      _paperCard(entry.value, entry.key),
                                ),
                              ];
                              final padding = const EdgeInsets.fromLTRB(
                                16,
                                0,
                                16,
                                16,
                              );
                              if (isWide) {
                                return GridView.count(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  padding: padding,
                                  crossAxisCount:
                                      MediaQuery.sizeOf(context).width >= 1200
                                      ? 3
                                      : 2,
                                  childAspectRatio: 1.25,
                                  children: children,
                                );
                              }
                              return ListView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding: padding,
                                children: children,
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                _bookmarkPage(),
                _historyPage(),
                _profilePage(),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: isWide ? null : _bottomNav(scheme),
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
    _recordHistory(p);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      constraints: const BoxConstraints(maxWidth: 800),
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
                  tooltip: _bookmarks.containsKey(p.id)
                      ? 'Hapus bookmark'
                      : 'Simpan bookmark',
                  onPressed: () => _toggleBookmark(p),
                  icon: Icon(
                    _bookmarks.containsKey(p.id)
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
      if (_bookmarks.containsKey(paper.id)) {
        _bookmarks.remove(paper.id);
      } else {
        _bookmarks[paper.id] = paper;
      }
    });
    _savePapers('bookmarks', _bookmarks.values);
    Navigator.of(context).maybePop();
  }

  void _recordHistory(Paper paper) {
    if (_history.containsKey(paper.id)) return;
    setState(() => _history[paper.id] = paper);
    _savePapers('history', _history.values);
  }

  Future<void> _openPaper(Paper paper) async {
    setState(() => _downloadCount++);
    final preferences = await SharedPreferences.getInstance();
    await preferences.setInt('download_count', _downloadCount);
    final links = <String?>[
      paper.pdfUrl,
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
                    children: _bookmarks.values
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
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  child: Text(
                    _profileName.trim().isEmpty
                        ? '?'
                        : _profileName.trim()[0].toUpperCase(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 38,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  _profileName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Pengguna CodeBook',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _editProfile,
                  icon: const Icon(Icons.edit_rounded, size: 18),
                  label: const Text('Edit Profil'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _statCard('Bookmark', _bookmarks.length, Icons.bookmark_rounded),
              const SizedBox(width: 10),
              _statCard('Riwayat', _history.length, Icons.history_rounded),
              const SizedBox(width: 10),
              _statCard('Unduhan', _downloadCount, Icons.download_rounded),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.bookmark_rounded),
                  title: const Text('Bookmark Saya'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => setState(() => _currentTab = 2),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.history_rounded),
                  title: const Text('Riwayat Bacaan'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => setState(() => _currentTab = 3),
                ),
                const Divider(height: 1, indent: 56),
                SwitchListTile(
                  secondary: const Icon(Icons.dark_mode_rounded),
                  title: const Text('Mode Gelap'),
                  value: widget.darkMode,
                  onChanged: widget.onDarkModeChanged,
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.cleaning_services_rounded),
                  title: const Text('Hapus Cache'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: _clearSearchCache,
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: const Text('Tentang CodeBook'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showInfoDialog(
                    'Tentang CodeBook',
                    'CodeBook\nVersi 1.0.0\n\nAplikasi pencarian jurnal dan artikel ilmiah',
                  ),
                ),
                const Divider(height: 1, indent: 56),
                ListTile(
                  leading: const Icon(Icons.help_outline_rounded),
                  title: const Text('Bantuan'),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => _showInfoDialog(
                    'Bantuan',
                    '• Cari jurnal atau artikel melalui tab Jelajah.\n'
                    '• Ketuk ikon bookmark pada detail artikel untuk menyimpannya.\n'
                    '• Pilih Buka PDF atau Buka Artikel untuk membuka sumbernya.',
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Text(
            'CodeBook v1.0.0',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String label, int value, IconData icon) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: Column(
            children: [
              Icon(icon, color: scheme.primary, size: 21),
              const SizedBox(height: 6),
              Text(
                '$value',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 11),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _navigationRail(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        border: Border(right: BorderSide(color: scheme.outlineVariant)),
      ),
      child: SafeArea(
        child: NavigationRail(
          backgroundColor: scheme.surface,
          selectedIndex: _currentTab,
          labelType: NavigationRailLabelType.all,
          onDestinationSelected: (index) =>
              setState(() => _currentTab = index),
          destinations: _navItems
              .map(
                (item) => NavigationRailDestination(
                  icon: Icon(item.icon),
                  label: Text(item.label),
                ),
              )
              .toList(),
        ),
      ),
    );
  }

  Widget _historyPage() {
    final papers = _history.values.toList().reversed.toList();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Riwayat Bacaan'),
        actions: [
          if (papers.isNotEmpty)
            IconButton(
              tooltip: 'Hapus riwayat',
              icon: const Icon(Icons.delete_outline_rounded),
              onPressed: () async {
                setState(_history.clear);
                await _savePapers('history', _history.values);
              },
            ),
        ],
      ),
      body: papers.isEmpty
          ? Center(
              child: Text(
                'Belum ada riwayat bacaan.',
                style: TextStyle(color: Colors.grey.shade600),
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: papers.length,
              itemBuilder: (context, index) {
                final paper = papers[index];
                return Card(
                  child: ListTile(
                    title: Text(
                      paper.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: Text('${paper.authors} • ${paper.year}'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showDetail(paper),
                  ),
                );
              },
            ),
    );
  }

  Future<void> _editProfile() async {
    final controller = TextEditingController(text: _profileName);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Profil'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Nama pengguna'),
          onSubmitted: (value) => Navigator.of(context).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (name == null || name.trim().isEmpty) return;
    setState(() => _profileName = name.trim());
    final preferences = await SharedPreferences.getInstance();
    await preferences.setString('profile_name', name.trim());
  }

  void _showInfoDialog(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tutup'),
          ),
        ],
      ),
    );
  }

  void _clearSearchCache() {
    setState(_resultCache.clear);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Cache berhasil dihapus')),
    );
  }

  Widget _bottomNav(ColorScheme scheme) {
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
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
