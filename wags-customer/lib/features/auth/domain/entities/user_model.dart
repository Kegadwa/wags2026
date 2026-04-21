import 'package:freezed_annotation/freezed_annotation.dart';

part 'user_model.freezed.dart';
part 'user_model.g.dart';

@freezed
class UserModel with _$UserModel {
  const factory UserModel({
    required String id,
    required String email,
    required String firstName,
    required String lastName,
    String? phoneNumber,
    String? profileImageUrl,
    required String role, // customer, rider, manager
    required DateTime createdAt,
    required DateTime updatedAt,
    @Default(true) bool isActive,
    String? laundromatId, // For riders/managers
  }) = _UserModel;

  factory UserModel.fromJson(Map<String, dynamic> json) =>
      _$UserModelFromJson(json);
}

@freezed
class LaundromatModel with _$LaundromatModel {
  const factory LaundromatModel({
    required String id,
    required String name,
    required String address,
    required double latitude,
    required double longitude,
    String? imageUrl,
    required double rating,
    required int reviewCount,
    required List<String> services,
    required Map<String, dynamic> operatingHours,
    required String phoneNumber,
    @Default(true) bool isOpen,
    required DateTime createdAt,
  }) = _LaundromatModel;

  factory LaundromatModel.fromJson(Map<String, dynamic> json) =>
      _$LaundromatModelFromJson(json);
}

@freezed
class OrderModel with _$OrderModel {
  const factory OrderModel({
    required String id,
    required String customerId,
    required String laundromatId,
    String? riderId,
    required String status,
    required List<String> services,
    required dynamic pickupLocation, // Will be GeoPoint
    required dynamic deliveryLocation, // Will be GeoPoint
    String? pickupAddress,
    String? deliveryAddress,
    required double totalPrice,
    String? paymentMethod,
    required DateTime createdAt,
    DateTime? completedAt,
    Map<String, dynamic>? trackingData,
  }) = _OrderModel;

  factory OrderModel.fromJson(Map<String, dynamic> json) =>
      _$OrderModelFromJson(json);
}

@freezed
class RiderModel with _$RiderModel {
  const factory RiderModel({
    required String id,
    required String userId,
    required String laundromatId,
    required bool isOnline,
    double? currentLatitude,
    double? currentLongitude,
    required int totalOrders,
    required double totalEarnings,
    required double rating,
    required DateTime createdAt,
  }) = _RiderModel;

  factory RiderModel.fromJson(Map<String, dynamic> json) =>
      _$RiderModelFromJson(json);
}

@freezed
class ServiceModel with _$ServiceModel {
  const factory ServiceModel({
    required String id,
    required String laundromatId,
    required String name,
    required String description,
    required double price,
    required int durationMinutes,
    @Default(true) bool isAvailable,
  }) = _ServiceModel;

  factory ServiceModel.fromJson(Map<String, dynamic> json) =>
      _$ServiceModelFromJson(json);
}
