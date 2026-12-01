import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'card_scanner_platform.dart';
import 'types/card_scanner_exception.dart';
import 'types/normalized_box.dart';
import 'types/recognized_text.dart';
import 'types/scanner_config.dart';
import 'types/scanner_event.dart';
import 'types/scanner_permission_status.dart';
import 'types/scanner_preview.dart';

/// The default [CardScannerPlatform]: a method channel for calls and an
/// event channel for frames.
///
/// The iOS and Android packages implement the native side of the same
/// protocol, documented in this package's `PROTOCOL.md`.
class MethodChannelCardScanner extends CardScannerPlatform {
  /// Creates the channel implementation. Tests may pass their own channels.
  MethodChannelCardScanner({
    @visibleForTesting MethodChannel? methodChannel,
    @visibleForTesting EventChannel? eventChannel,
  }) : _methods = methodChannel ?? const MethodChannel(methodChannelName),
       _eventChannel = eventChannel ?? const EventChannel(eventChannelName);

  /// The name of the method channel.
  static const methodChannelName = 'dev.cardscannerplus/scanner';

  /// The name of the event channel.
  static const eventChannelName = 'dev.cardscannerplus/scanner/events';

  final MethodChannel _methods;
  final EventChannel _eventChannel;

  @override
  Future<ScannerPermissionStatus> checkPermission() async =>
      ScannerPermissionStatus.fromWire(
        await _invoke<String>('checkPermission'),
      );

  @override
  Future<ScannerPermissionStatus> requestPermission() async =>
      ScannerPermissionStatus.fromWire(
        await _invoke<String>('requestPermission'),
      );

  @override
  Future<bool> openAppSettings() async =>
      await _invoke<bool>('openAppSettings') ?? false;

  @override
  Future<ScannerPreview> start(ScannerConfig config) async => _decode(
    'start',
    ScannerPreview.fromWire,
    await _invoke<Object>('start', config.toWire()),
  );

  @override
  Future<void> stop() => _invoke<void>('stop');

  @override
  Future<void> setPaused({required bool paused}) =>
      _invoke<void>('setPaused', {'paused': paused});

  @override
  Future<void> setTorch({required bool enabled}) =>
      _invoke<void>('setTorch', {'enabled': enabled});

  @override
  Future<void> setRegionOfInterest(NormalizedBox? region) =>
      _invoke<void>('setRegionOfInterest', {'region': region?.toWire()});

  @override
  Future<RecognizedTextFrame> recognizeImage(Uint8List bytes) async => _decode(
    'recognizeImage',
    RecognizedTextFrame.fromWire,
    await _invoke<Object>('recognizeImage', {'bytes': bytes}),
  );

  @override
  late final Stream<ScannerEvent> events = _eventChannel
      .receiveBroadcastStream()
      .transform(
        StreamTransformer<dynamic, ScannerEvent>.fromHandlers(
          handleData: (Object? data, sink) {
            try {
              final event = ScannerEvent.fromWire(data);
              if (event != null) sink.add(event);
            } on FormatException catch (error) {
              sink.add(
                ScannerErrorEvent(
                  CardScannerException(
                    ScannerErrorCode.unknown,
                    'Malformed event from the platform: ${error.message}',
                  ),
                ),
              );
            }
          },
          handleError: (Object error, StackTrace stackTrace, sink) {
            if (error is PlatformException) {
              sink.add(
                ScannerErrorEvent(
                  CardScannerException.fromPlatformException(error),
                ),
              );
            } else {
              sink.addError(error, stackTrace);
            }
          },
        ),
      );

  Future<T?> _invoke<T>(String method, [Object? arguments]) async {
    try {
      return await _methods.invokeMethod<T>(method, arguments);
    } on PlatformException catch (error) {
      throw CardScannerException.fromPlatformException(error);
    } on MissingPluginException catch (error) {
      throw CardScannerException(
        ScannerErrorCode.unsupported,
        error.message ?? 'No card scanner implementation for this platform',
      );
    }
  }

  static T _decode<T>(
    String method,
    T Function(Object?) decode,
    Object? value,
  ) {
    try {
      return decode(value);
    } on FormatException catch (error) {
      throw CardScannerException(
        ScannerErrorCode.unknown,
        'Malformed $method result from the platform: ${error.message}',
      );
    }
  }
}
