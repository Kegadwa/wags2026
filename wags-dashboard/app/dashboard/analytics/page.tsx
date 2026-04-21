'use client';

import { useEffect, useState } from 'react';
import { useAuth } from '@/lib/auth-context';
import { getOrders } from '@/lib/firestore';
import { Order } from '@/types';
import { formatKES } from '@/lib/utils';
import {
  AreaChart, Area, BarChart, Bar, XAxis, YAxis, CartesianGrid,
  Tooltip, ResponsiveContainer, PieChart, Pie, Cell, Legend,
} from 'recharts';
import { format, subDays, startOfDay, isSameDay } from 'date-fns';

const COLORS = ['#1a73e8', '#0d9e6e', '#f59e0b', '#e53e3e', '#8b5cf6', '#06b6d4'];

export default function AnalyticsPage() {
  const { laundromat } = useAuth();
  const [orders, setOrders] = useState<Order[]>([]);
  const [loading, setLoading] = useState(true);
  const [range, setRange]   = useState<7 | 14 | 30>(7);

  useEffect(() => {
    if (!laundromat) return;
    getOrders(laundromat.id).then(o => { setOrders(o); setLoading(false); });
  }, [laundromat]);

  // Revenue over time
  const revenueData = Array.from({ length: range }, (_, i) => {
    const day = subDays(new Date(), range - 1 - i);
    const dayOrders = orders.filter(o => {
      const d = o.createdAt?.toDate?.();
      return d && isSameDay(d, day) && o.status === 'delivered';
    });
    return {
      date:    format(day, 'MMM d'),
      revenue: dayOrders.reduce((s, o) => s + o.totalPrice, 0),
      orders:  dayOrders.length,
    };
  });

  // Status breakdown
  const statusData = [
    { name: 'Delivered',       value: orders.filter(o => o.status === 'delivered').length },
    { name: 'In progress',     value: orders.filter(o => !['delivered','cancelled','placed'].includes(o.status)).length },
    { name: 'Placed',          value: orders.filter(o => o.status === 'placed').length },
    { name: 'Cancelled',       value: orders.filter(o => o.status === 'cancelled').length },
  ].filter(d => d.value > 0);

  // Payment methods
  const paymentData = ['mpesa','stripe','wallet','cash'].map(m => ({
    name:  m.toUpperCase(),
    value: orders.filter(o => o.paymentMethod === m).length,
  })).filter(d => d.value > 0);

  const totalRevenue = orders.filter(o => o.status === 'delivered').reduce((s, o) => s + o.totalPrice, 0);
  const avgOrderValue = orders.length ? (totalRevenue / orders.filter(o => o.status === 'delivered').length || 0) : 0;

  if (loading) return <div className="animate-pulse space-y-4">{[...Array(3)].map((_, i) => <div key={i} className="card h-64 bg-gray-100" />)}</div>;

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <h2 className="text-xl font-bold text-text-primary">Analytics</h2>
        <div className="flex gap-1 bg-background rounded-lg p-1">
          {([7, 14, 30] as const).map(d => (
            <button
              key={d}
              onClick={() => setRange(d)}
              className={`px-3 py-1 rounded-md text-sm font-medium transition
                ${range === d ? 'bg-card shadow text-text-primary' : 'text-text-muted hover:text-text-secondary`}
            >
              {d}d
            </button>
          ))}
        </div>
      </div>

      {/* KPI row */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        {[
          { label: 'Total revenue',   value: formatKES(totalRevenue) },
          { label: 'Total orders',    value: orders.length },
          { label: 'Avg order value', value: formatKES(avgOrderValue) },
          { label: 'Completion rate', value: `${orders.length ? Math.round((orders.filter(o=>o.status==='delivered').length/orders.length)*100) : 0}%` },
        ].map(k => (
          <div key={k.label} className="card">
            <p className="text-2xl font-bold text-text-primary">{k.value}</p>
            <p className="text-xs text-text-muted mt-1">{k.label}</p>
          </div>
        ))}
      </div>

      {/* Revenue chart */}
      <div className="card">
        <h3 className="font-semibold text-text-primary mb-4">Revenue — last {range} days</h3>
        <ResponsiveContainer width="100%" height={220}>
          <AreaChart data={revenueData}>
            <defs>
              <linearGradient id="rev" x1="0" y1="0" x2="0" y2="1">
                <stop offset="5%"  stopColor="#1a73e8" stopOpacity={0.15} />
                <stop offset="95%" stopColor="#1a73e8" stopOpacity={0} />
              </linearGradient>
            </defs>
            <CartesianGrid strokeDasharray="3 3" stroke="#f0f0f0" />
            <XAxis dataKey="date" tick={{ fontSize: 11 }} />
            <YAxis tick={{ fontSize: 11 }} tickFormatter={v => `${(v/1000).toFixed(0)}k`} />
            <Tooltip formatter={(v: number) => formatKES(v)} />
            <Area type="monotone" dataKey="revenue" stroke="#1a73e8" strokeWidth={2} fill="url(#rev)" />
          </AreaChart>
        </ResponsiveContainer>
      </div>

      {/* Order volume */}
      <div className="card">
        <h3 className="font-semibold text-gray-900 mb-4">Order volume</h3>
        <ResponsiveContainer width="100%" height={200}>
          <BarChart data={revenueData}>
            <CartesianGrid strokeDasharray="3 3" stroke="#f0f0f0" />
            <XAxis dataKey="date" tick={{ fontSize: 11 }} />
            <YAxis tick={{ fontSize: 11 }} />
            <Tooltip />
            <Bar dataKey="orders" fill="#1a73e8" radius={[4, 4, 0, 0]} />
          </BarChart>
        </ResponsiveContainer>
      </div>

      {/* Pie charts */}
      <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
        <div className="card">
          <h3 className="font-semibold text-gray-900 mb-4">Order status</h3>
          {statusData.length > 0 ? (
            <ResponsiveContainer width="100%" height={200}>
              <PieChart>
                <Pie data={statusData} cx="50%" cy="50%" innerRadius={55} outerRadius={80} dataKey="value">
                  {statusData.map((_, i) => <Cell key={i} fill={COLORS[i % COLORS.length]} />)}
                </Pie>
                <Tooltip />
                <Legend />
              </PieChart>
            </ResponsiveContainer>
          ) : <p className="text-gray-400 text-sm text-center py-10">No data yet</p>}
        </div>

        <div className="card">
          <h3 className="font-semibold text-gray-900 mb-4">Payment methods</h3>
          {paymentData.length > 0 ? (
            <ResponsiveContainer width="100%" height={200}>
              <PieChart>
                <Pie data={paymentData} cx="50%" cy="50%" innerRadius={55} outerRadius={80} dataKey="value">
                  {paymentData.map((_, i) => <Cell key={i} fill={COLORS[i % COLORS.length]} />)}
                </Pie>
                <Tooltip />
                <Legend />
              </PieChart>
            </ResponsiveContainer>
          ) : <p className="text-gray-400 text-sm text-center py-10">No data yet</p>}
        </div>
      </div>
    </div>
  );
}
