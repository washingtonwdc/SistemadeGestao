import React, { useState } from 'react';
import { X, Send } from 'lucide-react';
import { useForm, Controller } from 'react-hook-form';
import { zodResolver } from '@hookform/resolvers/zod';
import { z } from 'zod';

const solicitacaoSchema = z.object({
  tipo: z.enum(['criar_usuario', 'alterar_usuario', 'trocar_posto', 'acesso']),
  dados: z.object({
    nome: z.string().optional(),
    email: z.string().email('E-mail inválido').optional(),
    perfil: z.enum(['operador', 'supervisor']).optional(),
    justificativa: z.string().min(10, 'A justificativa é muito curta.'),
  }).passthrough(),
});

type SolicitacaoFormData = z.infer<typeof solicitacaoSchema>;

interface Props {
  onClose: () => void;
  criarSolicitacao: (data: any) => Promise<any>;
  currentUser: any;
}

const NovaSolicitacaoModal: React.FC<Props> = ({ onClose, criarSolicitacao, currentUser }) => {
  const { control, handleSubmit, watch, formState: { errors, isSubmitting } } = useForm<SolicitacaoFormData>({
    resolver: zodResolver(solicitacaoSchema),
    defaultValues: {
      tipo: 'criar_usuario',
      dados: { justificativa: '' },
    },
  });
  const tipoSelecionado = watch('tipo');

  const onSubmit = async (data: SolicitacaoFormData) => {
    try {
      await criarSolicitacao({
        ...data,
        solicitante_id: currentUser.id,
        status: 'pendente',
      });
      onClose();
    } catch (error) {
      console.error("Erro ao criar solicitação:", error);
      alert('Falha ao enviar solicitação.');
    }
  };

  const renderFields = () => {
    switch (tipoSelecionado) {
      case 'criar_usuario':
        return (
          <>
            <Controller
              name="dados.nome"
              control={control}
              render={({ field }) => (
                <div>
                  <label className="block text-sm font-medium text-gray-300 mb-2">Nome do Novo Usuário</label>
                  <input {...field} placeholder="Nome completo" className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white" />
                </div>
              )}
            />
            <Controller
              name="dados.email"
              control={control}
              render={({ field }) => (
                <div>
                  <label className="block text-sm font-medium text-gray-300 mb-2">E-mail</label>
                  <input {...field} type="email" placeholder="email@dominio.com" className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white" />
                  {errors.dados?.email && <p className="text-red-400 text-sm mt-1">{errors.dados.email.message}</p>}
                </div>
              )}
            />
            <Controller
              name="dados.perfil"
              control={control}
              render={({ field }) => (
                <div>
                  <label className="block text-sm font-medium text-gray-300 mb-2">Perfil</label>
                  <select {...field} className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white">
                    <option value="operador">Operador</option>
                    <option value="supervisor">Supervisor</option>
                  </select>
                </div>
              )}
            />
          </>
        );
      default:
        return null;
    }
  };

  return (
    <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
      <div className="bg-gray-800 rounded-xl w-full max-w-2xl">
        <div className="p-6 border-b border-gray-700 flex items-center justify-between">
          <h3 className="text-xl font-semibold text-white">Nova Solicitação</h3>
          <button onClick={onClose} className="text-gray-400 hover:text-white"><X size={20} /></button>
        </div>
        <form onSubmit={handleSubmit(onSubmit)}>
          <div className="p-6 space-y-4">
            <Controller
              name="tipo"
              control={control}
              render={({ field }) => (
                <div>
                  <label className="block text-sm font-medium text-gray-300 mb-2">Tipo de Solicitação</label>
                  <select {...field} className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white">
                    <option value="criar_usuario">Criar Novo Usuário</option>
                    <option value="alterar_usuario">Alterar Usuário</option>
                    <option value="trocar_posto">Trocar de Posto</option>
                    <option value="acesso">Solicitar Acesso</option>
                  </select>
                </div>
              )}
            />
            {renderFields()}
            <Controller
              name="dados.justificativa"
              control={control}
              render={({ field }) => (
                <div>
                  <label className="block text-sm font-medium text-gray-300 mb-2">Justificativa</label>
                  <textarea {...field} rows={4} placeholder="Descreva o motivo e a necessidade desta solicitação." className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white" />
                  {errors.dados?.justificativa && <p className="text-red-400 text-sm mt-1">{errors.dados.justificativa.message}</p>}
                </div>
              )}
            />
          </div>
          <div className="p-6 border-t border-gray-700 flex justify-end">
            <button type="submit" disabled={isSubmitting} className="bg-blue-600 hover:bg-blue-700 disabled:bg-blue-800 text-white px-6 py-2 rounded-lg flex items-center gap-2">
              <Send size={16} />
              {isSubmitting ? 'Enviando...' : 'Enviar Solicitação'}
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};

export default NovaSolicitacaoModal;
