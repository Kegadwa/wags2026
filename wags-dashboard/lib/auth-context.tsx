'use client';

import { createContext, useContext, useEffect, useState, ReactNode } from 'react';
import {
  User, signInWithEmailAndPassword, signOut as firebaseSignOut,
  onAuthStateChanged, sendPasswordResetEmail, createUserWithEmailAndPassword,
  GoogleAuthProvider, signInWithPopup,
} from 'firebase/auth';
import { doc, getDoc, setDoc } from 'firebase/firestore';
import { auth, db } from '@/lib/firebase';
import { Laundromat } from '@/types';

interface AuthContextType {
  user: User | null;
  laundromat: Laundromat | null;
  loading: boolean;
  signIn: (email: string, password: string) => Promise<void>;
  signInWithGoogle: () => Promise<void>;
  signUp: (email: string, password: string, displayName: string, metadata?: Record<string, any>) => Promise<void>;
  signOut: () => Promise<void>;
  resetPassword: (email: string) => Promise<void>;
  isAuthenticated: boolean;
  error: string | null;
}

const AuthContext = createContext<AuthContextType>({} as AuthContextType);

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [laundromat, setLaundromat] = useState<Laundromat | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    const unsub = onAuthStateChanged(auth, async (u) => {
      try {
        setError(null);
        setUser(u);
        if (u) {
          // Set token cookie for middleware first
          const token = await u.getIdToken();
          document.cookie = `firebase-token=${token}; path=/; max-age=3600; secure; samesite=strict`;
          
          // Fetch business profile linked to this auth user
          try {
            const snap = await getDoc(doc(db, 'businesses', u.uid));
            if (snap.exists()) {
              setLaundromat({ id: snap.id, ...snap.data() } as Laundromat);
            } else {
              // New user - create empty business profile for dashboard to work
              console.warn('Business profile not found for user:', u.uid);
              setLaundromat({ id: u.uid, owner_name: '', email: u.email || '' } as Laundromat);
            }
          } catch (firestoreErr: any) {
            console.warn('Error fetching business profile:', firestoreErr);
            // Fallback: create a minimal laundromat object so dashboard can load
            setLaundromat({ id: u.uid, owner_name: '', email: u.email || '' } as Laundromat);
          }
        } else {
          setLaundromat(null);
          // Clear token cookie on logout
          document.cookie = `firebase-token=; path=/; max-age=0`;
        }
      } catch (err: any) {
        console.error('Auth state change error:', err);
        setError(err?.message || 'Failed to initialize application');
      } finally {
        setLoading(false);
      }
    });
    return unsub;
  }, []);

  const signIn = async (email: string, password: string) => {
    await signInWithEmailAndPassword(auth, email, password);
  };

  const signInWithGoogle = async () => {
    const provider = new GoogleAuthProvider();
    const result = await signInWithPopup(auth, provider);
    const user = result.user;

    // Verify if laundromat profile exists, if not create one
    const snap = await getDoc(doc(db, 'laundromats', user.uid));
    if (!snap.exists()) {
      await setDoc(doc(db, 'laundromats', user.uid), {
        name: user.displayName || 'Business Owner',
        ownerEmail: user.email,
        phone: user.phoneNumber || '',
        location: { latitude: -1.286389, longitude: 36.817223 },
        address: '',
        subscriptionPlan: 'starter',
        subscriptionStatus: 'trial',
        businessHours: {
          monday:    { open: '08:00', close: '18:00', closed: false },
          tuesday:   { open: '08:00', close: '18:00', closed: false },
          wednesday: { open: '08:00', close: '18:00', closed: false },
          thursday:  { open: '08:00', close: '18:00', closed: false },
          friday:    { open: '08:00', close: '18:00', closed: false },
          saturday:  { open: '08:00', close: '18:00', closed: false },
          sunday:    { open: '08:00', close: '18:00', closed: true },
        },
        services: [],
        isActive: true,
        createdAt: new Date(),
        updatedAt: new Date(),
      });
    }
  };

  const signUp = async (
    email: string,
    password: string,
    displayName: string,
    metadata?: Record<string, any>
  ) => {
    const result = await createUserWithEmailAndPassword(auth, email, password);
    const user = result.user;

    // Create business profile for new user with retry logic
    let retries = 3;
    while (retries > 0) {
      try {
        await setDoc(doc(db, 'laundromats', user.uid), {
          name: displayName,
          ownerEmail: email,
          phone: metadata?.phone || '',
          location: metadata?.location || { latitude: -1.286389, longitude: 36.817223 }, // Default to Nairobi
          address: metadata?.address || '',
          subscriptionPlan: 'starter',
          subscriptionStatus: 'trial',
          businessHours: {
            monday:    { open: '08:00', close: '18:00', closed: false },
            tuesday:   { open: '08:00', close: '18:00', closed: false },
            wednesday: { open: '08:00', close: '18:00', closed: false },
            thursday:  { open: '08:00', close: '18:00', closed: false },
            friday:    { open: '08:00', close: '18:00', closed: false },
            saturday:  { open: '08:00', close: '18:00', closed: false },
            sunday:    { open: '08:00', close: '18:00', closed: true },
          },
          services: [],
          isActive: true,
          createdAt: new Date(),
          updatedAt: new Date(),
          ...(metadata || {}),
        });
        break;
      } catch (err: any) {
        retries--;
        if (retries === 0) throw err;
        await new Promise(resolve => setTimeout(resolve, 1000));
      }
    }
  };

  const signOut = async () => {
    await firebaseSignOut(auth);
    setLaundromat(null);
    // Clear token cookie
    document.cookie = `firebase-token=; path=/; max-age=0`;
  };

  const resetPassword = async (email: string) => {
    await sendPasswordResetEmail(auth, email);
  };

  const isAuthenticated = !!user;

  return (
    <AuthContext.Provider
      value={{
        user,
        laundromat,
        loading,
        signIn,
        signInWithGoogle,
        signUp,
        signOut,
        resetPassword,
        isAuthenticated,
        error,
      }}
    >
      {children}
    </AuthContext.Provider>
  );
}

export const useAuth = () => {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used within an AuthProvider');
  }
  return context;
};
