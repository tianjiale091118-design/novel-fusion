import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'catalog.dart';
import 'publication_catalog.dart';
import 'tag_catalogue.dart';

class GoNovelDlBookRef {
  const GoNovelDlBookRef({required this.site, required this.bookId});

  final String site;
  final String bookId;

  Map<String, String> toJson() => {'site': site, 'book_id': bookId};

  static GoNovelDlBookRef? fromJson(Object? raw) {
    if (raw is! Map) return null;
    final site = raw['site'];
    final bookId = raw['book_id'];
    if (site is! String ||
        site.isEmpty ||
        bookId is! String ||
        bookId.isEmpty) {
      return null;
    }
    return GoNovelDlBookRef(site: site, bookId: bookId);
  }
}

class _ChapterRemoteRef {
  const _ChapterRemoteRef({
    required this.chapterId,
    required this.title,
    required this.url,
  });

  final String chapterId;
  final String title;
  final String url;
}

/// Persisted server endpoint and stable `(site, book_id) <-> int id` mapping
/// for bridging `go-novel-dl` HTTP APIs into `Wenku8_Flutter`.
class GoNovelDlConfig {
  GoNovelDlConfig._();

  static const String defaultBaseUrl = 'http://127.0.0.1:8080';
  static const String _baseUrlPrefKey = 'go_novel_dl_base_url';
  static const String _idMapPrefKey = 'go_novel_dl_id_map_v1';

  static String _baseUrl = defaultBaseUrl;
  static final Map<int, GoNovelDlBookRef> _idToRef = {};
  static final Map<String, int> _refToId = {};
  static bool _loaded = false;

  static String get baseUrl => _baseUrl;

  static Future<void> load() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString(_baseUrlPrefKey)?.trim();
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _baseUrl = _normalizeBaseUrl(savedUrl);
    }
    final rawMap = prefs.getString(_idMapPrefKey);
    if (rawMap != null && rawMap.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawMap);
        if (decoded is Map) {
          for (final entry in decoded.entries) {
            final id = int.tryParse(entry.key.toString());
            final ref = GoNovelDlBookRef.fromJson(entry.value);
            if (id != null && id > 0 && ref != null) {
              _idToRef[id] = ref;
              _refToId['${ref.site}:${ref.bookId}'] = id;
            }
          }
        }
      } catch (_) {}
    }
    _loaded = true;
  }

  static Future<void> setBaseUrl(String raw) async {
    final normalized = _normalizeBaseUrl(raw);
    _baseUrl = normalized.isEmpty ? defaultBaseUrl : normalized;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_baseUrlPrefKey, _baseUrl);
  }

  static String _normalizeBaseUrl(String raw) {
    var value = raw.trim();
    while (value.endsWith('/')) {
      value = value.substring(0, value.length - 1);
    }
    if (value.isNotEmpty &&
        !value.startsWith('http://') &&
        !value.startsWith('https://')) {
      value = 'http://$value';
    }
    return value;
  }

  static int registerRef(String site, String bookId) {
    final key = '$site:$bookId';
    final existing = _refToId[key];
    if (existing != null) return existing;

    var id = _fnv1a31(key);
    while (_idToRef.containsKey(id) &&
        (_idToRef[id]!.site != site || _idToRef[id]!.bookId != bookId)) {
      id = id >= 0x7FFFFFFE ? 1000000 : id + 1;
    }
    _idToRef[id] = GoNovelDlBookRef(site: site, bookId: bookId);
    _refToId[key] = id;
    _schedulePersistMap();
    return id;
  }

  static GoNovelDlBookRef? refForId(int id) => _idToRef[id];

  static int _fnv1a31(String input) {
    var hash = 0x811c9dc5;
    for (final unit in utf8.encode(input)) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0x7FFFFFFF;
    }
    return hash < 1000000 ? hash + 1000000 : hash;
  }

  static bool _persistQueued = false;
  static void _schedulePersistMap() {
    if (_persistQueued) return;
    _persistQueued = true;
    Future<void>.delayed(const Duration(milliseconds: 400), () async {
      _persistQueued = false;
      try {
        final prefs = await SharedPreferences.getInstance();
        final encoded = jsonEncode({
          for (final entry in _idToRef.entries)
            '${entry.key}': entry.value.toJson(),
        });
        await prefs.setString(_idMapPrefKey, encoded);
      } catch (_) {}
    });
  }
}

/// Bridges `Wenku8_Flutter` online repository calls to a running `go-novel-dl`
/// HTTP server (`/api/search`, `/api/books/detail`, `/api/chapter-content`,
/// `/api/discovery/trending`).
class GoNovelDlRepository extends NovelRepository
    implements PublicationCatalog, ProgressiveTagCatalogue {
  const GoNovelDlRepository();

  static final Map<int, Novel> _bookCache = {};
  static final Map<int, Map<int, _ChapterRemoteRef>> _chapterRefs = {};

  static Future<bool> checkHealth([String? overrideBaseUrl]) async {
    await GoNovelDlConfig.load();
    final base = overrideBaseUrl == null
        ? GoNovelDlConfig.baseUrl
        : GoNovelDlConfig._normalizeBaseUrl(overrideBaseUrl);
    final uri = Uri.parse('$base/healthz');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 5);
    try {
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 5));
      await res.drain<void>();
      return res.statusCode >= 200 && res.statusCode < 300;
    } finally {
      client.close(force: true);
    }
  }

  Future<Map<String, dynamic>> _requestJson(
    String path, {
    String method = 'GET',
    Map<String, Object?>? body,
    Duration timeout = const Duration(seconds: 25),
  }) async {
    await GoNovelDlConfig.load();
    final uri = Uri.parse('${GoNovelDlConfig.baseUrl}$path');
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final req = method == 'POST'
          ? await client.postUrl(uri)
          : await client.getUrl(uri);
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      if (body != null) {
        req.headers.contentType = ContentType.json;
        req.write(jsonEncode(body));
      }
      final res = await req.close().timeout(timeout);
      final raw = await utf8.decodeStream(res).timeout(timeout);
      final decoded = raw.isEmpty ? <String, dynamic>{} : jsonDecode(raw);
      final map = decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
      if (res.statusCode < 200 || res.statusCode >= 300) {
        final message = map['error']?.toString() ?? 'HTTP ${res.statusCode}';
        throw HttpException('go-novel-dl 接口错误: $message', uri: uri);
      }
      return map;
    } finally {
      client.close(force: true);
    }
  }

  List<Color> _paletteFor(String site) {
    return switch (site) {
      'qidian' => const [Color(0xFF8C2D2D), Color(0xFFB84A4A)],
      'ciweimao' || 'sfacg' => const [Color(0xFF2D5F8C), Color(0xFF4A8BB8)],
      'linovelib' || 'wenku8' => const [Color(0xFF3E6B5C), Color(0xFF5D9683)],
      'esjzone' => const [Color(0xFF6B4C7A), Color(0xFF936BA6)],
      'fanqienovel' => const [Color(0xFFB85A2A), Color(0xFFD97B48)],
      _ => const [Color(0xFF3B4A5A), Color(0xFF596E82)],
    };
  }

  Novel _novelFromSearchItem({
    required String site,
    required String bookId,
    required String title,
    required String author,
    String description = '',
    String? coverUrl,
    String? latestChapter,
  }) {
    final id = GoNovelDlConfig.registerRef(site, bookId);
    final novel = Novel(
      id: id,
      title: title.isEmpty ? bookId : title,
      author: author.isEmpty ? site : author,
      genre: site,
      summary: description.isEmpty
          ? (latestChapter != null && latestChapter.isNotEmpty
                ? '书源：$site · 最新章节：$latestChapter'
                : '书源：$site')
          : description,
      colors: _paletteFor(site),
      coverUrl: (coverUrl != null && coverUrl.isNotEmpty) ? coverUrl : null,
      lastUpdate: latestChapter,
    );
    _bookCache[id] ??= novel;
    return novel;
  }

  @override
  Future<List<Novel>> list() async {
    try {
      final data = await _requestJson('/api/discovery/trending?limit=24');
      final books = data['books'];
      if (books is! List) return const [];
      final out = <Novel>[];
      for (final item in books) {
        if (item is! Map) continue;
        final site = item['site']?.toString() ?? '';
        final bookId = item['book_id']?.toString() ?? '';
        if (site.isEmpty || bookId.isEmpty) continue;
        out.add(
          _novelFromSearchItem(
            site: site,
            bookId: bookId,
            title: item['title']?.toString() ?? '',
            author: item['author']?.toString() ?? '',
            description: item['description']?.toString() ?? '',
            coverUrl: item['cover_url']?.toString(),
            latestChapter: item['latest_chapter']?.toString(),
          ),
        );
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<Novel?> find(int id) async {
    final cached = _bookCache[id];
    if (cached != null && cached.chapters.isNotEmpty) return cached;
    final ref = GoNovelDlConfig.refForId(id);
    if (ref == null) return cached;
    return detail(
      cached ??
          _novelFromSearchItem(
            site: ref.site,
            bookId: ref.bookId,
            title: ref.bookId,
            author: ref.site,
          ),
    );
  }

  @override
  Future<List<Novel>> search(String query) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];
    final data = await _requestJson(
      '/api/search',
      method: 'POST',
      body: {
        'keyword': trimmed,
        'scope': 'all',
        'page': 1,
        'page_size': 30,
      },
      timeout: const Duration(seconds: 30),
    );
    final results = data['results'];
    if (results is! List) return const [];
    final out = <Novel>[];
    for (final item in results) {
      if (item is! Map) continue;
      final primary = item['primary'];
      final primaryMap = primary is Map ? primary : const {};
      final site =
          primaryMap['site']?.toString() ??
          item['preferred_site']?.toString() ??
          '';
      final bookId = primaryMap['book_id']?.toString() ?? '';
      if (site.isEmpty || bookId.isEmpty) continue;
      out.add(
        _novelFromSearchItem(
          site: site,
          bookId: bookId,
          title:
              item['title']?.toString() ??
              primaryMap['title']?.toString() ??
              '',
          author:
              item['author']?.toString() ??
              primaryMap['author']?.toString() ??
              '',
          description:
              item['description']?.toString() ??
              primaryMap['description']?.toString() ??
              '',
          coverUrl:
              item['cover_url']?.toString() ??
              primaryMap['cover_url']?.toString(),
          latestChapter:
              item['latest_chapter']?.toString() ??
              primaryMap['latest_chapter']?.toString(),
        ),
      );
    }
    return out;
  }

  @override
  Future<Novel> detail(Novel novel) async {
    final ref = GoNovelDlConfig.refForId(novel.id);
    if (ref == null) return novel;

    final allChapters = <Map<String, dynamic>>[];
    Map<String, dynamic> bookJson = const {};
    var page = 1;
    while (true) {
      final path =
          '/api/books/detail?site=${Uri.encodeQueryComponent(ref.site)}'
          '&book_id=${Uri.encodeQueryComponent(ref.bookId)}'
          '&chapter_page=$page&chapter_page_size=2000';
      final data = await _requestJson(path, timeout: const Duration(seconds: 30));
      final rawBook = data['book'];
      if (rawBook is Map) {
        bookJson = Map<String, dynamic>.from(rawBook);
        final pageChapters = rawBook['chapters'];
        if (pageChapters is List) {
          for (final ch in pageChapters) {
            if (ch is Map) allChapters.add(Map<String, dynamic>.from(ch));
          }
        }
      }
      final chapterPage = data['chapter_page'];
      final hasNext = chapterPage is Map && chapterPage['has_next'] == true;
      if (!hasNext || page >= 20) break;
      page++;
    }

    final chapters = <NovelChapter>[];
    final refMap = <int, _ChapterRemoteRef>{};
    var volumeId = 0;
    var lastVolume = '';

    for (var i = 0; i < allChapters.length; i++) {
      final raw = allChapters[i];
      final localChapterId = i + 1;
      final remoteId = raw['id']?.toString() ?? '';
      final title = raw['title']?.toString() ?? '第 $localChapterId 章';
      final url = raw['url']?.toString() ?? '';
      final volume = raw['volume']?.toString().trim() ?? '';
      if (volume.isNotEmpty && volume != lastVolume) {
        volumeId++;
        lastVolume = volume;
      }
      refMap[localChapterId] = _ChapterRemoteRef(
        chapterId: remoteId,
        title: title,
        url: url,
      );
      chapters.add(
        NovelChapter(
          title,
          '',
          id: localChapterId,
          volumeId: volumeId,
          volumeTitle: volume,
        ),
      );
    }

    _chapterRefs[novel.id] = refMap;

    final tags = bookJson['tags'] is List
        ? (bookJson['tags'] as List).map((e) => e.toString()).toList()
        : <String>[];
    final genre = tags.isNotEmpty ? '${ref.site} · ${tags.join(' · ')}' : ref.site;
    final cover = bookJson['cover_url']?.toString();
    final updated = Novel(
      id: novel.id,
      title: (bookJson['title']?.toString().isNotEmpty == true)
          ? bookJson['title'].toString()
          : novel.title,
      author: (bookJson['author']?.toString().isNotEmpty == true)
          ? bookJson['author'].toString()
          : novel.author,
      genre: genre,
      summary: (bookJson['description']?.toString().isNotEmpty == true)
          ? bookJson['description'].toString()
          : novel.summary,
      colors: novel.colors,
      chapters: chapters,
      coverUrl: (cover != null && cover.isNotEmpty) ? cover : novel.coverUrl,
      lastUpdate: bookJson['updated_at']?.toString() ?? novel.lastUpdate,
      chapterCount: chapters.length,
    );
    _bookCache[novel.id] = updated;
    return updated;
  }

  @override
  Future<List<NovelChapter>> chapters(int id) async {
    final cached = _bookCache[id];
    if (cached != null && cached.chapters.isNotEmpty) {
      return cached.chapters;
    }
    final found = await find(id);
    return found?.chapters ?? const [];
  }

  @override
  Future<String> chapterContent(int novelId, NovelChapter chapter) async {
    final ref = GoNovelDlConfig.refForId(novelId);
    if (ref == null) {
      throw StateError('未找到对应的书源书籍标识 ($novelId)');
    }
    var chapterMap = _chapterRefs[novelId];
    if (chapterMap == null || !chapterMap.containsKey(chapter.id)) {
      await chapters(novelId);
      chapterMap = _chapterRefs[novelId];
    }
    final remoteRef = chapterMap?[chapter.id];
    final params = <String, String>{
      'site': ref.site,
      'book_id': ref.bookId,
      if (remoteRef != null && remoteRef.chapterId.isNotEmpty)
        'chapter_id': remoteRef.chapterId,
      'title': remoteRef?.title ?? chapter.title,
      if (remoteRef != null && remoteRef.url.isNotEmpty) 'url': remoteRef.url,
    };
    final query = params.entries
        .map(
          (e) =>
              '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
        )
        .join('&');
    final data = await _requestJson(
      '/api/chapter-content?$query',
      timeout: const Duration(seconds: 30),
    );
    final ch = data['chapter'];
    if (ch is Map && ch['content'] != null) {
      return ch['content'].toString();
    }
    return '';
  }

  @override
  Future<List<PublicationLibrary>> publicationLibraries({
    bool refresh = false,
  }) async => const [];

  @override
  Future<NovelPage> browsePublication(
    int libraryId, {
    int page = 1,
    bool refresh = false,
  }) async => NovelPage.fromItems(const [], page);

  @override
  Future<NovelPage> tagPage(
    String tag, {
    int page = 1,
    bool refresh = false,
    bool Function()? current,
    void Function(TagSearchProgress)? onProgress,
  }) async {
    final items = await search(tag);
    return NovelPage.fromItems(items, page);
  }
}
