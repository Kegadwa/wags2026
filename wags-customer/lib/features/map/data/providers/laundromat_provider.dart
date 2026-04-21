import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:wags_customer/features/map/data/models/laundromat_model.dart';

// Mock data for UI testing (Firebase disabled)
final _mockLaundromats = [
  const LaundroMat(
    id: '1',
    name: 'Nairobi Wash Hub',
    latitude: -1.2856,
    longitude: 36.8155,
    rating: 4.8,
    isOpen: true,
    address: 'Westlands, Nairobi',
    imageUrl: 'https://images.unsplash.com/photo-1545173168-9f1947eebb7f?w=800',
    totalReviews: 120,
    phoneNumber: '+254 712 345 678',
    services: ['Wash', 'Dry', 'Iron'],
  ),
  const LaundroMat(
    id: '2',
    name: 'Downtown Laundry',
    latitude: -1.2872,
    longitude: 36.8240,
    rating: 4.5,
    isOpen: true,
    address: 'CBD, Nairobi',
    imageUrl: 'https://images.unsplash.com/photo-1521656693084-38385ebef367?w=800',
    totalReviews: 85,
    phoneNumber: '+254 712 345 679',
    services: ['Wash', 'Dry'],
  ),
  const LaundroMat(
    id: '3',
    name: 'Express Clean Co.',
    latitude: -1.2920,
    longitude: 36.8090,
    rating: 4.2,
    isOpen: false,
    address: 'Killing Road, Nairobi',
    imageUrl: 'https://images.unsplash.com/photo-1517677208171-0bc6725a3e60?w=800',
    totalReviews: 42,
    phoneNumber: '+254 712 345 680',
    services: ['Wash', 'Iron'],
  ),
  const LaundroMat(
    id: '4',
    name: 'Premium Wash Point',
    latitude: -1.2800,
    longitude: 36.8300,
    rating: 4.9,
    isOpen: true,
    address: 'Upper Hill, Nairobi',
    imageUrl: 'https://images.unsplash.com/photo-1545173168-9f1947eebb7f?w=800',
    totalReviews: 200,
    phoneNumber: '+254 712 345 681',
    services: ['Wash', 'Dry', 'Iron', 'Ironing'],
  ),
];

// Laundromats Stream Provider with mock data
final laundromatsProvider = StreamProvider<List<LaundroMat>>((ref) async* {
  // Return mock data instead of Firebase
  yield _mockLaundromats;
  
  // Or keep Firebase fallback below:
  // try {
  //   final firebaseService = ref.watch(firebaseServiceProvider);
  //   final laundromats = firebaseService.getLaundromats(
  //     latitude: 0.0,
  //     longitude: 0.0,
  //     radiusKm: 50.0,
  //   );
  //
  //   await for (final snapshot in laundromats) {
  //     final laundries = snapshot.docs
  //         .map((doc) => LaundroMat.fromJson(doc.data() as Map<String, dynamic>))
  //         .toList();
  //     yield laundries;
  //   }
  // } catch (e) {
  //   yield _mockLaundromats; // Fallback to mock
  // }
});

// Selected Laundromat Provider
final selectedLaundromat = StateProvider<LaundroMat?>((ref) => null);

// Services for Laundromat Provider with mock data
final laundroMatServicesProvider = StreamProvider.family<List<Service>, String>(
  (ref, laundromatId) async* {
    // Mock services
    final mockServices = [
      const Service(
        id: 's1',
        name: 'Standard Wash',
        price: 500,
        duration: 30,
      ),
      const Service(
        id: 's2',
        name: 'Premium Wash',
        price: 800,
        duration: 45,
      ),
      const Service(
        id: 's3',
        name: 'Dry Only',
        price: 300,
        duration: 20,
      ),
    ];
    
    yield mockServices;
    
    // Or Firebase fallback:
    // try {
    //   final firebaseService = ref.watch(firebaseServiceProvider);
    //   final services = firebaseService.getServices(laundromatId);
    //
    //   await for (final snapshot in services) {
    //     final serviceList = snapshot.docs
    //         .map((doc) => Service.fromJson(doc.data() as Map<String, dynamic>))
    //         .toList();
    //     yield serviceList;
    //   }
    // } catch (e) {
    //   yield mockServices; // Fallback
    // }
  },
);
