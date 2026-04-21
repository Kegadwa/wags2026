import 'package:freezed_annotation/freezed_annotation.dart';

part 'laundromat_model.freezed.dart';
part 'laundromat_model.g.dart';

@freezed
class LaundroMat with _$LaundroMat {
  const factory LaundroMat({
    required String id,
    required String name,
    required double latitude,
    required double longitude,
    required double rating,
    required bool isOpen,
    required String address,
    required String? imageUrl,
    required int totalReviews,
    String? phoneNumber,
    List<String>? services,
  }) = _LaundroMat;

  factory LaundroMat.fromJson(Map<String, dynamic> json) =>
      _$LaundroMatFromJson(json);
}

@freezed
class Service with _$Service {
  const factory Service({
    required String id,
    required String name,
    required double price,
    String? description,
    required int duration, // in minutes
  }) = _Service;

  factory Service.fromJson(Map<String, dynamic> json) =>
      _$ServiceFromJson(json);
}
