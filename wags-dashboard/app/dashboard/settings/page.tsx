'use client';

import { useEffect, useState } from 'react';
import { useAuth } from '@/lib/auth-context';
import { updateLaundromat } from '@/lib/firestore';
import { Laundromat, Service, PLANS } from '@/types';
import { formatKES } from '@/lib/utils';
import { Save, Plus, Trash2, Loader2, CheckCircle, Building2, Clock, Tag, CreditCard } from 'lucide-react';

const DAYS = ['monday','tuesday','wednesday','thursday','friday','saturday','sunday'] as const;

const TABS = [
  { key: 'profile',   label: 'Profile',      icon: Building2 },
  { key: 'services',  label: 'Services',     icon: Tag },
  { key: 'hours',     label: 'Business hours', icon: Clock },
  { key: 'billing',   label: 'Billing',      icon: CreditCard },
] as const;

type Tab = typeof TABS[number]['key'];

export default function SettingsPage() {
  const { laundromat } = useAuth();
  const [tab, setTab]       = useState<Tab>('profile');
  const [data, setData]     = useState<Partial<Laundromat>>({});
  const [saving, setSaving] = useState(false);
  const [saved, setSaved]   = useState(false);

  useEffect(() => {
    if (laundromat) setData(laundromat);
  }, [laundromat]);

  const save = async () => {
    if (!laundromat) return;
    setSaving(true);
    await updateLaundromat(laundromat.id, data);
    setSaving(false);
    setSaved(true);
    setTimeout(() => setSaved(false), 2500);
  };

  const addService = () => {
    const newSvc: Service = { id: crypto.randomUUID(), name: '', pricePerKg: 0, turnaroundHours: 24 };
    setData(d => ({ ...d, services: [...(d.services ?? []), newSvc] }));
  };

  const removeService = (id: string) =>
    setData(d => ({ ...d, services: d.services?.filter(s => s.id !== id) }));

  const updateService = (id: string, field: keyof Service, value: string | number) =>
    setData(d => ({
      ...d,
      services: d.services?.map(s => s.id === id ? { ...s, [field]: value } : s),
    }));

  const plan = laundromat ? PLANS[laundromat.subscriptionPlan] : null;

  return (
    <div className="space-y-6">
      <h2 className="text-xl font-bold text-text-primary">Settings</h2>

      <div className="flex gap-1 bg-background rounded-xl p-1 w-fit">
        {TABS.map(({ key, label, icon: Icon }) => (
          <button
            key={key}
            onClick={() => setTab(key)}
            className={`flex items-center gap-2 px-4 py-2 rounded-lg text-sm font-medium transition
              ${tab === key ? 'bg-card shadow text-text-primary' : 'text-text-muted hover:text-text-secondary'}`}
          >
            <Icon className="w-4 h-4" /> {label}
          </button>
        ))}
      </div>

      <div className="card max-w-2xl">
        {/* Profile tab */}
        {tab === 'profile' && (
          <div className="space-y-4">
            <h3 className="font-semibold text-text-primary">Laundromat profile</h3>
            {[
              { label: 'Business name', key: 'name',    type: 'text' },
              { label: 'Phone number',  key: 'phone',   type: 'tel' },
              { label: 'Address',       key: 'address', type: 'text' },
            ].map(f => (
              <div key={f.key}>
                <label className="block text-sm font-medium text-text-primary mb-1">{f.label}</label>
                <input
                  type={f.type}
                  className="w-full"
                  value={(data as any)[f.key] ?? ''}
                  onChange={e => setData(d => ({ ...d, [f.key]: e.target.value }))}
                />
              </div>
            ))}
          </div>
        )}

        {/* Services tab */}
        {tab === 'services' && (
          <div className="space-y-4">
            <div className="flex items-center justify-between">
              <h3 className="font-semibold text-gray-900">Services & pricing</h3>
              <button onClick={addService} className="btn-secondary flex items-center gap-2 text-xs">
                <Plus className="w-3.5 h-3.5" /> Add service
              </button>
            </div>
            {data.services?.length === 0 && (
              <p className="text-sm text-gray-400 py-4 text-center">No services yet. Add one above.</p>
            )}
            {data.services?.map(svc => (
              <div key={svc.id} className="grid grid-cols-12 gap-2 items-end">
                <div className="col-span-5">
                  <label className="text-xs text-gray-500">Service name</label>
                  <input
                    className="w-full"
                    placeholder="Wash & Fold"
                    value={svc.name}
                    onChange={e => updateService(svc.id, 'name', e.target.value)}
                  />
                </div>
                <div className="col-span-3">
                  <label className="text-xs text-gray-500">Price / kg (KES)</label>
                  <input
                    type="number"
                    className="w-full"
                    value={svc.pricePerKg}
                    onChange={e => updateService(svc.id, 'pricePerKg', Number(e.target.value))}
                  />
                </div>
                <div className="col-span-3">
                  <label className="text-xs text-gray-500">Turnaround (hrs)</label>
                  <input
                    type="number"
                    className="w-full"
                    value={svc.turnaroundHours}
                    onChange={e => updateService(svc.id, 'turnaroundHours', Number(e.target.value))}
                  />
                </div>
                <div className="col-span-1 flex justify-end">
                  <button onClick={() => removeService(svc.id)} className="p-2 text-red-400 hover:text-red-600">
                    <Trash2 className="w-4 h-4" />
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}

        {/* Hours tab */}
        {tab === 'hours' && (
          <div className="space-y-3">
            <h3 className="font-semibold text-gray-900">Business hours</h3>
            {DAYS.map(day => {
              const hours = (data.businessHours as any)?.[day] ?? { open: '08:00', close: '20:00', closed: false };
              return (
                <div key={day} className="flex items-center gap-3">
                  <span className="w-24 text-sm text-gray-700 capitalize font-medium">{day}</span>
                  <input
                    type="checkbox"
                    checked={!hours.closed}
                    onChange={e => setData(d => ({
                      ...d,
                      businessHours: { ...(d.businessHours as any), [day]: { ...hours, closed: !e.target.checked } },
                    }))}
                    className="w-4 h-4"
                  />
                  {!hours.closed && (
                    <>
                      <input
                        type="time"
                        value={hours.open}
                        className="w-28"
                        onChange={e => setData(d => ({
                          ...d,
                          businessHours: { ...(d.businessHours as any), [day]: { ...hours, open: e.target.value } },
                        }))}
                      />
                      <span className="text-gray-400 text-sm">to</span>
                      <input
                        type="time"
                        value={hours.close}
                        className="w-28"
                        onChange={e => setData(d => ({
                          ...d,
                          businessHours: { ...(d.businessHours as any), [day]: { ...hours, close: e.target.value } },
                        }))}
                      />
                    </>
                  )}
                  {hours.closed && <span className="text-sm text-gray-400 italic">Closed</span>}
                </div>
              );
            })}
          </div>
        )}

        {/* Billing tab */}
        {tab === 'billing' && plan && (
          <div className="space-y-5">
            <h3 className="font-semibold text-gray-900">Subscription</h3>
            <div className="bg-blue-50 border border-blue-200 rounded-xl p-4">
              <div className="flex items-center justify-between">
                <div>
                  <p className="font-bold text-blue-900 text-lg">{plan.name} Plan</p>
                  <p className="text-sm text-blue-700">{formatKES(plan.price)} / month</p>
                </div>
                <span className="badge bg-blue-100 text-blue-700">Active</span>
              </div>
              <div className="mt-3 grid grid-cols-2 gap-2 text-sm text-blue-800">
                <p>Up to {plan.maxRiders === 999 ? 'unlimited' : plan.maxRiders} riders</p>
                <p>{(plan.commission * 100).toFixed(0)}% commission per order</p>
              </div>
            </div>
            <div className="space-y-3">
              <p className="text-sm font-medium text-gray-700">Compare plans</p>
              {Object.entries(PLANS).map(([key, p]) => (
                <div key={key} className={`border rounded-xl p-4 flex items-center justify-between
                  ${key === laundromat?.subscriptionPlan ? 'border-blue-500 bg-blue-50' : 'border-gray-200'}`}>
                  <div>
                    <p className="font-semibold text-gray-900">{p.name}</p>
                    <p className="text-xs text-gray-500">{formatKES(p.price)}/mo · {p.maxRiders === 999 ? '∞' : p.maxRiders} riders · {(p.commission*100).toFixed(0)}% commission</p>
                  </div>
                  {key !== laundromat?.subscriptionPlan && (
                    <a href="mailto:billing@wags2026.com" className="btn-secondary text-xs">Upgrade</a>
                  )}
                  {key === laundromat?.subscriptionPlan && (
                    <span className="text-xs text-blue-700 font-medium">Current</span>
                  )}
                </div>
              ))}
            </div>
          </div>
        )}

        {/* Save button (not billing) */}
        {tab !== 'billing' && (
          <div className="mt-6 pt-4 border-t border-gray-100 flex items-center gap-3">
            <button onClick={save} disabled={saving} className="btn-primary flex items-center gap-2">
              {saving ? <Loader2 className="w-4 h-4 animate-spin" /> : <Save className="w-4 h-4" />}
              Save changes
            </button>
            {saved && (
              <span className="flex items-center gap-1.5 text-green-600 text-sm">
                <CheckCircle className="w-4 h-4" /> Saved!
              </span>
            )}
          </div>
        )}
      </div>
    </div>
  );
}
