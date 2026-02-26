import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:schedule_generator/models/task.dart';

class GeminiService {
  static const String _baseUrl = "https://generativelanguage.googleapis.com/v1/models/gemini-2.5-flash:generateContent";
  final String apiKey;

  GeminiService() : apiKey = dotenv.env["GEMINI_API_KEY"] ?? "Please input your API key" {
    if (apiKey.isEmpty) {
      throw ArgumentError("API key is missing");
    }
  }

  Future<String> generateSchedule(List<Task> tasks) async {
    _validateTasks(tasks);
    final prompt = _buildPrompt(tasks);
    try {
      // akan muncul di debug console
      print("Prompt: \n$prompt");
      // add request time out message to avoid indefinite hangs if the API doesn't respond
      final response = await http
          .post(Uri.parse("$_baseUrl?key=$apiKey"), headers: {
            "Content-Type": "application/json",
          },
          body: jsonEncode({
            "contents": [
              {
                "role": "user",
                "parts": [
                  {"text": prompt}
                ]
              }
            ]
          })
          ).timeout(Duration(seconds: 20));
          return _handleResponse(response);
    } catch (e) {
      throw ArgumentError("Failed to generate schedule: $e");
    } 
  }

  String _handleResponse(http.Response responses) {
    final data = jsonDecode(responses.body);
    if (responses.statusCode == 401) {
      throw ArgumentError("Invalid API Key or Unauthorized Access");
      // 429 = kebanyakan request/generate
    } else if (responses.statusCode == 429)  {
      throw ArgumentError("Rate limit exceeded");
    } else if (responses.statusCode == 500) {
      throw ArgumentError("Internal server error");
    } else if (responses.statusCode == 503) {
      throw ArgumentError("Service unavailable");
    } else if (responses.statusCode == 200) {
      // template respon yang dikasih AI
      return data["candidates"][0]["content"]["parts"][0]["text"];
    } else {
      throw ArgumentError("Unknown Error");
    }
  }

  String _buildPrompt(List<Task> tasks) {
    final tasksList = tasks.map((task) => "${task.name} (Priority: ${task.priority}, Duration: ${task.duration} minute, Deadline: ${task.deadline})").join("\n");
    return "Buatkan jadwal harian yang optimal berdasarkan task berikut:\n$tasksList";
  }

  void _validateTasks(List<Task> tasks) {
    if (tasks.isEmpty) throw ArgumentError("Tasks cannot be empty. Please insert your prompt.");
  }
}