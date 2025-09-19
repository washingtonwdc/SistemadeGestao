import React, { useState, useMemo } from 'react';
import { RefreshCw, FileText, MessageSquare, Check, Send, AlertTriangle } from 'lucide-react';
import { useAuth } from '../context/AuthContext';
import { useDiarioObra, useRecados, useHandover } from '../hooks/useSupabase';
import { format } from 'date-fns';
import { ptBR } from 'date-fns/locale';

const Handover: React.FC = () => {
  const { user } = useAuth();
  const { registros: registrosDiario, loading: loadingDiario } = useDiarioObra();
  const { recados, loading: loadingRecados } = useRecados();
  const { criarHandover, loading: loadingHandover } = useHandover();
  const [observacoes, setObservacoes] = useState('');
  const [handoverConfirmado, setHandoverConfirmado] = useState(false);

  // Simula o turno anterior para buscar dados relevantes
  const { turnoAnterior, operadorAnterior } = useMemo(() => {
    // Lógica simplificada para determinar o turno anterior
    // Em um sistema real, isso seria mais robusto
    const ultimoRegistro = registrosDiario[0];
    return {
      turnoAnterior: ultimoRegistro?.turno || 'N/A',
      operadorAnterior: ultimoRegistro?.operador || { id: null, nome: 'N/A' }
    };
  }, [registrosDiario]);

  const eventosRelevantes = useMemo(() => {
    return registrosDiario
      .filter(r => r.operador_id === operadorAnterior.id)
      .slice(0, 3)
      .map(r => ({
        id: r.id,
        tipo: 'diario',
        descricao: r.ocorrencias || 'Sem ocorrências registradas.',
        data: r.created_at
      }));
  }, [registrosDiario, operadorAnterior]);

  const recadosPendentes = useMemo(() => {
    return recados
      .filter(r => !r.lido && (r.destinatario_equipe === user?.equipe || !r.destinatario_equipe))
      .slice(0, 3);
  }, [recados, user]);

  const handleConfirmarHandover = async () => {
    if (!user || !operadorAnterior.id || !user.posto_id) {
      alert('Informações do usuário ou posto incompletas para realizar o handover.');
      return;
    }

    const resumoEventos = eventosRelevantes.map(e => e.descricao).join('\n');
    
    try {
      await criarHandover({
        data: new Date().toISOString(),
        turno_anterior: turnoAnterior,
        turno_atual: 'Manhã', // Simplificado
        operador_anterior_id: operadorAnterior.id,
        operador_atual_id: user.id,
        posto_id: user.posto_id,
        resumo_eventos: resumoEventos,
        status_equipamentos: 'Verificar no checklist.', // Simplificado
        observacoes: observacoes,
      });
      setHandoverConfirmado(true);
    } catch (error: any) {
      alert('Erro ao confirmar a troca de turno: ' + error.message);
    }
  };

  const loading = loadingDiario || loadingRecados || loadingHandover;

  if (loading && !handoverConfirmado) {
    return (
      <div className="flex items-center justify-center min-h-[400px]">
        <div className="text-white">Carregando dados para troca de turno...</div>
      </div>
    );
  }

  if (handoverConfirmado) {
    return (
      <div className="bg-gray-800 rounded-xl p-8 border border-green-500/30 text-center">
        <Check size={48} className="text-green-400 mx-auto mb-4" />
        <h2 className="text-2xl font-bold text-white mb-2">Troca de Turno Confirmada!</h2>
        <p className="text-gray-400">O registro da sua passagem de turno foi salvo com sucesso. Bom trabalho!</p>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">Painel de Troca de Turno</h1>
          <p className="text-gray-400">Resumo do turno anterior e confirmação de handover</p>
        </div>
      </div>

      <div className="bg-gray-800 rounded-xl border border-gray-700">
        <div className="p-6 border-b border-gray-700">
          <h2 className="text-xl font-semibold text-white">Resumo do Turno Anterior</h2>
          <p className="text-gray-400 text-sm">
            Operador: <span className="font-medium text-white">{operadorAnterior.nome}</span> | 
            Turno: <span className="font-medium text-white capitalize">{turnoAnterior}</span>
          </p>
        </div>

        <div className="p-6 grid grid-cols-1 lg:grid-cols-2 gap-6">
          {/* Eventos do Diário */}
          <div>
            <div className="flex items-center gap-2 mb-4">
              <FileText className="text-blue-400" size={20} />
              <h3 className="text-lg font-semibold text-white">Principais Ocorrências</h3>
            </div>
            <div className="space-y-3">
              {eventosRelevantes.length > 0 ? eventosRelevantes.map(evento => (
                <div key={evento.id} className="bg-gray-700 p-4 rounded-lg">
                  <p className="text-gray-300 text-sm">{evento.descricao}</p>
                  <p className="text-xs text-gray-500 mt-2">
                    {format(new Date(evento.data), 'dd/MM HH:mm', { locale: ptBR })}
                  </p>
                </div>
              )) : (
                <p className="text-gray-500 text-sm text-center py-4">Nenhuma ocorrência importante no último turno.</p>
              )}
            </div>
          </div>

          {/* Recados Pendentes */}
          <div>
            <div className="flex items-center gap-2 mb-4">
              <MessageSquare className="text-yellow-400" size={20} />
              <h3 className="text-lg font-semibold text-white">Recados Pendentes</h3>
            </div>
            <div className="space-y-3">
              {recadosPendentes.length > 0 ? recadosPendentes.map(recado => (
                <div key={recado.id} className={`bg-gray-700 p-4 rounded-lg border-l-4 ${
                  recado.prioridade === 'alta' ? 'border-red-500' : 'border-yellow-500'
                }`}>
                  <h4 className="font-bold text-white">{recado.titulo}</h4>
                  <p className="text-gray-300 text-sm mt-1">{recado.conteudo}</p>
                  <p className="text-xs text-gray-500 mt-2">
                    Por {recado.autor?.nome}
                  </p>
                </div>
              )) : (
                <p className="text-gray-500 text-sm text-center py-4">Nenhum recado pendente.</p>
              )}
            </div>
          </div>
        </div>

        <div className="p-6 border-t border-gray-700">
          <h3 className="text-lg font-semibold text-white mb-4">Confirmação e Observações</h3>
          <div>
            <label className="block text-sm font-medium text-gray-300 mb-2">
              Observações da Passagem de Turno
            </label>
            <textarea
              value={observacoes}
              onChange={(e) => setObservacoes(e.target.value)}
              rows={4}
              className="w-full bg-gray-700 border border-gray-600 rounded-lg p-3 text-white"
              placeholder="Descreva qualquer informação adicional relevante para o próximo turno..."
            />
          </div>
          <div className="mt-4 flex items-start gap-3 bg-blue-900/20 p-4 rounded-lg border border-blue-500/30">
            <Check size={20} className="text-blue-400 mt-1 flex-shrink-0" />
            <div>
              <p className="text-blue-300 font-medium">
                Ao confirmar, você declara estar ciente de todos os eventos, ocorrências e recados do turno anterior.
              </p>
              <p className="text-blue-400/80 text-sm mt-1">
                Esta ação será registrada com seu usuário e data/hora.
              </p>
            </div>
          </div>
        </div>

        <div className="p-6 border-t border-gray-700 flex justify-end">
          <button
            onClick={handleConfirmarHandover}
            disabled={loadingHandover}
            className="bg-green-600 hover:bg-green-700 disabled:bg-green-800 text-white px-6 py-3 rounded-lg flex items-center gap-2 text-lg font-bold"
          >
            <Send size={20} />
            {loadingHandover ? 'Confirmando...' : 'Confirmar Troca de Turno'}
          </button>
        </div>
      </div>
    </div>
  );
};

export default Handover;
