import React, { useState, useEffect } from 'react';
import { Wifi, WifiOff, RefreshCw } from 'lucide-react';
import { testConnection } from '../../lib/supabase';

const ConnectionStatus: React.FC = () => {
  const [status, setStatus] = useState<{
    connected: boolean;
    message: string;
    testing: boolean;
  }>({
    connected: false,
    message: 'Verificando conexão...',
    testing: false
  });

  const checkConnection = async () => {
    setStatus(prev => ({ ...prev, testing: true }));
    
    try {
      const result = await testConnection();
      setStatus({
        connected: result.success,
        message: result.message,
        testing: false
      });
    } catch (error: any) {
      setStatus({
        connected: false,
        message: error.message || 'Erro ao verificar conexão',
        testing: false
      });
    }
  };

  useEffect(() => {
    checkConnection();
    
    // Verificar conexão a cada 30 segundos
    const interval = setInterval(checkConnection, 30000);
    return () => clearInterval(interval);
  }, []);

  return (
    <div className={`flex items-center gap-2 px-3 py-2 rounded-lg text-sm ${
      status.connected 
        ? 'bg-green-900/20 text-green-400 border border-green-500/30' 
        : 'bg-red-900/20 text-red-400 border border-red-500/30'
    }`}>
      {status.testing ? (
        <RefreshCw className="animate-spin" size={16} />
      ) : status.connected ? (
        <Wifi size={16} />
      ) : (
        <WifiOff size={16} />
      )}
      
      <span className="font-medium">
        {status.connected ? 'Conectado' : 'Desconectado'}
      </span>
      
      <span className="text-xs opacity-75">
        {status.message}
      </span>
      
      {!status.testing && (
        <button
          onClick={checkConnection}
          className="ml-2 p-1 hover:bg-white/10 rounded transition-colors"
          title="Verificar conexão"
        >
          <RefreshCw size={12} />
        </button>
      )}
    </div>
  );
};

export default ConnectionStatus;
