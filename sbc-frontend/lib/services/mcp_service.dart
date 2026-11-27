import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class McpService {
  static String get baseUrl {
    if (kIsWeb) {
      return 'http://localhost:8080';
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8080';
    }

    return 'http://localhost:8080';
  }

  String? _sessionId;

  Future<void> initialize() async {
    final response = await http.post(
      Uri.parse('$baseUrl/mcp'),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json, text/event-stream',
      },
      body: jsonEncode({
        'jsonrpc': '2.0',
        'id': 1,
        'method': 'initialize',
        'params': {
          'protocolVersion': '2025-06-18',
          'capabilities': {},
          'clientInfo': {
            'name': 'sahyadri-bconnect',
            'version': '1.0.0',
          },
        },
      }),
    );

    _checkResponse(response, 'initialize');

    _sessionId = response.headers['mcp-session-id'];

    if (_sessionId == null || _sessionId!.isEmpty) {
      throw Exception('MCP session ID was not returned');
    }

    await _sendInitializedNotification();
  }

  Future<void> _sendInitializedNotification() async {
    final response = await http.post(
      Uri.parse('$baseUrl/mcp'),
      headers: _headers(),
      body: jsonEncode({
        'jsonrpc': '2.0',
        'method': 'notifications/initialized',
      }),
    );

    _checkResponse(response, 'notifications/initialized');
  }

  Future<List<Map<String, dynamic>>> listTools() async {
    final response = await http.post(
      Uri.parse('$baseUrl/mcp'),
      headers: _headers(),
      body: jsonEncode({
        'jsonrpc': '2.0',
        'id': 2,
        'method': 'tools/list',
        'params': {},
      }),
    );

    _checkResponse(response, 'tools/list');

    final data = _parseResponse(response);

    final tools = data['result']?['tools'];

    if (tools is! List) {
      return [];
    }

    return tools
        .map(
          (tool) => Map<String, dynamic>.from(tool as Map),
        )
        .toList();
  }

  // Generic MCP tool execution
  Future<dynamic> callTool(
    String toolName,
    Map<String, dynamic> arguments,
  ) async {
    final response = await http.post(
      Uri.parse('$baseUrl/mcp'),
      headers: _headers(),
      body: jsonEncode({
        'jsonrpc': '2.0',
        'id': DateTime.now().millisecondsSinceEpoch,
        'method': 'tools/call',
        'params': {
          'name': toolName,
          'arguments': arguments,
        },
      }),
    );

    _checkResponse(response, 'tools/call');

    final data = _parseResponse(response);

    final result = data['result'];

    if (result == null) {
      throw Exception('MCP response did not contain result');
    }

    if (result['isError'] == true) {
      throw Exception('MCP tool returned an error');
    }

    final content = result['content'];

    if (content is! List || content.isEmpty) {
      throw Exception('MCP tool returned no content');
    }

    final firstContent = content.first;

    if (firstContent is! Map) {
      throw Exception('Invalid MCP content');
    }

    final text = firstContent['text'];

    if (text is! String) {
      throw Exception('MCP tool returned invalid text');
    }

    return jsonDecode(text);
  }

  // Convenience method for get_business
  Future<Map<String, dynamic>> getBusiness(String id) async {
    final result = await callTool(
      'get_business',
      {
        'id': id,
      },
    );

    return Map<String, dynamic>.from(result as Map);
  }

  Future<List<dynamic>> getBusinessesByCategory(
  String category,
    ) async {
      final result = await callTool(
        'get_businesses_by_category',
        {
          'category': category,
        },
      );

      if (result is List) {
        return result;
      }

      if (result is Map &&
          result['businesses'] is List) {
        return result['businesses'] as List;
      }

      if (result is Map &&
          result['results'] is List) {
        return result['results'] as List;
      }

      return [];
    }
        
  Future<List<dynamic>> getBusinessesByCity(
    String city,
  ) async {
    final result = await callTool(
      'get_businesses_by_city',
      {
        'city': city,
      },
    );

    if (result is List) {
      return result;
    }

    if (result is Map &&
        result['businesses'] is List) {
      return result['businesses'] as List;
    }

    if (result is Map &&
        result['results'] is List) {
      return result['results'] as List;
    }

    return [];
  }


  Map<String, String> _headers() {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json, text/event-stream',
    };

    if (_sessionId != null) {
      headers['Mcp-Session-Id'] = _sessionId!;
    }

    return headers;
  }

  void _checkResponse(
    http.Response response,
    String operation,
  ) {
    if (response.statusCode < 200 ||
        response.statusCode >= 300) {
      throw Exception(
        'MCP $operation failed: '
        '${response.statusCode} ${response.body}',
      );
    }
  }

  Map<String, dynamic> _parseResponse(
    http.Response response,
  ) {
    if (response.body.isEmpty) {
      return {};
    }

    final contentType =
        response.headers['content-type'] ?? '';

    if (contentType.contains('text/event-stream')) {
      return _parseSse(response.body);
    }

    return Map<String, dynamic>.from(
      jsonDecode(response.body) as Map,
    );
  }

  Map<String, dynamic> _parseSse(String body) {
    for (final line in body.split('\n')) {
      if (line.startsWith('data:')) {
        final data = line.substring(5).trim();

        if (data.isNotEmpty) {
          return Map<String, dynamic>.from(
            jsonDecode(data) as Map,
          );
        }
      }
    }

    throw Exception('No MCP data received');
  }
}