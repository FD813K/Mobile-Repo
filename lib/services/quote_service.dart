import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class MotivationalQuote {
  final String text;
  final String author;

  const MotivationalQuote({required this.text, required this.author});
}

class QuoteService {
  QuoteService({http.Client? client}) : _client = client ?? http.Client();

  static final Uri _endpoint = Uri.parse('https://dummyjson.com/quotes/random');
  final http.Client _client;

  void close() => _client.close();

  Future<MotivationalQuote> fetchRandomQuote() async {
    final response =
        await _client.get(_endpoint).timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) {
      throw QuoteApiException('The quote service returned an error.');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('The quote response was not an object.');
    }
    final text = decoded['quote'];
    final author = decoded['author'];
    if (text is! String ||
        text.isEmpty ||
        author is! String ||
        author.isEmpty) {
      throw const FormatException('The quote response was incomplete.');
    }

    return MotivationalQuote(text: text, author: author);
  }
}

class QuoteApiException implements Exception {
  final String message;

  const QuoteApiException(this.message);

  @override
  String toString() => message;
}
