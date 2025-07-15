

import 'dart:ui';

import 'package:flutter/material.dart';

Color groupBookByColors(int index){
  if (index < 5) {
    return const Color.fromARGB(255, 139, 11, 2); // Moses
  } else if (index >= 5 && index < 15) {
    return const Color.fromARGB(255, 182, 136, 0); // Joshua
  } else if (index >= 15 && index < 25) {
    return const Color.fromARGB(255, 0, 23, 99); // David
  } else if (index >= 25 && index < 35) {
    return const Color.fromARGB(255, 0, 128, 4); // Major Prophets
  } else if (index >=35 && index < 39){
    return const Color.fromARGB(255, 129, 0, 112);
  } else if (index >=39 && index < 44){
    return const Color.fromARGB(255, 139, 11, 2);
    }else if (index >=44 && index < 54){
      return const Color.fromARGB(255, 182, 136, 0);
    }
    else if (index >=54 && index <7){
      return const Color.fromARGB(255, 0, 23, 99);
    }

  else {
    return const Color.fromARGB(255, 0, 128, 4); // Minor Prophets and New Testament
  }
}