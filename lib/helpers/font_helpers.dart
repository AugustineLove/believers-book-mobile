
import 'package:believers_book/constants/global_constants.dart';
import 'package:hive/hive.dart';

class FontHelpers {

  double increaseFont(double fontSize){
    return fontSize + 2;
  }

  double decreaseFont(double fontSize){
    return fontSize - 2;
  }

  Future<void> saveHymnFontSize(double fontSize) async {
    try {
      final box = Hive.box('hymnSettings');
      logger.d('Saving hymn font: $fontSize');
      await box.put('fontSize', fontSize);
    } catch (e) {
      print('Error saving hymn font size: $e');
    }
  }

  Future<void> saveAlignment(String align) async {
    try{
      final box = Hive.box('hymnSettings');
      await box.put('alignment', align);
    } catch(e){
      logger.d('Error saving hymn alignment: $e');
    }
  }

  
}