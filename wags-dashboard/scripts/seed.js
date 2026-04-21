/**
 * WAGS 2026 — Comprehensive Firebase seed script
 * Run: node scripts/seed.js
 * 
 * Creates: 3 Laundromats, 3 Riders each, 3 Customers each, 5+ Orders each,
 *          Payment records, Status histories, and realistic Nairobi geo-data.
 */

const admin = require('firebase-admin');
const path = require('path');

// Use the service account key file directly
const serviceAccount = require(
  path.resolve('C:/Users/SPIROL/Desktop/wags-4a99a-firebase-adminsdk-fbsvc-490fc8fec8.json')
);

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });
}

const db = admin.firestore();
const GeoPoint = admin.firestore.GeoPoint;
const Timestamp = admin.firestore.Timestamp;
const FieldValue = admin.firestore.FieldValue;

// ─── Nairobi Locations ──────────────────────────────────────────────────────
const NAIROBI = {
  westlands:   { lat: -1.2676, lng: 36.8108 },
  kilimani:    { lat: -1.2921, lng: 36.7851 },
  lavington:   { lat: -1.2783, lng: 36.7735 },
  upperhill:   { lat: -1.2940, lng: 36.8183 },
  kileleshwa:  { lat: -1.2784, lng: 36.7818 },
  parklands:   { lat: -1.2598, lng: 36.8194 },
  hurlingham:  { lat: -1.2942, lng: 36.7960 },
  karen:       { lat: -1.3190, lng: 36.7085 },
  langata:     { lat: -1.3462, lng: 36.7544 },
  southB:      { lat: -1.3112, lng: 36.8405 },
  southC:      { lat: -1.3020, lng: 36.8352 },
  cbd:         { lat: -1.2864, lng: 36.8172 },
};

// Helper: random offset around a point (within ~1-2 km)
const jitter = (loc, spread = 0.008) => new GeoPoint(
  loc.lat + (Math.random() - 0.5) * spread,
  loc.lng + (Math.random() - 0.5) * spread,
);

const randomInt = (min, max) => Math.floor(Math.random() * (max - min + 1)) + min;
const pick = (arr) => arr[Math.floor(Math.random() * arr.length)];
const uuid = () => Math.random().toString(36).substring(2, 10);

// ─── Data Definitions ───────────────────────────────────────────────────────

const LAUNDROMATS = [
  {
    id: 'laundromat_westlands_001',
    name: 'Sunshine Laundry – Westlands',
    ownerEmail: 'sunshine@wags2026.com',
    phone: '+254712345678',
    address: 'Westlands Square, Westlands Road, Nairobi',
    location: NAIROBI.westlands,
    imageUrl: 'https://images.unsplash.com/photo-1545173168-9f1947eebb7f?w=400',
    rating: 4.7,
    reviewCount: 124,
    subscriptionPlan: 'growth',
  },
  {
    id: 'laundromat_kilimani_002',
    name: 'FreshPress Laundromat – Kilimani',
    ownerEmail: 'freshpress@wags2026.com',
    phone: '+254723456789',
    address: 'Kilimani Mall, Argwings Kodhek Rd, Nairobi',
    location: NAIROBI.kilimani,
    imageUrl: 'https://images.unsplash.com/photo-1517677208171-0bc6725a3e60?w=400',
    rating: 4.5,
    reviewCount: 89,
    subscriptionPlan: 'starter',
  },
  {
    id: 'laundromat_lavington_003',
    name: 'CleanWave Laundry – Lavington',
    ownerEmail: 'cleanwave@wags2026.com',
    phone: '+254734567890',
    address: 'Lavington Green, James Gichuru Rd, Nairobi',
    location: NAIROBI.lavington,
    imageUrl: 'https://images.unsplash.com/photo-1582735689369-4fe89db7114c?w=400',
    rating: 4.8,
    reviewCount: 156,
    subscriptionPlan: 'enterprise',
  },
];

const SERVICES = [
  { id: 'svc-wash-fold', name: 'Wash & Fold',     pricePerKg: 150, turnaroundHours: 24, icon: '🧺' },
  { id: 'svc-dry-clean', name: 'Dry Cleaning',    pricePerKg: 400, turnaroundHours: 48, icon: '👔' },
  { id: 'svc-iron',      name: 'Iron & Press',    pricePerKg: 100, turnaroundHours: 12, icon: '👕' },
  { id: 'svc-duvet',     name: 'Duvet Cleaning',  pricePerKg: 250, turnaroundHours: 48, icon: '🛏️' },
  { id: 'svc-express',   name: 'Express Wash',    pricePerKg: 250, turnaroundHours: 6,  icon: '⚡' },
];

const RIDERS_DATA = [
  // Westlands riders
  [
    { name: 'James Otieno',   phone: '+254722111111', vehicleType: 'motorcycle', vehiclePlate: 'KBX 456A', nearLoc: NAIROBI.parklands },
    { name: 'Grace Nyambura', phone: '+254722222222', vehicleType: 'motorcycle', vehiclePlate: 'KCD 123B', nearLoc: NAIROBI.westlands },
    { name: 'Dennis Kibet',   phone: '+254722333333', vehicleType: 'bicycle',    vehiclePlate: '',          nearLoc: NAIROBI.kileleshwa },
  ],
  // Kilimani riders
  [
    { name: 'Mary Wanjiru',   phone: '+254733111111', vehicleType: 'motorcycle', vehiclePlate: 'KDA 789C', nearLoc: NAIROBI.hurlingham },
    { name: 'Kevin Odhiambo', phone: '+254733222222', vehicleType: 'motorcycle', vehiclePlate: 'KBZ 654D', nearLoc: NAIROBI.kilimani },
    { name: 'Faith Mwende',   phone: '+254733333333', vehicleType: 'bicycle',    vehiclePlate: '',          nearLoc: NAIROBI.upperhill },
  ],
  // Lavington riders
  [
    { name: 'Peter Kamau',    phone: '+254744111111', vehicleType: 'motorcycle', vehiclePlate: 'KDA 321E', nearLoc: NAIROBI.lavington },
    { name: 'Sharon Akinyi',  phone: '+254744222222', vehicleType: 'motorcycle', vehiclePlate: 'KBY 987F', nearLoc: NAIROBI.karen },
    { name: 'Brian Maina',    phone: '+254744333333', vehicleType: 'bicycle',    vehiclePlate: '',          nearLoc: NAIROBI.langata },
  ],
];

const CUSTOMERS_DATA = [
  // Westlands customers
  [
    { name: 'Alice Muthoni',  phone: '+254700111111', email: 'alice.muthoni@gmail.com',  address: 'Parklands Heights, Nairobi',  loc: NAIROBI.parklands },
    { name: 'Bob Kipchoge',   phone: '+254700222222', email: 'bob.kipchoge@gmail.com',   address: 'Westlands Avenue, Nairobi',   loc: NAIROBI.westlands },
    { name: 'Carol Achieng',  phone: '+254700333333', email: 'carol.achieng@gmail.com',  address: 'Kileleshwa Ring Rd, Nairobi',  loc: NAIROBI.kileleshwa },
  ],
  // Kilimani customers
  [
    { name: 'David Njoroge',  phone: '+254700444444', email: 'david.njoroge@gmail.com',  address: 'Hurlingham Court, Nairobi',    loc: NAIROBI.hurlingham },
    { name: 'Eve Wambui',     phone: '+254700555555', email: 'eve.wambui@gmail.com',     address: 'Upper Hill Towers, Nairobi',   loc: NAIROBI.upperhill },
    { name: 'Frank Otieno',   phone: '+254700666666', email: 'frank.otieno@gmail.com',   address: 'CBD Plaza, Nairobi',           loc: NAIROBI.cbd },
  ],
  // Lavington customers
  [
    { name: 'Grace Chebet',   phone: '+254700777777', email: 'grace.chebet@gmail.com',   address: 'Karen Plains, Nairobi',        loc: NAIROBI.karen },
    { name: 'Henry Mutua',    phone: '+254700888888', email: 'henry.mutua@gmail.com',    address: 'Langata South, Nairobi',       loc: NAIROBI.langata },
    { name: 'Irene Njeri',    phone: '+254700999999', email: 'irene.njeri@gmail.com',    address: 'South B Estate, Nairobi',      loc: NAIROBI.southB },
  ],
];

const ORDER_STATUSES = ['placed', 'assigned', 'picked_up', 'washing', 'out_for_delivery', 'delivered'];
const PAYMENT_METHODS = ['mpesa', 'cash', 'card'];

// Build a status history from initial to the target status
function buildStatusHistory(targetStatus) {
  const steps = ORDER_STATUSES.slice(0, ORDER_STATUSES.indexOf(targetStatus) + 1);
  const baseTime = Date.now() - randomInt(1, 72) * 3600 * 1000; // up to 3 days ago
  return steps.map((s, i) => ({
    status: s,
    timestamp: Timestamp.fromMillis(baseTime + i * randomInt(600000, 3600000)),
    updatedBy: i === 0 ? 'customer_app' : 'dashboard',
  }));
}

// ─── SEED FUNCTION ──────────────────────────────────────────────────────────
async function seed() {
  console.log('🌱 WAGS 2026 — Seeding comprehensive demo data...\n');

  // ── 1. Laundromats ──────────────────────────────────────────────────────
  for (const laundromat of LAUNDROMATS) {
    await db.collection('laundromats').doc(laundromat.id).set({
      name:               laundromat.name,
      ownerEmail:         laundromat.ownerEmail,
      phone:              laundromat.phone,
      address:            laundromat.address,
      location:           new GeoPoint(laundromat.location.lat, laundromat.location.lng),
      imageUrl:           laundromat.imageUrl,
      rating:             laundromat.rating,
      reviewCount:        laundromat.reviewCount,
      subscriptionPlan:   laundromat.subscriptionPlan,
      subscriptionStatus: 'active',
      isActive:           true,
      businessHours: {
        monday:    { open: '07:00', close: '20:00', closed: false },
        tuesday:   { open: '07:00', close: '20:00', closed: false },
        wednesday: { open: '07:00', close: '20:00', closed: false },
        thursday:  { open: '07:00', close: '20:00', closed: false },
        friday:    { open: '07:00', close: '20:00', closed: false },
        saturday:  { open: '08:00', close: '18:00', closed: false },
        sunday:    { open: '09:00', close: '15:00', closed: false },
      },
      services: SERVICES,
      createdAt: FieldValue.serverTimestamp(),
      updatedAt: FieldValue.serverTimestamp(),
    });
  }
  console.log('✅ 3 Laundromats created');

  // ── 2. Riders (3 per laundromat = 9 total) ─────────────────────────────
  const allRiderIds = []; // [laundromatIndex][riderIndex] = docId
  for (let li = 0; li < LAUNDROMATS.length; li++) {
    const laundromatId = LAUNDROMATS[li].id;
    const riderIds = [];
    for (const rider of RIDERS_DATA[li]) {
      const ref = await db.collection('laundromats').doc(laundromatId)
        .collection('riders').add({
          name:            rider.name,
          phone:           rider.phone,
          vehicleType:     rider.vehicleType,
          vehiclePlate:    rider.vehiclePlate,
          laundromatId:    laundromatId,
          isAvailable:     true,
          isOnline:        true,
          currentLocation: jitter(rider.nearLoc, 0.005),
          rating:          parseFloat((4.0 + Math.random() * 0.9).toFixed(1)),
          completedOrders: randomInt(20, 350),
          earnings: {
            today: randomInt(500, 3500),
            week:  randomInt(5000, 18000),
            total: randomInt(50000, 250000),
          },
          createdAt: FieldValue.serverTimestamp(),
        });
      riderIds.push({ id: ref.id, name: rider.name });
    }
    allRiderIds.push(riderIds);
  }
  console.log('✅ 9 Riders created (3 per laundromat)');

  // ── 3. Customers (3 per laundromat = 9 total) ──────────────────────────
  const allCustomerIds = [];
  for (let li = 0; li < LAUNDROMATS.length; li++) {
    const laundromatId = LAUNDROMATS[li].id;
    const customerIds = [];
    for (const cust of CUSTOMERS_DATA[li]) {
      const ref = await db.collection('customers').add({
        name:            cust.name,
        phone:           cust.phone,
        email:           cust.email,
        laundromatId:    laundromatId,
        defaultAddress:  cust.address,
        defaultLocation: jitter(cust.loc, 0.003),
        photoUrl:        `https://api.dicebear.com/7.x/initials/svg?seed=${encodeURIComponent(cust.name)}`,
        wallet:          randomInt(0, 5000),
        totalOrders:     randomInt(2, 25),
        loyaltyPoints:   randomInt(50, 1200),
        createdAt:       FieldValue.serverTimestamp(),
      });
      customerIds.push({ id: ref.id, ...cust });
    }
    allCustomerIds.push(customerIds);
  }
  console.log('✅ 9 Customers created (3 per laundromat)');

  // ── 4. Orders (5+ per laundromat = 15+ total) ──────────────────────────
  let totalOrders = 0;
  for (let li = 0; li < LAUNDROMATS.length; li++) {
    const laundromatId = LAUNDROMATS[li].id;
    const laundromatLoc = LAUNDROMATS[li].location;
    const riders = allRiderIds[li];
    const customers = allCustomerIds[li];

    // Create 5 orders per laundromat
    for (let oi = 0; oi < 5; oi++) {
      const customer = pick(customers);
      const status = ORDER_STATUSES[Math.min(oi, ORDER_STATUSES.length - 1)]; // spread across statuses
      const rider = (status !== 'placed') ? pick(riders) : null;
      const weight = randomInt(2, 15);
      const svcCount = randomInt(1, 3);
      const selectedServices = [];
      const usedSvcs = new Set();

      for (let si = 0; si < svcCount; si++) {
        let svc;
        do { svc = pick(SERVICES); } while (usedSvcs.has(svc.id));
        usedSvcs.add(svc.id);
        const qty = randomInt(1, 4);
        selectedServices.push({
          serviceId:   svc.id,
          serviceName: svc.name,
          quantity:    qty,
          unitPrice:   svc.pricePerKg,
          total:       qty * svc.pricePerKg * weight,
        });
      }

      const totalPrice = selectedServices.reduce((sum, s) => sum + s.total, 0);
      const paymentMethod = pick(PAYMENT_METHODS);
      const paymentStatus = status === 'delivered' ? 'paid' : (status === 'placed' ? 'pending' : pick(['pending', 'paid']));

      const statusHistory = buildStatusHistory(status);
      const createdAt = statusHistory[0].timestamp;

      const orderData = {
        laundromatId,
        customerId:      customer.id,
        customerName:    customer.name,
        customerPhone:   customer.phone,
        pickupAddress:   customer.address,
        pickupLocation:  jitter(customer.loc, 0.002),
        deliveryAddress: customer.address,
        deliveryLocation: jitter(customer.loc, 0.002),
        items:           selectedServices,
        totalWeight:     weight,
        totalPrice,
        paymentMethod,
        paymentStatus,
        status,
        statusHistory,
        specialInstructions: pick([
          '', '', '',  // most orders have no special instructions
          'Handle with care – silk',
          'Please use cold water',
          'Separate whites from colors',
          'Extra starch on shirts',
          'Fragrance-free detergent please',
        ]),
        createdAt,
        updatedAt: statusHistory[statusHistory.length - 1].timestamp,
      };

      if (rider) {
        orderData.riderId = rider.id;
        orderData.riderName = rider.name;
      }

      if (status === 'delivered') {
        orderData.deliveredAt = statusHistory[statusHistory.length - 1].timestamp;
      }

      await db.collection('orders').add(orderData);
      totalOrders++;
    }
  }
  console.log(`✅ ${totalOrders} Orders created (5 per laundromat)`);

  // ── 5. Payments collection (for delivered orders) ──────────────────────
  // Query all delivered orders and create payment records
  const deliveredSnap = await db.collection('orders').where('status', '==', 'delivered').get();
  let paymentCount = 0;
  for (const orderDoc of deliveredSnap.docs) {
    const order = orderDoc.data();
    await db.collection('payments').add({
      orderId:        orderDoc.id,
      laundromatId:   order.laundromatId,
      customerId:     order.customerId,
      customerName:   order.customerName,
      amount:         order.totalPrice,
      method:         order.paymentMethod,
      status:         'completed',
      mpesaRef:       order.paymentMethod === 'mpesa' ? `WGS${uuid().toUpperCase()}` : null,
      paidAt:         order.deliveredAt || Timestamp.now(),
      createdAt:      FieldValue.serverTimestamp(),
    });
    paymentCount++;
  }
  console.log(`✅ ${paymentCount} Payment records created`);

  // ── 6. Notifications (sample) ──────────────────────────────────────────
  const notifTemplates = [
    { title: 'Order Picked Up',       body: 'Your laundry has been picked up by the rider.' },
    { title: 'Washing In Progress',   body: 'Your clothes are being washed right now.' },
    { title: 'Out For Delivery',      body: 'Your fresh laundry is on its way!' },
    { title: 'Order Delivered',       body: 'Your laundry has been delivered. Enjoy!' },
    { title: 'New Promo!',            body: 'Get 20% off your next wash. Use code WAGS20.' },
  ];

  let notifCount = 0;
  for (const customers of allCustomerIds) {
    for (const cust of customers) {
      const notif = pick(notifTemplates);
      await db.collection('notifications').add({
        recipientId:  cust.id,
        recipientType: 'customer',
        title:        notif.title,
        body:         notif.body,
        read:         Math.random() > 0.5,
        createdAt:    FieldValue.serverTimestamp(),
      });
      notifCount++;
    }
  }
  console.log(`✅ ${notifCount} Notifications created`);

  // ── Summary ────────────────────────────────────────────────────────────
  console.log('\n🎉 Seed complete!');
  console.log('┌─────────────────────────────────────┐');
  console.log('│  3 Laundromats                      │');
  console.log('│  9 Riders (3 per laundromat)        │');
  console.log('│  9 Customers (3 per laundromat)     │');
  console.log(`│  ${totalOrders} Orders (5 per laundromat)         │`);
  console.log(`│  ${paymentCount} Payments                         │`);
  console.log(`│  ${notifCount} Notifications                     │`);
  console.log('└─────────────────────────────────────┘');
  console.log('\nLaundromat IDs for Dashboard login:');
  LAUNDROMATS.forEach(l => console.log(`  • ${l.id}  →  ${l.name}`));

  process.exit(0);
}

seed().catch(err => { console.error('❌ Seed failed:', err); process.exit(1); });
