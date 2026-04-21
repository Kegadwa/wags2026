import {
  collection, doc, getDocs, getDoc, addDoc, updateDoc, deleteDoc,
  query, where, orderBy, limit, onSnapshot, Timestamp, GeoPoint,
  serverTimestamp, DocumentSnapshot, QuerySnapshot,
} from 'firebase/firestore';
import { db } from './firebase';
import { Order, Rider, Customer, Laundromat, OrderStatus, DashboardStats } from '@/types';

// ─── Helpers ──────────────────────────────────────────────────────────────────
const fromDoc = <T>(snap: DocumentSnapshot): T | null =>
  snap.exists() ? { id: snap.id, ...snap.data() } as T : null;

const fromDocs = <T>(snap: QuerySnapshot): T[] =>
  snap.docs.map(d => ({ id: d.id, ...d.data() } as T));

// Haversine formula for distance between two GeoPoints in KM
export const getDistance = (p1: GeoPoint, p2: GeoPoint) => {
  const R = 6371; // Earth's radius in km
  const dLat = (p2.latitude - p1.latitude) * Math.PI / 180;
  const dLon = (p2.longitude - p1.longitude) * Math.PI / 180;
  const a = 
    Math.sin(dLat/2) * Math.sin(dLat/2) +
    Math.cos(p1.latitude * Math.PI / 180) * Math.cos(p2.latitude * Math.PI / 180) * 
    Math.sin(dLon/2) * Math.sin(dLon/2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1-a));
  return R * c;
};

// ─── Laundromats ──────────────────────────────────────────────────────────────
export const getLaundromat = async (id: string) => {
  const snap = await getDoc(doc(db, 'laundromats', id)).catch(() => null);
  return snap ? fromDoc<Laundromat>(snap) : null;
};

export const updateLaundromat = async (id: string, data: Partial<Laundromat>) =>
  updateDoc(doc(db, 'laundromats', id), { ...data, updatedAt: serverTimestamp() });

// ─── Orders ───────────────────────────────────────────────────────────────────
export const getOrders = async (laundromatId: string, statusFilter?: OrderStatus) => {
  const ref = collection(db, 'orders');
  const constraints = [
    where('laundromatId', '==', laundromatId),
    orderBy('createdAt', 'desc'),
    limit(100),
  ];
  if (statusFilter) constraints.splice(1, 0, where('status', '==', statusFilter));
  const snap = await getDocs(query(ref, ...constraints)).catch(() => ({ docs: [] } as any as QuerySnapshot));
  return fromDocs<Order>(snap);
};

export const subscribeToOrders = (
  laundromatId: string,
  callback: (orders: Order[]) => void,
) => {
  const q = query(
    collection(db, 'orders'),
    where('laundromatId', '==', laundromatId),
    orderBy('createdAt', 'desc'),
    limit(50),
  );
  return onSnapshot(q, snap => callback(fromDocs<Order>(snap)), (error) => {
    console.error('Error subscribing to orders:', error);
    callback([]);
  });
};

export const updateOrderStatus = async (
  orderId: string,
  status: OrderStatus,
  updatedBy: string,
  note?: string,
) => {
  const event = { status, timestamp: Timestamp.now(), updatedBy, ...(note ? { note } : {}) };
  const ref = doc(db, 'orders', orderId);
  const snap = await getDoc(ref);
  const order = snap.data() as Order;

  await updateDoc(ref, {
    status,
    statusHistory: ([] as typeof event[]).concat(event), // will be arrayUnion in real impl
    updatedAt: serverTimestamp(),
    ...(status === 'delivered' ? { deliveredAt: serverTimestamp() } : {}),
  });

  // If order is completed or cancelled, free up the rider
  if (order.riderId && (status === 'delivered' || status === 'cancelled')) {
    await updateDoc(doc(db, 'laundromats', order.laundromatId, 'riders', order.riderId), {
      isAvailable: true,
    });
  }
};

export const assignRiderToOrder = async (orderId: string, riderId: string, riderName: string, laundromatId: string) => {
  await updateDoc(doc(db, 'orders', orderId), {
    riderId, riderName, status: 'assigned', updatedAt: serverTimestamp(),
  });
  // Mark rider as busy
  await updateDoc(doc(db, 'laundromats', laundromatId, 'riders', riderId), {
    isAvailable: false,
  });
};

export const autoAssignNearestRider = async (order: Order) => {
  const ridersRef = collection(db, 'laundromats', order.laundromatId, 'riders');
  const snap = await getDocs(query(
    ridersRef,
    where('isAvailable', '==', true),
    where('isOnline', '==', true),
  ));
  
  const availableRiders = fromDocs<Rider>(snap);
  if (availableRiders.length === 0) return null;

  // Find closest rider
  let closest: Rider | null = null;
  let minDistance = Infinity;

  for (const rider of availableRiders) {
    if (!rider.currentLocation) continue;
    const dist = getDistance(order.pickupLocation, rider.currentLocation);
    if (dist < minDistance) {
      minDistance = dist;
      closest = rider;
    }
  }

  if (closest) {
    await assignRiderToOrder(order.id, closest.id, closest.name, order.laundromatId);
    return closest;
  }
  return null;
};

// ─── Riders ───────────────────────────────────────────────────────────────────
export const getRiders = async (laundromatId: string) => {
  const snap = await getDocs(
    collection(db, 'laundromats', laundromatId, 'riders'),
  ).catch(() => ({ docs: [] } as any as QuerySnapshot));
  return fromDocs<Rider>(snap);
};

export const subscribeToRiders = (laundromatId: string, callback: (riders: Rider[]) => void) =>
  onSnapshot(collection(db, 'laundromats', laundromatId, 'riders'), snap =>
    callback(fromDocs<Rider>(snap)), (error) => {
      console.error('Error subscribing to riders:', error);
      callback([]);
    });

export const addRider = async (laundromatId: string, rider: Omit<Rider, 'id'>) =>
  addDoc(collection(db, 'laundromats', laundromatId, 'riders'), {
    ...rider, createdAt: serverTimestamp(),
  });

export const updateRider = async (laundromatId: string, riderId: string, data: Partial<Rider>) =>
  updateDoc(doc(db, 'laundromats', laundromatId, 'riders', riderId), data);

export const deleteRider = async (laundromatId: string, riderId: string) =>
  deleteDoc(doc(db, 'laundromats', laundromatId, 'riders', riderId));

// ─── Customers ────────────────────────────────────────────────────────────────
export const getCustomers = async (laundromatId: string) => {
  const snap = await getDocs(
    query(collection(db, 'customers'), where('laundromatId', '==', laundromatId)),
  ).catch(() => ({ docs: [] } as any as QuerySnapshot));
  return fromDocs<Customer>(snap);
};

// ─── Analytics ────────────────────────────────────────────────────────────────
export const getDashboardStats = async (userId: string): Promise<DashboardStats> => {
  const todayStart = new Date();
  todayStart.setHours(0, 0, 0, 0);

  try {
    const [allOrders, todayOrders, riders] = await Promise.all([
      getDocs(query(collection(db, 'orders'), where('laundromatId', '==', userId))).catch(() => ({ docs: [] } as any as QuerySnapshot)),
      getDocs(query(
        collection(db, 'orders'),
        where('laundromatId', '==', userId),
        where('createdAt', '>=', Timestamp.fromDate(todayStart)),
      )).catch(() => ({ docs: [] } as any as QuerySnapshot)),
      getDocs(collection(db, 'laundromats', userId, 'riders')).catch(() => ({ docs: [] } as any as QuerySnapshot)),
    ]);

    const orders       = fromDocs<Order>(allOrders);
    const todayList    = fromDocs<Order>(todayOrders);
    const riderList    = fromDocs<Rider>(riders);
    const delivered    = orders.filter(o => o.status === 'delivered');
    const pending      = orders.filter(o => !['delivered','cancelled'].includes(o.status));
    const revenue      = delivered.reduce((s, o) => s + (o.totalPrice || 0), 0);
    const revenueToday = todayList.filter(o => o.status === 'delivered').reduce((s, o) => s + (o.totalPrice || 0), 0);

    return {
      totalOrders:     orders.length,
      ordersToday:     todayList.length,
      revenue,
      revenueToday,
      activeRiders:    riderList.filter(r => r.isOnline).length,
      pendingOrders:   pending.length,
      completionRate:  orders.length ? Math.round((delivered.length / orders.length) * 100) : 0,
    };
  } catch (error) {
    console.error('Error fetching dashboard stats:', error);
    return {
      totalOrders: 0,
      ordersToday: 0,
      revenue: 0,
      revenueToday: 0,
      activeRiders: 0,
      pendingOrders: 0,
      completionRate: 0,
    };
  }
};
