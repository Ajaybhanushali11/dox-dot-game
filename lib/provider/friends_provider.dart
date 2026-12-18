import 'package:flutter/material.dart';
import '../models/player.dart';
import '../service/friend_service.dart';

class FriendsProvider extends ChangeNotifier {
  final FriendService _friendService = FriendService();

  List<Player> _friends = [];
  List<Player> _requests = [];
  List<Player> _sentRequests = [];
  bool _isLoading = false;

  List<Player> get friends => List.unmodifiable(_friends);
  List<Player> get requests => List.unmodifiable(_requests);
  List<Player> get sentRequests => List.unmodifiable(_sentRequests);
  int get incomingRequestsCount => _requests.length;
  int get sentRequestsCount => _sentRequests.length;
  bool get isLoading => _isLoading;

  bool isBuddy(String? playerId, String? username) {
    if (playerId != null && playerId.isNotEmpty && playerId != 'guest') {
      if (_friends.any((f) => f.id == playerId)) return true;
    }
    if (username != null && username.isNotEmpty) {
      if (_friends.any((f) => f.username.toLowerCase() == username.toLowerCase())) return true;
    }
    return false;
  }

  bool isRequestPending(String? playerId, String? username) {
    if (playerId != null && playerId.isNotEmpty && playerId != 'guest') {
      if (_sentRequests.any((r) => r.id == playerId)) return true;
    }
    if (username != null && username.isNotEmpty) {
      if (_sentRequests.any((r) => r.username.toLowerCase() == username.toLowerCase())) return true;
    }
    return false;
  }

  bool isIncomingRequest(String? playerId, String? username) {
    if (playerId != null && playerId.isNotEmpty && playerId != 'guest') {
      if (_requests.any((r) => r.id == playerId)) return true;
    }
    if (username != null && username.isNotEmpty) {
      if (_requests.any((r) => r.username.toLowerCase() == username.toLowerCase())) return true;
    }
    return false;
  }

  Future<void> refresh() async {
    _isLoading = true;
    notifyListeners();

    final data = await _friendService.getFriendsAndRequests();
    _friends = data['friends'] ?? [];
    _requests = data['requests'] ?? [];
    _sentRequests = data['sentRequests'] ?? [];
    _isLoading = false;
    notifyListeners();
  }

  /// Refreshes friends, incoming requests, and sent requests in the background
  Future<void> silentRefresh() async {
    try {
      final data = await _friendService.getFriendsAndRequests();
      _friends = data['friends'] ?? [];
      _requests = data['requests'] ?? [];
      _sentRequests = data['sentRequests'] ?? [];
      notifyListeners();
    } catch (e) {
      debugPrint('FriendsProvider silentRefresh error: $e');
    }
  }

  /// Optimistically add a sent request for instant 0ms UI update
  void addSentRequestOptimistic(Player player) {
    if (!_sentRequests.any((r) =>
        (r.id.isNotEmpty && r.id == player.id) ||
        r.username.toLowerCase() == player.username.toLowerCase())) {
      _sentRequests.insert(0, player);
      notifyListeners();
    }
  }

  /// Called directly when socket receives `friend_request_received` for instant 0ms UI push
  void onIncomingRequestReceived(Player sender) {
    if (!_requests.any((r) =>
        (r.id.isNotEmpty && r.id == sender.id) ||
        r.username.toLowerCase() == sender.username.toLowerCase())) {
      _requests.insert(0, sender);
      notifyListeners();
    }
  }

  /// Called directly when socket receives `friend_request_accepted` for instant 0ms UI push
  void onFriendRequestAccepted(Player friend) {
    _sentRequests.removeWhere((r) =>
        (r.id.isNotEmpty && r.id == friend.id) ||
        r.username.toLowerCase() == friend.username.toLowerCase());
    _requests.removeWhere((r) =>
        (r.id.isNotEmpty && r.id == friend.id) ||
        r.username.toLowerCase() == friend.username.toLowerCase());
    if (!_friends.any((f) =>
        (f.id.isNotEmpty && f.id == friend.id) ||
        f.username.toLowerCase() == friend.username.toLowerCase())) {
      _friends.insert(0, friend);
    }
    notifyListeners();
  }

  /// Called directly when socket receives `buddy_removed` for instant 0ms UI push
  void onBuddyRemoved(String buddyId, {String? buddyUsername}) {
    _friends.removeWhere((f) =>
        f.id == buddyId ||
        (buddyUsername != null && f.username.toLowerCase() == buddyUsername.toLowerCase()));
    notifyListeners();
  }

  Future<bool> sendFriendRequest({
    String? recipientId,
    required String recipientUsername,
    Player? recipientPlayer,
  }) async {
    // Optimistically record as pending sent request immediately
    final dummy = recipientPlayer ??
        Player(
          id: recipientId ?? 'pending_${DateTime.now().millisecondsSinceEpoch}',
          username: recipientUsername,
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
    addSentRequestOptimistic(dummy);

    final success = await _friendService.sendFriendRequest(
      recipientId: recipientId,
      recipientUsername: recipientUsername,
    );

    if (success) {
      await silentRefresh();
    } else {
      // Revert on failure
      _sentRequests.removeWhere((r) => r.id == dummy.id || r.username == dummy.username);
      notifyListeners();
    }
    return success;
  }

  Future<bool> acceptRequest(String requesterId) async {
    // Optimistic removal from requests
    final found = _requests.firstWhere(
      (r) => r.id == requesterId,
      orElse: () => Player(
        id: requesterId,
        username: 'Buddy',
        profileImage: '',
        coins: 0,
        diamonds: 0,
        wins: 0,
        losses: 0,
        averageScore: 0,
        level: 1,
        xp: 0,
        totalScore: 0,
        gamesPlayed: 0,
        usernameSet: true,
      ),
    );
    _requests.removeWhere((r) => r.id == requesterId);
    if (!_friends.any((f) => f.id == requesterId)) {
      _friends.insert(0, found);
    }
    notifyListeners();

    final success = await _friendService.acceptFriendRequest(requesterId);
    await silentRefresh();
    return success;
  }

  Future<bool> declineRequest(String requesterId) async {
    _requests.removeWhere((r) => r.id == requesterId);
    notifyListeners();

    final success = await _friendService.declineFriendRequest(requesterId);
    await silentRefresh();
    return success;
  }

  /// Called after in-game buddy acceptance to add the friend and refresh the list.
  Future<bool> addBuddy({
    required String? recipientId,
    required String recipientUsername,
  }) async {
    final success = await _friendService.addMutualBuddy(
      recipientId: recipientId,
      recipientUsername: recipientUsername,
    );
    if (success) await silentRefresh();
    return success;
  }

  /// Remove a buddy from the friends list
  Future<bool> removeBuddy(String buddyId, {String? buddyUsername}) async {
    // Optimistically remove from list immediately for fast UI feedback
    _friends.removeWhere((f) =>
        f.id == buddyId ||
        (buddyUsername != null && f.username == buddyUsername));
    notifyListeners();

    final success = await _friendService.removeBuddy(
      recipientId: buddyId,
      recipientUsername: buddyUsername,
    );
    await silentRefresh();
    return success;
  }
}
