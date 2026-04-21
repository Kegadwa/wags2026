import { NextRequest, NextResponse } from 'next/server';
import { adminDb } from '@/lib/firebase-admin';
import { Timestamp } from 'firebase-admin/firestore';

// M-Pesa Daraja will POST here after STK push result
export async function POST(req: NextRequest) {
  try {
    const body = await req.json();
    const { Body } = body;

    if (!Body?.stkCallback) {
      return NextResponse.json({ message: 'Invalid payload' }, { status: 400 });
    }

    const callback   = Body.stkCallback;
    const resultCode = callback.ResultCode;
    const checkoutId = callback.CheckoutRequestID;

    // Find the order linked to this checkout
    const ordersRef = adminDb.collection('orders');
    const snap      = await ordersRef.where('mpesaCheckoutRequestId', '==', checkoutId).limit(1).get();

    if (snap.empty) {
      console.warn('[M-Pesa webhook] No order found for', checkoutId);
      return NextResponse.json({ message: 'Order not found' }, { status: 200 });
    }

    const orderDoc = snap.docs[0];

    if (resultCode === 0) {
      // Payment successful
      const items       = callback.CallbackMetadata?.Item ?? [];
      const receipt     = items.find((i: any) => i.Name === 'MpesaReceiptNumber')?.Value ?? '';
      const amount      = items.find((i: any) => i.Name === 'Amount')?.Value ?? 0;
      const phone       = items.find((i: any) => i.Name === 'PhoneNumber')?.Value ?? '';

      await orderDoc.ref.update({
        paymentStatus:       'paid',
        mpesaReceiptNumber:  receipt,
        mpesaAmount:         amount,
        mpesaPhone:          String(phone),
        updatedAt:           Timestamp.now(),
      });

      console.log('[M-Pesa] Payment confirmed:', receipt, 'for order', orderDoc.id);
    } else {
      // Payment failed / cancelled
      await orderDoc.ref.update({
        paymentStatus: 'failed',
        mpesaResultCode: resultCode,
        mpesaResultDesc: callback.ResultDesc,
        updatedAt:       Timestamp.now(),
      });

      console.log('[M-Pesa] Payment failed:', callback.ResultDesc, 'for order', orderDoc.id);
    }

    // Always return 200 to Safaricom
    return NextResponse.json({ ResultCode: 0, ResultDesc: 'Accepted' });
  } catch (err) {
    console.error('[M-Pesa webhook] Error:', err);
    return NextResponse.json({ ResultCode: 0, ResultDesc: 'Accepted' });
  }
}
