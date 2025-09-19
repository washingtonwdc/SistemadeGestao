import React, { useState } from 'react';
import { MessageSquare, Plus, X, Send, AlertOctagon, Info, CheckCircle } from 'lucide-react';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { useRecados } from '../hooks/useSupabase';
import { useAuth } from '../context/AuthContext';
import toast from 'react-hot-toast';
import { SkeletonList } from '../components/UI/SkeletonLoader';
import EmptyState from '../components/UI/EmptyState';
import Card from '../components/UI/Card';

const MuralRecados: React.FC = () => {
  const { user } = useAuth();
  const { recados, loading, criarRecado, marcarComoLido } = useRecados();
  const [showNovoRecado, setShowNovoRecado] = useState(false);
  const [novoRecado, setNovoRecado] = useState({
    titulo: '',
    conteudo: '',
    prioridade: 'media' as 'baixa' | 'media' | 'alta',
    destinatario_equipe: ''
  });

  const prioridades = {
    baixa: { label: 'Baixa', color: 'bg-blue-500', icon: Info },
    media: { label: 'Média', color: 'bg-yellow-500', icon: AlertOctagon },
    alta: { label: 'Alta', color: 'bg-red-500', icon: AlertOctagon }
  };

  const equipes = ['Equipe A', 'Equipe B', 'Equipe C']; // Exemplo, idealmente viria do DB

  const handleSalvarRecado = async () => {
    if (!user) return;
    const toastId = toast.loading('Publicando recado...');
    try {
      await criarRecado({
        ...novoRecado,
        autor_id: user.id,
        destinatario_equipe: novoRecado.destinatario_equipe || null
      });
      setShowNovoRecado(false);
      setNovoRecado({ titulo: '', conteudo: '', prioridade: 'media', destinatario_equipe: '' });
      toast.success('Recado publicado!', { id: toastId });
    } catch (error: any) {
      toast.error('Erro ao criar recado: ' + error.message, { id: toastId });
    }
  };

  const handleMarcarLido = async (recadoId: string) => {
    const toastId = toast.loading('Marcando como lido...');
    try {
      await marcarComoLido(recadoId);
      toast.success('Recado marcado como lido.', { id: toastId });
    } catch (error: any) {
      toast.error('Erro ao marcar como lido: ' + error.message, { id: toastId });
    }
  };

  const podeCriarRecado = user?.perfil === 'admin' || user?.perfil === 'supervisor';

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">Mural de Recados</h1>
          <p className="text-gray-400">Avisos e comunicados importantes para a equipe</p>
        </div>
        
        {podeCriarRecado && (
          <button
            onClick={() => setShowNovoRecado(true)}
            className="bg-blue-600 hover:bg-blue-700 text-white px-4 py-2 rounded-lg transition-colors flex items-center gap-2"
          >
            <Plus size={20} />
            Novo Recado
          </button>
        )}
      </div>

      {loading ? (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          {[...Array(3)].map((_, i) => <Card key={i} className="p-6"><SkeletonList /></Card>)}
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          {recados.length === 0 ? (
            <div className="col-span-full">
              <EmptyState Icon={MessageSquare} title="Nenhum Recado" message="Quando houver um novo aviso, ele aparecerá aqui." />
            </div>
          ) : (
            recados.map((recado) => {
              const prioridadeInfo = prioridades[recado.prioridade as keyof typeof prioridades];
              const IconePrioridade = prioridadeInfo.icon;
              
              return (
                <Card key={recado.id} className="flex flex-col">
                  <div className="p-6">
                    <div className="flex items-start justify-between mb-4">
                      <div className="flex-1">
                        <h3 className="text-xl font-semibold text-white">{recado.titulo}</h3>
                        <p className="text-gray-400 text-sm mt-1">
                          Por {recado.autor?.nome} em {format(new Date(recado.created_at), 'dd/MM/yyyy', { locale: ptBR })}
                        </p>
                      </div>
                      <div className={`flex items-center gap-2 px-3 py-1 rounded-full text-xs text-white ${prioridadeInfo.color}`}>
                        <IconePrioridade size={14} />
                        <span>{prioridadeInfo.label}</span>
                      </div>
                    </div>
                    
                    <p className="text-gray-300 leading-relaxed">{recado.conteudo}</p>
                  </div>
                  
                  <div className="mt-auto p-4 border-t border-gray-700 bg-gray-800/50 rounded-b-xl">
                    {!recado.lido ? (
                      <button
                        onClick={() => handleMarcarLido(recado.id)}
                        className="w-full bg-green-600 hover:bg-green-700 text-white px-4 py-2 rounded-lg transition-colors flex items-center justify-center gap-2"
                      >
                        <CheckCircle size={16} />
                        Marcar como lido
                      </button>
                    ) : (
                      <div className="text-green-400 text-sm flex items-center justify-center gap-2">
                        <CheckCircle size={16} />
                        <span>Lido</span>
                      </div>
                    )}
                  </div>
                </Card>
              );
            })
          )}
        </div>
      )}

      {/* Modal Novo Recado */}
      {showNovoRecado && (
        <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
          <div className="bg-gray-800 rounded-xl w-full max-w-2xl">
            <div className="p-6 border-b border-gray-700">
              <div className="flex items-center justify-between">
                <h3 className="text-xl font-semibold text-white">Novo Recado</h3>
                <button
                  onClick={() => setShowNovoRecado(false)}
                  className="text-gray-400 hover:text-white"
                >
                  <X size={20} />
                </button>
              </div>
            </div>
            
            <div className="p-6 space-y-4">
              <input
                type="text"
                value={novoRecado.titulo}
                onChange={(e) => setNovoRecado({...novoRecado, titulo: e.target.value})}
                className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
                placeholder="Assunto principal do recado"
              />
              <textarea
                value={novoRecado.conteudo}
                onChange={(e) => setNovoRecado({...novoRecado, conteudo: e.target.value})}
                className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
                rows={5}
                placeholder="Escreva a mensagem completa aqui..."
              ></textarea>
            </div>
            
            <div className="p-6 border-t border-gray-700 flex justify-end">
              <button
                onClick={handleSalvarRecado}
                className="bg-blue-600 hover:bg-blue-700 text-white px-6 py-2 rounded-lg transition-colors flex items-center gap-2"
              >
                <Send size={16} />
                Publicar Recado
              </button>
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default MuralRecados;
