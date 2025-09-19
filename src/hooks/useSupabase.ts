import { useState, useEffect, useCallback } from 'react';
import { supabase } from '../lib/supabase';
import { User } from '../types';

// Hook para operações com usuários
export const useUsers = () => {
  const [users, setUsers] = useState<User[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const fetchUsers = useCallback(async () => {
    try {
      setLoading(true);
      const { data, error } = await supabase
        .from('usuarios')
        .select('*')
        .order('created_at', { ascending: false });

      if (error) throw error;
      setUsers(data || []);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchUsers();
  }, [fetchUsers]);

  return { users, loading, error, refetch: fetchUsers };
};

// Hook para operações com pausas
export const usePausas = () => {
  const [pausas, setPausas] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const fetchPausas = useCallback(async () => {
    try {
      setLoading(true);
      const { data, error } = await supabase
        .from('pausas')
        .select(`
          *,
          operador:usuarios!pausas_operador_id_fkey(nome, equipe),
          posto:postos!pausas_posto_id_fkey(nome, codigo)
        `)
        .order('created_at', { ascending: false });

      if (error) throw error;
      setPausas(data || []);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  const criarPausa = async (pausaData: any) => {
    const { data, error } = await supabase
      .from('pausas')
      .insert([pausaData])
      .select()
      .single();

    if (error) throw error;
    // Real-time will handle the update
    return data;
  };

  const finalizarPausa = async (pausaId: string) => {
    const { error } = await supabase
      .from('pausas')
      .update({ 
        fim: new Date().toISOString(),
        status: 'finalizada'
      })
      .eq('id', pausaId);

    if (error) throw error;
    // Real-time will handle the update
  };

  useEffect(() => {
    fetchPausas();
  }, [fetchPausas]);

  return { pausas, loading, error, criarPausa, finalizarPausa, refetch: fetchPausas };
};

// Hook para operações com câmeras
export const useCameras = () => {
  const [cameras, setCameras] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const fetchCameras = useCallback(async () => {
    try {
      setLoading(true);
      const { data, error } = await supabase
        .from('cameras')
        .select(`
          *,
          posto:postos!cameras_posto_id_fkey(nome, codigo, equipe)
        `)
        .order('created_at', { ascending: false });

      if (error) throw error;
      setCameras(data || []);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  const toggleCamera = async (cameraId: string, ativa: boolean) => {
    const { error } = await supabase
      .from('cameras')
      .update({ ativa })
      .eq('id', cameraId);

    if (error) throw error;
    await fetchCameras(); // Refresh data
  };

  useEffect(() => {
    fetchCameras();
  }, [fetchCameras]);

  return { cameras, loading, error, toggleCamera, refetch: fetchCameras };
};

// Hook para operações com diário de obra
export const useDiarioObra = () => {
  const [registros, setRegistros] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const fetchRegistros = useCallback(async () => {
    try {
      setLoading(true);
      const { data, error } = await supabase
        .from('diario_obra')
        .select(`
          *,
          operador:usuarios!diario_obra_operador_id_fkey(nome, equipe),
          posto:postos!diario_obra_posto_id_fkey(nome, codigo)
        `)
        .order('data', { ascending: false })
        .order('created_at', { ascending: false });

      if (error) throw error;
      setRegistros(data || []);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  const criarRegistro = async (registroData: any) => {
    const { data, error } = await supabase
      .from('diario_obra')
      .insert([registroData])
      .select()
      .single();

    if (error) throw error;
    await fetchRegistros(); // Refresh data
    return data;
  };

  useEffect(() => {
    fetchRegistros();
  }, [fetchRegistros]);

  return { registros, loading, error, criarRegistro, refetch: fetchRegistros };
};

// Hook para operações com recados
export const useRecados = () => {
  const [recados, setRecados] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const fetchRecados = useCallback(async () => {
    try {
      setLoading(true);
      const { data, error } = await supabase
        .from('recados')
        .select(`
          *,
          autor:usuarios!recados_autor_id_fkey(nome, perfil)
        `)
        .order('created_at', { ascending: false });

      if (error) throw error;
      setRecados(data || []);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  const criarRecado = async (recadoData: any) => {
    const { data, error } = await supabase
      .from('recados')
      .insert([recadoData])
      .select()
      .single();

    if (error) throw error;
    await fetchRecados();
    return data;
  };

  const marcarComoLido = async (recadoId: string) => {
    const { error } = await supabase
      .from('recados')
      .update({ lido: true })
      .eq('id', recadoId);

    if (error) throw error;
    await fetchRecados();
  };

  useEffect(() => {
    fetchRecados();
  }, [fetchRecados]);

  return { recados, loading, error, criarRecado, marcarComoLido, refetch: fetchRecados };
};

// Hook para dashboard stats
export const useDashboardStats = () => {
  const [stats, setStats] = useState<any>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const fetchStats = useCallback(async () => {
    try {
      setLoading(true);
      const { data, error } = await supabase
        .from('dashboard_stats')
        .select('*')
        .single();

      if (error) throw error;
      setStats(data);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchStats();
  }, [fetchStats]);

  return { stats, loading, error, refetch: fetchStats };
};

// Hook para operações com solicitações
export const useSolicitacoes = () => {
  const [solicitacoes, setSolicitacoes] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const fetchSolicitacoes = useCallback(async () => {
    try {
      setLoading(true);
      const { data, error } = await supabase
        .from('solicitacoes')
        .select(`
          *,
          solicitante:usuarios!solicitacoes_solicitante_id_fkey(nome),
          aprovador:usuarios!solicitacoes_aprovador_id_fkey(nome)
        `)
        .order('created_at', { ascending: false });

      if (error) throw error;
      setSolicitacoes(data || []);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  const criarSolicitacao = async (solicitacaoData: any) => {
    const { data, error } = await supabase
      .from('solicitacoes')
      .insert([solicitacaoData])
      .select()
      .single();

    if (error) throw error;
    await fetchSolicitacoes();
    return data;
  };

  const atualizarStatusSolicitacao = async (solicitacaoId: string, status: 'aprovada' | 'rejeitada', aprovadorId: string, motivoRejeicao?: string) => {
    const { error } = await supabase
      .from('solicitacoes')
      .update({
        status,
        aprovador_id: aprovadorId,
        motivo_rejeicao: motivoRejeicao || null,
      })
      .eq('id', solicitacaoId);

    if (error) throw error;
    await fetchSolicitacoes();
  };

  useEffect(() => {
    fetchSolicitacoes();
  }, [fetchSolicitacoes]);

  return { solicitacoes, loading, error, criarSolicitacao, atualizarStatusSolicitacao, refetch: fetchSolicitacoes };
};

// Hook para operações com handover
export const useHandover = () => {
  const [handovers, setHandovers] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const fetchHandovers = useCallback(async () => {
    try {
      setLoading(true);
      const { data, error } = await supabase
        .from('handover')
        .select(`
          *,
          operador_anterior:usuarios!handover_operador_anterior_id_fkey(nome),
          operador_atual:usuarios!handover_operador_atual_id_fkey(nome),
          posto:postos!handover_posto_id_fkey(nome)
        `)
        .order('created_at', { ascending: false });

      if (error) throw error;
      setHandovers(data || []);
    } catch (err: any) {
      setError(err.message);
    } finally {
      setLoading(false);
    }
  }, []);

  const criarHandover = async (handoverData: any) => {
    const { data, error } = await supabase
      .from('handover')
      .insert([handoverData])
      .select()
      .single();

    if (error) throw error;
    await fetchHandovers();
    return data;
  };

  useEffect(() => {
    fetchHandovers();
  }, [fetchHandovers]);

  return { handovers, loading, error, criarHandover, refetch: fetchHandovers };
};


// Hook para real-time subscriptions
export const useRealtimeSubscription = (table: string, callback: (payload: any) => void) => {
  useEffect(() => {
    const channel = supabase
      .channel('realtime-all')
      .on('postgres_changes', 
        { event: '*', schema: 'public' }, 
        callback
      )
      .subscribe();

    return () => {
      supabase.removeChannel(channel);
    };
  }, [callback]);
};
