import React, { useState } from 'react';
import { Play, Pause, Clock, Users, Plus, X } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { usePausas } from '../hooks/useSupabase';
import { useAuth } from '../context/AuthContext';
import toast from 'react-hot-toast';
import { SkeletonList } from '../components/UI/SkeletonLoader';
import EmptyState from '../components/UI/EmptyState';
import Card from '../components/UI/Card';

const Pausas: React.FC = () => {
  const { user } = useAuth();
  const { pausas, loading, criarPausa, finalizarPausa } = usePausas();
  const [showNovaPausa, setShowNovaPausa] = useState(false);
  const [novaPausaData, setNovaPausaData] = useState({
    tipo: 'almoco' as 'almoco' | 'lanche' | 'banheiro' | 'outro',
    motivo: ''
  });

  const tiposPausa = {
    almoco: { label: 'Almoço', color: 'bg-blue-500' },
    lanche: { label: 'Lanche', color: 'bg-green-500' },
    banheiro: { label: 'Banheiro', color: 'bg-yellow-500' },
    outro: { label: 'Outro', color: 'bg-purple-500' }
  };

  // Filtrar pausas
  const pausasAtivas = pausas.filter(p => p.status === 'ativa');
  const pausaUsuarioAtiva = pausasAtivas.find(p => p.operador_id === user?.id);
  const historicoRecente = pausas.filter(p => p.status === 'finalizada').slice(0, 10);

  const handleIniciarPausa = async () => {
    if (!user?.posto_id) {
      toast.error('Você precisa estar vinculado a um posto para iniciar uma pausa');
      return;
    }

    const toastId = toast.loading('Iniciando pausa...');
    try {
      await criarPausa({
        operador_id: user.id,
        posto_id: user.posto_id,
        tipo: novaPausaData.tipo,
        motivo: novaPausaData.motivo || null,
        status: 'ativa'
      });
      
      setShowNovaPausa(false);
      setNovaPausaData({ tipo: 'almoco', motivo: '' });
      toast.success('Pausa iniciada!', { id: toastId });
    } catch (error: any) {
      toast.error('Erro ao iniciar pausa: ' + error.message, { id: toastId });
    }
  };

  const handleFinalizarPausa = async (pausaId: string) => {
    const toastId = toast.loading('Finalizando pausa...');
    try {
      await finalizarPausa(pausaId);
      toast.success('Pausa finalizada com sucesso!', { id: toastId });
    } catch (error: any) {
      toast.error('Erro ao finalizar pausa: ' + error.message, { id: toastId });
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">Pausas e Intervalos</h1>
          <p className="text-gray-400">Controle de pausas e filas por posto</p>
        </div>
        
        <button
          onClick={() => setShowNovaPausa(true)}
          disabled={!!pausaUsuarioAtiva}
          className={`${
            pausaUsuarioAtiva 
              ? 'bg-gray-600 cursor-not-allowed' 
              : 'bg-blue-600 hover:bg-blue-700'
          } text-white px-4 py-2 rounded-lg transition-colors flex items-center gap-2`}
        >
          <Plus size={20} />
          {pausaUsuarioAtiva ? 'Pausa Ativa' : 'Nova Pausa'}
        </button>
      </div>

      {/* Pausa Ativa do Usuário */}
      {pausaUsuarioAtiva && (
        <div className="bg-yellow-900/20 border border-yellow-500 rounded-xl p-6">
          <div className="flex items-center justify-between mb-4">
            <div className="flex items-center gap-3">
              <div className="w-3 h-3 bg-yellow-400 rounded-full animate-pulse"></div>
              <h2 className="text-xl font-semibold text-white">Sua Pausa Ativa</h2>
            </div>
            <button
              onClick={() => handleFinalizarPausa(pausaUsuarioAtiva.id)}
              className="bg-red-600 hover:bg-red-700 text-white px-4 py-2 rounded-lg transition-colors flex items-center gap-2"
            >
              <Pause size={16} />
              Finalizar
            </button>
          </div>
        </div>
      )}

      <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
        {/* Fila de Espera */}
        <Card className="p-6">
          <div className="flex items-center gap-2 mb-6">
            <Users className="text-orange-400" size={20} />
            <h2 className="text-xl font-semibold text-white">Pausas Ativas</h2>
            <span className="bg-orange-500 text-white text-xs px-2 py-1 rounded-full">
              {pausasAtivas.length}
            </span>
          </div>
          
          {loading ? <SkeletonList /> : (
            <div className="space-y-3">
              {pausasAtivas.length === 0 ? (
                <EmptyState Icon={Users} title="Nenhuma Pausa Ativa" message="A fila de pausas está vazia." />
              ) : (
                pausasAtivas.map((pausa, index) => (
                  <div key={pausa.id} className="bg-gray-700 rounded-lg p-4">
                    <div className="flex items-center justify-between mb-2">
                      <div className="flex items-center gap-3">
                        <span className="w-6 h-6 bg-blue-600 text-white text-sm rounded-full flex items-center justify-center">
                          {index + 1}
                        </span>
                        <div>
                          <h3 className="text-white font-medium">{pausa.operador?.nome}</h3>
                          <p className="text-gray-400 text-sm">{pausa.posto?.nome}</p>
                        </div>
                      </div>
                      <span className={`px-2 py-1 rounded-full text-xs text-white ${tiposPausa[pausa.tipo]?.color}`}>
                        {tiposPausa[pausa.tipo]?.label}
                      </span>
                    </div>
                  </div>
                ))
              )}
            </div>
          )}
        </Card>

        {/* Histórico Recente */}
        <Card className="p-6">
          <div className="flex items-center gap-2 mb-6">
            <Clock className="text-blue-400" size={20} />
            <h2 className="text-xl font-semibold text-white">Histórico Recente</h2>
          </div>
          
          {loading ? <SkeletonList /> : (
            <div className="space-y-3 max-h-96 overflow-y-auto">
              {historicoRecente.length === 0 ? (
                <EmptyState Icon={Clock} title="Sem Histórico" message="As pausas finalizadas aparecerão aqui." />
              ) : (
                historicoRecente.map((pausa) => (
                  <div key={pausa.id} className="bg-gray-700 rounded-lg p-4">
                    <div className="flex items-center justify-between mb-2">
                      <div>
                        <h3 className="text-white font-medium">{pausa.operador?.nome}</h3>
                        <p className="text-gray-400 text-sm">{pausa.posto?.nome}</p>
                      </div>
                      <span className={`px-2 py-1 rounded-full text-xs text-white ${tiposPausa[pausa.tipo]?.color}`}>
                        {tiposPausa[pausa.tipo]?.label}
                      </span>
                    </div>
                  </div>
                ))
              )}
            </div>
          )}
        </Card>
      </div>

      {/* Modal Nova Pausa */}
      {showNovaPausa && (
        <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50">
          <div className="bg-gray-800 rounded-xl p-6 w-full max-w-md">
            <div className="flex items-center justify-between mb-4">
              <h3 className="text-xl font-semibold text-white">Nova Pausa</h3>
              <button
                onClick={() => setShowNovaPausa(false)}
                className="text-gray-400 hover:text-white"
              >
                <X size={20} />
              </button>
            </div>
            
            <div className="space-y-4">
              <div>
                <label className="block text-sm font-medium text-gray-300 mb-2">
                  Tipo de Pausa
                </label>
                <select 
                  value={novaPausaData.tipo}
                  onChange={(e) => setNovaPausaData({...novaPausaData, tipo: e.target.value as any})}
                  className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
                >
                  <option value="almoco">Almoço</option>
                  <option value="lanche">Lanche</option>
                  <option value="banheiro">Banheiro</option>
                  <option value="outro">Outro</option>
                </select>
              </div>
            </div>
            
            <div className="flex gap-3 mt-6">
              <button
                onClick={() => setShowNovaPausa(false)}
                className="flex-1 bg-gray-600 hover:bg-gray-700 text-white py-2 px-4 rounded-lg transition-colors"
              >
                Cancelar
              </button>
              <button
                onClick={handleIniciarPausa}
                className="flex-1 bg-blue-600 hover:bg-blue-700 text-white py-2 px-4 rounded-lg transition-colors"
              >
                Iniciar Pausa
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default Pausas;
