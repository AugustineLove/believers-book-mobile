import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/providers/hymn_font_provider.dart';
import 'package:believers_book/screens/favorite_hymns.dart';
import 'package:believers_book/screens/hymn_details.dart';
import 'package:believers_book/widgets/profile_avatar_widget.dart';
import 'package:flutter/material.dart';
import 'package:hive/hive.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/hymn.dart';
import '../helpers/hymn_loader.dart';

class HymnsScreen extends StatefulWidget {
  const HymnsScreen({super.key});

  @override
  State<HymnsScreen> createState() => _HymnsScreenState();
}

class _HymnsScreenState extends State<HymnsScreen> {
  late Future<List<Hymn>> _hymnsFuture;
  List<Hymn> _allHymns = [];
  List<Hymn> _titleMatches = [];
  List<Hymn> _contentMatches = [];
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  bool _isSearching = false;
  Set<int> _favoriteHymnNumbers = {};
late SharedPreferences _prefs;
  double _hymnFontSize = 18.0;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
    _hymnsFuture = HymnLoader.loadAllHymns();
    _searchController.addListener(_filterHymns);
    // Initialize Hive boxes and then load font size
    _initializeHiveBoxes().then((_) {
      _loadSavedFontSize();
    });
    
    // Ensure keyboard doesn't auto-pop when screen loads
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _searchFocusNode.unfocus();
      FocusScope.of(context).unfocus();
    });
  }

   Future<void> _initializeHiveBoxes() async {
    try {
      if (!Hive.isBoxOpen('hymnSettings')) {
        await Hive.openBox('hymnSettings');
      }
    } catch (e) {
      logger.d('Error initializing Hive boxes: $e');
    }
  }

   Future<void> _loadSavedFontSize() async {
    try {
      // Get the Hive box instance
      final box = Hive.box('hymnSettings');
      final savedFontSize = box.get('fontSize', defaultValue: 18.0);
      final hymnFontProvider = Provider.of<HymnFontProvider>(context, listen: false);

      setState(() {
        _hymnFontSize = savedFontSize.toDouble();
        // Update the font size in the shared provider instance
        hymnFontProvider.hymnFontSize = _hymnFontSize;
      });
    } catch (e) {
      logger.d('Error loading font size: $e');
      setState(() {
        _hymnFontSize = 18.0;
        // Also reset provider's font size if loading fails
        final hymnFontProvider = Provider.of<HymnFontProvider>(context, listen: false);
        hymnFontProvider.hymnFontSize = _hymnFontSize;
      });
    }
  }
  
  
  
Future<void> _loadFavorites() async {
  _prefs = await SharedPreferences.getInstance();
  final favorites = _prefs.getStringList('favorite_hymns') ?? [];
  setState(() {
    _favoriteHymnNumbers = favorites.map(int.parse).toSet();
  });
}

void _toggleFavorite(int hymnNumber) async {
  setState(() {
    if (_favoriteHymnNumbers.contains(hymnNumber)) {
      _favoriteHymnNumbers.remove(hymnNumber);
    } else {
      _favoriteHymnNumbers.add(hymnNumber);
    }
  });
  await _prefs.setStringList(
    'favorite_hymns',
    _favoriteHymnNumbers.map((e) => e.toString()).toList(),
  );
}


  @override
  void dispose() {
    _searchController.dispose();
    _searchFocusNode.dispose();
    super.dispose();
  }

  void _filterHymns() {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) {
      setState(() {
        _titleMatches = _allHymns;
        _contentMatches = [];
        _isSearching = false;
      });
      return;
    }

    final titles = _allHymns.where((h) =>
      h.title.toLowerCase().contains(query) ||
      h.number.toString().contains(query)).toList();

    final content = _allHymns.where((h) =>
      h.content.toLowerCase().contains(query) && !titles.contains(h)).toList();

    setState(() {
      _titleMatches = titles;
      _contentMatches = content;
      _isSearching = true;
    });
  }

  Widget _buildSearchBar() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      child: TextField(
        controller: _searchController,
        focusNode: _searchFocusNode,
        style: TextStyle(color: isDark ? Colors.white : Colors.black),
        decoration: InputDecoration(
          hintText: 'Search hymns...',
          hintStyle: const TextStyle(color: Colors.grey),
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _searchFocusNode.unfocus();
                    FocusScope.of(context).unfocus();
                  },
                )
              : null,
          filled: true,
          
          fillColor: isDark ? darkScaffold : Colors.grey[200],
          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  // String _getSnippet(Hymn hymn) {
  //   final content = hymn.content.toLowerCase();
    
  //   final start = (15).clamp(0, content.length);
  //   final end = (20 + 70).clamp(0, content.length);
    
  //   return '${hymn.content.substring(start, end)}...';
  // }

  Widget _buildHymnTile(Hymn hymn) {
  final isFavorite = _favoriteHymnNumbers.contains(hymn.number);

  return ListTile(
    leading: CircleAvatar(
      backgroundColor: lightPrimaryColor,
      child: Text(
        hymn.number.toString(),
        style: const TextStyle(color: Colors.black),
      ),
    ),
    title: Text(
      hymn.title,
      style: const TextStyle(fontWeight: FontWeight.w500),
    ),
    //  subtitle: Text(
    //                   _getSnippet(hymn),
    //                   style: TextStyle(
    //                     color: Colors.grey.shade600,
    //                     fontSize: 12,
    //                   ),
    //                   maxLines: 1,
    //                   overflow: TextOverflow.ellipsis,
    //                 ),
    trailing: IconButton(
      icon: Icon(
        isFavorite ? Icons.favorite : Icons.favorite_border,
        color: isFavorite ? Colors.green : Colors.grey,
      ),
      onPressed: () => _toggleFavorite(hymn.number),
    ),
    onTap: () {
      _searchFocusNode.unfocus();
      FocusScope.of(context).unfocus();
      final fullIndex = _allHymns.indexOf(hymn);
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => HymnDetailScreen(
            hymn: hymn,
            hymns: _allHymns,
            index: fullIndex,
            fontSize: _hymnFontSize,
          ),
        ),
      );
    },
  );
}


  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(
        title: const Text("Only Believe - Hymns"),
        backgroundColor: isDark? darkScaffold : primaryColor,
        iconTheme: Theme.of(context).appBarTheme.iconTheme ?? const IconThemeData(color: Colors.white),
        titleTextStyle: Theme.of(context).appBarTheme.titleTextStyle ??
            const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            actions: [Padding(
              padding: const EdgeInsets.all(15.0),
              child: InkWell(
                onTap: () {
                  _searchFocusNode.unfocus();
                  FocusScope.of(context).unfocus();
                  Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => FavoriteHymnsScreen(allHymns: _allHymns, fontSize: _hymnFontSize),
  ),
);
                },
                child: Icon(Icons.favorite, color: Colors.green,)),
            ),
            ProfileAvatar(),
            ],
      ),
      body: Stack(
        children: [
           // Fixed background image with proper orientation handling
          Positioned.fill(
            child: Opacity(
              opacity: 0.05,
              child: Container(
                decoration: BoxDecoration(
                  image: DecorationImage(
                    image: const AssetImage('assets/images/wmb.jpg'),
                    fit: BoxFit.cover,
                    alignment: Alignment.center,
                    colorFilter: ColorFilter.mode(
                      Colors.black.withOpacity(0.1),
                      BlendMode.darken,
                    ),
                  ),
                ),
              ),
            ),
          ),

          FutureBuilder<List<Hymn>>(
            future: _hymnsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              } else if (snapshot.hasError) {
                return Center(child: Text("Error: ${snapshot.error}"));
              } else if (!snapshot.hasData || snapshot.data!.isEmpty) {
                return const Center(child: Text("No hymns found."));
              }

              _allHymns = snapshot.data!;
              if (_searchController.text.isEmpty && !_isSearching) {
                _titleMatches = _allHymns;
                _contentMatches = [];
              }

              return Column(
                children: [
                  _buildSearchBar(),
                  Expanded(
                    child: ListView(
                      children: [
                        if (_titleMatches.isNotEmpty) ...[
                          const Padding(
                            padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                            child: Text(
                              "Matches in Titles",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          ..._titleMatches.map(_buildHymnTile).toList(),
                        ],
                        if (_contentMatches.isNotEmpty) ...[
                          const Divider(thickness: 1),
                          const Padding(
                            padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
                            child: Text(
                              "Matches in Content",
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                          ),
                          ..._contentMatches.map(_buildHymnTile).toList(),
                        ],
                        if (_titleMatches.isEmpty && _contentMatches.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Center(child: Text("No hymns found for your search.")),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}


