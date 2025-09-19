import React, { useState } from 'react';
import { 
  FileText, 
  Calendar, 
  Clock, 
  Check, 
  X, 
  Plus, 
  Upload, 
  Download,
  Search,
  Filter,
  Eye,
  Edit3,
  Save,
  AlertTriangle
} from 'lucide-react';
import { format, parseISO } from 'date-fns';
import { ptBR } from 'date-fns/locale';
import { useDiarioObra } from '../hooks/useSupabase';
import { useAuth } from '../context/AuthContext';

interface ChecklistItem {
  id: string;
  label: string;
  checked: boolean;
  required: boolean;
}

const DiarioObra: React.FC = () => {
  const { user } = useAuth();
  const { registros, loading, criarRegistro, atualizarRegistro } = useDiarioObra();
  const [showNovoRegistro, setShowNovoRegistro] = useState(false);
  const [registroSelecionado, setRegistroSelecionado] = useState<any>(null);
  const [filtros, setFiltros] = useState({
    data: '',
    turno: '',
    operador: ''
  });

  const [novoRegistro, setNovoRegistro] = useState({
    data: format(new Date(), 'yyyy-MM-dd'),
    turno: 'manha' as 'manha' | 'tarde' | 'noite',
    checklist: {
      equipamentos_ok: false,
      conexao_ok: false,
      cameras_funcionando: false,
      backup_realizado: false,
      manutencao_preventiva: false,
      documentacao_atualizada: false
    },
    ocorrencias: '',
    manutencao: '',
    observacoes: ''
  });

  const checklistItens: ChecklistItem[] = [
    { id: 'equipamentos_ok', label: 'Equipamentos funcionando corretamente', checked: false, required: true },
    { id: 'conexao_ok', label: 'Conexão de rede estável', checked: false, required: true },
    { id: 'cameras_funcionando', label: 'Todas as câmeras operacionais', checked: false, required: true },
    { id: 'backup_realizado', label: 'Backup dos dados realizado', checked: false, required: true },
    { id: 'manutencao_preventiva', label: 'Manutenção preventiva em dia', checked: false, required: false },
    { id: 'documentacao_atualizada', label: 'Documentação atualizada', checked: false, required: false }
  ];

  const turnos = {
    manha: { label: 'Manhã', horario: '06:00 - 14:00', color: 'bg-yellow-500' },
    tarde: { label: 'Tarde', horario: '14:00 - 22:00', color: 'bg-orange-500' },
    noite: { label: 'Noite', horario: '22:00 - 06:00', color: 'bg-blue-500' }
  };

  const handleChecklistChange = (itemId: string, checked: boolean) => {
    setNovoRegistro({
      ...novoRegistro,
      checklist: {
        ...novoRegistro.checklist,
        [itemId]: checked
      }
    });
  };

  const handleSalvarRegistro = async () => {
    if (!user?.posto_id) {
      alert('Você precisa estar vinculado a um posto para criar um registro');
      return;
    }

    try {
      await criarRegistro({
        data: novoRegistro.data,
        turno: novoRegistro.turno,
        operador_id: user.id,
        posto_id: user.posto_id,
        checklist: novoRegistro.checklist,
        ocorrencias: novoRegistro.ocorrencias,
        manutencao: novoRegistro.manutencao,
        anexos: []
      });

      setShowNovoRegistro(false);
      setNovoRegistro({
        data: format(new Date(), 'yyyy-MM-dd'),
        turno: 'manha',
        checklist: {
          equipamentos_ok: false,
          conexao_ok: false,
          cameras_funcionando: false,
          backup_realizado: false,
          manutencao_preventiva: false,
          documentacao_atualizada: false
        },
        ocorrencias: '',
        manutencao: '',
        observacoes: ''
      });
    } catch (error: any) {
      alert('Erro ao salvar registro: ' + error.message);
    }
  };

  // Filtrar registros
  const registrosFiltrados = registros.filter(registro => {
    if (filtros.data && registro.data !== filtros.data) return false;
    if (filtros.turno && registro.turno !== filtros.turno) return false;
    if (filtros.operador && !registro.operador?.nome.toLowerCase().includes(filtros.operador.toLowerCase())) return false;
    return true;
  });

  const calcularChecklistProgress = (checklist: any) => {
    const total = Object.keys(checklist).length;
    const completos = Object.values(checklist).filter(Boolean).length;
    return Math.round((completos / total) * 100);
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-[400px]">
        <div className="text-white">Carregando registros do diário...</div>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">Diário de Obra</h1>
          <p className="text-gray-400">Registro operacional por turno com checklist e ocorrências</p>
        </div>
        
        <button
          onClick={() => setShowNovoRegistro(true)}
          className="bg-blue-600 hover:bg-blue-700 text-white px-4 py-2 rounded-lg transition-colors flex items-center gap-2"
        >
          <Plus size={20} />
          Novo Registro
        </button>
      </div>

      {/* Filtros */}
      <div className="bg-gray-800 rounded-xl p-6 border border-gray-700">
        <div className="flex items-center gap-2 mb-4">
          <Filter className="text-blue-400" size={20} />
          <h2 className="text-lg font-semibold text-white">Filtros</h2>
        </div>
        
        <div className="grid grid-cols-1 md:grid-cols-4 gap-4">
          <div>
            <label className="block text-sm font-medium text-gray-300 mb-2">Data</label>
            <input
              type="date"
              value={filtros.data}
              onChange={(e) => setFiltros({...filtros, data: e.target.value})}
              className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
            />
          </div>
          
          <div>
            <label className="block text-sm font-medium text-gray-300 mb-2">Turno</label>
            <select
              value={filtros.turno}
              onChange={(e) => setFiltros({...filtros, turno: e.target.value})}
              className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
            >
              <option value="">Todos</option>
              <option value="manha">Manhã</option>
              <option value="tarde">Tarde</option>
              <option value="noite">Noite</option>
            </select>
          </div>
          
          <div>
            <label className="block text-sm font-medium text-gray-300 mb-2">Operador</label>
            <div className="relative">
              <Search className="absolute left-3 top-1/2 transform -translate-y-1/2 text-gray-400" size={16} />
              <input
                type="text"
                placeholder="Buscar operador..."
                value={filtros.operador}
                onChange={(e) => setFiltros({...filtros, operador: e.target.value})}
                className="w-full pl-10 bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
              />
            </div>
          </div>
          
          <div className="flex items-end">
            <button
              onClick={() => setFiltros({ data: '', turno: '', operador: '' })}
              className="w-full bg-gray-600 hover:bg-gray-700 text-white px-4 py-2 rounded-lg transition-colors"
            >
              Limpar Filtros
            </button>
          </div>
        </div>
      </div>

      {/* Lista de Registros */}
      <div className="grid grid-cols-1 gap-4">
        {registrosFiltrados.length === 0 ? (
          <div className="bg-gray-800 rounded-xl p-8 border border-gray-700 text-center">
            <FileText className="text-gray-500 mx-auto mb-4" size={48} />
            <p className="text-gray-400 text-lg mb-2">Nenhum registro encontrado</p>
            <p className="text-gray-500">Crie o primeiro registro do diário de obra</p>
          </div>
        ) : (
          registrosFiltrados.map((registro) => {
            const progress = calcularChecklistProgress(registro.checklist);
            const turnoInfo = turnos[registro.turno as keyof typeof turnos];
            
            return (
              <div key={registro.id} className="bg-gray-800 rounded-xl p-6 border border-gray-700 hover:border-gray-600 transition-colors">
                <div className="flex items-center justify-between mb-4">
                  <div className="flex items-center gap-4">
                    <div className={`px-3 py-1 rounded-full text-white text-sm ${turnoInfo.color}`}>
                      {turnoInfo.label}
                    </div>
                    
                    <div>
                      <h3 className="text-white font-semibold">
                        {format(parseISO(registro.data), 'dd/MM/yyyy', { locale: ptBR })}
                      </h3>
                      <p className="text-gray-400 text-sm">{registro.operador?.nome} - {registro.posto?.nome}</p>
                    </div>
                  </div>
                  
                  <div className="flex items-center gap-3">
                    <div className="text-right">
                      <div className="flex items-center gap-2">
                        <div className="w-12 h-2 bg-gray-700 rounded-full overflow-hidden">
                          <div 
                            className={`h-full transition-all ${progress === 100 ? 'bg-green-500' : progress > 50 ? 'bg-yellow-500' : 'bg-red-500'}`}
                            style={{ width: `${progress}%` }}
                          ></div>
                        </div>
                        <span className="text-sm text-gray-400">{progress}%</span>
                      </div>
                      <p className="text-xs text-gray-500">Checklist</p>
                    </div>
                    
                    <button
                      onClick={() => setRegistroSelecionado(registro)}
                      className="bg-blue-600 hover:bg-blue-700 text-white p-2 rounded-lg transition-colors"
                    >
                      <Eye size={16} />
                    </button>
                  </div>
                </div>
                
                <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                  {registro.ocorrencias && (
                    <div>
                      <h4 className="text-gray-300 font-medium mb-2 flex items-center gap-2">
                        <AlertTriangle size={16} />
                        Ocorrências
                      </h4>
                      <p className="text-gray-400 text-sm bg-gray-700 p-3 rounded-lg">
                        {registro.ocorrencias}
                      </p>
                    </div>
                  )}
                  
                  {registro.manutencao && (
                    <div>
                      <h4 className="text-gray-300 font-medium mb-2 flex items-center gap-2">
                        <Edit3 size={16} />
                        Manutenção
                      </h4>
                      <p className="text-gray-400 text-sm bg-gray-700 p-3 rounded-lg">
                        {registro.manutencao}
                      </p>
                    </div>
                  )}
                </div>
                
                <div className="mt-4 text-xs text-gray-500 flex items-center justify-between">
                  <span>Criado em: {format(new Date(registro.created_at), 'dd/MM/yyyy HH:mm', { locale: ptBR })}</span>
                  <span>Turno: {turnoInfo.horario}</span>
                </div>
              </div>
            );
          })
        )}
      </div>

      {/* Modal Novo Registro */}
      {showNovoRegistro && (
        <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
          <div className="bg-gray-800 rounded-xl w-full max-w-4xl max-h-[90vh] overflow-y-auto">
            <div className="p-6 border-b border-gray-700">
              <div className="flex items-center justify-between">
                <h3 className="text-xl font-semibold text-white">Novo Registro - Diário de Obra</h3>
                <button
                  onClick={() => setShowNovoRegistro(false)}
                  className="text-gray-400 hover:text-white"
                >
                  <X size={20} />
                </button>
              </div>
            </div>
            
            <div className="p-6 space-y-6">
              {/* Informações Básicas */}
              <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                <div>
                  <label className="block text-sm font-medium text-gray-300 mb-2">Data</label>
                  <input
                    type="date"
                    value={novoRegistro.data}
                    onChange={(e) => setNovoRegistro({...novoRegistro, data: e.target.value})}
                    className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
                  />
                </div>
                
                <div>
                  <label className="block text-sm font-medium text-gray-300 mb-2">Turno</label>
                  <select
                    value={novoRegistro.turno}
                    onChange={(e) => setNovoRegistro({...novoRegistro, turno: e.target.value as any})}
                    className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
                  >
                    <option value="manha">Manhã (06:00 - 14:00)</option>
                    <option value="tarde">Tarde (14:00 - 22:00)</option>
                    <option value="noite">Noite (22:00 - 06:00)</option>
                  </select>
                </div>
              </div>
              
              {/* Checklist */}
              <div>
                <h4 className="text-lg font-semibold text-white mb-4 flex items-center gap-2">
                  <Check className="text-green-400" size={20} />
                  Checklist de Verificação
                </h4>
                
                <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
                  {checklistItens.map((item) => (
                    <label key={item.id} className="flex items-center gap-3 p-3 bg-gray-700 rounded-lg hover:bg-gray-600 transition-colors cursor-pointer">
                      <input
                        type="checkbox"
                        checked={novoRegistro.checklist[item.id as keyof typeof novoRegistro.checklist]}
                        onChange={(e) => handleChecklistChange(item.id, e.target.checked)}
                        className="w-5 h-5 text-blue-600 bg-gray-600 border-gray-500 rounded focus:ring-blue-500"
                      />
                      <div className="flex-1">
                        <span className="text-white">{item.label}</span>
                        {item.required && (
                          <span className="text-red-400 text-xs ml-1">*</span>
                        )}
                      </div>
                    </label>
                  ))}
                </div>
              </div>
              
              {/* Ocorrências */}
              <div>
                <label className="block text-sm font-medium text-gray-300 mb-2">
                  Ocorrências do Turno
                </label>
                <textarea
                  value={novoRegistro.ocorrencias}
                  onChange={(e) => setNovoRegistro({...novoRegistro, ocorrencias: e.target.value})}
                  className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
                  rows={4}
                  placeholder="Descreva as ocorrências, eventos importantes ou situações relevantes do turno..."
                ></textarea>
              </div>
              
              {/* Manutenção */}
              <div>
                <label className="block text-sm font-medium text-gray-300 mb-2">
                  Atividades de Manutenção
                </label>
                <textarea
                  value={novoRegistro.manutencao}
                  onChange={(e) => setNovoRegistro({...novoRegistro, manutencao: e.target.value})}
                  className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
                  rows={3}
                  placeholder="Descreva as atividades de manutenção realizadas, limpezas, verificações técnicas..."
                ></textarea>
              </div>
            </div>
            
            <div className="p-6 border-t border-gray-700 flex gap-3 justify-end">
              <button
                onClick={() => setShowNovoRegistro(false)}
                className="bg-gray-600 hover:bg-gray-700 text-white px-6 py-2 rounded-lg transition-colors"
              >
                Cancelar
              </button>
              <button
                onClick={handleSalvarRegistro}
                className="bg-blue-600 hover:bg-blue-700 text-white px-6 py-2 rounded-lg transition-colors flex items-center gap-2"
              >
                <Save size={16} />
                Salvar Registro
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Modal Visualizar Registro */}
      {registroSelecionado && (
        <div className="fixed inset-0 bg-black/50 flex items-center justify-center z-50 p-4">
          <div className="bg-gray-800 rounded-xl w-full max-w-4xl max-h-[90vh] overflow-y-auto">
            <div className="p-6 border-b border-gray-700">
              <div className="flex items-center justify-between">
                <h3 className="text-xl font-semibold text-white">
                  Registro - {format(parseISO(registroSelecionado.data), 'dd/MM/yyyy', { locale: ptBR })}
                </h3>
                <button
                  onClick={() => setRegistroSelecionado(null)}
                  className="text-gray-400 hover:text-white"
                >
                  <X size={20} />
                </button>
              </div>
            </div>
            
            <div className="p-6 space-y-6">
              {/* Informações do Registro */}
              <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
                <div className="bg-gray-700 p-4 rounded-lg">
                  <h4 className="text-gray-300 text-sm mb-1">Turno</h4>
                  <p className="text-white font-medium capitalize">{registroSelecionado.turno}</p>
                </div>
                <div className="bg-gray-700 p-4 rounded-lg">
                  <h4 className="text-gray-300 text-sm mb-1">Operador</h4>
                  <p className="text-white font-medium">{registroSelecionado.operador?.nome}</p>
                </div>
                <div className="bg-gray-700 p-4 rounded-lg">
                  <h4 className="text-gray-300 text-sm mb-1">Posto</h4>
                  <p className="text-white font-medium">{registroSelecionado.posto?.nome}</p>
                </div>
              </div>
              
              {/* Checklist Detalhado */}
              <div>
                <h4 className="text-lg font-semibold text-white mb-4">Checklist de Verificação</h4>
                <div className="grid grid-cols-1 md:grid-cols-2 gap-3">
                  {Object.entries(registroSelecionado.checklist).map(([key, value]) => {
                    const item = checklistItens.find(item => item.id === key);
                    return (
                      <div key={key} className="flex items-center gap-3 p-3 bg-gray-700 rounded-lg">
                        <div className={`w-5 h-5 rounded flex items-center justify-center ${
                          value ? 'bg-green-500' : 'bg-red-500'
                        }`}>
                          {value ? <Check size={14} className="text-white" /> : <X size={14} className="text-white" />}
                        </div>
                        <span className="text-white">{item?.label || key}</span>
                      </div>
                    );
                  })}
                </div>
              </div>
              
              {/* Conteúdo Textual */}
              {registroSelecionado.ocorrencias && (
                <div>
                  <h4 className="text-lg font-semibold text-white mb-2">Ocorrências</h4>
                  <div className="bg-gray-700 p-4 rounded-lg">
                    <p className="text-gray-300">{registroSelecionado.ocorrencias}</p>
                  </div>
                </div>
              )}
              
              {registroSelecionado.manutencao && (
                <div>
                  <h4 className="text-lg font-semibold text-white mb-2">Manutenção</h4>
                  <div className="bg-gray-700 p-4 rounded-lg">
                    <p className="text-gray-300">{registroSelecionado.manutencao}</p>
                  </div>
                </div>
              )}
            </div>
          </div>
        </div>
      )}
    </div>
  );
};

export default DiarioObra;
