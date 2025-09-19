import React, { useState } from 'react';
import { Upload, Camera, Settings, Eye, EyeOff, MapPin, Wifi, WifiOff } from 'lucide-react';
import { useCameras } from '../hooks/useSupabase';
import { supabase } from '../lib/supabase';
import toast from 'react-hot-toast';
import { SkeletonList } from '../components/UI/SkeletonLoader';
import EmptyState from '../components/UI/EmptyState';
import Card from '../components/UI/Card';

const MapaCameras: React.FC = () => {
  const { cameras, loading, toggleCamera } = useCameras();
  const [kmzFile, setKmzFile] = useState<File | null>(null);
  const [uploading, setUploading] = useState(false);

  const handleFileUpload = async (event: React.ChangeEvent<HTMLInputElement>) => {
    const file = event.target.files?.[0];
    if (!file) return;

    if (!file.name.endsWith('.kmz')) {
      toast.error('Por favor, selecione um arquivo KMZ válido');
      return;
    }

    setUploading(true);
    const toastId = toast.loading('Carregando arquivo KMZ...');
    try {
      // Upload do arquivo para o Supabase Storage
      const fileName = `mapa_${Date.now()}.kmz`;
      const { data, error } = await supabase.storage
        .from('mapas')
        .upload(fileName, file);

      if (error) throw error;

      setKmzFile(file);
      
      // Registrar o arquivo na tabela de arquivos
      await supabase.from('arquivos').insert({
        nome: file.name,
        tipo: 'kmz',
        tamanho: file.size,
        url: data.path,
        bucket: 'mapas',
        relacionado_tipo: 'mapa_cameras',
        uploaded_by: (await supabase.auth.getUser()).data.user?.id
      });

      toast.success('Arquivo KMZ carregado com sucesso!', { id: toastId });
    } catch (error: any) {
      console.error('Erro ao fazer upload:', error);
      toast.error('Erro ao carregar arquivo: ' + error.message, { id: toastId });
    } finally {
      setUploading(false);
    }
  };

  const handleToggleCamera = async (cameraId: string, currentStatus: boolean) => {
    const toastId = toast.loading('Atualizando status da câmera...');
    try {
      await toggleCamera(cameraId, !currentStatus);
      toast.success('Status da câmera atualizado!', { id: toastId });
    } catch (error: any) {
      toast.error('Erro ao alterar status da câmera: ' + error.message, { id: toastId });
    }
  };

  // Estatísticas das câmeras
  const totalCameras = cameras.length;
  const camerasAtivas = cameras.filter(c => c.ativa).length;
  const camerasInativas = totalCameras - camerasAtivas;

  return (
    <div className="space-y-6">
      <div className="flex justify-between items-center">
        <div>
          <h1 className="text-3xl font-bold text-white mb-2">Mapa de Câmeras</h1>
          <p className="text-gray-400">Visualização e gestão das câmeras de monitoramento</p>
        </div>
        
        <div className="flex gap-3">
          <label className={`${uploading ? 'bg-gray-600' : 'bg-blue-600 hover:bg-blue-700'} text-white px-4 py-2 rounded-lg cursor-pointer transition-colors flex items-center gap-2`}>
            <Upload size={20} />
            {uploading ? 'Carregando...' : 'Upload KMZ'}
            <input
              type="file"
              accept=".kmz"
              onChange={handleFileUpload}
              disabled={uploading}
              className="hidden"
            />
          </label>
        </div>
      </div>

      {/* Estatísticas */}
      <div className="grid grid-cols-1 md:grid-cols-3 gap-4">
        <Card className="p-4">
          <div className="flex items-center gap-3">
            <Camera className="text-blue-400" size={20} />
            <div>
              <p className="text-gray-400 text-sm">Total de Câmeras</p>
              <p className="text-2xl font-bold text-white">{totalCameras}</p>
            </div>
          </div>
        </Card>
        
        <Card className="p-4">
          <div className="flex items-center gap-3">
            <Wifi className="text-green-400" size={20} />
            <div>
              <p className="text-gray-400 text-sm">Câmeras Ativas</p>
              <p className="text-2xl font-bold text-green-400">{camerasAtivas}</p>
            </div>
          </div>
        </Card>
        
        <Card className="p-4">
          <div className="flex items-center gap-3">
            <WifiOff className="text-red-400" size={20} />
            <div>
              <p className="text-gray-400 text-sm">Câmeras Inativas</p>
              <p className="text-2xl font-bold text-red-400">{camerasInativas}</p>
            </div>
          </div>
        </Card>
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-6">
        {/* Map Area */}
        <Card className="lg:col-span-2 p-6">
          <div className="flex items-center gap-2 mb-4">
            <Camera className="text-blue-400" size={20} />
            <h2 className="text-xl font-semibold text-white">Mapa Interativo</h2>
          </div>
          
          <div className="bg-gray-700 rounded-lg h-96 flex items-center justify-center">
            <div className="text-center">
              <Camera className="text-gray-500 mx-auto mb-4" size={48} />
              <p className="text-gray-400 mb-2">Mapa das câmeras será exibido aqui</p>
              <p className="text-gray-500 text-sm">Integração com Leaflet/OpenStreetMap</p>
              {kmzFile && (
                <p className="text-green-400 text-sm mt-2">
                  Arquivo KMZ carregado: {kmzFile.name}
                </p>
              )}
            </div>
          </div>
        </Card>

        {/* Camera List */}
        <Card className="p-6">
          <div className="flex items-center gap-2 mb-4">
            <Camera className="text-green-400" size={20} />
            <h2 className="text-xl font-semibold text-white">Lista de Câmeras</h2>
          </div>
          
          {loading ? <SkeletonList /> : (
            <div className="space-y-3 max-h-96 overflow-y-auto">
              {cameras.length === 0 ? (
                <EmptyState Icon={Camera} title="Nenhuma Câmera" message="Cadastre a primeira câmera para vê-la aqui." />
              ) : (
                cameras.map((camera) => (
                  <div key={camera.id} className="bg-gray-700 rounded-lg p-4 hover:bg-gray-600 transition-colors">
                    <div className="flex items-center justify-between mb-2">
                      <div>
                        <h3 className="text-white font-medium">{camera.nome}</h3>
                        <p className="text-gray-400 text-sm">{camera.codigo}</p>
                      </div>
                      <button
                        onClick={() => handleToggleCamera(camera.id, camera.ativa)}
                        className={`p-2 rounded-lg transition-colors ${
                          camera.ativa 
                            ? 'bg-green-600 hover:bg-green-700 text-white' 
                            : 'bg-red-600 hover:bg-red-700 text-white'
                        }`}
                        title={camera.ativa ? 'Desativar câmera' : 'Ativar câmera'}
                      >
                        {camera.ativa ? <Eye size={16} /> : <EyeOff size={16} />}
                      </button>
                    </div>
                    
                    <div className="flex items-center justify-between text-sm mb-2">
                      <span className="text-gray-400">{camera.posto?.nome}</span>
                      <span className={`px-2 py-1 rounded-full text-xs ${
                        camera.ativa 
                          ? 'bg-green-900/50 text-green-400' 
                          : 'bg-red-900/50 text-red-400'
                      }`}>
                        {camera.ativa ? 'Ativa' : 'Inativa'}
                      </span>
                    </div>
                  </div>
                ))
              )}
            </div>
          )}
        </Card>
      </div>
    </div>
  );
};

export default MapaCameras;
