import { describe, it, expect, beforeEach } from 'vitest';
import { authService } from '../services/authService';

// Minimal localStorage mock for Node/Vitest environment
const storage = new Map<string, string>();
if (typeof globalThis.localStorage === 'undefined') {
  (globalThis as any).localStorage = {
    getItem: (key: string) => storage.get(key) ?? null,
    setItem: (key: string, value: string) => storage.set(key, value),
    removeItem: (key: string) => storage.delete(key),
    clear: () => storage.clear()
  };
}

describe('authService offline fallback login', () => {
  beforeEach(() => {
    localStorage.clear();
  });

  it('returns null before signing in', async () => {
    const profile = await authService.getCurrentProfile();
    expect(profile).toBeNull();
  });

  it('signs in with a preset demo account and restores profile', async () => {
    const events: string[] = [];
    const sub = authService.onAuthStateChange((event) => events.push(event));

    const user = await authService.signInWithPassword('sponsor@medvision.io', 'Password123!');
    expect(user.email).toBe('sponsor@medvision.io');
    expect(user.role).toBe('SPONSOR');

    const restored = await authService.getCurrentProfile();
    expect(restored?.id).toBe(user.id);
    expect(events).toContain('SIGNED_IN');

    await authService.signOut();
    expect(events).toContain('SIGNED_OUT');
    expect(await authService.getCurrentProfile()).toBeNull();

    sub.unsubscribe();
  });

  it('rejects unknown email addresses', async () => {
    await expect(
      authService.signInWithPassword('unknown@example.com', 'Password123!')
    ).rejects.toThrow('Invalid credentials');
  });
});

