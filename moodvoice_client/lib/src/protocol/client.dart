/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod_client/serverpod_client.dart' as _i1;
import 'dart:async' as _i2;
import 'package:moodvoice_client/src/protocol/cloud_emotion_result.dart' as _i3;
import 'dart:typed_data' as _i4;
import 'package:moodvoice_client/src/protocol/greeting.dart' as _i5;
import 'protocol.dart' as _i6;

/// Endpoint for cloud-based voice check-in analysis (Story 2.3, Task 1).
/// Receives audio data, processes emotion detection, and returns results.
/// Audio data is NOT persisted — processed in memory only (NFR10).
/// {@category Endpoint}
class EndpointCheckIn extends _i1.EndpointRef {
  EndpointCheckIn(_i1.EndpointCaller caller) : super(caller);

  @override
  String get name => 'checkIn';

  /// Analyze voice audio and return emotion detection result.
  /// Audio ByteData is discarded after processing (NFR10).
  /// Must complete within 3 seconds (NFR1).
  _i2.Future<_i3.CloudEmotionResult> analyzeVoice(
    _i4.ByteData audioData,
    int durationMs,
  ) =>
      caller.callServerEndpoint<_i3.CloudEmotionResult>(
        'checkIn',
        'analyzeVoice',
        {
          'audioData': audioData,
          'durationMs': durationMs,
        },
      );
}

/// This is an example endpoint that returns a greeting message through
/// its [hello] method.
/// {@category Endpoint}
class EndpointGreeting extends _i1.EndpointRef {
  EndpointGreeting(_i1.EndpointCaller caller) : super(caller);

  @override
  String get name => 'greeting';

  /// Returns a personalized greeting message: "Hello {name}".
  _i2.Future<_i5.Greeting> hello(String name) =>
      caller.callServerEndpoint<_i5.Greeting>(
        'greeting',
        'hello',
        {'name': name},
      );
}

class Client extends _i1.ServerpodClientShared {
  Client(
    String host, {
    dynamic securityContext,
    _i1.AuthenticationKeyManager? authenticationKeyManager,
    Duration? streamingConnectionTimeout,
    Duration? connectionTimeout,
    Function(
      _i1.MethodCallContext,
      Object,
      StackTrace,
    )? onFailedCall,
    Function(_i1.MethodCallContext)? onSucceededCall,
    bool? disconnectStreamsOnLostInternetConnection,
  }) : super(
          host,
          _i6.Protocol(),
          securityContext: securityContext,
          authenticationKeyManager: authenticationKeyManager,
          streamingConnectionTimeout: streamingConnectionTimeout,
          connectionTimeout: connectionTimeout,
          onFailedCall: onFailedCall,
          onSucceededCall: onSucceededCall,
          disconnectStreamsOnLostInternetConnection:
              disconnectStreamsOnLostInternetConnection,
        ) {
    checkIn = EndpointCheckIn(this);
    greeting = EndpointGreeting(this);
  }

  late final EndpointCheckIn checkIn;

  late final EndpointGreeting greeting;

  @override
  Map<String, _i1.EndpointRef> get endpointRefLookup => {
        'checkIn': checkIn,
        'greeting': greeting,
      };

  @override
  Map<String, _i1.ModuleEndpointCaller> get moduleLookup => {};
}
