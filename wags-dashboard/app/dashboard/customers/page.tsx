'use client';

import { useEffect, useState } from 'react';
import { useAuth } from '@/lib/auth-context';
import { getCustomers } from '@/lib/firestore';
import { Customer } from '@/types';
import { formatKES, formatDate } from '@/lib/utils';
import { Search, Users, Phone, MapPin, Wallet } from 'lucide-react';

export default function CustomersPage() {
  const { laundromat } = useAuth();
  const [customers, setCustomers] = useState<Customer[]>([]);
  const [search, setSearch]       = useState('');
  const [loading, setLoading]     = useState(true);

  useEffect(() => {
    if (!laundromat) return;
    getCustomers(laundromat.id).then(c => { setCustomers(c); setLoading(false); });
  }, [laundromat]);

  const filtered = customers.filter(c => {
    const q = search.toLowerCase();
    return !q || c.name.toLowerCase().includes(q) || c.phone.includes(q) || c.email?.toLowerCase().includes(q);
  });

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-xl font-bold text-text-primary">Customers</h2>
          <p className="text-sm text-text-muted mt-0.5">{customers.length} registered customers</p>
        </div>
      </div>

      {/* Search */}
      <div className="relative">
        <Search className="absolute left-3 top-1/2 -translate-y-1/2 w-4 h-4 text-text-muted" />
        <input
          className="w-full pl-9 max-w-sm"
          placeholder="Search customers…"
          value={search}
          onChange={e => setSearch(e.target.value)}
        />
      </div>

      {loading ? (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4 animate-pulse">
          {[...Array(6)].map((_, i) => (
            <div key={i} className="card h-36 bg-background" />
          ))}
        </div>
      ) : filtered.length === 0 ? (
        <div className="card text-center py-16 text-text-muted">
          <Users className="w-12 h-12 mx-auto mb-3 opacity-20" />
          <p className="font-medium">No customers yet</p>
          <p className="text-sm mt-1">Customers appear here once they place their first order.</p>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {filtered.map(customer => (
            <div key={customer.id} className="card hover:shadow-md transition">
              <div className="flex items-start gap-3 mb-4">
                <div className="w-10 h-10 bg-light-blue rounded-xl flex items-center justify-center text-secondary font-bold flex-shrink-0">
                  {customer.name[0].toUpperCase()}
                </div>
                <div className="min-w-0">
                  <p className="font-semibold text-text-primary truncate">{customer.name}</p>
                  <p className="text-xs text-text-muted flex items-center gap-1">
                    <Phone className="w-3 h-3" /> {customer.phone}
                  </p>
                </div>
              </div>

              <div className="grid grid-cols-3 gap-2 pt-3 border-t border-border">
                <div className="text-center">
                  <p className="text-sm font-bold text-text-primary">{customer.totalOrders}</p>
                  <p className="text-xs text-text-muted">Orders</p>
                </div>
                <div className="text-center">
                  <p className="text-sm font-bold text-text-primary">{formatKES(customer.wallet)}</p>
                  <p className="text-xs text-text-muted">Wallet</p>
                </div>
                <div className="text-center">
                  <p className="text-xs font-medium text-text-secondary">
                    {customer.createdAt?.toDate ? formatDate(customer.createdAt.toDate()) : '—'}
                  </p>
                  <p className="text-xs text-text-muted">Joined</p>
                </div>
              </div>
            </div>
          ))}
        </div>
      )}
    </div>
  );
}
