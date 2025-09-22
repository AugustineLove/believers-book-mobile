import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/db/sermon_search.dart';
import 'package:flutter/material.dart';
import 'sermon_details_page.dart';

class SermonHomePage extends StatefulWidget {
  @override
  _SermonHomePageState createState() => _SermonHomePageState();
}

class _SermonHomePageState extends State<SermonHomePage> with AutomaticKeepAliveClientMixin{
  List<Map<String, dynamic>> sermons = [];
  String searchQuery = '';
  String sortBy = 'year';
  String searchField = 'full';
  String searchType = 'all';
  int? titleYear;
  int? textYear;

  bool showYearFilters = false;
  bool get wantKeepAlive => true;

  final TextEditingController searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    searchController.text = searchQuery; // restore text
    loadSermons();
  }

  Future<void> loadSermons() async {
    if (searchQuery.isEmpty) {
      sermons = await getAllSermons(sortBy: sortBy);
    } else {
      sermons = await searchSermons(
        searchQuery,
        sortBy: sortBy,
        searchField: searchField,
        searchType: searchType,
        titleYear: titleYear,
        textYear: textYear,
      );
    }
    setState(() {});
    logger.d( 'Sermons loaded: ${sermons.length} results for query "$searchQuery": $sermons');
  }

  Widget yearDropdown({
    required String label,
    required int? selectedYear,
    required Function(int?) onChanged,
  }) {
    return DropdownButton<int>(
      value: selectedYear,
      hint: Text(label),
      items: [
        const DropdownMenuItem(value: null, child: Text('All Years')),
        ...List.generate(
          19,
          (i) {
            int year = 1947 + i;
            return DropdownMenuItem(value: year, child: Text('$year'));
          },
        ),
      ],
      onChanged: onChanged,
    );
  }

  Widget _buildHighlightedText(String text, String query, {TextStyle? normalStyle, TextStyle? highlightStyle}) {
  if (query.isEmpty) {
    return Text(text, style: normalStyle, maxLines: 3, overflow: TextOverflow.ellipsis);
  }

  final lowerText = text.toLowerCase();
  final lowerQuery = query.toLowerCase();

  List<TextSpan> spans = [];
  int start = 0;

  while (true) {
    final index = lowerText.indexOf(lowerQuery, start);
    if (index < 0) {
      spans.add(TextSpan(text: text.substring(start), style: normalStyle));
      break;
    }

    if (index > start) {
      spans.add(TextSpan(text: text.substring(start, index), style: normalStyle));
    }

    spans.add(TextSpan(text: text.substring(index, index + query.length), style: highlightStyle));
    start = index + query.length;
  }

  return RichText(
    text: TextSpan(children: spans),
    maxLines: 3,
    overflow: TextOverflow.ellipsis,
  );
}


  @override
  Widget build(BuildContext context) {
     super.build(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Sermons'), automaticallyImplyLeading: false,
      actions: [
        IconButton(onPressed: (){
          Navigator.of(context).pop();
        }, icon: Icon(Icons.cancel_outlined))
      ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: searchController,
              decoration: InputDecoration(
                hintText: 'Search sermons...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          searchController.clear();
                          searchQuery = '';
                          loadSermons();
                        },
                      )
                    : null,
                filled: true,
                fillColor: isDark? darkPrimary : Colors.grey[200],
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                  borderSide: BorderSide.none,
                ),
              ),
              onChanged: (value) {
                searchQuery = value.trim();
                loadSermons();
              },
            ),
          ),

          // Sort & Search Type as Chips
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8.0),
            child: Wrap(
              spacing: 6,
              children: [
                ChoiceChip(
                  label: const Text('Sort: Year'),
                  selected: sortBy == 'year',
                  onSelected: (_) {
                    setState(() => sortBy = 'year');
                    loadSermons();
                  },
                ),
                ChoiceChip(
                  label: const Text('Sort: Location'),
                  selected: sortBy == 'location',
                  onSelected: (_) {
                    setState(() => sortBy = 'location');
                    loadSermons();
                  },
                ),
                ChoiceChip(
                  label: const Text('Search in: Sermon'),
                  selected: searchField == 'full',
                  onSelected: (_) {
                    setState(() => searchField = 'full');
                    loadSermons();
                  },
                ),
                ChoiceChip(
                  label: const Text('Search in: Title'),
                  selected: searchField == 'title',
                  onSelected: (_) {
                    setState(() => searchField = 'title');
                    loadSermons();
                  },
                ),
                ChoiceChip(
                  label: const Text('All Words'),
                  selected: searchType == 'all',
                  onSelected: (_) {
                    setState(() => searchType = 'all');
                    loadSermons();
                  },
                ),
                ChoiceChip(
                  label: const Text('Exact Phrase'),
                  selected: searchType == 'exact',
                  onSelected: (_) {
                    setState(() => searchType = 'exact');
                    loadSermons();
                  },
                ),
              ],
            ),
          ),

          // Toggle Year Filters
          TextButton.icon(
            onPressed: () => setState(() => showYearFilters = !showYearFilters),
            icon: Icon(showYearFilters ? Icons.expand_less : Icons.expand_more),
            label: const Text('Year Filters'),
          ),

          if (showYearFilters)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  yearDropdown(
                    label: 'Title Year',
                    selectedYear: titleYear,
                    onChanged: (val) {
                      titleYear = val;
                      loadSermons();
                    },
                  ),
                
                ],
              ),
            ),

          const Divider(),

          // Sermon List
          Expanded(
            child: sermons.isEmpty
                ? const Center(child: Text('No sermons found'))
                : ListView.builder(
  itemCount: sermons.length,
  itemBuilder: (context, index) {
    final sermon = sermons[index];
    final paragraphIndex = sermon['paragraphIndex'] ?? 0; // default to first paragraph
    final snippet = sermon['snippet'] ?? '';

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: isDark ? Colors.white : Colors.grey,
            width: 0.3,
          ),
        ),
      ),
      child: ListTile(
        title: Text(
          "${sermon['year']} • ${sermon['title']}",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${sermon['location']}',
              style: TextStyle(color: isDark ? Colors.white : Colors.grey[600]),
            ),
            const SizedBox(height: 4),
            _buildHighlightedText(
            snippet,
            searchQuery,
            normalStyle: TextStyle(color: isDark ? Colors.white : Colors.grey[700], fontSize: 13),
            highlightStyle: const TextStyle(color: Colors.black, backgroundColor: Colors.yellow),
          ),

          ],
        ),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SermonDetailPage(
                sermonId: sermon['rowid'],
                initialParagraphIndex: paragraphIndex,
                searchedQuery: searchQuery.isNotEmpty ? searchQuery : null,
              ),
            ),
          );
        },
      ),
    );
  },
)

          ),
        ],
      ),
    );
  }
}
