import React, { useState, useMemo } from 'react';
import { BarChart3, Filter, FileDown, FileType2 } from 'lucide-react';
import { useDiarioObra } from '../hooks/useSupabase';
import { exportToCSV, exportToPDF } from '../utils/exportUtils';
import { format, parseISO } from 'date-fns';
import { ptBR } from 'date-fns/locale';

const Relatorios: React.FC = () => {
  const { registros, loading } = useDiarioObra();
  const [filtros, setFiltros] = useState({
    dataInicio: '',
    dataFim: '',
    turno: '',
  });

  const registrosFiltrados = useMemo(() => {
    return registros.filter(registro => {
      const dataRegistro = new Date(registro.data);
      if (filtros.dataInicio && dataRegistro < new Date(filtros.dataInicio)) return false;
      if (filtros.dataFim && dataRegistro > new Date(filtros.dataFim)) return false;
      if (filtros.turno && registro.turno !== filtros.turno) return false;
      return true;
    });
  }, [registros, filtros]);

  const handleExportCSV = () => {
    if (registrosFiltrados.length === 0) {
      alert('Não há dados para exportar com os filtros selecionados.');
      return;
    }
    const dataToExport = registrosFiltrados.map(r => ({
      data: r.data,
      turno: r.turno,
      operador: r.operador?.nome,
      posto: r.posto?.nome,
      ocorrencias: r.ocorrencias,
      manutencao: r.manutencao,
      checklist: JSON.stringify(r.checklist),
    }));
    exportToCSV(dataToExport, `relatorio_diario_${format(new Date(), 'yyyy-MM-dd')}`);
  };

  const handleExportPDF = () => {
    if (registrosFiltrados.length === 0) {
      alert('Não há dados para exportar com os filtros selecionados.');
      return;
    }
    exportToPDF('report-table', `relatorio_diario_${format(new Date(), 'yyyy-MM-dd')}`);
  };

  if (loading) {
    return (
      <div className="flex items-center justify-center min-h-[400px]">
        <div className="text-white">Carregando dados para relatórios...</div>
      </div>
    );
  }

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">Relatórios</h1>
          <p className="text-gray-400">Exportação de dados do sistema</p>
        </div>
      </div>

      {/* Filtros e Exportação */}
      <div className="bg-gray-800 rounded-xl p-6 border border-gray-700">
        <div className="flex items-center gap-2 mb-4">
          <Filter className="text-blue-400" size={20} />
          <h2 className="text-lg font-semibold text-white">Filtros e Exportação</h2>
        </div>
        
        <div className="grid grid-cols-1 md:grid-cols-3 gap-4 mb-6">
          <div>
            <label className="block text-sm font-medium text-gray-300 mb-2">Data de Início</label>
            <input
              type="date"
              value={filtros.dataInicio}
              onChange={(e) => setFiltros({...filtros, dataInicio: e.target.value})}
              className="w-full bg-gray-700 border border-gray-600 rounded-lg px-3 py-2 text-white"
            />
          </div>
          <div>
            <label className="block text-sm font-medium text-gray-300 mb-2">Data de Fim</label>
            <input
              type="date"
              value={filtros.dataFim}
              onChange={(e) => setFiltros({...filtros, dataFim: e.target.value})}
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
        </div>
        
        <div className="flex justify-end gap-4">
          <button
            onClick={handleExportCSV}
            className="bg-green-600 hover:bg-green-700 text-white px-4 py-2 rounded-lg transition-colors flex items-center gap-2"
          >
            <FileDown size={16} />
            Exportar para CSV
          </button>
          <button
            onClick={handleExportPDF}
            className="bg-red-600 hover:bg-red-700 text-white px-4 py-2 rounded-lg transition-colors flex items-center gap-2"
          >
            <FileType2 size={16} />
            Exportar para PDF
          </button>
        </div>
      </div>

      {/* Tabela de Preview */}
      <div id="report-table" className="bg-gray-800 rounded-xl border border-gray-700">
        <div className="p-6">
          <h2 className="text-xl font-semibold text-white">Pré-visualização do Relatório</h2>
          <p className="text-gray-400 text-sm">
            {registrosFiltrados.length} registro(s) encontrado(s) com os filtros aplicados.
          </p>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-sm text-left text-gray-400">
            <thead className="text-xs text-gray-400 uppercase bg-gray-700/50">
              <tr>
                <th scope="col" className="px-6 py-3">Data</th>
                <th scope="col" className="px-6 py-3">Turno</th>
                <th scope="col" className="px-6 py-3">Operador</th>
                <th scope="col" className="px-6 py-3">Posto</th>
                <th scope="col" className="px-6 py-3">Ocorrências</th>
              </tr>
            </thead>
            <tbody>
              {registrosFiltrados.length === 0 ? (
                <tr>
                  <td colSpan={5} className="text-center py-8 text-gray-500">
                    Nenhum dado para exibir. Ajuste os filtros para gerar um relatório.
                  </td>
                </tr>
              ) : (
                registrosFiltrados.slice(0, 50).map(reg => ( // Limita a 50 para preview
                  <tr key={reg.id} className="bg-gray-800 border-b border-gray-700">
                    <td className="px-6 py-4 font-medium text-white whitespace-nowrap">
                      {format(parseISO(reg.data), 'dd/MM/yyyy', { locale: ptBR })}
                    </td>
                    <td className="px-6 py-4 capitalize">{reg.turno}</td>
                    <td className="px-6 py-4">{reg.operador?.nome}</td>
                    <td className="px-6 py-4">{reg.posto?.nome}</td>
                    <td className="px-6 py-4 text-gray-300 max-w-xs truncate">
                      {reg.ocorrencias || 'N/A'}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
          {registrosFiltrados.length > 50 && (
            <div className="p-4 text-center text-sm text-gray-500">
              Mostrando 50 de {registrosFiltrados.length} registros. A exportação incluirá todos os dados.
            </div>
          )}
        </div>
      </div>
    </div>
  );
};

export default Relatorios;
