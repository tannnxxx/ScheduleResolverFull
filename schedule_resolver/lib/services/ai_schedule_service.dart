import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/task_model.dart';
import '../models/schedule_analysis.dart';

class AiScheduleService extends ChangeNotifier {
  ScheduleAnalysis? _currentAnalysis;
  bool _isLoading = false;
  String? _errorMessage;

  final String _apiKey = 'AIzaSyBuuVJ5Kd8qFukN-MPKialRmRf-7pzqIBM';

  ScheduleAnalysis? get currentAnalysis => _currentAnalysis;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> analyzeSchedule(List<TaskModel> tasks) async {
    if (_apiKey.isEmpty || tasks.isEmpty) return;
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final model = GenerativeModel(model: 'gemini-2.5-flash', apiKey: _apiKey);
      final tasksJson = jsonEncode(tasks.map((t) => t.toJson()).toList());

      final prompt = """
      You are an expert student scheduling assistant. Tasks: $tasksJson
      Analyze for overlaps and suggest a balanced schedule using these headers:
      ### Detected Conflicts
      ### Ranked Tasks
      ### Recommended Schedule
      ### Explanation
      """;

      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      if (response.text != null) {
        _currentAnalysis = _parseResponse(response.text!);
      }
    } catch (e) {
      _errorMessage = 'Server is busy. Please try again in 1 minute.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  ScheduleAnalysis _parseResponse(String fullText) {
    final sections = fullText.split('###');
    String conflicts = "", ranked = "", recommended = "", explanation = "";

    for (var section in sections) {
      if (section.contains('Detected Conflicts')) conflicts = section.replaceAll('Detected Conflicts', '').trim();
      else if (section.contains('Ranked Tasks')) ranked = section.replaceAll('Ranked Tasks', '').trim();
      else if (section.contains('Recommended Schedule')) recommended = section.replaceAll('Recommended Schedule', '').trim();
      else if (section.contains('Explanation')) explanation = section.replaceAll('Explanation', '').trim();
    }

    return ScheduleAnalysis(
      conflicts: conflicts.isEmpty ? "No conflicts." : conflicts,
      rankedTasks: ranked,
      recommendedSchedule: recommended,
      explanation: explanation,
    );
  }
}