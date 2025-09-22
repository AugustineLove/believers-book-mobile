import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/screens/hymn_details.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/hymn.dart'; // update this path based on your project

class FavoriteHymnsScreen extends StatefulWidget {
  final List<Hymn> allHymns;
  final double fontSize;

  const FavoriteHymnsScreen({super.key, required this.allHymns, required this.fontSize});

  @override
  State<FavoriteHymnsScreen> createState() => _FavoriteHymnsScreenState();
}

class _FavoriteHymnsScreenState extends State<FavoriteHymnsScreen> {
  Set<int> _favoriteHymnNumbers = {};
  late SharedPreferences _prefs;

  @override
  void initState() {
    super.initState();
    _loadFavorites();
  }

  Future<void> _loadFavorites() async {
    _prefs = await SharedPreferences.getInstance();
    final favorites = _prefs.getStringList('favorite_hymns') ?? [];
    setState(() {
      _favoriteHymnNumbers = favorites.map(int.parse).toSet();
    });
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Theme.of(context).brightness == Brightness.dark;
    final favoriteHymns = widget.allHymns
        .where((hymn) => _favoriteHymnNumbers.contains(hymn.number))
        .toList();

    return Scaffold(
      backgroundColor: isDark? darkScaffold : Colors.white,
      appBar: AppBar(
        backgroundColor: isDark? darkScaffold : primaryColor,
        title: const Text('Favorite Hymns'),
      ),
      body: favoriteHymns.isEmpty
          ? const Center(child: Text('No favorite hymns yet.'))
          : ListView.builder(
              itemCount: favoriteHymns.length,
              itemBuilder: (context, index) {
                final hymn = favoriteHymns[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: lightPrimaryColor,
                    child: Text(hymn.number.toString(), style: const TextStyle(color: Colors.black),),
                  ),
                  title: Text(hymn.title,style: const TextStyle(fontWeight: FontWeight.w500),),
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => HymnDetailScreen(
                          hymn: hymn,
                          hymns: widget.allHymns,
                          index: widget.allHymns.indexOf(hymn),
                          fontSize: widget.fontSize,
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
