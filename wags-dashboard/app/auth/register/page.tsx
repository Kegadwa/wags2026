'use client';

import { useState } from 'react';
import { useRouter } from 'next/navigation';
import { useAuth } from '@/lib/auth-context';
import { Loader2, Waves, AlertCircle, CheckCircle2 } from 'lucide-react';

export default function RegisterPage() {
  const { signUp, user } = useAuth();
  const router = useRouter();
  const [formData, setFormData] = useState({
    displayName: '',
    email: '',
    password: '',
    confirmPassword: '',
  });
  const [error, setError] = useState('');
  const [success, setSuccess] = useState('');
  const [loading, setLoading] = useState(false);

  const validateForm = () => {
    if (!formData.displayName.trim()) {
      setError('Business name is required');
      return false;
    }
    if (!formData.email.match(/^[^\s@]+@[^\s@]+\.[^\s@]+$/)) {
      setError('Invalid email address');
      return false;
    }
    if (formData.password.length < 6) {
      setError('Password must be at least 6 characters');
      return false;
    }
    if (formData.password !== formData.confirmPassword) {
      setError('Passwords do not match');
      return false;
    }
    return true;
  };

  const handleChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const { name, value } = e.target;
    setFormData(prev => ({ ...prev, [name]: value }));
    setError('');
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    setError('');
    setSuccess('');

    if (!validateForm()) return;

    setLoading(true);
    try {
      await signUp(formData.email, formData.password, formData.displayName);
      setSuccess('Account created successfully! Redirecting to dashboard...');
      // Wait a moment for auth state to propagate, then redirect
      setTimeout(() => {
        router.push('/dashboard');
      }, 1500);
    } catch (err: any) {
      const errorMessage = err?.message || 'Failed to create account';
      if (errorMessage.includes('already-in-use')) {
        setError('Email already registered. Please sign in instead.');
      } else if (errorMessage.includes('weak-password')) {
        setError('Password is too weak. Use at least 6 characters.');
      } else if (errorMessage.includes('invalid-email')) {
        setError('Invalid email address.');
      } else if (errorMessage.includes('offline')) {
        setError('Connection lost. Please check your internet and try again.');
      } else {
        setError(errorMessage);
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
          <p className="text-light-blue mt-1">Create your account</p>
        </div>

        {/* Card */}
        <div className="bg-card rounded-2xl shadow-2xl p-8">
          <h2 className="text-xl font-semibold text-text-primary mb-6">Register your delivery business</h2>

          {error && (
            <div className="flex items-start gap-3 bg-error bg-opacity-10 border border-error text-error text-sm rounded-lg p-3 mb-4">
              <AlertCircle className="w-5 h-5 mt-0.5 flex-shrink-0" />
              <p>{error}</p>
            </div>
          )}

          {success && (
            <div className="flex items-start gap-3 bg-success bg-opacity-10 border border-success text-success text-sm rounded-lg p-3 mb-4">
              <CheckCircle2 className="w-5 h-5 mt-0.5 flex-shrink-0" />
              <p>{success}</p>
            </div>
          )}

          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label className="block text-sm font-medium text-text-primary mb-1">Business Name</label>
              <input
                type="text"
                name="displayName"
                value={formData.displayName}
                onChange={handleChange}
                placeholder="Your Laundromat"
                required
                className="w-full"
              />
            </div>

            <div>
              <label className="block text-sm font-medium text-text-primary mb-1">Email address</label>
              <input
                type="email"
                name="email"
                value={formData.email}
                onChange={handleChange}
                placeholder="you@laundromat.com"
                required
                className="w-full"
              />
            </div>

            <div>
              <label className="block text-sm font-medium text-text-primary mb-1">Password</label>
              <input
                type="password"
                name="password"
                value={formData.password}
                onChange={handleChange}
                placeholder="••••••••"
                required
                className="w-full"
              />
              <p className="text-xs text-text-muted mt-1">At least 6 characters</p>
            </div>

            <div>
              <label className="block text-sm font-medium text-text-primary mb-1">Confirm Password</label>
              <input
                type="password"
                name="confirmPassword"
                value={formData.confirmPassword}
                onChange={handleChange}
                placeholder="••••••••"
                required
                className="w-full"
              />
            </div>

            <button
              type="submit"
              disabled={loading}
              className="btn-primary w-full justify-center flex items-center gap-2 py-2.5 mt-6"
            >
              {loading && <Loader2 className="w-4 h-4 animate-spin" />}
              Create Account
            </button>
          </form>

          <p className="text-center text-sm text-text-muted mt-6">
            Already have an account?{' '}
            <a href="/auth/login" className="text-secondary hover:underline font-medium">
              Sign in
            </a>
          </p>
        </div>

        {/* Footer */}
        <p className="text-center text-xs text-white text-opacity-60 mt-8">
          By registering, you agree to our Terms of Service and Privacy Policy
        </p>
      </div>
    </div>
  );
}
