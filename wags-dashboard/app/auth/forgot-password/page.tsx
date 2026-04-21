'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { Loader2, Waves, AlertCircle, CheckCircle, ArrowLeft } from 'lucide-react';
import { sendPasswordResetEmail } from 'firebase/auth';
import { auth } from '@/lib/firebase';

export default function ForgotPasswordPage() {
  const router = useRouter();
  const [email, setEmail] = useState('');
  const [error, setError] = useState('');
  const [success, setSuccess] = useState(false);
  const [loading, setLoading] = useState(false);

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setLoading(true);
    try {
      await sendPasswordResetEmail(auth, email);
      setSuccess(true);
      setEmail('');
    } catch (err: any) {
      const errorMessage = err?.message || 'Failed to send reset email';
      if (errorMessage.includes('user-not-found')) {
        setError('No account found with this email address.');
      } else {
        setError('Failed to send reset email. Please try again.');
      }
    } finally {
      setLoading(false);
    }
  };

  return (
    <div className="min-h-screen bg-gradient-to-br from-primary via-secondary to-accent flex items-center justify-center p-4">
      <div className="w-full max-w-md">
        {/* Logo */}
        <div className="text-center mb-8">
          <div className="inline-flex items-center justify-center w-16 h-16 bg-card rounded-2xl shadow-lg mb-4">
            <Waves className="w-8 h-8 text-secondary" />
          </div>
          <h1 className="text-3xl font-bold text-white">WAGS 2026</h1>
          <p className="text-light-blue mt-1">Delivery Dashboard</p>
        </div>

        {/* Card */}
        <div className="bg-card rounded-2xl shadow-2xl p-8">
          <h2 className="text-xl font-semibold text-text-primary mb-2">Reset your password</h2>
          <p className="text-sm text-text-muted mb-6">
            Enter your email address and we'll send you a link to reset your password.
          </p>

          {error && (
            <div className="flex items-start gap-3 bg-error bg-opacity-10 border border-error text-error text-sm rounded-lg p-3 mb-4">
              <AlertCircle className="w-5 h-5 mt-0.5 flex-shrink-0" />
              <p>{error}</p>
            </div>
          )}

          {success && (
            <div className="flex items-start gap-3 bg-success bg-opacity-10 border border-success text-success text-sm rounded-lg p-3 mb-4">
              <CheckCircle className="w-5 h-5 mt-0.5 flex-shrink-0" />
              <div>
                <p className="font-medium">Check your email</p>
                <p className="text-xs mt-1">We've sent a password reset link to your email address.</p>
              </div>
            </div>
          )}

          {!success && (
            <form onSubmit={handleSubmit} className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-text-primary mb-1">Email address</label>
                <input
                  type="email"
                  value={email}
                  onChange={e => setEmail(e.target.value)}
                  placeholder="you@wagsdelivery.com"
                  required
                  className="w-full"
                />
              </div>
              <button type="submit" disabled={loading} className="btn-primary w-full justify-center flex items-center gap-2 py-2.5">
                {loading && <Loader2 className="w-4 h-4 animate-spin" />}
                Send reset link
              </button>
            </form>
          )}

          <div className="mt-6 pt-6 border-t border-text-muted border-opacity-20">
            <button
              onClick={() => router.back()}
              className="w-full flex items-center justify-center gap-2 text-secondary hover:underline text-sm font-medium"
            >
              <ArrowLeft className="w-4 h-4" />
              Back to login
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
