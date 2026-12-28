import 'dart:convert';

import 'package:flutter/services.dart';

import 'models.dart';

Future<Course> loadCourse([AssetBundle? bundle]) async {
  final raw = await (bundle ?? rootBundle).loadString(
    'assets/course/course.json',
  );
  return Course.fromJson(jsonDecode(raw) as Map<String, dynamic>);
}
