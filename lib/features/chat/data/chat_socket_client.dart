import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../core/network/api_config.dart';
import '../domain/models/chat_message.dart';
import '../domain/models/chat_product_type.dart';
import '../domain/models/chat_send_blocked.dart';
import 'mappers/chat_mapper.dart';

/// Thin Socket.IO wrapper for chat send + live MESSAGE events.
///
/// Signs in on connect: the access token goes in the handshake as
/// `auth.token`, and the server binds the socket to that user (it refuses
/// `REGISTER_SOCKET` / `SEND_MESSAGE` for anyone else with
/// `SOCKET_USER_MISMATCH`, and token-less sockets with
/// `SOCKET_AUTH_REQUIRED` once `SOCKET_REQUIRE_AUTH` is on). A socket keeps
/// the identity it connected with, so a new token means a new connection.
class ChatSocketClient {
  ChatSocketClient({Future<String?> Function()? readToken})
    : _readToken = readToken ?? _noToken;

  static Future<String?> _noToken() async => null;

  final Future<String?> Function() _readToken;
  io.Socket? _socket;
  String? _userId;
  String _token = '';
  bool _retriedAuth = false;
  final _incoming = StreamController<ChatMessage>.broadcast();
  final _blocked = StreamController<ChatSendBlocked>.broadcast();

  Stream<ChatMessage> get incomingMessages => _incoming.stream;

  /// Sends the server dropped (`CHAT_SEND_BLOCKED`), only on this socket.
  Stream<ChatSendBlocked> get sendBlocked => _blocked.stream;

  bool get isConnected => _socket?.connected == true;

  Future<void> connect({required String userId}) async {
    final token = await _currentToken();
    if (_socket != null &&
        _userId == userId &&
        _token == token &&
        isConnected) {
      _register(userId);
      return;
    }

    await disconnect();
    _userId = userId;
    _token = token;
    _retriedAuth = false;

    final options = io.OptionBuilder()
        .setTransports(['websocket'])
        .disableAutoConnect()
        .enableReconnection();
    if (token.isNotEmpty) options.setAuth({'token': token});
    final socket = io.io(ApiConfig.socketBaseUrl, options.build());
    _socket = socket;

    socket.onConnect((_) => _register(userId));
    socket.on('MESSAGE', _onMessage);
    socket.on('CHAT_SEND_BLOCKED', _onSendBlocked);
    socket.on('ERROR', _onError);
    socket.connect();
  }

  Future<void> disconnect() async {
    final socket = _socket;
    _socket = null;
    _userId = null;
    _token = '';
    if (socket == null) return;
    socket.off('MESSAGE');
    socket.off('CHAT_SEND_BLOCKED');
    socket.off('ERROR');
    socket.dispose();
  }

  Future<String> _currentToken() async {
    try {
      var token = (await _readToken())?.trim() ?? '';
      if (token.toLowerCase().startsWith('bearer ')) {
        token = token.substring(7).trim();
      }
      return token;
    } catch (_) {
      return '';
    }
  }

  /// `ERROR { success: false, code, message }`: the server refused
  /// `REGISTER_SOCKET`. On `SOCKET_AUTH_REQUIRED` the token was missing or
  /// expired: reconnect once if a newer token is stored by now.
  void _onError(dynamic raw) {
    final map = _decode(raw);
    final code = map?['code']?.toString() ?? '';
    debugPrint('[ChatSocket] refused: $code ${map?['message'] ?? ''}');
    if (code != 'SOCKET_AUTH_REQUIRED' || _retriedAuth) return;
    _retriedAuth = true;
    final userId = _userId;
    final stale = _token;
    if (userId == null) return;
    unawaited(() async {
      final fresh = await _currentToken();
      if (fresh.isNotEmpty && fresh != stale && _userId == userId) {
        await disconnect();
        await connect(userId: userId);
      }
    }());
  }

  Future<void> sendMessage({
    required String fromId,
    required String toId,
    required String message,
    String? productId,
    ChatProductType? productType,
    String? fileUrl,
    ChatMessageType messageType = ChatMessageType.text,
  }) async {
    final socket = _socket;
    if (socket == null || !socket.connected) {
      throw StateError('Chat socket is not connected.');
    }

    final data = <String, dynamic>{
      'fromId': fromId,
      'toId': toId,
      'message': message,
      'messageType': switch (messageType) {
        ChatMessageType.text => 'TEXT',
        ChatMessageType.image => 'IMAGE',
        ChatMessageType.pdf => 'PDF',
      },
    };
    if (productId != null && productId.isNotEmpty) {
      data['productId'] = productId;
    }
    if (productType != null) {
      data['productType'] = productType.apiValue;
    }
    if (fileUrl != null && fileUrl.isNotEmpty) {
      data['fileUrl'] = fileUrl;
    }

    socket.emit(
      'CHAT_EVENT',
      jsonEncode({'type': 'SEND_MESSAGE', 'data': data}),
    );
  }

  void _register(String userId) {
    final socket = _socket;
    if (socket == null || !socket.connected) return;
    socket.emit(
      'CHAT_EVENT',
      jsonEncode({
        'type': 'REGISTER_SOCKET',
        'data': {'userId': userId},
      }),
    );
  }

  static Map<String, dynamic>? _decode(dynamic raw) {
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) return Map<String, dynamic>.from(decoded);
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  void _onSendBlocked(dynamic raw) {
    final map = _decode(raw);
    if (map == null) return;
    final event = ChatSendBlocked.fromJson(map);
    if (event != null && !_blocked.isClosed) _blocked.add(event);
  }

  void _onMessage(dynamic raw) {
    final myUserId = _userId;
    if (myUserId == null || myUserId.isEmpty) return;

    final map = _decode(raw);
    if (map == null) return;

    // Ignore ack / error envelopes without message id.
    if (map['id'] == null) return;
    if (map['fromId'] == null || map['toId'] == null) return;

    final message = ChatMapper.messageFromJson(map, myUserId: myUserId);
    if (message.id.isEmpty) return;
    if (!_incoming.isClosed) {
      _incoming.add(message);
    }
  }

  void dispose() {
    unawaited(disconnect());
    if (!_incoming.isClosed) {
      _incoming.close();
    }
    if (!_blocked.isClosed) {
      _blocked.close();
    }
  }
}
