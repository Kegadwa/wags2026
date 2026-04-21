// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'laundromat_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$LaundroMatImpl _$$LaundroMatImplFromJson(Map<String, dynamic> json) =>
    _$LaundroMatImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      rating: (json['rating'] as num).toDouble(),
      isOpen: json['isOpen'] as bool,
      address: json['address'] as String,
      imageUrl: json['imageUrl'] as String?,
      totalReviews: (json['totalReviews'] as num).toInt(),
      phoneNumber: json['phoneNumber'] as String?,
      services: (json['services'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList(),
    );

Map<String, dynamic> _$$LaundroMatImplToJson(_$LaundroMatImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'latitude': instance.latitude,
      'longitude': instance.longitude,
      'rating': instance.rating,
      'isOpen': instance.isOpen,
      'address': instance.address,
      'imageUrl': instance.imageUrl,
      'totalReviews': instance.totalReviews,
      'phoneNumber': instance.phoneNumber,
      'services': instance.services,
    };

_$ServiceImpl _$$ServiceImplFromJson(Map<String, dynamic> json) =>
    _$ServiceImpl(
      id: json['id'] as String,
      name: json['name'] as String,
      price: (json['price'] as num).toDouble(),
      description: json['description'] as String?,
      duration: (json['duration'] as num).toInt(),
    );

Map<String, dynamic> _$$ServiceImplToJson(_$ServiceImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'name': instance.name,
      'price': instance.price,
      'description': instance.description,
      'duration': instance.duration,
    };
