'use client';

import { useEffect, useState } from 'react';
import { useAuth } from '@/lib/auth-context';
import { subscribeToOrders, updateOrderStatus, assignRiderToOrder, getRiders, autoAssignNearestRider } from '@/lib/firestore';
import { Order, OrderStatus, Rider } from '@/types';
import { formatKES, formatDate, ORDER_STATUS_COLOR, ORDER_STATUS_LABEL, ORDER_STATUS_STEPS } from '@/lib/utils';
import { Search, Filter, RefreshCw, ChevronRight, User, Bike } from 'lucide-react';

const ALL_STATUSES: (OrderStatus | 'all')[] = [
  'all', 'placed', 'assigned', 'picked_up', 'washing', 'out_for_delivery', 'delivered', 'cancelled',
];

export default function OrdersPage() {
  const { laundromat, user } = useAuth();
  const [orders, setOrders]   = useState<Order[]>([]);
  const [riders, setRiders]   = useState<Rider[]>([]);
  const [filter, setFilter]   = useState<OrderStatus | 'all'>('all');
  const [search, setSearch]   = useState('');
  const [selected, setSelected] = useState<Order | null>(null);
  const [loading, setLoading]   = useState(true);

  useEffect(() => {
    if (!laundromat) return;
    getRiders(laundromat.id).then(setRiders);
    const unsub = subscribeToOrders(laundromat.id, o => {
      setOrders(o);
      setLoading(false);
    });
    return unsub;
  }, [laundromat]);

  const filtered = orders.filter(o => {
    const matchStatus = filter === 'all' || o.status === filter;
    const q = search.toLowerCase();
    const matchSearch = !q ||
      o.customerName.toLowerCase().includes(q) ||
      o.customerPhone.includes(q) ||
      o.id.includes(q);
    return matchStatus && matchSearch;
  });

  const advanceStatus = async (order: Order) => {
    const idx  = ORDER_STATUS_STEPS.indexOf(order.status);
    if (idx < 0 || idx >= ORDER_STATUS_STEPS.length - 1) return;
    const next = ORDER_STATUS_STEPS[idx + 1];
    await updateOrderStatus(order.id, next, user!.uid);
    setSelected(prev => prev?.id === order.id ? { ...prev, status: next } : prev);
  };

  const assignRider = async (orderId: string, rider: Rider) => {
    if (!laundromat) return;
    await assignRiderToOrder(orderId, rider.id, rider.name, laundromat.id);
  };

  return (
    <div className="flex gap-6 h-[calc(100vh-8rem)]">
      {/* Left: list */}
      <div className="flex-1 flex flex-col card p-0 overflow-hidden">
        {/* Toolbar */}
        <div className="p-4 border-b border-border space-y-3">
          <div className="flex items-center gap-2">
            <div className="relative flex-1">
              <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-text-muted" />
              <input
                className="w-full pl-9"
                placeholder="Search by name, phone, order ID…"
                value={search}
                onChange={e => setSearch(e.target.value)}
              />
            </div>
          </div>
          <div className="flex gap-1.5 overflow-x-auto pb-1">
            {ALL_STATUSES.map(s => (
              <button
                key={s}
                onClick={() => setFilter(s)}
                className={`px-3 py-1 rounded-full text-xs font-medium whitespace-nowrap transition
                  ${filter === s
                    ? 'bg-secondary text-white'
                    : 'bg-background text-text-secondary hover:bg-border'}`}
              >
                {s === 'all' ? 'All orders' : ORDER_STATUS_LABEL[s as OrderStatus]}
                <span className="ml-1 opacity-70">
                  {s === 'all' ? orders.length : orders.filter(o => o.status === s).length}
                </span>
              </button>
            ))}
          </div>
        </div>

        {/* Order rows */}
        <div className="flex-1 overflow-y-auto divide-y divide-background">
          {loading ? (
            <div className="flex items-center justify-center h-40">
              <RefreshCw className="w-6 h-6 text-text-muted animate-spin" />
            </div>
          ) : filtered.length === 0 ? (
            <div className="text-center py-16 text-text-muted">
              <p className="text-sm">No orders match this filter.</p>
            </div>
          ) : filtered.map(order => (
            <div
              key={order.id}
              onClick={() => setSelected(order)}
              className={`flex items-center gap-4 px-4 py-3 cursor-pointer hover:bg-background transition
                ${selected?.id === order.id ? 'bg-light-blue border-l-4 border-secondary' : ''}`}
            >
              <div className="flex-1 min-w-0">
                <div className="flex items-center gap-2">
                  <p className="font-medium text-text-primary text-sm">{order.customerName}</p>
                  <span className={`badge text-xs ${ORDER_STATUS_COLOR[order.status]}`}>
                    {ORDER_STATUS_LABEL[order.status]}
                  </span>
                </div>
                <p className="text-xs text-text-muted mt-0.5">
                  #{order.id.slice(-6).toUpperCase()} · {order.customerPhone}
                </p>
              </div>
              <div className="text-right flex-shrink-0">
                <p className="text-sm font-semibold text-text-primary">{formatKES(order.totalPrice)}</p>
                <p className="text-xs text-text-muted">
                  {order.createdAt?.toDate ? formatDate(order.createdAt.toDate()) : '—'}
                </p>
              </div>
              <ChevronRight className="w-4 h-4 text-border" />
            </div>
          ))}
        </div>
      </div>

      {/* Right: detail panel */}
      <div className="w-96 card overflow-y-auto flex-shrink-0">
        {!selected ? (
          <div className="flex flex-col items-center justify-center h-full text-text-muted">
            <ChevronRight className="w-10 h-10 mb-2 opacity-20" />
            <p className="text-sm">Select an order to view details</p>
          </div>
        ) : (
          <OrderDetail
            order={selected}
            riders={riders}
            onAdvance={() => advanceStatus(selected)}
            onAssignRider={(r) => assignRider(selected.id, r)}
            onAutoAssign={() => {
              if (selected) {
                autoAssignNearestRider(selected).then((rider) => {
                  if (rider) {
                    alert(`Automatically assigned to ${rider.name} (closest)`);
                  } else {
                    alert('No available riders found for auto-assignment.');
                  }
                });
              }
            }}
          />
        )}
      </div>
    </div>
  );
}

function OrderDetail({ order, riders, onAdvance, onAssignRider, onAutoAssign }: {
  order: Order;
  riders: Rider[];
  onAdvance: () => void;
  onAssignRider: (r: Rider) => void;
  onAutoAssign: () => void;
}) {
  const stepIdx  = ORDER_STATUS_STEPS.indexOf(order.status);
  const canAdvance = stepIdx >= 0 && stepIdx < ORDER_STATUS_STEPS.length - 1;
  const availableRiders = riders.filter(r => r.isAvailable);

  return (
    <div className="space-y-5">
      <div>
        <p className="text-xs text-text-muted font-mono">#{order.id.slice(-6).toUpperCase()}</p>
        <h3 className="text-lg font-bold text-text-primary mt-0.5">{order.customerName}</h3>
        <p className="text-sm text-text-muted">{order.customerPhone}</p>
      </div>

      {/* Progress bar */}
      <div>
        <p className="text-xs font-medium text-text-muted mb-2">Order progress</p>
        <div className="flex gap-1">
          {ORDER_STATUS_STEPS.map((s, i) => (
            <div
              key={s}
              className={`h-1.5 flex-1 rounded-full transition-all
                ${i <= stepIdx ? 'bg-secondary' : 'bg-border'}`}
            />
          ))}
        </div>
        <p className="text-xs text-secondary font-medium mt-1.5">
          {ORDER_STATUS_LABEL[order.status]}
        </p>
      </div>

      {/* Details */}
      <div className="space-y-2 text-sm">
        <Row label="Pickup"   value={order.pickupAddress} />
        <Row label="Delivery" value={order.deliveryAddress} />
        <Row label="Weight"   value={`${order.totalWeight} kg`} />
        <Row label="Payment"  value={`${order.paymentMethod.toUpperCase()} — ${order.paymentStatus}`} />
        <Row label="Total"    value={formatKES(order.totalPrice)} bold />
      </div>

      {/* Items */}
      {order.items?.length > 0 && (
        <div>
          <p className="text-xs font-medium text-text-muted mb-2">Items</p>
          <div className="space-y-1">
            {order.items.map((item, i) => (
              <div key={i} className="flex justify-between text-sm">
                <span className="text-text-secondary">{item.serviceName} × {item.quantity}</span>
                <span className="text-text-primary font-medium">{formatKES(item.total)}</span>
              </div>
            ))}
          </div>
        </div>
      )}

      {/* Assign rider */}
      {!order.riderId && order.status === 'placed' && availableRiders.length > 0 && (
        <div className="space-y-3">
          <div>
            <p className="text-xs font-medium text-text-muted mb-2">Smart Assignment</p>
            <button 
              onClick={onAutoAssign}
              className="w-full flex items-center justify-center gap-2 px-4 py-2.5 bg-secondary text-white rounded-xl shadow-lg shadow-blue-500/20 hover:bg-blue-600 transition font-medium text-sm"
            >
              <RefreshCw className="w-4 h-4 animate-spin-slow" />
              Auto-Assign Nearest Rider
            </button>
          </div>
          
          <div>
            <p className="text-xs font-medium text-text-muted mb-2">Manual assignment</p>
            <div className="space-y-1">
              {availableRiders.map(r => (
                <button
                  key={r.id}
                  onClick={() => onAssignRider(r)}
                  className="w-full flex items-center gap-2 px-3 py-2 rounded-lg border border-border hover:border-secondary hover:bg-light-blue transition text-sm text-left"
                >
                  <Bike className="w-4 h-4 text-success" />
                  <span className="flex-1 font-medium">{r.name}</span>
                  <span className="text-xs text-success">Available</span>
                </button>
              ))}
            </div>
          </div>
        </div>
      )}

      {order.riderId && (
        <div className="flex items-center gap-2 bg-green-50 rounded-xl p-3">
          <Bike className="w-4 h-4 text-success" />
          <div>
            <p className="text-xs text-text-muted">Assigned rider</p>
            <p className="text-sm font-medium text-text-primary">{order.riderName}</p>
          </div>
        </div>
      )}

      {/* Advance */}
      {canAdvance && (
        <button onClick={onAdvance} className="btn-primary w-full">
          Mark as: {ORDER_STATUS_LABEL[ORDER_STATUS_STEPS[stepIdx + 1]]}
        </button>
      )}
      {order.status === 'delivered' && (
        <div className="flex items-center gap-2 text-success bg-green-50 rounded-xl p-3">
          <span className="text-lg">✓</span>
          <p className="text-sm font-medium">Order delivered successfully</p>
        </div>
      )}
    </div>
  );
}

function Row({ label, value, bold }: { label: string; value: string; bold?: boolean }) {
  return (
    <div className="flex gap-2">
      <span className="text-text-muted w-20 flex-shrink-0">{label}</span>
      <span className={bold ? 'font-semibold text-text-primary' : 'text-text-secondary'}>{value}</span>
    </div>
  );
}
