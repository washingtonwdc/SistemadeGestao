import React from 'react';
import { BrowserRouter, Routes, Route, Navigate } from 'react-router-dom';
import { AuthProvider, useAuth } from './context/AuthContext';
import LoginForm from './components/Auth/LoginForm';
import MainLayout from './components/Layout/MainLayout';
import Dashboard from './pages/Dashboard';
import MapaCameras from './pages/MapaCameras';
import Pausas from './pages/Pausas';
import DiarioObra from './pages/DiarioObra';
import MuralRecados from './pages/MuralRecados';
import Solicitacoes from './pages/Solicitacoes';
import Handover from './pages/Handover';
import Relatorios from './pages/Relatorios';
import ToastProvider from './components/UI/ToastProvider';
import SkeletonLoader from './components/UI/SkeletonLoader';

// Protected Route component
const ProtectedRoute: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const { user, loading } = useAuth();

  if (loading) {
    return (
      <div className="min-h-screen bg-gray-900 flex items-center justify-center">
        <div className="w-full max-w-md p-8">
          <SkeletonLoader className="h-8 w-3/4 mx-auto mb-4" />
          <SkeletonLoader className="h-4 w-1/2 mx-auto" />
        </div>
      </div>
    );
  }

  return user ? <>{children}</> : <Navigate to="/login" />;
};

// App content with routing
const AppContent: React.FC = () => {
  const { user, loading } = useAuth();

  if (loading) {
    return (
      <div className="min-h-screen bg-gray-900 flex items-center justify-center">
         <div className="w-full max-w-md p-8">
          <SkeletonLoader className="h-8 w-3/4 mx-auto mb-4" />
          <SkeletonLoader className="h-4 w-1/2 mx-auto" />
        </div>
      </div>
    );
  }

  return (
    <BrowserRouter>
      <Routes>
        <Route 
          path="/login" 
          element={user ? <Navigate to="/dashboard" /> : <LoginForm />} 
        />
        
        <Route 
          path="/" 
          element={
            <ProtectedRoute>
              <MainLayout />
            </ProtectedRoute>
          }
        >
          <Route index element={<Navigate to="/dashboard" />} />
          <Route path="dashboard" element={<Dashboard />} />
          <Route path="mapa" element={<MapaCameras />} />
          <Route path="pausas" element={<Pausas />} />
          <Route path="diario" element={<DiarioObra />} />
          <Route path="mural" element={<MuralRecados />} />
          <Route path="solicitacoes" element={<Solicitacoes />} />
          <Route path="handover" element={<Handover />} />
          <Route path="relatorios" element={<Relatorios />} />
          <Route path="configuracoes" element={<div className="text-white">Configurações (Em desenvolvimento)</div>} />
        </Route>

        <Route path="*" element={<Navigate to="/dashboard" />} />
      </Routes>
    </BrowserRouter>
  );
};

// Main App component
const App: React.FC = () => {
  return (
    <AuthProvider>
      <ToastProvider>
        <AppContent />
      </ToastProvider>
    </AuthProvider>
  );
};

export default App;
