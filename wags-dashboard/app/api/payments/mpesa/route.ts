import { NextRequest, NextResponse } from 'next/server';
import { initiateStkPush } from '@/lib/mpesa';
import { adminDb } from '@/lib/firebase-admin';
import { Timestamp } from 'firebase-admin/firestore';

export async function POST(req: NextRequest) {
  try {
    const { orderId, phone, amount } = await req.json();

    if (!orderId || !phone || !amount) {
      return NextResponse.json({ error: 'orderId, phone, and amount are required' }, { status: 400 });
    }

    // Normalise phone: 07XX → 2547XX
    const normalised = phone.startsWith('07')
      ? `254${phone.slice(1)}`
      : phone.startsWith('+')
        ? phone.slice(1)
        : phone;

    const result = await initiateStkPush({
      phone:       normalised,
      amount,
      orderId,
      description: `WAGS laundry order ${orderId.slice(-6).toUpperCase()}`,
    });

    if (!result.success) {
      return NextResponse.json({ error: result.error }, { status: 502 });
    }

    // Store checkout request ID on the order for webhook matching
    await adminDb.collection('orders').doc(orderId).update({
      mpesaCheckoutRequestId: result.checkoutRequestId,
      mpesaMerchantRequestId: result.merchantRequestId,
      paymentStatus:          'pending',
      updatedAt:              Timestamp.now(),
    });

    return NextResponse.json({ success: true, checkoutRequestId: result.checkoutRequestId });
  } catch (err) {
    console.error('[STK Push] Error:', err);
    return NextResponse.json({ error: 'Internal server error' }, { status: 500 });
  }
}
