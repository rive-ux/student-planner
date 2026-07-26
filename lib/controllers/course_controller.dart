import 'package:flutter/material.dart';

import '../models/course.dart';
import '../services/course_service.dart';

class CourseController extends ChangeNotifier {
  CourseController([CourseService? service])
      : _service = service ?? CourseService();

  final CourseService _service;

  List<Course> _courses = [];
  bool isLoading = false;
  String? errorMessage;

  List<Course> get courses => List.unmodifiable(_courses);
  List<String> get courseNames =>
      _courses.map((c) => c.name).toList(growable: false);

  Future<void> load() async {
    isLoading = true;
    errorMessage = null;
    notifyListeners();

    try {
      _courses = await _service.load();
    } catch (e) {
      errorMessage = e.toString();
      _courses = [];
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> add(String name) async {
    final course = await _service.add(name);
    _courses = [..._courses, course];
    notifyListeners();
  }

  Future<void> replaceAll(List<String> names) async {
    isLoading = true;
    notifyListeners();
    try {
      _courses = await _service.replaceAll(names);
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  Future<void> update(int id, String name) async {
    final updated = await _service.update(id, name);
    final index = _courses.indexWhere((c) => c.id == id);
    if (index != -1) {
      _courses = [..._courses]..[index] = updated;
      notifyListeners();
    }
  }

  Future<void> delete(int id) async {
    await _service.delete(id);
    _courses = _courses.where((c) => c.id != id).toList();
    notifyListeners();
  }

  Future<void> clearLocal() async {
    _courses = [];
    notifyListeners();
  }
}
