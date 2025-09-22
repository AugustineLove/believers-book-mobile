import 'package:believers_book/constants/colors.dart';
import 'package:believers_book/constants/global_constants.dart';
import 'package:believers_book/constants/main_scaffold.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

class MediaScreen extends StatefulWidget {
  const MediaScreen({super.key});

  @override
  State<MediaScreen> createState() => _MediaScreenState();
}

class _MediaScreenState extends State<MediaScreen> {
  int _selectedTab = 0;
  List<String> _youtubeLinks = [];
  List<String> _imageUrls = [];
  bool _isLoadingVideos = false;
  bool _isLoadingImages = false;

  // Firebase instances
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  @override
  void initState() {
    super.initState();
    _fetchYouTubeLinks();
  }

  // Fetch YouTube links from Firestore
  Future<void> _fetchYouTubeLinks() async {
    setState(() => _isLoadingVideos = true);
    try {
      final QuerySnapshot snapshot = await _firestore
          .collection('youtubeLinks') // Assuming you have a timestamp
          .get();

          logger.d(snapshot.docs.map((doc) => doc.data()).toList());

      final List<String> links = [];
      for (var doc in snapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        // Assuming the field name is 'url' or 'link'
        final String? url = data['url'] ?? data['link'];
        if (url != null && url.isNotEmpty) {
          links.add(url);
        }
      }
      
      setState(() {
        _youtubeLinks = links;
        _isLoadingVideos = false;
      });
    } catch (e) {
      setState(() => _isLoadingVideos = false);
      print('Error fetching YouTube links: $e');
    }
  }

  // Fetch images from Firebase Storage (lazy loading)
  Future<void> _fetchImages() async {
    if (_imageUrls.isNotEmpty) return; // Already loaded
    
    setState(() => _isLoadingImages = true);
    try {
      final ListResult result = await _storage.ref("themessage").listAll();
      final urls = await Future.wait(
        result.items.map((ref) => ref.getDownloadURL())
      );
      
      setState(() {
        _imageUrls = urls;
        _isLoadingImages = false;
      });
    } catch (e) {
      setState(() => _isLoadingImages = false);
      print('Error fetching images: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenHeight = MediaQuery.of(context).size.height;

    return Scaffold(
      backgroundColor: isDark ? darkScaffold : Colors.white,
      body: Stack(
        children: [
          // Main content
          Positioned.fill(
            child: _selectedTab == 0 ? _buildVideosTab() : _buildImagesTab(),
          ),
          
          // Custom floating tabs
          Positioned(
            bottom: screenHeight * 0.03,
            right: 16,
            child: _buildCustomTabs(isDark),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomTabs(bool isDark) {
    return Container(
      decoration: BoxDecoration(
        color: (isDark ? Colors.black : Colors.white).withOpacity(0.9),
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTabButton(
            icon: Icons.video_library,
            label: 'Videos',
            isSelected: _selectedTab == 0,
            onTap: () => setState(() => _selectedTab = 0),
            isDark: isDark,
          ),
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: 8),
            color: Colors.grey.withOpacity(0.3),
          ),
          _buildTabButton(
            icon: Icons.photo_library,
            label: 'Images',
            isSelected: _selectedTab == 1,
            onTap: () {
              setState(() => _selectedTab = 1);
              if (_imageUrls.isEmpty) _fetchImages();
            },
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  Widget _buildTabButton({
    required IconData icon,
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    final color = isSelected 
        ? (isDark ? Colors.white : primaryColor)
        : Colors.grey;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: color,
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildVideosTab() {
    if (_isLoadingVideos) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_youtubeLinks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.video_library_outlined, 
                 size: 64, 
                 color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No videos available',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _fetchYouTubeLinks,
              child: const Text('Refresh'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchYouTubeLinks,
      child: ListView.builder(
        itemCount: _youtubeLinks.length,
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        itemBuilder: (context, index) => _buildVideoCard(index),
      ),
    );
  }

  Widget _buildVideoCard(int index) {
    final videoId = YoutubePlayer.convertUrlToId(_youtubeLinks[index]);
    if (videoId == null) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: OptimizedYouTubePlayer(
          videoId: videoId,
          index: index,
        ),
      ),
    );
  }

  Widget _buildImagesTab() {
    if (_isLoadingImages) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_imageUrls.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_library_outlined, 
                 size: 64, 
                 color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text(
              'No images available',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: _fetchImages,
              child: const Text('Load Images'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async => _fetchImages(),
      child: GridView.builder(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 1.0,
        ),
        itemCount: _imageUrls.length,
        itemBuilder: (context, index) => _buildImageCard(index),
      ),
    );
  }

  Widget _buildImageCard(int index) {
    return GestureDetector(
      onTap: () => _showImageDialog(_imageUrls[index]),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: CachedNetworkImage(
            imageUrl: _imageUrls[index],
            fit: BoxFit.cover,
            placeholder: (context, url) => Container(
              color: const Color.fromARGB(255, 124, 124, 124),
              child: const Center(
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
            errorWidget: (context, url, error) => Container(
              color: const Color.fromARGB(255, 124, 124, 124),
              child: const Icon(Icons.error, color: Colors.grey),
            ),
          ),
        ),
      ),
    );
  }

  void _showImageDialog(String imageUrl) {
  showDialog(
    context: context,
    builder: (context) => Dialog(
      backgroundColor: Colors.black,
      insetPadding: EdgeInsets.zero, // remove outer spacing
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.zero, // remove rounded corners
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Center(
              child: InteractiveViewer(
                child: CachedNetworkImage(
                  imageUrl: imageUrl,
                  fit: BoxFit.contain,
                  placeholder: (context, url) =>
                      const Center(child: CircularProgressIndicator()),
                  errorWidget: (context, url, error) =>
                      const Icon(Icons.error, color: Colors.white),
                ),
              ),
            ),
          ),
          Positioned(
            top: 40,
            right: 20,
            child: GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.5),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
}

// Optimized YouTube Player Widget
class OptimizedYouTubePlayer extends StatefulWidget {
  final String videoId;
  final int index;

  const OptimizedYouTubePlayer({
    super.key,
    required this.videoId,
    required this.index,
  });

  @override
  State<OptimizedYouTubePlayer> createState() => _OptimizedYouTubePlayerState();
}

class _OptimizedYouTubePlayerState extends State<OptimizedYouTubePlayer>
    with AutomaticKeepAliveClientMixin {
  late YoutubePlayerController _controller;
  bool _isPlayerReady = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController(
      initialVideoId: widget.videoId,
      flags: const YoutubePlayerFlags(
        autoPlay: false,
        mute: false,
        disableDragSeek: false,
        loop: false,
        isLive: false,
        forceHD: false,
        enableCaption: true,
      ),
    );
    
    _controller.addListener(_listener);
  }

  void _listener() {
    if (_controller.value.isReady && !_isPlayerReady) {
      setState(() => _isPlayerReady = true);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_listener);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    
    return Container(
      decoration: BoxDecoration(
        color: Colors.black,
        borderRadius: BorderRadius.circular(16),
      ),
      child: YoutubePlayerBuilder(
        player: YoutubePlayer(
          controller: _controller,
          showVideoProgressIndicator: true,
          progressIndicatorColor: primaryColor,
          topActions: <Widget>[
            const SizedBox(width: 8.0),
            Expanded(
              child: Text(
                _controller.metadata.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18.0,
                ),
                overflow: TextOverflow.ellipsis,
                maxLines: 1,
              ),
            ),
          ],
        ),
        builder: (context, player) {
          return Column(
            children: [
              player,
              // You can add additional UI elements here if needed
            ],
          );
        },
      ),
    );
  }
}