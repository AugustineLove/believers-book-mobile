// Future<void> saveImageToGallery(String imageUrl) async {
//   // Request permission
//   if (await Permission.photos.request().isDenied &&
//       await Permission.storage.request().isDenied) {
//     Fluttertoast.showToast(msg: 'Permission denied');
//     return;
//   }

//   try {
//     final response = await http.get(Uri.parse(imageUrl));
//     final Uint8List bytes = response.bodyBytes;

//     final result = await ImageGallerySaver.saveImage(bytes, quality: 100);
//     if (result['isSuccess'] == true) {
//       Fluttertoast.showToast(msg: 'Image saved to Gallery');
//     } else {
//       Fluttertoast.showToast(msg: 'Failed to save image');
//     }
//   } catch (e) {
//     Fluttertoast.showToast(msg: 'Error: $e');
//   }
// }