import React, { useState } from 'react';
import { useNavigate, useLocation } from 'react-router-dom';
import { authService } from '../services/authService';

const PRESET_ACCOUNTS = [
  { label: 'Dr. Vikram Seth (Sponsor)', email: 'sponsor@medvision.io', role: 'SPONSOR', password: 'Password123!' },
  { label: 'Rahul Sharma (Student)', email: 'rahul@student.edu', role: 'STUDENT', password: 'Password123!' },
  { label: 'Priya Patel (Student)', email: 'priya@student.edu', role: 'STUDENT', password: 'Password123!' },
  { label: 'Dr. Ananya Rao (Expert)', email: 'ananya@research.edu', role: 'EXPERT', password: 'Password123!' },
  { label: 'Platform Admin (Admin)', email: 'admin@proofresearch.org', role: 'ADMIN', password: 'Password123!' }
];

export const LoginPage: React.FC = () => {
  const navigate = useNavigate();
  const location = useLocation();
  const [email, setEmail] = useState('');
  const [password, setPassword] = useState('');
  const [loading, setLoading] = useState(false);
  const [error, setError] = useState<string | null>(null);

  // Return url if redirected from protected route
  const from = (location.state as any)?.from?.pathname || '/dashboard';

  const handleLogin = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!email || !password) {
      setError('Please enter both email and password.');
      return;
    }

    setLoading(true);
    setError(null);

    try {
      await authService.signInWithPassword(email, password);
      navigate(from, { replace: true });
    } catch (err: any) {
      setError(err.message || 'Authentication failed. Please check your credentials.');
    } finally {
      setLoading(false);
    }
  };

  const fillPreset = (presetEmail: string, presetPassword = 'Password123!') => {
    setEmail(presetEmail);
    setPassword(presetPassword);
    setError(null);
  };

  return (
    <div className="min-h-screen bg-[#FAFAFA] flex flex-col justify-center items-center px-4 py-12 font-sans text-[#111111]">
      <div className="w-full max-w-md bg-[#FFFFFF] border border-[#E5E5E5] p-8 rounded-none shadow-sm">
        
        {/* Header */}
        <div className="mb-8">
          <h1 className="text-xl font-bold tracking-tight text-[#000000] uppercase">
            PROOFRESEARCH
          </h1>
          <p className="text-xs text-[#666666] mt-1">
            Research infrastructure for verifiable collaboration
          </p>
        </div>

        {/* Error Alert */}
        {error && (
          <div className="mb-6 p-3 bg-[#F5F5F5] border-l-2 border-[#000000] text-xs text-[#111111]">
            <span className="font-semibold">Authentication Error:</span> {error}
          </div>
        )}

        {/* Login Form */}
        <form onSubmit={handleLogin} className="space-y-5">
          <div>
            <label className="block text-xs font-semibold text-[#111111] uppercase tracking-wider mb-2">
              Email Address
            </label>
            <input
              type="email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
              placeholder="user@institution.edu"
              required
              className="w-full px-3 py-2 bg-[#FFFFFF] border border-[#E5E5E5] text-xs text-[#111111] focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 rounded-none transition-all"
            />
          </div>

          <div>
            <label className="block text-xs font-semibold text-[#111111] uppercase tracking-wider mb-2">
              Password
            </label>
            <input
              type="password"
              value={password}
              onChange={(e) => setPassword(e.target.value)}
              placeholder="••••••••••••"
              required
              className="w-full px-3 py-2 bg-[#FFFFFF] border border-[#E5E5E5] text-xs text-[#111111] focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 rounded-none transition-all"
            />
          </div>

          <button
            type="submit"
            disabled={loading}
            className="w-full bg-[#000000] hover:bg-[#222222] text-[#FFFFFF] font-medium py-2.5 px-4 text-xs tracking-wider uppercase transition-all duration-150 ease-out active:scale-[0.98] disabled:opacity-50 cursor-pointer"
          >
            {loading ? 'Authenticating via Supabase...' : 'Sign In'}
          </button>
        </form>

        {/* Quick Demo Pre-fill Section */}
        <div className="mt-8 pt-6 border-t border-[#E5E5E5]">
          <span className="block text-[11px] font-semibold text-[#666666] uppercase tracking-wider mb-3">
            Quick Pre-seeded Account Selector (Supabase Auth)
          </span>
          <div className="space-y-1.5">
            {PRESET_ACCOUNTS.map((acc) => (
              <button
                key={acc.email}
                type="button"
                onClick={() => fillPreset(acc.email)}
                className={`w-full text-left px-3 py-2 text-xs border transition-all duration-150 flex justify-between items-center cursor-pointer active:scale-[0.99] ${
                  email === acc.email
                    ? 'bg-neutral-100 border-neutral-900 font-semibold text-neutral-900'
                    : 'bg-[#F5F5F5] hover:bg-neutral-200/60 text-[#111111] border-[#E5E5E5]'
                }`}
              >
                <span>{acc.label}</span>
                <span className="text-[10px] text-[#666666] font-mono">{acc.role}</span>
              </button>
            ))}
          </div>
        </div>

        {/* Footer info */}
        <div className="mt-6 text-center text-[11px] text-[#888888]">
          Authenticated via Supabase Auth & PostgreSQL RLS
        </div>
      </div>
    </div>
  );
};

export default LoginPage;
