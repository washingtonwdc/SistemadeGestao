import React, { useState } from 'react';
import { Mail, Plus, X, Eye, Check, ThumbsUp, ThumbsDown, Clock } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { useSolicitacoes } from '../hooks/useSupabase';
import { useAuth } from '../context/AuthContext';
import NovaSolicitacaoModal from '../components/Solicitacoes/NovaSolicitacaoModal';
import SolicitacaoDetalhesModal from '../components/Solicitacoes/SolicitacaoDetalhesModal';

const Solicitacoes: React.FC = () => {
  const { user } = useAuth();
  const { solicitacoes, loading, criarSolicitacao, atualizarStatusSolicitacao } = useSolicitacoes();
  const [showNova, setShowNova] = useState(false);
  const [selecionada, setSelecionada] = useState<any>(null);

  const podeAprovar = user?.perfil === 'admin' || user?.perfil === 'supervisor';

  const statusMap = {
    pendente: { label: 'Pendente', color: 'bg-yellow-500', icon: Clock },
    aprovada: { label: 'Aprovada', color: 'bg-green-500', icon: ThumbsUp },
    rejeitada: { label: 'Rejeitada', color: 'bg-red-500', icon: ThumbsDown }
  };

  const tipoMap = {
    criar_usuario: 'Criação de Usuário',
    alterar_usuario: 'Alteração de Usuário',
    trocar_posto: 'Troca de Posto',
    acesso: 'Solicitação de Acesso'
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-[400px]">
        <div className="text-white">Carregando solicitações...</div>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">Solicitações Internas</h1>
          <p className="text-gray-400">Fluxo de criação, alteração e aprovações</p>
        </div>
        
        <button
          onClick={() => setShowNova(true)}
          className="bg-blue-600 hover:bg-blue-700 text-white px-4 py-2 rounded-lg transition-colors flex items-center gap-2"
        >
          <Plus size={20} />
          Nova Solicitação
        </button>
      </div>

      <div className="bg-gray-800 rounded-xl border border-gray-700">
        <div className="p-6">
          <h2 className="text-xl font-semibold text-white">Minhas Solicitações</h2>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-sm text-left text-gray-400">
            <thead className="text-xs text-gray-400 uppercase bg-gray-700/50">
              <tr>
                <th scope="col" className="px-6 py-3">Tipo</th>
                <th scope="col" className="px-6 py-3">Solicitante</th>
                <th scope="col" className="px-6 py-3">Data</th>
                <th scope="col" className="px-6 py-3">Status</th>
                <th scope="col" className="px-6 py-3">Ações</th>
              </tr>
            </thead>
            <tbody>
              {solicitacoes.length === 0 ? (
                <tr>
                  <td colSpan={5} className="text-center py-8 text-gray-500">
                    Nenhuma solicitação encontrada.
                  </td>
                </tr>
              ) : (
                solicitacoes.map(sol => {
                  const statusInfo = statusMap[sol.status as keyof typeof statusMap];
                  const IconeStatus = statusInfo.icon;
                  return (
                    <tr key={sol.id} className="bg-gray-800 border-b border-gray-700 hover:bg-gray-700/50">
                      <td className="px-6 py-4 font-medium text-white whitespace-nowrap">
                        {tipoMap[sol.tipo as keyof typeof tipoMap] || sol.tipo}
                      </td>
                      <td className="px-6 py-4">{sol.solicitante?.nome || 'N/A'}</td>
                      <td className="px-6 py-4">{format(new Date(sol.created_at), 'dd/MM/yyyy HH:mm', { locale: ptBR })}</td>
                      <td className="px-6 py-4">
                        <div className={`flex items-center gap-2 px-2 py-1 rounded-full text-xs text-white ${statusInfo.color}`}>
                          <IconeStatus size={14} />
                          <span>{statusInfo.label}</span>
                        </div>
                      </td>
                      <td className="px-6 py-4">
                        <button
                          onClick={() => setSelecionada(sol)}
                          className="text-blue-400 hover:text-blue-300 flex items-center gap-1"
                        >
                          <Eye size={16} />
                          Ver Detalhes
                        </button>
                      </td>
                    </tr>
                  );
                })
              )}
            </tbody>
          </table>
        </div>
      </div>

      {showNova && (
        <NovaSolicitacaoModal
          onClose={() => setShowNova(false)}
          criarSolicitacao={criarSolicitacao}
          currentUser={user}
        />
      )}

      {selecionada && (
        <SolicitacaoDetalhesModal
          solicitacao={selecionada}
          onClose={() => setSelecionada(null)}
          podeAprovar={podeAprovar}
          atualizarStatus={atualizarStatusSolicitacao}
          currentUser={user}
        />
      )}
    </div>
  );
};

export default Solicitacoes;
