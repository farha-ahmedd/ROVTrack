/**
 * Register.jsx
 * Create a new account: full name, email, password, optional phone, and a
 * starting balance. On success the backend sets the auth cookie and returns the
 * user, and the router redirects into the app.
 */

import { useState } from 'react';
import { Link } from 'react-router-dom';
import { motion } from 'framer-motion';
import { useAuth } from '../context/AuthContext';
import Spinner from '../components/ui/Spinner';

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

export default function Register() {
  const { register } = useAuth();
  const [form, setForm] = useState({
    full_name: '',
    email: '',
    phone: '',
    password: '',
    confirm: '',
    initialBalance: '',
    currencySymbol: '$',
  });
  const [error, setError] = useState('');
  const [busy, setBusy] = useState(false);

  const update = (k) => (e) => setForm((f) => ({ ...f, [k]: e.target.value }));

  const submit = async (e) => {
    e.preventDefault();
    setError('');
    if (form.full_name.trim().length < 2) return setError('Please enter your name');
    if (!EMAIL_RE.test(form.email.trim())) return setError('Enter a valid email');
    if (form.password.length < 6) return setError('Password must be at least 6 characters');
    if (form.password !== form.confirm) return setError('Passwords do not match');
    setBusy(true);
    try {
      await register({
        full_name: form.full_name.trim(),
        email: form.email.trim(),
        phone: form.phone.trim() || undefined,
        password: form.password,
        initialBalance: Number(form.initialBalance || 0),
        currencySymbol: form.currencySymbol || '$',
      });
    } catch (err) {
      setError(err.message);
    } finally {
      setBusy(false);
    }
    return undefined;
  };

  return (
    <div className="relative z-10 flex min-h-screen items-center justify-center p-4">
      <motion.form
        onSubmit={submit}
        initial={{ opacity: 0, y: 10 }}
        animate={{ opacity: 1, y: 0 }}
        className="glass-panel w-full max-w-md p-8"
      >
        <h1 className="mb-1 font-heading text-2xl font-semibold text-slate-100">Create your account</h1>
        <p className="mb-6 text-xs text-status-neutral">Register to start tracking your contracts and finances.</p>

        <label className="label-text mb-1 block">Full name</label>
        <input className="input-field mb-4" value={form.full_name} onChange={update('full_name')} autoFocus />

        <label className="label-text mb-1 block">Email</label>
        <input type="email" className="input-field mb-4" value={form.email} onChange={update('email')} />

        <label className="label-text mb-1 block">Phone (optional)</label>
        <input className="input-field mb-4" value={form.phone} onChange={update('phone')} />

        <div className="mb-4 grid grid-cols-2 gap-3">
          <div>
            <label className="label-text mb-1 block">Password</label>
            <input type="password" className="input-field" value={form.password} onChange={update('password')} />
          </div>
          <div>
            <label className="label-text mb-1 block">Confirm</label>
            <input type="password" className="input-field" value={form.confirm} onChange={update('confirm')} />
          </div>
        </div>

        <div className="mb-4 grid grid-cols-3 gap-3">
          <div>
            <label className="label-text mb-1 block">Symbol</label>
            <input className="input-field" value={form.currencySymbol} onChange={update('currencySymbol')} maxLength={3} />
          </div>
          <div className="col-span-2">
            <label className="label-text mb-1 block">Starting balance</label>
            <input
              type="number"
              step="0.01"
              className="input-field"
              value={form.initialBalance}
              onChange={update('initialBalance')}
              placeholder="0.00"
            />
          </div>
        </div>

        {error && <p className="mb-4 text-xs text-status-loss">{error}</p>}

        <button type="submit" disabled={busy} className="btn-primary w-full">
          {busy ? <Spinner size={16} /> : 'Create account'}
        </button>

        <p className="mt-4 text-center text-xs text-status-neutral">
          Already registered?{' '}
          <Link to="/login" className="text-sonar-cyan hover:underline">
            Sign in
          </Link>
        </p>
      </motion.form>
    </div>
  );
}
