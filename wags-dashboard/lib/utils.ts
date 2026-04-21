import { clsx, type ClassValue } from 'clsx';
import { twMerge } from 'tailwind-merge';
import { OrderStatus } from '@/types';

export function cn(...inputs: ClassValue[]) {
  return twMerge(clsx(inputs));
}

export function formatKES(amount: number): string {
  return new Intl.NumberFormat('en-KE', {
    style: 'currency',
    currency: 'KES',
    minimumFractionDigits: 0,
  }).format(amount);
}

export function formatDate(date: Date | string): string {
  return new Intl.DateTimeFormat('en-KE', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
    hour: '2-digit',
    minute: '2-digit',
  }).format(new Date(date));
}

export const ORDER_STATUS_LABEL: Record<OrderStatus, string> = {
  placed:             'Order Placed',
  assigned:           'Rider Assigned',
  picked_up:          'Picked Up',
  washing:            'Washing',
  out_for_delivery:   'Out for Delivery',
  delivered:          'Delivered',
  cancelled:          'Cancelled',
};

export const ORDER_STATUS_COLOR: Record<OrderStatus, string> = {
  placed:             'bg-blue-100 text-blue-700',
  assigned:           'bg-indigo-100 text-indigo-700',
  picked_up:          'bg-yellow-100 text-yellow-700',
  washing:            'bg-orange-100 text-orange-700',
  out_for_delivery:   'bg-purple-100 text-purple-700',
  delivered:          'bg-green-100 text-green-700',
  cancelled:          'bg-red-100 text-red-700',
};

export const ORDER_STATUS_STEPS: OrderStatus[] = [
  'placed', 'assigned', 'picked_up', 'washing', 'out_for_delivery', 'delivered',
];
