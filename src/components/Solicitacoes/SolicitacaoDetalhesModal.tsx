import React, { useState } from 'react';
import { X, ThumbsUp, ThumbsDown } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';

interface Props {
  solicitacao: any;
  onClose: () => void;
  podeAprovar: boolean;
  atualizarStatus: (id: string, status: 'aprovada' | 'rejeitada', aprovadorId: string, motivo?: string) => Promise<void>;
  currentUser: any;
}

const SolicitacaoDetalhesModal: React.FC<Props> = ({ solicitacao, onClose, podeAprovar, atualizarStatus, currentUser }) => {
  const [motivoRejeicao, setMotivoRejeicao] = useState('');
  const [showRejeicaoInput, setShowRejeicaoInput] = useState(false);

  const handleAprovar = async () => {
    await atualizarStatus(solicitacao.id, 'aprovada', currentUser.id);
    onClose();
  };

  const handleRejeitar = async () => {
    if (!motivoRejeicao) {
      alert('Por favor, forneça um motivo para a rejeição.');
      return;
    }
    await atualizarStatus(solicitacao.id, 'rejeitada', currentUser.id, motivoRejeicao);
    onClose();
  };

  const tipoMap = {
    criar_usuario: 'Criação de Usuário',
    alterar_usuario: 'Alteração de Usuário',
    trocar_posto: 'Troca de Posto',
    acesso: 'Solicitação de Acesso'
  };

  const renderDados = () => {
    if (!solicitacao.dados) return <p className="text-gray-400">Sem dados adicionais.</p>;
    return (
      <div className="space-y-2">
        {Object.entries(solicitacao.dados).map(([key, value]) => (
          <div key={key}>
            <p className="text-sm text-gray-400 capitalize">{key.replace('_', ' ')}</p>
            <p className="text-white font-medium">{String(value)}</p>
          </div>
        ))}
      </div>
    );
  };

  return (
    <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
      <div className="bg-gray-800 rounded-xl w-full max-w-2xl max-h-[90vh] overflow-y-auto">
        <div className="p-6 border-b border-gray-700 flex items-center justify-between">
          <h3 className="text-xl font-semibold text-white">Detalhes da Solicitação</h3>
          <button onClick={onClose} className="text-gray-400 hover:text-white"><X size={20} /></button>
        </div>
        <div className="p-6 space-y-6">
          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div className="bg-gray-700 p-4 rounded-lg">
              <h4 className="text-gray-300 text-sm mb-1">Tipo</h4>
              <p className="text-white font-medium">{tipoMap[solicitacao.tipo as keyof typeof tipoMap]}</p>
            </div>
            <div className="bg-gray-700 p-4 rounded-lg">
              <h4 className="text-gray-300 text-sm mb-1">Solicitante</h4>
              <p className="text-white font-medium">{solicitacao.solicitante?.nome}</p>
            </div>
          </div>
          
          <div>
            <h4 className="text-lg font-semibold text-white mb-2">Dados da Solicitação</h4>
            <div className="bg-gray-700 p-4 rounded-lg">{renderDados()}</div>
          </div>

          {solicitacao.status === 'rejeitada' && solicitacao.motivo_rejeicao && (
            <div>
              <h4 className="text-lg font-semibold text-red-400 mb-2">Motivo da Rejeição</h4>
              <div className="bg-red-900/20 border border-red-500/50 p-4 rounded-lg">
                <p className="text-red-300">{solicitacao.motivo_rejeicao}</p>
                <p className="text-xs text-red-400/70 mt-2">Rejeitado por: {solicitacao.aprovador?.nome}</p>
              </div>
            </div>
          )}
        </div>
        
        {podeAprovar && solicitacao.status === 'pendente' && (
          <div className="p-6 border-t border-gray-700 space-y-4">
            {showRejeicaoInput && (
              <div>
                <label className="block text-sm font-medium text-gray-300 mb-2">Motivo da Rejeição</label>
                <textarea
                  value={motivoRejeicao}
                  onChange={(e) => setMotivoRejeicao(e.target.value)}
                  className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
                  rows={3}
                  placeholder="Descreva por que a solicitação está sendo rejeitada..."
                />
                <div className="flex gap-3 mt-2 justify-end">
                  <button onClick={() => setShowRejeicaoInput(false)} className="text-gray-400 hover:text-white text-sm">Cancelar</button>
                  <button onClick={handleRejeitar} className="bg-red-600 hover:bg-red-700 text-white px-4 py-2 rounded-lg flex items-center gap-2">
                    <ThumbsDown size={16} /> Confirmar Rejeição
                  </button>
                </div>
              </div>
            )}
            
            {!showRejeicaoInput && (
              <div className="flex gap-4 justify-end">
                <button onClick={() => setShowRejeicaoInput(true)} className="bg-gray-600 hover:bg-gray-700 text-white px-6 py-2 rounded-lg flex items-center gap-2">
                  <ThumbsDown size={16} /> Rejeitar
                </button>
                <button onClick={handleAprovar} className="bg-green-600 hover:bg-green-700 text-white px-6 py-2 rounded-lg flex items-center gap-2">
                  <ThumbsUp size={16} /> Aprovar
                </button>
              </div>
            )}
          </div>
        )}
      </div>
    </div>
  );
};

export default SolicitacaoDetalhesModal;
