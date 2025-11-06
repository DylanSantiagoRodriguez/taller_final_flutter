import 'package:flutter/material.dart';
import '../services/tmdb_client.dart';

class MovieDetailPage extends StatefulWidget {
  final int id;
  const MovieDetailPage({super.key, required this.id});

  @override
  State<MovieDetailPage> createState() => _MovieDetailPageState();
}

class _MovieDetailPageState extends State<MovieDetailPage> {
  final _tmdb = TmdbClient.instance;
  Map<String, dynamic>? _details;
  Map<String, dynamic>? _credits;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final d = await _tmdb.getMovieDetails(widget.id);
    final c = await _tmdb.getMovieCredits(widget.id);
    setState(() {
      _details = d;
      _credits = c;
      _loading = false;
    });
  }

  String _year(Map<String, dynamic> d) {
    final date = (d['release_date'] as String?) ?? '';
    return date.isNotEmpty ? date.split('-').first : '-';
  }

  String _runtime(Map<String, dynamic> d) {
    final mins = (d['runtime'] as int?) ?? 0;
    final h = mins ~/ 60;
    final m = mins % 60;
    if (mins == 0) return '-';
    return '${h}h ${m}min';
  }

  String _director(Map<String, dynamic>? credits) {
    final crew = (credits?['crew'] as List<dynamic>? ?? []);
    final dir = crew.cast<Map<String, dynamic>>().firstWhere(
      (e) => (e['job'] as String?) == 'Director',
      orElse: () => {},
    );
    return (dir['name'] as String?) ?? '-';
  }

  List<String> _genres(Map<String, dynamic> d) {
    final gs = (d['genres'] as List<dynamic>? ?? []);
    return gs.map((e) => (e['name'] as String?) ?? '').where((e) => e.isNotEmpty).toList();
  }

  double _rating(Map<String, dynamic> d) {
    final v = (d['vote_average'] as num?)?.toDouble() ?? 0.0;
    return (v / 2).clamp(0, 5); // Convert 10-scale to 5 stars
  }

  Widget _buildBackdrop(String? path) {
    return FutureBuilder<String?>(
      future: _tmdb.backdropUrl(path),
      builder: (context, snap) {
        final url = snap.data;
        final w = MediaQuery.of(context).size.width;
        final compact = w < 360;
        final backdropHeight = compact ? 280.0 : 320.0;
        return ClipRRect(
          borderRadius: const BorderRadius.only(
            bottomLeft: Radius.circular(26),
            bottomRight: Radius.circular(26),
          ),
          child: Container(
            height: backdropHeight,
            decoration: BoxDecoration(
              color: Colors.black12,
              image: url != null
                  ? DecorationImage(image: NetworkImage(url), fit: BoxFit.cover)
                  : null,
            ),
            child: SafeArea(
              child: Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoCard(Map<String, dynamic> d) {
    final rating = _rating(d);
    final w = MediaQuery.of(context).size.width;
    final compact = w < 360;
    final gapS = compact ? 6.0 : 8.0;
    final gapM = compact ? 10.0 : 12.0;
    return Positioned(
      bottom: compact ? -40 : -50,
      left: 20,
      right: 20,
      child: Container(
        padding: EdgeInsets.fromLTRB(16, compact ? 12 : 14, 16, compact ? 10 : 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 6)),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    (d['title'] as String?) ?? (d['name'] as String?) ?? '-',
                    style: TextStyle(
                      fontSize: compact ? 24 : 26,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.2,
                      height: 1.1,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFD54F),
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 8, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: const Text(
                    'IMDb',
                    style: TextStyle(color: Colors.black, fontWeight: FontWeight.w800, letterSpacing: 1.2),
                  ),
                )
              ],
            ),
            SizedBox(height: gapS),
            Row(
              children: List.generate(5, (i) {
                return Icon(
                  i + 1 <= rating ? Icons.star : Icons.star_border,
                  color: const Color(0xFFFFC107),
                  size: compact ? 14 : 16,
                );
              }),
            ),
            SizedBox(height: gapM),
            _buildInfoTiles(d),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoTiles(Map<String, dynamic> d) {
    final items = [
      {'t': 'Year', 'v': _year(d)},
      {'t': 'Type', 'v': _genres(d).isNotEmpty ? _genres(d).first : '-'},
      {'t': 'Hour', 'v': _runtime(d)},
      {'t': 'Director', 'v': _director(_credits)},
    ];
    // Siempre una fila de 4, pequeños y seguidos
    return Row(
      children: [
        Expanded(child: _infoTile(items[0]['t']!, items[0]['v']!)),
        const SizedBox(width: 8),
        Expanded(child: _infoTile(items[1]['t']!, items[1]['v']!)),
        const SizedBox(width: 8),
        Expanded(child: _infoTile(items[2]['t']!, items[2]['v']!)),
        const SizedBox(width: 8),
        Expanded(child: _infoTile(items[3]['t']!, items[3]['v']!)),
      ],
    );
  }

  Widget _infoTile(String title, String value) {
    final w = MediaQuery.of(context).size.width;
    final compact = w < 360;
    return Container(
      constraints: BoxConstraints(minHeight: compact ? 52 : 56),
      padding: EdgeInsets.symmetric(horizontal: compact ? 10 : 12, vertical: compact ? 8 : 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            title.toUpperCase(),
            style: TextStyle(color: Colors.grey[600], fontSize: compact ? 11 : 12, fontWeight: FontWeight.w700, letterSpacing: 0.4),
          ),
          SizedBox(height: compact ? 4 : 6),
          Text(
            value,
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: compact ? 13 : 14, color: Colors.black),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildGenres(List<String> genres) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: genres
          .map((g) => Chip(
                label: Text(g, style: const TextStyle(color: Colors.black87)),
                backgroundColor: Colors.grey.shade100,
                shape: const StadiumBorder(side: BorderSide(color: Colors.black12)),
              ))
          .toList(),
    );
  }

  Widget _buildCast(Map<String, dynamic>? credits) {
    final cast = (credits?['cast'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>()
        .take(8)
        .toList();
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (_, i) {
          final c = cast[i];
          return Column(
            children: [
              FutureBuilder<String?>(
                future: _tmdb.posterUrl(c['profile_path'] as String?),
                builder: (context, snap) {
                  final url = snap.data;
                  return CircleAvatar(
                    radius: 24,
                    backgroundImage: url != null ? NetworkImage(url) : null,
                  );
                },
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: 80,
                child: Text(
                  (c['name'] as String?) ?? '-',
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              )
            ],
          );
        },
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemCount: cast.length,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    final w = MediaQuery.of(context).size.width;
    final compact = w < 360;
    return Scaffold(
      backgroundColor: Colors.white,
      body: _loading || details == null
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Column(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _buildBackdrop(details['backdrop_path'] as String?),
                      _buildInfoCard(details),
                    ],
                  ),
                  SizedBox(height: compact ? 56 : 68),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Plot Summary', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
                      SizedBox(height: compact ? 6 : 8),
                      Text(
                        (details['overview'] as String?) ?? '-',
                        style: const TextStyle(height: 1.4, color: Colors.black54),
                      ),
                      SizedBox(height: compact ? 12 : 16),
                      _buildGenres(_genres(details)),
                      SizedBox(height: compact ? 14 : 20),
                      const Text('Cast', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      SizedBox(height: compact ? 8 : 12),
                      _buildCast(_credits),
                      SizedBox(height: compact ? 8 : 12),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}