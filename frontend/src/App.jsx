/**
 * App.jsx
 * Top-level routing + the persistent ocean scene. Gates pages by auth/setup
 * state and animates page transitions with Framer Motion.
 */

import { Routes, Route, Navigate, useLocation } from 'react-router-dom';
import { AnimatePresence } from 'framer-motion';
import { useAuth } from './context/AuthContext';
import { ToastProvider } from './components/ui/Toast';
import OceanScene from './three/OceanScene';
import LoadingScreen from './pages/LoadingScreen';
import Login from './pages/Login';
import Register from './pages/Register';
import Layout from './components/layout/Layout';
import Dashboard from './pages/Dashboard';
import Trips from './pages/Trips';
import Transactions from './pages/Transactions';
import Reports from './pages/Reports';
import Settings from './pages/Settings';

export default function App() {
  const { loading, authenticated } = useAuth();
  const location = useLocation();

  if (loading) return <LoadingScreen />;

  return (
    <ToastProvider>
      {/* Persistent generative ocean behind all UI */}
      <OceanScene />

      <AnimatePresence mode="wait">
        <Routes location={location} key={location.pathname}>
          {/* Public */}
          <Route
            path="/register"
            element={authenticated ? <Navigate to="/" replace /> : <Register />}
          />
          <Route
            path="/login"
            element={authenticated ? <Navigate to="/" replace /> : <Login />}
          />

          {/* Protected */}
          {!authenticated ? (
            <Route path="*" element={<Navigate to="/login" replace />} />
          ) : (
            <Route element={<Layout />}>
              <Route path="/" element={<Dashboard />} />
              <Route path="/trips" element={<Trips />} />
              <Route path="/transactions" element={<Transactions />} />
              <Route path="/reports" element={<Reports />} />
              <Route path="/settings" element={<Settings />} />
              <Route path="*" element={<Navigate to="/" replace />} />
            </Route>
          )}
        </Routes>
      </AnimatePresence>
    </ToastProvider>
  );
}
