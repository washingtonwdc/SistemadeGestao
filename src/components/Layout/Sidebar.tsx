import React from 'react';
import { NavLink } from 'react-router-dom';
import { 
  LayoutDashboard, 
  Map, 
  Clock, 
  FileText, 
  MessageSquare, 
  Users, 
  Settings,
  LogOut,
  RefreshCw,
  BarChart3
} from 'lucide-react';
import { useAuth } from '../../context/AuthContext';

const Sidebar: React.FC = () => {
  const { user, signOut } = useAuth();

  const menuItems = [
    { 
      path: '/dashboard', 
      icon: LayoutDashboard, 
      label: 'Dashboard',
      roles: ['admin', 'supervisor', 'operador']
    },
    { 
      path: '/mapa', 
      icon: Map, 
      label: 'Mapa de Câmeras',
      roles: ['admin', 'supervisor', 'operador']
    },
    { 
      path: '/pausas', 
      icon: Clock, 
      label: 'Pausas e Intervalos',
      roles: ['admin', 'supervisor', 'operador']
    },
    { 
      path: '/diario', 
      icon: FileText, 
      label: 'Diário de Obra',
      roles: ['admin', 'supervisor', 'operador']
    },
    { 
      path: '/mural', 
      icon: MessageSquare, 
      label: 'Mural de Recados',
      roles: ['admin', 'supervisor', 'operador']
    },
    { 
      path: '/handover', 
      icon: RefreshCw, 
      label: 'Troca de Turno',
      roles: ['admin', 'supervisor', 'operador']
    },
    { 
      path: '/solicitacoes', 
      icon: Users, 
      label: 'Solicitações',
      roles: ['admin', 'supervisor']
    },
    { 
      path: '/relatorios', 
      icon: BarChart3, 
      label: 'Relatórios',
      roles: ['admin', 'supervisor']
    },
    { 
      path: '/configuracoes', 
      icon: Settings, 
      label: 'Configurações',
      roles: ['admin']
    }
  ];

  const filteredMenuItems = menuItems.filter(item => 
    user && item.roles.includes(user.perfil)
  );

  return (
    <div className="w-64 bg-gray-900 min-h-screen flex flex-col">
      <div className="p-6 border-b border-gray-700">
        <h1 className="text-xl font-bold text-white">VidMonitor</h1>
        <p className="text-gray-400 text-sm mt-1">Sistema de Gestão</p>
      </div>

      <nav className="flex-1 p-4">
        <ul className="space-y-2">
          {filteredMenuItems.map((item) => {
            const Icon = item.icon;
            return (
              <li key={item.path}>
                <NavLink
                  to={item.path}
                  className={({ isActive }) =>
                    `flex items-center gap-3 px-4 py-3 rounded-lg transition-colors ${
                      isActive
                        ? 'bg-blue-600 text-white'
                        : 'text-gray-300 hover:bg-gray-800 hover:text-white'
                    }`
                  }
                >
                  <Icon size={20} />
                  <span>{item.label}</span>
                </NavLink>
              </li>
            );
          })}
        </ul>
      </nav>

      <div className="p-4 border-t border-gray-700">
        <div className="mb-4 p-3 bg-gray-800 rounded-lg">
          <p className="text-white font-medium">{user?.nome}</p>
          <p className="text-gray-400 text-sm capitalize">{user?.perfil}</p>
          {user?.equipe && (
            <p className="text-gray-400 text-xs">Equipe: {user.equipe}</p>
          )}
        </div>
        
        <button
          onClick={signOut}
          className="flex items-center gap-3 w-full px-4 py-3 text-gray-300 hover:bg-gray-800 hover:text-white rounded-lg transition-colors"
        >
          <LogOut size={20} />
          <span>Sair</span>
        </button>
      </div>
    </div>
  );
};

export default Sidebar;
