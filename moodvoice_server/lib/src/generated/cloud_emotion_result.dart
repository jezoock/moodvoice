/* AUTOMATICALLY GENERATED CODE DO NOT MODIFY */
/*   To generate run: "serverpod generate"    */

// ignore_for_file: implementation_imports
// ignore_for_file: library_private_types_in_public_api
// ignore_for_file: non_constant_identifier_names
// ignore_for_file: public_member_api_docs
// ignore_for_file: type_literal_in_constant_pattern
// ignore_for_file: use_super_parameters

// ignore_for_file: no_leading_underscores_for_library_prefixes
import 'package:serverpod/serverpod.dart' as _i1;

/// Result of cloud-based emotion detection from voice analysis.
abstract class CloudEmotionResult
    implements _i1.SerializableModel, _i1.ProtocolSerialization {
  CloudEmotionResult._({
    required this.primaryEmotion,
    required this.confidence,
    required this.allEmotions,
    required this.processingTimeMs,
    required this.secondaryEmotions,
    required this.intensity,
  });

  factory CloudEmotionResult({
    required String primaryEmotion,
    required double confidence,
    required Map<String, double> allEmotions,
    required int processingTimeMs,
    required List<String> secondaryEmotions,
    required String intensity,
  }) = _CloudEmotionResultImpl;

  factory CloudEmotionResult.fromJson(Map<String, dynamic> jsonSerialization) {
    return CloudEmotionResult(
      primaryEmotion: jsonSerialization['primaryEmotion'] as String,
      confidence: (jsonSerialization['confidence'] as num).toDouble(),
      allEmotions:
          (jsonSerialization['allEmotions'] as Map).map((k, v) => MapEntry(
                k as String,
                (v as num).toDouble(),
              )),
      processingTimeMs: jsonSerialization['processingTimeMs'] as int,
      secondaryEmotions: (jsonSerialization['secondaryEmotions'] as List)
          .map((e) => e as String)
          .toList(),
      intensity: jsonSerialization['intensity'] as String,
    );
  }

  /// The primary detected emotion (e.g., 'calm', 'energized', 'stressed').
  String primaryEmotion;

  /// Confidence score for the primary emotion (0.0 to 1.0).
  double confidence;

  /// All detected emotions with their confidence scores.
  Map<String, double> allEmotions;

  /// Server-side processing time in milliseconds.
  int processingTimeMs;

  /// Secondary emotion labels with confidence > 50% (Story 2.4).
  List<String> secondaryEmotions;

  /// Emotional intensity: 'mild', 'moderate', or 'strong' (Story 2.4).
  String intensity;

  /// Returns a shallow copy of this [CloudEmotionResult]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  CloudEmotionResult copyWith({
    String? primaryEmotion,
    double? confidence,
    Map<String, double>? allEmotions,
    int? processingTimeMs,
    List<String>? secondaryEmotions,
    String? intensity,
  });
  @override
  Map<String, dynamic> toJson() {
    return {
      'primaryEmotion': primaryEmotion,
      'confidence': confidence,
      'allEmotions': allEmotions.toJson(),
      'processingTimeMs': processingTimeMs,
      'secondaryEmotions': secondaryEmotions.toJson(),
      'intensity': intensity,
    };
  }

  @override
  Map<String, dynamic> toJsonForProtocol() {
    return {
      'primaryEmotion': primaryEmotion,
      'confidence': confidence,
      'allEmotions': allEmotions.toJson(),
      'processingTimeMs': processingTimeMs,
      'secondaryEmotions': secondaryEmotions.toJson(),
      'intensity': intensity,
    };
  }

  @override
  String toString() {
    return _i1.SerializationManager.encode(this);
  }
}

class _CloudEmotionResultImpl extends CloudEmotionResult {
  _CloudEmotionResultImpl({
    required String primaryEmotion,
    required double confidence,
    required Map<String, double> allEmotions,
    required int processingTimeMs,
    required List<String> secondaryEmotions,
    required String intensity,
  }) : super._(
          primaryEmotion: primaryEmotion,
          confidence: confidence,
          allEmotions: allEmotions,
          processingTimeMs: processingTimeMs,
          secondaryEmotions: secondaryEmotions,
          intensity: intensity,
        );

  /// Returns a shallow copy of this [CloudEmotionResult]
  /// with some or all fields replaced by the given arguments.
  @_i1.useResult
  @override
  CloudEmotionResult copyWith({
    String? primaryEmotion,
    double? confidence,
    Map<String, double>? allEmotions,
    int? processingTimeMs,
    List<String>? secondaryEmotions,
    String? intensity,
  }) {
    return CloudEmotionResult(
      primaryEmotion: primaryEmotion ?? this.primaryEmotion,
      confidence: confidence ?? this.confidence,
      allEmotions: allEmotions ??
          this.allEmotions.map((
                key0,
                value0,
              ) =>
                  MapEntry(
                    key0,
                    value0,
                  )),
      processingTimeMs: processingTimeMs ?? this.processingTimeMs,
      secondaryEmotions:
          secondaryEmotions ?? this.secondaryEmotions.map((e0) => e0).toList(),
      intensity: intensity ?? this.intensity,
    );
  }
}
