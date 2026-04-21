'use client';

import { useEffect, useState } from 'react';
import { useAuth } from '@/lib/auth-context';
import { getDashboardStats, subscribeToOrders } from '@/lib/firestore';
import { DashboardStats, Order } from '@/types';
import { formatKES, formatDate, ORDER_STATUS_COLOR, ORDER_STATUS_LABEL } from '@/lib/utils';
import {
  ShoppingBag, TrendingUp, Bike, Clock,
  CheckCircle, AlertCircle, RefreshCw,
} from 'lucide-react';

export default function DashboardPage() {
  const { laundromat, user, loading: authLoading, error: authError } = useAuth();
  const [stats, setStats]   = useState<DashboardStats | null>(null);
  const [orders, setOrders] = useState<Order[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    if (authLoading || authError) return; // Wait for auth or skip on error
    if (!laundromat?.id) {
      setLoading(false);
      return;
    }

    // Fetch stats
    getDashboardStats(laundromat.id).then(s => {
      setStats(s);
      setLoading(false);
    }).catch(err => {
      console.error('Error fetching stats:', err);
      setStats({
        totalOrders: 0,
        ordersToday: 0,
        revenue: 0,
        revenueToday: 0,
        activeRiders: 0,
        pendingOrders: 0,
        completionRate: 0,
      });
      setLoading(false);
    });

    // Subscribe to orders
    const unsub = subscribeToOrders(laundromat.id, o => setOrders(o));
    return unsub;
  }, [laundromat?.id, authLoading]);

  // Error state
  if (authError) {
    return (
      <div className="flex flex-col items-center justify-center min-h-[60vh] text-center p-4">
        <div className="w-16 h-16 bg-error bg-opacity-10 rounded-full flex items-center justify-center mb-4">
          <AlertCircle className="w-8 h-8 text-error" />
        </div>
        <h3 className="text-xl font-bold text-text-primary mb-2">Connection Error</h3>
        <p className="text-text-secondary max-w-md mb-6">
          {authError.includes('offline') 
            ? 'We are having trouble connecting to the server. Please check your connection or firewall.'
            : authError}
        </p>
        <button 
          onClick={() => window.location.reload()}
          className="btn-primary"
        >
          <RefreshCw className="w-4 h-4 mr-2" />
          Retry Connection
        </button>
      </div>
    );
  }

  // Still loading auth
  if (authLoading || (loading && laundromat)) {
    return <LoadingSkeleton />;
  }

  // Not logged in or no profile
  if (!laundromat) {
    return (
      <div className="flex flex-col items-center justify-center min-h-[60vh] text-center p-4">
        <ShoppingBag className="w-12 h-12 text-text-muted mb-4 opacity-20" />
        <h3 className="text-lg font-semibold text-text-primary">Profile not found</h3>
        <p className="text-text-secondary mt-2">
          We couldn't find a business profile for your account.
        </p>
        <button 
          onClick={() => window.location.href = '/auth/register'}
          className="btn-primary mt-6"
        >
          Complete Registration
        </button>
      </div>
    );
  }

  const recentOrders = orders.slice(0, 8);

  return (
    <div className="space-y-6">
      {/* Welcome */}
      <div>
        <h2 className="text-2xl font-bold text-text-primary">
          Good {getGreeting()}, {laundromat?.name} 👋
        </h2>
        <p className="text-text-secondary text-sm mt-1">Here's what's happening today.</p>
      </div>

      {/* Stat cards */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <StatCard
          label="Total Orders"
          value={stats?.totalOrders ?? 0}
          sub={`${stats?.ordersToday ?? 0} today`}
          icon={<ShoppingBag className="w-5 h-5 text-secondary" />}
          bg="bg-light-blue"
        />
        <StatCard
          label="Revenue"
          value={formatKES(stats?.revenue ?? 0)}
          sub={`${formatKES(stats?.revenueToday ?? 0)} today`}
          icon={<TrendingUp className="w-5 h-5 text-success" />}
          bg="bg-green-100"
        />
        <StatCard
          label="Active Riders"
          value={stats?.activeRiders ?? 0}
          sub="Online now"
          icon={<Bike className="w-5 h-5 text-purple-600" />}
          bg="bg-purple-100"
        />
        <StatCard
          label="Pending Orders"
          value={stats?.pendingOrders ?? 0}
          sub={`${stats?.completionRate ?? 0}% completion rate`}
          icon={<Clock className="w-5 h-5 text-warning" />}
          bg="bg-yellow-100"
        />
      </div>

      {/* Order lifecycle */}
      <div className="card">
        <h3 className="font-semibold text-text-primary mb-4">Order lifecycle</h3>
        <div className="flex items-center gap-0 overflow-x-auto pb-2">
          {LIFECYCLE.map((step, i) => (
            <div key={step.status} className="flex items-center">
              <div className="flex flex-col items-center min-w-[100px]">
                <div className={`w-8 h-8 rounded-full flex items-center justify-center text-xs font-bold ${step.color}`}>
                  {i + 1}
                </div>
                <p className="text-xs text-text-secondary mt-1 text-center leading-tight">{step.label}</p>
              </div>
              {i < LIFECYCLE.length - 1 && (
                <div className="w-8 h-0.5 bg-border mx-1 flex-shrink-0" />
              )}
            </div>
          ))}
        </div>
      </div>

      {/* Recent orders */}
      <div className="card">
        <div className="flex items-center justify-between mb-4">
          <h3 className="font-semibold text-text-primary">Recent orders</h3>
          <a href="/dashboard/orders" className="text-sm text-secondary hover:underline">View all →</a>
        </div>
        {recentOrders.length === 0 ? (
          <div className="text-center py-10 text-text-muted">
            <ShoppingBag className="w-10 h-10 mx-auto mb-2 opacity-30" />
            <p className="text-sm">No orders yet. Share your laundromat link to get started.</p>
          </div>
        ) : (
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead>
                <tr className="border-b border-border">
                  {['Order ID', 'Customer', 'Amount', 'Status', 'Date'].map(h => (
                    <th key={h} className="text-left py-2 px-3 text-xs font-medium text-text-muted">{h}</th>
                  ))}
                </tr>
              </thead>
              <tbody className="divide-y divide-background">
                {recentOrders.map(order => (
                  <tr key={order.id} className="hover:bg-background cursor-pointer"
                    onClick={() => window.location.href = `/dashboard/orders/${order.id}`}>
                    <td className="py-2.5 px-3 font-mono text-xs text-text-muted">
                      #{order.id.slice(-6).toUpperCase()}
                    </td>
                    <td className="py-2.5 px-3 font-medium text-text-primary">{order.customerName}</td>
                    <td className="py-2.5 px-3 text-text-secondary">{formatKES(order.totalPrice)}</td>
                    <td className="py-2.5 px-3">
                      <span className={`badge ${ORDER_STATUS_COLOR[order.status]}`}>
                        {ORDER_STATUS_LABEL[order.status]}
                      </span>
                    </td>
                    <td className="py-2.5 px-3 text-text-muted text-xs">
                      {order.createdAt?.toDate ? formatDate(order.createdAt.toDate()) : '—'}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </div>
    </div>
  );
}

function StatCard({ label, value, sub, icon, bg }: {
  label: string; value: string | number; sub: string; icon: React.ReactNode; bg: string;
}) {
  return (
    <div className="card">
      <div className={`w-10 h-10 ${bg} rounded-xl flex items-center justify-center mb-3`}>
        {icon}
      </div>
      <p className="text-2xl font-bold text-text-primary">{value}</p>
      <p className="text-xs font-medium text-text-muted mt-0.5">{label}</p>
      <p className="text-xs text-text-muted mt-1">{sub}</p>
    </div>
  );
}

function LoadingSkeleton() {
  return (
    <div className="space-y-6 animate-pulse">
      <div className="h-8 bg-border rounded w-64" />
      <div className="grid grid-cols-4 gap-4">
        {[...Array(4)].map((_, i) => (
          <div key={i} className="card h-28 bg-background" />
        ))}
      </div>
      <div className="card h-48 bg-background" />
    </div>
  );
}

function getGreeting() {
  const h = new Date().getHours();
  if (h < 12) return 'morning';
  if (h < 17) return 'afternoon';
  return 'evening';
}

const LIFECYCLE = [
  { status: 'placed',           label: 'Placed',          color: 'bg-blue-100 text-blue-700' },
  { status: 'assigned',         label: 'Assigned',         color: 'bg-indigo-100 text-indigo-700' },
  { status: 'picked_up',        label: 'Picked up',        color: 'bg-yellow-100 text-yellow-700' },
  { status: 'washing',          label: 'Washing',          color: 'bg-orange-100 text-orange-700' },
  { status: 'out_for_delivery', label: 'Out for delivery', color: 'bg-purple-100 text-purple-700' },
  { status: 'delivered',        label: 'Delivered',        color: 'bg-green-100 text-green-700' },
];
