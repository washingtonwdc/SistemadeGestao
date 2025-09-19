import React, { useCallback } from 'react';
import { 
  Users, 
  Camera, 
  Clock, 
  AlertTriangle,
  Activity,
  CheckCircle,
  XCircle,
  TrendingUp
} from 'lucide-react';
import { useDashboardStats, usePausas, useRealtimeSubscription } from '../hooks/useSupabase';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { SkeletonCard, SkeletonList } from '../components/UI/SkeletonLoader';
import EmptyState from '../components/UI/EmptyState';
import Card from '../components/UI/Card';

const Dashboard: React.FC = () => {
  const { stats, loading: statsLoading, refetch: refetchStats } = useDashboardStats();
  const { pausas, loading: pausasLoading, refetch: refetchPausas } = usePausas();

  // Real-time subscription para atualizações
  const handleRealtimeUpdate = useCallback((payload: any) => {
    console.log('Atualização em tempo real:', payload);
    refetchPausas();
    refetchStats();
  }, [refetchPausas, refetchStats]);

  useRealtimeSubscription('*', handleRealtimeUpdate);

  // Filtrar pausas ativas e atividade recente
  const pausasAtivas = pausas.filter(p => p.status === 'ativa');
  const atividadeRecente = pausas.slice(0, 5).map(pausa => ({
    id: pausa.id,
    type: 'pausa',
    message: `${pausa.operador?.nome} ${pausa.status === 'ativa' ? 'iniciou' : 'finalizou'} pausa ${pausa.tipo} - ${pausa.posto?.nome}`,
    time: format(new Date(pausa.created_at), 'HH:mm', { locale: ptBR }),
    status: pausa.status === 'ativa' ? 'info' : 'success'
  }));

  const dashboardStats = [
    {
      title: 'Operadores Online',
      value: stats?.operadores_total || '0',
      subtitle: 'total cadastrados',
      icon: Users,
      color: 'text-green-400',
      bgColor: 'bg-green-400/10'
    },
    {
      title: 'Câmeras Ativas',
      value: stats?.cameras_ativas || '0',
      subtitle: 'funcionando',
      icon: Camera,
      color: 'text-blue-400',
      bgColor: 'bg-blue-400/10'
    },
    {
      title: 'Pausas Ativas',
      value: pausasAtivas.length.toString(),
      subtitle: 'em andamento',
      icon: Clock,
      color: 'text-yellow-400',
      bgColor: 'bg-yellow-400/10'
    },
    {
      title: 'Registros Hoje',
      value: stats?.registros_hoje || '0',
      subtitle: 'diário de obra',
      icon: AlertTriangle,
      color: 'text-purple-400',
      bgColor: 'bg-purple-400/10'
    }
  ];

  const equipmentStatus = [
    { name: 'Servidor Principal', status: 'online', uptime: '99.9%' },
    { name: 'Switch Rede A', status: 'online', uptime: '98.5%' },
    { name: 'DVR Setor 1', status: 'warning', uptime: '95.2%' },
    { name: 'Backup Server', status: 'offline', uptime: '0%' }
  ];

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">Dashboard</h1>
          <p className="text-gray-400">Visão geral do sistema de monitoramento</p>
        </div>
        
        <div className="flex items-center gap-2 text-green-400">
          <div className="w-2 h-2 bg-green-400 rounded-full animate-pulse"></div>
          <span className="text-sm">Atualização em tempo real</span>
        </div>
      </div>

      {/* Stats Cards */}
      <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
        {statsLoading ? (
          [...Array(4)].map((_, i) => <SkeletonCard key={i} />)
        ) : (
          dashboardStats.map((stat) => {
            const Icon = stat.icon;
            return (
              <Card key={stat.title} className="p-6">
                <div className="flex items-center justify-between">
                  <div>
                    <p className="text-gray-400 text-sm font-medium">{stat.title}</p>
                    <p className="text-3xl font-bold text-white mt-2">{stat.value}</p>
                    <p className="text-gray-500 text-sm mt-1">{stat.subtitle}</p>
                  </div>
                  <div className={`p-3 rounded-lg ${stat.bgColor}`}>
                    <Icon className={stat.color} size={24} />
                  </div>
                </div>
              </Card>
            );
          })
        )}
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Recent Activity */}
        <Card className="p-6">
          <div className="flex items-center gap-2 mb-6">
            <Activity className="text-blue-400" size={20} />
            <h2 className="text-xl font-semibold text-white">Atividade Recente</h2>
          </div>
          
          {pausasLoading ? <SkeletonList /> : (
            <div className="space-y-4">
              {atividadeRecente.length === 0 ? (
                <EmptyState Icon={Activity} title="Nenhuma Atividade" message="As pausas recentes aparecerão aqui." />
              ) : (
                atividadeRecente.map((activity) => (
                  <div key={activity.id} className="flex items-start gap-3 p-3 bg-gray-700 rounded-lg hover:bg-gray-600 transition-colors">
                    <div className={`w-2 h-2 rounded-full mt-2 flex-shrink-0 ${
                      activity.status === 'success' ? 'bg-green-400' :
                      activity.status === 'warning' ? 'bg-yellow-400' : 'bg-blue-400'
                    }`} />
                    <div className="flex-1">
                      <p className="text-white text-sm">{activity.message}</p>
                      <p className="text-gray-400 text-xs mt-1">{activity.time}</p>
                    </div>
                  </div>
                ))
              )}
            </div>
          )}
        </Card>

        {/* Equipment Status */}
        <Card className="p-6">
          <div className="flex items-center gap-2 mb-6">
            <Activity className="text-green-400" size={20} />
            <h2 className="text-xl font-semibold text-white">Status dos Equipamentos</h2>
          </div>
          
          <div className="space-y-4">
            {equipmentStatus.map((equipment, index) => (
              <div key={index} className="flex items-center justify-between p-3 bg-gray-700 rounded-lg hover:bg-gray-600 transition-colors">
                <div className="flex items-center gap-3">
                  {equipment.status === 'online' ? (
                    <CheckCircle className="text-green-400" size={16} />
                  ) : equipment.status === 'warning' ? (
                    <AlertTriangle className="text-yellow-400" size={16} />
                  ) : (
                    <XCircle className="text-red-400" size={16} />
                  )}
                  <span className="text-white font-medium">{equipment.name}</span>
                </div>
                <div className="text-right">
                  <span className={`text-sm font-medium ${
                    equipment.status === 'online' ? 'text-green-400' :
                    equipment.status === 'warning' ? 'text-yellow-400' : 'text-red-400'
                  }`}>
                    {equipment.status === 'online' ? 'Online' :
                     equipment.status === 'warning' ? 'Alerta' : 'Offline'}
                  </span>
                  <p className="text-gray-400 text-xs">Uptime: {equipment.uptime}</p>
                </div>
              </div>
            ))}
          </div>
        </Card>
      </div>

      {/* Pausas Ativas */}
      {pausasAtivas.length > 0 && (
        <div className="bg-yellow-900/20 border border-yellow-500 rounded-xl p-6">
          <div className="flex items-center gap-2 mb-4">
            <Clock className="text-yellow-400" size={20} />
            <h2 className="text-xl font-semibold text-white">Pausas Ativas</h2>
            <span className="bg-yellow-500 text-black text-xs px-2 py-1 rounded-full font-medium">
              {pausasAtivas.length}
            </span>
          </div>
          
          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
            {pausasAtivas.map((pausa) => (
              <div key={pausa.id} className="bg-gray-800 rounded-lg p-4 border border-yellow-500/30">
                <div className="flex items-center justify-between mb-2">
                  <h3 className="text-white font-medium">{pausa.operador?.nome}</h3>
                  <span className="text-yellow-400 text-sm capitalize">{pausa.tipo}</span>
                </div>
                <p className="text-gray-400 text-sm">{pausa.posto?.nome}</p>
                <p className="text-gray-500 text-xs mt-1">
                  Início: {format(new Date(pausa.inicio), 'HH:mm', { locale: ptBR })}
                </p>
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
};

export default Dashboard;
