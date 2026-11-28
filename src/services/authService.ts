import { supabase, isSupabaseConfigured } from '../lib/supabase';
import { UserProfile } from '../types';
import { MOCK_USERS } from '../data/mockData';

const ACTIVE_USER_KEY = 'proof_research_active_user_id';
const useMockData = import.meta.env.VITE_USE_MOCK_DATA === 'true';

type AuthListener = (event: string, session: any) => void;
const localAuthListeners = new Set<AuthListener>();

function notifyLocalAuthListeners(event: string, session: any) {
  localAuthListeners.forEach((cb) => {
    try {
      cb(event, session);
    } catch (err) {
      console.warn('Auth listener error:', err);
    }
  });
}

export const authService = {
  /**
   * Retrieves the currently authenticated user profile from auth.users -> public.users.
   */
  async getCurrentProfile(): Promise<UserProfile | null> {
    if (isSupabaseConfigured && !useMockData) {
      try {
        const { data: sessionData, error: sessionErr } = await supabase.auth.getSession();
        if (sessionData.session?.user && !sessionErr) {
          const authUser = sessionData.session.user;

          // Fetch matching profile from public.users table
          const { data: profile, error: profileErr } = await supabase
            .from('users')
            .select('*')
            .eq('id', authUser.id)
            .single();

          if (profile && !profileErr) {
            return profile as UserProfile;
          }

          // Fallback constructing profile from auth user metadata if public.users trigger pending
          const meta = authUser.user_metadata || {};
          return {
            id: authUser.id,
            email: authUser.email || 'user@proofresearch.org',
            full_name: meta.full_name || authUser.email || 'Authenticated User',
            role: (meta.role as any) || 'STUDENT',
            institution: meta.institution || 'Independent Researcher',
            avatar_url: meta.avatar_url || 'https://api.dicebear.com/7.x/avataaars/svg?seed=user',
            created_at: authUser.created_at
          };
        }
      } catch (err) {
        console.warn('Supabase auth session restoration error:', err);
      }
      return null;
    }

    // Local / offline fallback mode when Supabase is not configured or VITE_USE_MOCK_DATA=true
    if (!isSupabaseConfigured || useMockData) {
      if (typeof localStorage === 'undefined') return null;
      const savedUserId = localStorage.getItem(ACTIVE_USER_KEY);
      if (!savedUserId) return null;
      return MOCK_USERS.find(u => u.id === savedUserId) || null;
    }

    return null;
  },

  /**
   * Real Supabase Authentication via email and password.
   * Calls supabase.auth.signInWithPassword().
   */
  async signInWithPassword(email: string, password: string): Promise<UserProfile> {
    if (isSupabaseConfigured && !useMockData) {
      const { data, error } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password: password.trim()
      });

      if (error) {
        throw new Error(error.message);
      }

      if (!data.user) {
        throw new Error('Authentication succeeded but no user session was returned.');
      }

      // Fetch user profile from public.users
      const { data: profile, error: profileErr } = await supabase
        .from('users')
        .select('*')
        .eq('id', data.user.id)
        .single();

      if (profile && !profileErr) {
        return profile as UserProfile;
      }

      const meta = data.user.user_metadata || {};
      return {
        id: data.user.id,
        email: data.user.email || email,
        full_name: meta.full_name || email,
        role: (meta.role as any) || 'STUDENT',
        institution: meta.institution || 'Independent Researcher',
        avatar_url: meta.avatar_url || 'https://api.dicebear.com/7.x/avataaars/svg?seed=user'
      };
    }

    // Local / offline fallback login when Supabase is not configured or VITE_USE_MOCK_DATA=true
    const normalizedEmail = email.trim().toLowerCase();
    const matched = MOCK_USERS.find(u => u.email.toLowerCase() === normalizedEmail);
    if (matched) {
      if (typeof localStorage !== 'undefined') {
        localStorage.setItem(ACTIVE_USER_KEY, matched.id);
      }
      notifyLocalAuthListeners('SIGNED_IN', { user: matched });
      return matched;
    }
    throw new Error(`Invalid credentials for ${email}`);
  },

  /**
   * Sign out current user session.
   */
  async signOut(): Promise<void> {
    if (isSupabaseConfigured && !useMockData) {
      await supabase.auth.signOut();
    }
    if (typeof localStorage !== 'undefined') {
      localStorage.removeItem(ACTIVE_USER_KEY);
    }
    notifyLocalAuthListeners('SIGNED_OUT', null);
  },

  /**
   * Register auth state change listener.
   */
  onAuthStateChange(callback: (event: string, session: any) => void) {
    if (isSupabaseConfigured && !useMockData) {
      const { data } = supabase.auth.onAuthStateChange(callback);
      return data.subscription;
    }
    localAuthListeners.add(callback);
    return {
      unsubscribe: () => {
        localAuthListeners.delete(callback);
      }
    };
  },

  /**
   * Returns pre-seeded personas for reference.
   */
  getDemoPersonas(): UserProfile[] {
    return MOCK_USERS;
  }
};
