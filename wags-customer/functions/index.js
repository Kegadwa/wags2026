const functions = require("firebase-functions");
const admin = require("firebase-admin");
admin.initializeApp();

/**
 * Automatically assigns a rider to a new order.
 * This is the server-authoritative way to handle assignments.
 */
exports.onOrderCreated = functions.firestore
    .document("orders/{orderId}")
    .onCreate(async (snapshot, context) => {
      const orderData = snapshot.data();
      const orderId = context.params.orderId;

      console.log(`Processing new order: ${orderId}`);

      // 1. Logic to find the best rider (e.g., nearest, available)
      // For MVP: Find the first available rider in the same area
      const availableRiders = await admin.firestore()
          .collection("riders")
          .where("isOnline", "==", true)
          .where("isAvailable", "==", true)
          .limit(1)
          .get();

      if (availableRiders.empty) {
        console.log(`No available riders for order ${orderId}`);
        return null;
      }

      const rider = availableRiders.docs[0];
      const riderId = rider.id;

      console.log(`Assigning rider ${riderId} to order ${orderId}`);

      // 2. Atomically update the order and the rider
      const batch = admin.firestore().batch();

      batch.update(snapshot.ref, {
        riderId: riderId,
        status: "assigned",
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      batch.update(rider.ref, {
        isAvailable: false,
        currentOrderId: orderId,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });

      return batch.commit();
    });

/**
 * Cleanup function to mark riders as offline/available if they disconnect
 * or if a heart-beat is missed (Dead Man's Switch).
 */
exports.riderHeartbeatMonitor = functions.pubsub
    .schedule("every 5 minutes")
    .onRun(async (context) => {
      const threshold = Date.now() - (10 * 60 * 1000); // 10 mins
      const inactiveRiders = await admin.firestore()
          .collection("riders")
          .where("isOnline", "==", true)
          .where("lastLocationUpdate", "<", admin.firestore.Timestamp.fromMillis(threshold))
          .get();

      const batch = admin.firestore().batch();
      inactiveRiders.forEach(doc => {
        batch.update(doc.ref, {
          isOnline: false,
          isAvailable: false,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        });
      });

      return batch.commit();
    });
