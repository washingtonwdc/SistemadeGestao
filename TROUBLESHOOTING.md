# Guia de Solução de Problemas - VidMonitor

## Erro "Failed to fetch" ao Aplicar Migração

### Possíveis Causas e Soluções:

#### 1. **Problema de Conectividade**
- **Verificar**: Se o projeto Supabase está online
- **Solução**: Acesse o [Dashboard Supabase](https://supabase.com/dashboard) e verifique o status do projeto

#### 2. **Configuração de Credenciais**
- **Verificar**: Se as variáveis de ambiente estão corretas
- **Solução**: Atualize o arquivo `.env` com as credenciais corretas
```
VITE_SUPABASE_URL=https://lmpscmhjtyipdpwzoswp.supabase.co
VITE_SUPABASE_ANON_KEY=sua_anon_key_aqui
```

#### 3. **Aplicação Manual da Migração**
Se a aplicação automática falhar, aplique o SQL manualmente:

1. Acesse o [Dashboard Supabase](https://supabase.com/dashboard)
2. Vá para o seu projeto
3. Acesse "SQL Editor" no menu lateral
4. Copie todo o conteúdo do arquivo `supabase/migrations/20250125000001_create_video_monitoring_system.sql`
5. Cole no editor SQL e execute

#### 4. **Verificação de Permissões**
- **Verificar**: Se sua conta tem permissões adequadas
- **Solução**: Certifique-se de que é proprietário ou admin do projeto Supabase

#### 5. **Storage Buckets**
Após aplicar a migração, crie os buckets necessários:

1. Acesse "Storage" no Dashboard Supabase
2. Crie os seguintes buckets:
   - `mapas` (para arquivos KMZ)
   - `anexos` (para arquivos do diário)
   - `avatars` (para fotos de perfil)

### Testes de Conectividade

O sistema agora inclui um indicador de status de conexão no cabeçalho que:
- ✅ Mostra "Conectado" quando a conexão está funcionando
- ❌ Mostra "Desconectado" quando há problemas
- 🔄 Permite testar a conexão manualmente
- 📡 Atualiza automaticamente a cada 30 segundos

### Comandos Úteis para Debug

```bash
# Verificar se as variáveis estão carregadas
echo $VITE_SUPABASE_URL
echo $VITE_SUPABASE_ANON_KEY

# Reiniciar o servidor de desenvolvimento
yarn dev
```

### Estrutura do Banco Criada

Após aplicar a migração com sucesso, você terá:

📊 **10 Tabelas Principais:**
- `usuarios` - Perfis de usuários
- `postos` - Postos de trabalho
- `cameras` - Câmeras de monitoramento
- `pausas` - Controle de pausas
- `diario_obra` - Registros diários
- `recados` - Sistema de avisos
- `recados_leitura` - Controle de leitura
- `solicitacoes` - Fluxo de aprovações
- `handovers` - Troca de turnos
- `arquivos` - Gestão de arquivos

🔒 **Segurança Completa:**
- RLS habilitado em todas as tabelas
- Políticas por perfil de usuário
- Triggers automáticos

📈 **Performance Otimizada:**
- Índices estratégicos
- Views para relatórios
- Queries otimizadas

### Próximos Passos

1. ✅ **Migração aplicada**
2. 🔐 **Criar primeiro usuário admin** (via Dashboard Supabase)
3. 🏗️ **Configurar postos e câmeras**
4. 👥 **Adicionar operadores**
5. 📊 **Testar funcionalidades**
