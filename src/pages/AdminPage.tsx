import React, { useState, useEffect } from 'react';
import { UserProfile } from '../types';
import { authService } from '../services/authService';
import { LedgerVerificationView } from '../components/LedgerVerification';
import { DemoReadinessDiagnostic } from '../components/DemoReadinessDiagnostic';

export const AdminPage: React.FC = () => {
  const [user, setUser] = useState<UserProfile | null>(null);

  useEffect(() => {
    authService.getCurrentProfile().then(setUser);
  }, []);

  if (!user) return null;

  return (
    <div className="space-y-8">
      <div className="pb-6 border-b border-[#E5E5E5]">
        <div className="text-xs font-semibold text-[#888888] uppercase tracking-widest mb-1">
          ADMINISTRATION
        </div>
        <h1 className="text-3xl font-medium text-[#000000]">Platform Administration</h1>
        <p className="text-sm text-[#666666] mt-1">
          System audit log, tamper verification, and Round 3 demo readiness diagnostic panel.
        </p>
      </div>

      {/* ROUND 3 DEMO READINESS DIAGNOSTIC */}
      <DemoReadinessDiagnostic />

      <div className="bg-[#000000] text-[#FFFFFF] p-6 rounded space-y-2 text-xs">
        <div className="font-semibold text-sm">
          Tamper Verification Demo Control
        </div>
        <p className="opacity-90 leading-relaxed">
          Clicking "SIMULATE TAMPER TEST" mutates entry #2 payload in the database without updating its hash pointer. Re-running verification immediately detects:
          <code className="font-mono text-[#FFFFFF] underline font-semibold ml-2">INTEGRITY FAILURE — Chain broken at entry #2</code>.
        </p>
      </div>

      <LedgerVerificationView projectId="p1111111-1111-1111-1111-111111111111" userRole={user.role} />
    </div>
  );
};
