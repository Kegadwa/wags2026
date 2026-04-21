import { Timestamp, GeoPoint } from 'firebase/firestore';

// ─── Laundromat ───────────────────────────────────────────────────────────────
export interface Laundromat {
  id: string;
  name: string;
  ownerEmail: string;
  phone: string;
  location: GeoPoint;
  address: string;
  imageUrl?: string;
  rating: number;
  reviewCount: number;
  subscriptionPlan: 'starter' | 'growth' | 'enterprise';
  subscriptionStatus: 'active' | 'trial' | 'suspended';
  businessHours: BusinessHours;
  services: Service[];
  branding?: { logoUrl?: string; primaryColor?: string };
  createdAt: Timestamp;
  isActive: boolean;
}

export interface BusinessHours {
  monday:    DayHours;
  tuesday:   DayHours;
  wednesday: DayHours;
  thursday:  DayHours;
  friday:    DayHours;
  saturday:  DayHours;
  sunday:    DayHours;
}

export interface DayHours {
  open:   string; // "08:00"
  close:  string; // "20:00"
  closed: boolean;
}

export interface Service {
  id: string;
  name: string;       // "Wash & Fold", "Dry Cleaning"
  pricePerKg: number; // KES
  turnaroundHours: number;
}

// ─── Rider ────────────────────────────────────────────────────────────────────
export interface Rider {
  id: string;
  laundromatId: string;
  name: string;
  phone: string;
  email?: string;
  isAvailable: boolean;
  isOnline: boolean;
  currentLocation?: GeoPoint;
  vehicleType: 'bicycle' | 'motorcycle' | 'car';
  vehiclePlate?: string;
  earnings: {
    today: number;
    week:  number;
    total: number;
  };
  rating: number;
  completedOrders: number;
  createdAt: Timestamp;
}

// ─── Customer ─────────────────────────────────────────────────────────────────
export interface Customer {
  id: string;
  name: string;
  phone: string;
  email?: string;
  defaultLocation?: GeoPoint;
  defaultAddress?: string;
  wallet: number; // KES balance
  totalOrders: number;
  createdAt: Timestamp;
}

// ─── Order ────────────────────────────────────────────────────────────────────
export type OrderStatus =
  | 'placed'
  | 'assigned'
  | 'picked_up'
  | 'washing'
  | 'out_for_delivery'
  | 'delivered'
  | 'cancelled';

export interface Order {
  id: string;
  laundromatId: string;
  customerId: string;
  customerName: string;
  customerPhone: string;
  riderId?: string;
  riderName?: string;

  pickupLocation: GeoPoint;
  pickupAddress: string;
  deliveryLocation: GeoPoint;
  deliveryAddress: string;

  items: OrderItem[];
  totalWeight: number; // kg
  totalPrice: number;  // KES
  paymentMethod: 'mpesa' | 'stripe' | 'wallet' | 'cash';
  paymentStatus: 'pending' | 'paid' | 'failed' | 'refunded';
  mpesaReceiptNumber?: string;

  status: OrderStatus;
  statusHistory: StatusEvent[];
  notes?: string;
  createdAt: Timestamp;
  scheduledPickup?: Timestamp;
  estimatedDelivery?: Timestamp;
  deliveredAt?: Timestamp;
}

export interface OrderItem {
  serviceId: string;
  serviceName: string;
  quantity: number;
  unitPrice: number;
  total: number;
}

export interface StatusEvent {
  status: OrderStatus;
  timestamp: Timestamp;
  note?: string;
  updatedBy: string;
}

// ─── Notification ─────────────────────────────────────────────────────────────
export interface Notification {
  id: string;
  laundromatId: string;
  recipientId: string;
  recipientType: 'customer' | 'rider' | 'admin';
  title: string;
  body: string;
  type: 'order_update' | 'payment' | 'promotion' | 'system';
  read: boolean;
  createdAt: Timestamp;
}

// ─── Analytics ────────────────────────────────────────────────────────────────
export interface DashboardStats {
  totalOrders: number;
  ordersToday: number;
  revenue: number;
  revenueToday: number;
  activeRiders: number;
  pendingOrders: number;
  completionRate: number;
}

// ─── Subscription Plans ───────────────────────────────────────────────────────
export const PLANS = {
  starter: {
    name: 'Starter',
    price: 2999,
    currency: 'KES',
    maxRiders: 3,
    commission: 0.08,
  },
  growth: {
    name: 'Growth',
    price: 7999,
    currency: 'KES',
    maxRiders: 10,
    commission: 0.05,
  },
  enterprise: {
    name: 'Enterprise',
    price: 19999,
    currency: 'KES',
    maxRiders: 999,
    commission: 0.03,
  },
} as const;
