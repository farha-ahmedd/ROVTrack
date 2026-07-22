/**
 * AuthContext.jsx
 * Tracks auth state for the multi-user app. The web client authenticates with an
 * httpOnly cookie (set by the backend on register/login), so "am I logged in?"
 * is answered by calling /auth/me. Exposes register, login, logout, and the
 * booleans the router needs.
 */

import { createContext, useContext, useEffect, useState, useCallback } from 'react';
import client, { unwrap } from '../api/client';

const AuthContext = createContext(null);

export function AuthProvider({ children }) {
  const [loading, setLoading] = useState(true);
  const [authenticated, setAuthenticated] = useState(false);
  const [user, setUser] = useState(null);

  const refresh = useCallback(async () => {
    try {
      const me = await unwrap(client.get('/auth/me'));
      setUser(me);
      setAuthenticated(true);
    } catch {
      setUser(null);
      setAuthenticated(false);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    refresh();
  }, [refresh]);

  const login = async (email, password) => {
    const data = await unwrap(client.post('/auth/login', { email, password }));
    setUser(data.user);
    setAuthenticated(true);
  };

  const register = async (payload) => {
    const data = await unwrap(client.post('/auth/register', payload));
    setUser(data.user);
    setAuthenticated(true);
  };

  const logout = async () => {
    try {
      await client.post('/auth/logout');
    } finally {
      setAuthenticated(false);
      setUser(null);
    }
  };

  const value = { loading, authenticated, user, login, register, logout, refresh };
  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth() {
  const ctx = useContext(AuthContext);
  if (!ctx) throw new Error('useAuth must be used within AuthProvider');
  return ctx;
}
