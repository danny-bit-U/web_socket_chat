import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_socket/models/chat_message.dart';
import 'package:flutter_socket/models/user_model.dart';
import 'package:flutter_socket/services/auth_service.dart';
import 'package:web_socket_channel/io.dart';
import 'package:web_socket_channel/web_socket_channel.dart';

class ChatScreen extends StatefulWidget {
  final String username;
  final String? password;
  final String serverUrl;
  final bool isLoginMode;
  final bool useTokenAuth;

  const ChatScreen({
    super.key,
    required this.username,
    required this.serverUrl,
    this.password,
    this.isLoginMode = true,
    this.useTokenAuth = false,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  late WebSocketChannel _channel =
      IOWebSocketChannel.connect('ws://10.0.2.2:8080');
  final TextEditingController _messageController = TextEditingController();
  final List<ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();
  final AuthService _authService = AuthService();

  bool _isConnected = false;
  bool _isAuth = false;
  bool _reconnected = false;
  String? _authToken;
  User? _currentUser;
  List<User> _onlineUsers = [];
  String? _selectedPrivateUser;

  @override
  void initState() {
    super.initState();
    _connectAndAuth();
  }

  Future<void> _connectAndAuth() async {
    try {
      _channel = IOWebSocketChannel.connect(widget.serverUrl);

      _channel.stream.listen(
          (message) {
            _handleMessage(message);
          },
          onDone: _handleDisconnect,
          onError: (error) {
            _handleError(error);
          });

      setState(() {
        _isConnected = true;
      });

      if (widget.useTokenAuth) {
        final token = await _authService.getToken();
        if (token != null) {
          _sendAuthWithToken(token);
        } else {
          _sendAuthWithCredentials();
        }
      } else {
        _sendAuthWithCredentials();
      }
    } catch (e) {
      _handleError(e);
    }
  }

  void _sendAuthWithCredentials() {
    final authMessage = {
      'type': 'auth',
      'username': widget.username,
      'password': widget.password
    };
    _channel.sink.add(jsonEncode(authMessage));
  }

  void _sendAuthWithToken(String token) {
    final authMessage = {
      'type': 'auth',
      'token': token,
    };

    _channel.sink.add(jsonEncode(authMessage));
  }

  void _handleMessage(String message) {
    try {
      final data = jsonDecode(message);

      switch (data['type']) {
        case 'auth_success':
          _handleAuthSuccess(data);
          break;
        case 'auth_error':
          _handleAuthError(data);
          break;
        case 'auth_timeout':
          _handleAuthTimeout();
          break;
        case 'users_list':
          _updateOnlineUsers(data);
          break;
        case 'private_message':
        case 'private_message_sent':
        case 'chat':
        case 'system':
          setState(() {
            _messages.add(ChatMessage.fromJson(data));
            _scrollToBottom();
          });
          break;

        default:
          print('Error parcing:');
      }
    } catch (e) {
      print('Error parcing: $e');
    }
  }

  void _handleAuthSuccess(Map<String, dynamic> data) {
    setState(() {
      _isAuth = true;
      _authToken = data['token'];
      _currentUser = User.fromJson(data['user']);
    });

    if (_authToken != null) {
      _authService.saveAuthData(_authToken!, _currentUser!);
    }

    _messages.add(ChatMessage(
        type: 'system',
        text: 'You success meet chat ${_currentUser?.username}',
        timestamp: DateTime.now()));
  }

  void _handleAuthError(Map<String, dynamic> data) {
    _messages.add(
      ChatMessage(
        type: 'system',
        text: 'Error Authenticated',
        timestamp: DateTime.now(),
      ),
    );
    Future.delayed(Duration(seconds: 2), () {
      Navigator.pop(context);
    });
  }

  void _handleAuthTimeout() {
    _messages.add(ChatMessage(
        type: 'system', text: 'Time Auth', timestamp: DateTime.now()));
    Future.delayed(Duration(seconds: 2), () {
      Navigator.pop(context);
    });
  }

  void _updateOnlineUsers(Map<String, dynamic> data) {
    final users =
        (data['user'] as List).map((user) => User.fromJson(user)).toList();

    setState(() {
      _onlineUsers = users;
    });

    if (mounted) {
      final title = ' Chat (${_onlineUsers.length} online)';
    }
  }

  void _handleDisconnect() {
    setState(() {
      _isConnected = false;
      _isAuth = false;
    });

    if (!_reconnected) {
      setState(() {
        _reconnected = true;
        _messages.add(ChatMessage(
          type: 'system',
          text: 'Error conected. Reconnect',
          timestamp: DateTime.now(),
        ));
      });
    }
  }

  void _handleError(error) {
    setState(() {
      _isConnected = false;
    });
    _messages.add(ChatMessage(
      type: 'system',
      text: 'Error conected: $error',
      timestamp: DateTime.now(),
    ));
  }

  void _sendMessage() {
    if (_messageController.text.trim().isEmpty) return;

    if (_selectedPrivateUser != null) {
      final privateMessage = {
        'type': 'private_message',
        'to': _selectedPrivateUser,
        'text': _messageController.text
      };
      _channel.sink.add(jsonEncode(privateMessage));
    } else {
      final chatMessage = {'type': 'chat', 'text': _messageController.text};
      _channel.sink.add(jsonEncode(chatMessage));
    }

    _messageController.clear();
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _logout() async {
    _channel.sink.add(jsonEncode({'type': 'logout'}));
    await _authService.logout();
    if (mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          children: [
            const Text('Chat'),
            if (_isAuth)
              Text('${_currentUser?.username} ($_onlineUsers.length) online',
                  style: const TextStyle(fontSize: 12)),
            const SizedBox(
              width: 10,
            ),
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _isConnected ? Colors.green : Colors.red),
            ),
            const SizedBox(
              width: 5,
            ),
            Text(
              _isConnected ? 'Connected' : 'Disconnected',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
        actions: [
          if (_isAuth)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'all') {
                  setState(() {
                    _selectedPrivateUser = null;
                  });
                } else {
                  setState(() {
                    _selectedPrivateUser = value;
                  });
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'all',
                  child: Text('All (Public)'),
                ),
                const PopupMenuDivider(),
                ..._onlineUsers
                    .where((user) => user.username != _currentUser?.username)
                    .map(
                      (user) => PopupMenuItem(
                        value: user.username,
                        child: Row(
                          children: [
                            const Icon(
                              Icons.person,
                              size: 16,
                            ),
                            const SizedBox(
                              width: 8,
                            ),
                            Text(user.username),
                          ],
                        ),
                      ),
                    ),
              ],
              child: Icon(
                  _selectedPrivateUser == null ? Icons.public : Icons.lock),
            ),
          IconButton(
            onPressed: _logout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_selectedPrivateUser != null)
            Container(
              child: Row(
                children: [
                  const Icon(Icons.lock, size: 16),
                  const SizedBox(
                    width: 8,
                  ),
                  Expanded(
                    child: Text(
                      'Private chat with $_selectedPrivateUser',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  IconButton(
                    onPressed: () =>
                        setState(() => _selectedPrivateUser = null),
                    icon: const Icon(
                      Icons.close,
                      size: 16,
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];
                  final isPrivate = message.isPrivate;
                  final isOwnMessage = !message.isSystem &&
                      message.username == _currentUser?.username;

                  if (message.isSystem) {
                    return _buildSystemMessage(message);
                  }
                  return _buildChatMessage(message, isOwnMessage, isPrivate);
                }),
          ),
          if (_isAuth) _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildSystemMessage(ChatMessage message) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        message.text,
        style: const TextStyle(fontSize: 12, fontStyle: FontStyle.italic),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildChatMessage(
      ChatMessage message, bool isOwnMessage, bool isPrivate) {
    return Align(
      alignment: isOwnMessage ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints:
            BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.7),
        decoration: BoxDecoration(
          color: isPrivate
              ? (isOwnMessage ? Colors.purple[100] : Colors.purple[200])
              : (isOwnMessage ? Colors.blue[100] : Colors.grey[200]),
          borderRadius: BorderRadius.circular(12),
          border: isPrivate ? Border.all(color: Colors.purple, width: 1) : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!isOwnMessage)
                  Text(
                    message.username,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                if (isPrivate) ...[
                  const SizedBox(
                    width: 8,
                  ),
                  Icon(
                    Icons.lock,
                    size: 12,
                    color: isOwnMessage ? Colors.purple : Colors.purple[400],
                  ),
                  Text(
                    isOwnMessage ? '(private)' : '(private for you)',
                    style: TextStyle(
                        fontSize: 10,
                        color:
                            isOwnMessage ? Colors.purple : Colors.purple[400]),
                  )
                ]
              ],
            ),
            const SizedBox(
              height: 4,
            ),
            Text(message.text),
            const SizedBox(
              height: 4,
            ),
            Text(
              _formatTime(message.timestamp),
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            )
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Theme.of(context).cardColor, boxShadow: [
        BoxShadow(
          color: Colors.grey.withOpacity(0.1),
          spreadRadius: 1,
          blurRadius: 10,
        ),
      ]),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: InputDecoration(
                hintText:
                    _selectedPrivateUser == null ? 'Send Message' : 'Connected',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(25),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              onSubmitted: (_) => _sendMessage(),
              enabled: _isConnected,
            ),
          ),
          const SizedBox(
            width: 8,
          ),
          CircleAvatar(
            backgroundColor: _isConnected ? Colors.blue : Colors.grey,
            child: IconButton(
              onPressed: _sendMessage,
              icon: Icon(_selectedPrivateUser == null ? Icons.send : Icons.lock,
                  color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime time) {
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }

  @override
  void dispose() {
    _channel.sink.close();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
}
