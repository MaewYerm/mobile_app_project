import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';

/// Abstraction for Pocket Pig background music playback so UI and view models
/// remain decoupled from platform audio plugins and easy to test.
abstract class BackgroundMusicService {
  /// Starts looping background music, or resumes it if already loaded.
  Future<void> ensurePlaying();

  /// Pauses background music without resetting playback position.
  Future<void> pause();

  /// Releases audio resources when the app is torn down.
  Future<void> dispose();
}

/// Looping background music service backed by `audioplayers`.
class AudioPlayersBackgroundMusicService implements BackgroundMusicService {
  AudioPlayersBackgroundMusicService({
    this.assetPath = defaultTrackAsset,
    this.volume = 0.45,
  });

  /// Asset path relative to `assets/` (ChillRightsMusic - Cat Friend).
  static const String defaultTrackAsset = 'audio/cat_friend.mp3';

  final String assetPath;
  final double volume;

  AudioPlayer? _player;
  bool _hasSource = false;
  bool _desiredPlaying = false;
  bool _isDisposed = false;
  Future<void>? _pendingOperation;

  @override
  Future<void> ensurePlaying() {
    _desiredPlaying = true;
    return _enqueue(() async {
      if (_isDisposed || !_desiredPlaying) {
        return;
      }
      try {
        final player = _player ??= AudioPlayer();
        await player.setReleaseMode(ReleaseMode.loop);
        await player.setVolume(volume.clamp(0.0, 1.0));
        if (!_hasSource) {
          await player.setSource(AssetSource(assetPath));
          _hasSource = true;
        }
        if (_isDisposed || !_desiredPlaying) {
          return;
        }
        await player.resume();
      } on MissingPluginException {
        // Ignore when running in environments without native audio plugins (e.g. VM tests).
      } on PlatformException {
        // Keep the UI responsive if the platform audio session cannot start yet.
      } catch (_) {
        // Ignore transient playback initialization errors (e.g. web autoplay policies).
      }
    });
  }

  @override
  Future<void> pause() {
    _desiredPlaying = false;
    return _enqueue(() async {
      final player = _player;
      if (_isDisposed || player == null) {
        return;
      }
      try {
        await player.pause();
      } on MissingPluginException {
        // Ignore in VM tests.
      } on PlatformException {
        // Ignore transient platform pause failures.
      } catch (_) {
        // Ignore safely.
      }
    });
  }

  @override
  Future<void> dispose() {
    _isDisposed = true;
    _desiredPlaying = false;
    return _enqueue(() async {
      final player = _player;
      _player = null;
      _hasSource = false;
      if (player == null) {
        return;
      }
      try {
        await player.dispose();
      } catch (_) {
        // Ignore cleanup failures if the native player was never created.
      }
    });
  }

  Future<void> _enqueue(Future<void> Function() task) {
    final previous = _pendingOperation ?? Future<void>.value();
    final next = previous.catchError((_) {}).then((_) => task());
    _pendingOperation = next;
    return next;
  }
}
