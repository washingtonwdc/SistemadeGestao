export interface User {
  id: string;
  email: string;
  nome: string;
  perfil: 'admin' | 'supervisor' | 'operador';
  equipe?: string;
  posto?: string;
  ativo: boolean;
  created_at: string;
  updated_at: string;
}

export interface Camera {
  id: string;
  nome: string;
  codigo: string;
  latitude: number;
  longitude: number;
  ativa: boolean;
  posto_id: string;
}

export interface Posto {
  id: string;
  nome: string;
  codigo: string;
  equipe: string;
  ativo: boolean;
}

export interface Pausa {
  id: string;
  operador_id: string;
  posto_id: string;
  tipo: 'almoco' | 'lanche' | 'banheiro' | 'outro';
  inicio: string;
  fim?: string;
  motivo?: string;
  status: 'ativa' | 'finalizada';
}

export interface DiarioObra {
  id: string;
  data: string;
  turno: 'manha' | 'tarde' | 'noite';
  operador_id: string;
  posto_id: string;
  checklist: Record<string, boolean>;
  ocorrencias: string;
  manutencao: string;
  anexos: string[];
  created_at: string;
}

export interface Recado {
  id: string;
  titulo: string;
  conteudo: string;
  autor_id: string;
  destinatario_equipe?: string;
  prioridade: 'baixa' | 'media' | 'alta';
  lido: boolean;
  created_at: string;
}

export interface Solicitacao {
  id: string;
  tipo: 'criar_usuario' | 'alterar_usuario' | 'trocar_posto' | 'acesso';
  solicitante_id: string;
  dados: Record<string, any>;
  status: 'pendente' | 'aprovada' | 'rejeitada';
  aprovador_id?: string;
  motivo_rejeicao?: string;
  created_at: string;
  updated_at: string;
}

export interface Handover {
  id: string;
  data: string;
  turno_anterior: string;
  turno_atual: string;
  operador_anterior_id: string;
  operador_atual_id: string;
  posto_id: string;
  resumo_eventos: string;
  status_equipamentos: string;
  observacoes: string;
  created_at: string;
}
