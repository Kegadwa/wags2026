'use client';

import { useEffect, useState } from 'react';
import { useAuth } from '@/lib/auth-context';
import { subscribeToRiders, addRider, updateRider, deleteRider } from '@/lib/firestore';
import { Rider } from '@/types';
import { formatKES } from '@/lib/utils';
import { Plus, Bike, Phone, Trash2, Edit2, CheckCircle, XCircle, Loader2 } from 'lucide-react';
import { GeoPoint, Timestamp } from 'firebase/firestore';

const EMPTY_FORM = {
  name: '', phone: '', email: '', vehicleType: 'motorcycle' as Rider['vehicleType'], vehiclePlate: '',
};

export default function RidersPage() {
  const { laundromat } = useAuth();
  const [riders, setRiders]   = useState<Rider[]>([]);
  const [showForm, setShowForm] = useState(false);
  const [editRider, setEditRider] = useState<Rider | null>(null);
  const [form, setForm] = useState(EMPTY_FORM);
  const [saving, setSaving] = useState(false);
  const [deleting, setDeleting] = useState<string | null>(null);

  useEffect(() => {
    if (!laundromat) return;
    return subscribeToRiders(laundromat.id, setRiders);
  }, [laundromat]);

  const openAdd = () => { setEditRider(null); setForm(EMPTY_FORM); setShowForm(true); };
  const openEdit = (r: Rider) => {
    setEditRider(r);
    setForm({ name: r.name, phone: r.phone, email: r.email ?? '', vehicleType: r.vehicleType, vehiclePlate: r.vehiclePlate ?? '' });
    setShowForm(true);
  };

  const handleSave = async () => {
    if (!laundromat || !form.name || !form.phone) return;
    setSaving(true);
    try {
      if (editRider) {
        await updateRider(laundromat.id, editRider.id, form);
      } else {
        await addRider(laundromat.id, {
          ...form,
          laundromatId: laundromat.id,
          isAvailable: true,
          isOnline: false,
          earnings: { today: 0, week: 0, total: 0 },
          rating: 5,
          completedOrders: 0,
          createdAt: Timestamp.now(),
        } as Omit<Rider, 'id'>);
      }
      setShowForm(false);
    } finally {
      setSaving(false);
    }
  };

  const handleDelete = async (riderId: string) => {
    if (!laundromat || !confirm('Remove this rider?')) return;
    setDeleting(riderId);
    await deleteRider(laundromat.id, riderId);
    setDeleting(null);
  };

  const toggleAvailable = async (r: Rider) => {
    if (!laundromat) return;
    await updateRider(laundromat.id, r.id, { isAvailable: !r.isAvailable });
  };

  const onlineCount    = riders.filter(r => r.isOnline).length;
  const availableCount = riders.filter(r => r.isAvailable).length;

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex items-center justify-between">
        <div>
          <h2 className="text-xl font-bold text-text-primary">Riders</h2>
          <p className="text-sm text-text-muted mt-0.5">
            {onlineCount} online · {availableCount} available · {riders.length} total
          </p>
        </div>
        <button onClick={openAdd} className="btn-primary flex items-center gap-2">
          <Plus className="w-4 h-4" /> Add rider
        </button>
      </div>

      {/* Stats row */}
      <div className="grid grid-cols-3 gap-4">
        {[
          { label: 'Total riders',     value: riders.length,       color: 'bg-light-blue text-secondary' },
          { label: 'Online now',       value: onlineCount,         color: 'bg-green-100 text-success' },
          { label: 'Available',        value: availableCount,      color: 'bg-purple-100 text-purple-600' },
        ].map(s => (
          <div key={s.label} className="card text-center">
            <p className={`text-3xl font-bold ${s.color.split(' ')[1]}`}>{s.value}</p>
            <p className="text-xs text-text-muted mt-1">{s.label}</p>
          </div>
        ))}
      </div>

      {/* Rider grid */}
      {riders.length === 0 ? (
        <div className="card text-center py-16 text-text-muted">
          <Bike className="w-12 h-12 mx-auto mb-3 opacity-20" />
          <p className="font-medium">No riders yet</p>
          <p className="text-sm mt-1">Add your first rider to start accepting orders.</p>
          <button onClick={openAdd} className="btn-primary mt-4">Add first rider</button>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {riders.map(rider => (
            <div key={rider.id} className="card relative">
              {/* Status dot */}
              <span className={`absolute top-4 right-4 w-2.5 h-2.5 rounded-full
                ${rider.isOnline ? 'bg-success' : 'bg-border'}`} />

              <div className="flex items-start gap-3">
                <div className="w-11 h-11 bg-light-blue rounded-xl flex items-center justify-center text-secondary font-bold text-lg flex-shrink-0">
                  {rider.name[0].toUpperCase()}
                </div>
                <div className="min-w-0">
                  <p className="font-semibold text-text-primary truncate">{rider.name}</p>
                  <p className="text-xs text-text-muted flex items-center gap-1 mt-0.5">
                    <Phone className="w-3 h-3" /> {rider.phone}
                  </p>
                  <p className="text-xs text-text-muted capitalize mt-0.5">
                    {rider.vehicleType}{rider.vehiclePlate ? ` · ${rider.vehiclePlate}` : ''}
                  </p>
                </div>
              </div>

              {/* Earnings */}
              <div className="grid grid-cols-3 gap-2 mt-4 pt-4 border-t border-border">
                {[
                  { label: 'Today',  val: formatKES(rider.earnings.today) },
                  { label: 'Week',   val: formatKES(rider.earnings.week) },
                  { label: 'Orders', val: rider.completedOrders },
                ].map(e => (
                  <div key={e.label} className="text-center">
                    <p className="text-xs font-semibold text-text-primary">{e.val}</p>
                    <p className="text-xs text-text-muted">{e.label}</p>
                  </div>
                ))}
              </div>

              {/* Actions */}
              <div className="flex items-center gap-2 mt-4 pt-3 border-t border-border">
                <button
                  onClick={() => toggleAvailable(rider)}
                  className={`flex items-center gap-1.5 px-3 py-1.5 rounded-lg text-xs font-medium transition flex-1 justify-center
                    ${rider.isAvailable
                      ? 'bg-green-100 text-success hover:bg-green-200'
                      : 'bg-background text-text-secondary hover:bg-border'}`}
                >
                  {rider.isAvailable
                    ? <><CheckCircle className="w-3.5 h-3.5" /> Available (Idle)</>
                    : <><XCircle className="w-3.5 h-3.5" /> Busy (On Job)</>}
                </button>
                <button onClick={() => openEdit(rider)} className="p-1.5 rounded-lg hover:bg-background text-text-muted">
                  <Edit2 className="w-4 h-4" />
                </button>
                <button
                  onClick={() => handleDelete(rider.id)}
                  disabled={deleting === rider.id}
                  className="p-1.5 rounded-lg hover:bg-error hover:bg-opacity-10 text-error"
                >
                  {deleting === rider.id
                    ? <Loader2 className="w-4 h-4 animate-spin" />
                    : <Trash2 className="w-4 h-4" />}
                </button>
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Modal */}
      {showForm && (
        <div className="fixed inset-0 bg-black/40 backdrop-blur-sm flex items-center justify-center z-50 p-4">
          <div className="bg-card rounded-2xl shadow-2xl w-full max-w-md p-6">
            <h3 className="text-lg font-bold text-text-primary mb-5">
              {editRider ? 'Edit rider' : 'Add new rider'}
            </h3>
            <div className="space-y-4">
              {[
                { label: 'Full name *',    key: 'name',         type: 'text',  placeholder: 'John Kamau' },
                { label: 'Phone *',        key: 'phone',        type: 'tel',   placeholder: '0712345678' },
                { label: 'Email',          key: 'email',        type: 'email', placeholder: 'john@example.com' },
                { label: 'Vehicle plate',  key: 'vehiclePlate', type: 'text',  placeholder: 'KBZ 123A' },
              ].map(f => (
                <div key={f.key}>
                  <label className="block text-sm font-medium text-text-primary mb-1">{f.label}</label>
                  <input
                    type={f.type}
                    placeholder={f.placeholder}
                    value={(form as any)[f.key]}
                    onChange={e => setForm(prev => ({ ...prev, [f.key]: e.target.value }))}
                    className="w-full"
                  />
                </div>
              ))}
              <div>
                <label className="block text-sm font-medium text-text-primary mb-1">Vehicle type</label>
                <select
                  value={form.vehicleType}
                  onChange={e => setForm(prev => ({ ...prev, vehicleType: e.target.value as any }))}
                  className="w-full"
                >
                  <option value="bicycle">Bicycle</option>
                  <option value="motorcycle">Motorcycle</option>
                  <option value="car">Car</option>
                </select>
              </div>
            </div>
            <div className="flex gap-3 mt-6">
              <button onClick={() => setShowForm(false)} className="btn-secondary flex-1">Cancel</button>
              <button onClick={handleSave} disabled={saving} className="btn-primary flex-1 flex items-center justify-center gap-2">
                {saving && <Loader2 className="w-4 h-4 animate-spin" />}
                {editRider ? 'Save changes' : 'Add rider'}
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
