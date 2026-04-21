'use client';

import { useEffect } from 'react';
import { useRouter, usePathname } from 'next/navigation';
import Link from 'next/link';
import { useAuth } from '@/lib/auth-context';
import {
  LayoutDashboard, ShoppingBag, Users, Bike,
  BarChart3, Settings, LogOut, Waves, Bell,
} from 'lucide-react';
import { cn } from '@/lib/utils';

const NAV = [
  { href: '/dashboard',           label: 'Overview',   icon: LayoutDashboard },
  { href: '/dashboard/orders',    label: 'Orders',     icon: ShoppingBag },
  { href: '/dashboard/riders',    label: 'Riders',     icon: Bike },
  { href: '/dashboard/customers', label: 'Customers',  icon: Users },
  { href: '/dashboard/analytics', label: 'Analytics',  icon: BarChart3 },
  { href: '/dashboard/settings',  label: 'Settings',   icon: Settings },
];

export default function DashboardLayout({ children }: { children: React.ReactNode }) {
  const { user, laundromat, loading, signOut } = useAuth();
  const router   = useRouter();
  const pathname = usePathname();

  useEffect(() => {
    if (!loading && !user) router.replace('/auth/login');
  }, [user, loading, router]);

  if (loading || !user) {
    return (
      <div className="min-h-screen flex items-center justify-center">
        <div className="w-8 h-8 border-4 border-blue-600 border-t-transparent rounded-full animate-spin" />
      </div>
    );
  }

  return (
    <div className="flex min-h-screen bg-background">
      {/* Sidebar */}
      <aside className="w-60 bg-card border-r border-border flex flex-col fixed inset-y-0 left-0 z-30">
        {/* Brand */}
        <div className="flex items-center gap-3 px-5 py-5 border-b border-border">
          <div className="w-9 h-9 bg-secondary rounded-xl flex items-center justify-center">
            <Waves className="w-5 h-5 text-white" />
          </div>
          <div>
            <p className="text-sm font-bold text-text-primary">WAGS 2026</p>
            <p className="text-xs text-text-muted truncate max-w-[100px]">
              {laundromat?.name ?? 'Dashboard'}
            </p>
          </div>
        </div>

        {/* Nav */}
        <nav className="flex-1 px-3 py-4 space-y-1">
          {NAV.map(({ href, label, icon: Icon }) => (
            <Link
              key={href}
              href={href}
              className={cn('sidebar-link', pathname === href && 'active')}
            >
              <Icon className="w-4 h-4" />
              {label}
            </Link>
          ))}
        </nav>

        {/* User */}
        <div className="px-3 py-4 border-t border-border">
          <div className="px-3 py-2 mb-1">
            <p className="text-xs font-medium text-text-primary truncate">{user.email}</p>
            <p className="text-xs text-text-muted capitalize">
              {laundromat?.subscriptionPlan ?? 'Owner'}
            </p>
          </div>
          <button
            onClick={() => { signOut(); router.push('/auth/login'); }}
            className="sidebar-link w-full text-error hover:bg-gray-100 hover:text-error"
          >
            <LogOut className="w-4 h-4" />
            Sign out
          </button>
        </div>
      </aside>

      {/* Main */}
      <div className="ml-60 flex-1 flex flex-col">
        {/* Top bar */}
        <header className="h-14 bg-card border-b border-border flex items-center justify-between px-6 sticky top-0 z-20">
          <h1 className="text-sm font-semibold text-text-primary">
            {NAV.find(n => n.href === pathname)?.label ?? 'Dashboard'}
          </h1>
          <button className="relative p-2 rounded-xl hover:bg-background transition">
            <Bell className="w-5 h-5 text-text-secondary" />
            <span className="absolute top-1.5 right-1.5 w-2 h-2 bg-error rounded-full" />
          </button>
        </header>

        {/* Content */}
        <main className="flex-1 p-6">{children}</main>
      </div>
    </div>
  );
}
