import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:socket_io_client/socket_io_client.dart' as IO;
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/player.dart';
import 'auth/auth_service.dart';

class SocketService extends ChangeNotifier {
  IO.Socket? _socket;
  final AuthService _authService = AuthService();
  
  bool _isConnected = false;
  String? _currentUserId;
  final Set<String> _onlineFriendIds = {};

  bool get isConnected => _isConnected;
  String? get currentUserId => _currentUserId;
  Set<String> get onlineFriendIds => _onlineFriendIds;

  IO.Socket? get socket => _socket;

  // Real-time optimistic callbacks to FriendsProvider
  void Function(Player sender)? onIncomingFriendRequest;
  void Function(Player newFriend)? onFriendRequestAcceptedPayload;
  void Function(String buddyId)? onBuddyRemovedPayload;
  VoidCallback? onFriendsListChanged;

  // Real-time game invite callbacks
  void Function(Map<String, dynamic> inviteData)? onGameInviteReceived;
  void Function(String reason)? onGameInviteDeclined;
  VoidCallback? onGameInviteCancelled;
  void Function(Map<String, dynamic> gameData)? onStartGameReceived;
  void Function(Map<String, dynamic> matchResultData)? onMatchResultReceived;

  void updateUserId(String? userId) {
    if (userId == null) {
      disconnect();
    } else {
      if (_currentUserId == userId && _socket != null && _socket!.connected) {
        return; // already connected for this user
      }
      connectAndRegister(userId);
    }
  }

  Future<bool> ensureConnected(
    String userId, {
    Duration timeout = const Duration(seconds: 8),
  }) async {
    if (userId.isEmpty || userId == 'guest' || userId == 'local_player') {
      return false;
    }

    if (_currentUserId != userId || _socket == null) {
      connectAndRegister(userId);
    } else if (!_socket!.connected) {
      _socket!.connect();
    }

    final deadline = DateTime.now().add(timeout);
    while (DateTime.now().isBefore(deadline)) {
      if (_isConnected && _socket?.connected == true) return true;
      await Future.delayed(const Duration(milliseconds: 150));
    }
    return _isConnected && _socket?.connected == true;
  }

  void markUserOnline(String? userId) {
    if (userId != null && userId.isNotEmpty) {
      _onlineFriendIds.add(userId);
      notifyListeners();
    }
  }

  void connectAndRegister(String userId) {
    disconnect();
    _currentUserId = userId;
    
    print('🔌 Initializing socket presence for user: $userId');
    _socket = IO.io(
      ApiConfig.socketUrl,
      IO.OptionBuilder()
          .setTransports(['websocket'])
          .enableAutoConnect()
          .enableReconnection()
          .setReconnectionAttempts(99999)
          .setReconnectionDelay(2000)
          .build(),
    );

    _socket!.onConnect((_) {
      print('✅ Socket connected for user: $userId');
      _isConnected = true;
      _socket!.emit('register_user', userId);
      loadOnlineFriends();
      onFriendsListChanged?.call();
      notifyListeners();
    });

    _socket!.onReconnect((_) {
      print('🔄 Socket reconnected for user: $userId');
      _isConnected = true;
      _socket!.emit('register_user', userId);
      loadOnlineFriends();
      onFriendsListChanged?.call();
      notifyListeners();
    });

    _socket!.onDisconnect((_) {
      print('🔌 Socket disconnected for user: $userId');
      _isConnected = false;
      _onlineFriendIds.clear();
      notifyListeners();
    });

    _socket!.onConnectError((err) {
      print('❌ Socket connection error: $err');
      _isConnected = false;
      _onlineFriendIds.clear();
      notifyListeners();
    });

    _socket!.on('online_friends_list', (data) {
      if (data != null && data['onlineIds'] is List) {
        final List<dynamic> list = data['onlineIds'];
        for (final id in list) {
          if (id != null) _onlineFriendIds.add(id.toString());
        }
        print('👥 Real-time online friends list received: $_onlineFriendIds');
        notifyListeners();
      }
    });

    _socket!.on('friend_online', (data) {
      if (data != null) {
        if (data['userId'] != null) {
          _onlineFriendIds.add(data['userId'].toString());
        }
        if (data['playerId'] != null) {
          _onlineFriendIds.add(data['playerId'].toString());
        }
        print('👤 Friend came online: $data, online list: $_onlineFriendIds');
        notifyListeners();
      }
    });

    _socket!.on('friend_offline', (data) {
      if (data != null) {
        if (data['userId'] != null) {
          _onlineFriendIds.remove(data['userId'].toString());
        }
        if (data['playerId'] != null) {
          _onlineFriendIds.remove(data['playerId'].toString());
        }
        print('👤 Friend went offline: $data, online list: $_onlineFriendIds');
        notifyListeners();
      }
    });

    _socket!.on('buddy_removed', (data) {
      print('🗑️ Buddy removed event received: $data');
      if (data != null && data['buddyId'] != null) {
        final bId = data['buddyId'].toString();
        _onlineFriendIds.remove(bId);
        onBuddyRemovedPayload?.call(bId);
      }
      onFriendsListChanged?.call();
      notifyListeners();
    });

    _socket!.on('friend_request_received', (data) {
      print('📬 Friend request received event: $data');
      if (data != null) {
        final senderId = (data['senderId'] ??
                (data['sender'] is Map ? (data['sender']['id'] ?? data['sender']['userId']) : ''))
            .toString();
        if (_currentUserId != null &&
            _currentUserId!.isNotEmpty &&
            senderId == _currentUserId) {
          print('ℹ️ Ignoring friend_request_received since local user is the sender');
          return;
        }

        if (data['sender'] != null) {
          try {
            final sender = Player.fromJson(Map<String, dynamic>.from(data['sender']));
            onIncomingFriendRequest?.call(sender);
          } catch (e) {
            debugPrint('Error parsing sender from socket: $e');
          }
        } else if (data['senderId'] != null || data['senderUsername'] != null) {
          final fallbackSender = Player(
            id: data['senderId']?.toString() ?? '',
            username: data['senderUsername']?.toString() ?? 'Buddy',
            profileImage: '',
            coins: 5000,
            diamonds: 25,
            wins: 0,
            losses: 0,
            averageScore: 0,
            level: 1,
            xp: 0,
            totalScore: 0,
            gamesPlayed: 0,
            usernameSet: true,
          );
          onIncomingFriendRequest?.call(fallbackSender);
        }
      }
      onFriendsListChanged?.call();
      notifyListeners();
    });

    _socket!.on('friend_request_accepted', (data) {
      print('🤝 Friend request accepted event: $data');
      if (data != null) {
        if (data['friendId'] != null) {
          _onlineFriendIds.add(data['friendId'].toString());
        }
        if (data['friend'] != null) {
          try {
            final friend = Player.fromJson(Map<String, dynamic>.from(data['friend']));
            onFriendRequestAcceptedPayload?.call(friend);
          } catch (e) {
            debugPrint('Error parsing friend from socket: $e');
          }
        } else if (data['friendId'] != null) {
          final fallbackFriend = Player(
            id: data['friendId'].toString(),
            username: data['friendUsername']?.toString() ?? 'Buddy',
            profileImage: '',
            coins: 5000,
            diamonds: 25,
            wins: 0,
            losses: 0,
            averageScore: 0,
            level: 1,
            xp: 0,
            totalScore: 0,
            gamesPlayed: 0,
            usernameSet: true,
          );
          onFriendRequestAcceptedPayload?.call(fallbackFriend);
        }
      }
      onFriendsListChanged?.call();
      notifyListeners();
    });

    _socket!.on('buddy_request_rejected', (_) {
      onFriendsListChanged?.call();
      notifyListeners();
    });

    _socket!.on('game_invite_received', (data) {
      print('🎮 Game invite received event: $data');
      if (data != null && data is Map) {
        onGameInviteReceived?.call(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('game_invite_declined', (data) {
      print('❌ Game invite declined event: $data');
      final reason = (data is Map && data['reason'] != null)
          ? data['reason'].toString()
          : 'Invite declined';
      onGameInviteDeclined?.call(reason);
    });

    _socket!.on('game_invite_cancelled', (data) {
      print('🚫 Game invite cancelled event: $data');
      onGameInviteCancelled?.call();
    });

    _socket!.on('start_game', (data) {
      print('🎮 Global start_game received in SocketService: $data');
      if (data != null && data is Map) {
        onStartGameReceived?.call(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('match_result', (data) {
      print('🏆 match_result received in SocketService: $data');
      if (data != null && data is Map) {
        onMatchResultReceived?.call(Map<String, dynamic>.from(data));
      }
    });

    _socket!.connect();
  }

  void sendGameInvite({
    required String fromUserId,
    required String fromUsername,
    required String fromAvatar,
    required String toUserId,
    required String roomCode,
    int entryFee = 100,
  }) {
    if (_socket != null) {
      _socket!.emit('send_game_invite', {
        'fromUserId': fromUserId,
        'fromUsername': fromUsername,
        'fromAvatar': fromAvatar,
        'toUserId': toUserId,
        'roomCode': roomCode,
        'entryFee': entryFee,
      });
    }
  }

  void acceptGameInvite({
    required String roomCode,
    required String userId,
    required String fromUserId,
  }) {
    if (_socket != null) {
      _socket!.emit('accept_game_invite', {
        'roomCode': roomCode,
        'userId': userId,
        'fromUserId': fromUserId,
      });
    }
  }

  void declineGameInvite({
    required String roomCode,
    required String fromUserId,
    String? reason,
  }) {
    if (_socket != null) {
      _socket!.emit('decline_game_invite', {
        'roomCode': roomCode,
        'fromUserId': fromUserId,
        'reason': reason ?? 'Invite was declined',
      });
    }
  }

  void cancelGameInvite({
    required String roomCode,
    required String toUserId,
  }) {
    if (_socket != null) {
      _socket!.emit('cancel_game_invite', {
        'roomCode': roomCode,
        'toUserId': toUserId,
      });
    }
  }

  /// Check if a specific player ID is currently online.
  bool isUserOnline(String? userId) {
    if (userId == null || userId.isEmpty) return false;
    if (userId == _currentUserId) return _isConnected;
    return _isConnected && _onlineFriendIds.contains(userId);
  }

  Future<void> loadOnlineFriends() async {
    final token = await _authService.getToken();
    if (token == null) return;

    try {
      final response = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/api/players/online-friends'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final List<dynamic> onlineIds = data['onlineIds'] ?? [];
        _onlineFriendIds.clear();
        for (final id in onlineIds) {
          _onlineFriendIds.add(id.toString());
        }
        print('👥 Initial online friends loaded: $_onlineFriendIds');
        notifyListeners();
      } else {
        print('❌ Failed to fetch online friends list: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Error fetching online friends: $e');
    }
  }

  void disconnect() {
    if (_socket != null) {
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
    }
    _currentUserId = null;
    _isConnected = false;
    _onlineFriendIds.clear();
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    super.dispose();
  }
}
