import 'dart:collection';

import 'package:flutter/foundation.dart';
import 'package:injectable/injectable.dart';
import 'package:just_audio/just_audio.dart';

@lazySingleton
class FeedAudioCoordinator {
  static const int defaultMaxLoadedPlayers = 4;

  final int _maxLoadedPlayers;

  String? _activePostId;
  AudioPlayer? _activePlayer;
  final LinkedHashMap<String, ({String postId, VoidCallback onEvict})>
      _loadedPlayers = LinkedHashMap();

  FeedAudioCoordinator() : _maxLoadedPlayers = defaultMaxLoadedPlayers;

  @visibleForTesting
  FeedAudioCoordinator.withLimit(int maxLoadedPlayers)
      : _maxLoadedPlayers = maxLoadedPlayers;

  bool isActive(String postId) => _activePostId == postId;

  /// Registers a loaded [AudioPlayer] instance in the bounded LRU pool and
  /// evicts the oldest non-playing player if the pool exceeds [_maxLoadedPlayers].
  void registerLoadedPlayer({
    required String instanceKey,
    required String postId,
    required VoidCallback onEvict,
  }) {
    _loadedPlayers.remove(instanceKey);
    _loadedPlayers[instanceKey] = (postId: postId, onEvict: onEvict);

    while (_loadedPlayers.length > _maxLoadedPlayers) {
      String? evictKey;
      for (final entry in _loadedPlayers.entries) {
        if (entry.value.postId != _activePostId) {
          evictKey = entry.key;
          break;
        }
      }
      if (evictKey == null) break;
      final removed = _loadedPlayers.remove(evictKey);
      removed?.onEvict();
    }
  }

  void touchLoadedPlayer(String instanceKey) {
    final existing = _loadedPlayers.remove(instanceKey);
    if (existing != null) {
      _loadedPlayers[instanceKey] = existing;
    }
  }

  void unregisterLoadedPlayer(String instanceKey) {
    _loadedPlayers.remove(instanceKey);
  }

  /// Claims playback ownership for [postId] synchronously before any async
  /// audio loading begins, immediately pausing any previously active player.
  void claimPlayback(String postId) {
    if (_activePostId != null && _activePostId != postId) {
      _activePlayer?.pause();
      _activePlayer = null;
    }
    _activePostId = postId;
  }

  /// Registers [player] for [postId] if it still owns playback; otherwise
  /// pauses [player] to prevent concurrent playback after async loads.
  void attachPlayer(String postId, AudioPlayer player) {
    if (_activePostId != postId) {
      player.pause();
      return;
    }
    _activePlayer = player;
  }

  void play(String postId, AudioPlayer player) {
    claimPlayback(postId);
    attachPlayer(postId, player);
  }

  void pause(String postId) {
    if (_activePostId == postId) {
      _activePlayer?.pause();
      _activePostId = null;
      _activePlayer = null;
    }
  }

  void stopAll() {
    _activePlayer?.pause();
    _activePostId = null;
    _activePlayer = null;
  }
}
