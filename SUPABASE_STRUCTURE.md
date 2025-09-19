# Estrutura do Banco de Dados Supabase - VidMonitor

## Tabelas Recomendadas

### 1. usuarios (User Management)
```sql
CREATE TABLE usuarios (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email VARCHAR UNIQUE NOT NULL,
  nome VARCHAR NOT NULL,
  perfil VARCHAR CHECK (perfil IN ('admin', 'supervisor', 'operador')) NOT NULL,
  equipe VARCHAR,
  posto VARCHAR,
  ativo BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);

-- RLS Policy
ALTER TABLE usuarios ENABLE ROW LEVEL SECURITY;

-- Admins podem ver todos os usuários
CREATE POLICY "Admins can view all users" ON usuarios 
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM usuarios 
      WHERE id = auth.uid() AND perfil = 'admin'
    )
  );

-- Supervisores podem ver usuários da sua equipe
CREATE POLICY "Supervisors can view team users" ON usuarios 
  FOR SELECT USING (
    equipe IN (
      SELECT equipe FROM usuarios 
      WHERE id = auth.uid() AND perfil = 'supervisor'
    )
  );

-- Usuários podem ver seu próprio perfil
CREATE POLICY "Users can view own profile" ON usuarios 
  FOR SELECT USING (id = auth.uid());
```

### 2. postos (Work Posts)
```sql
CREATE TABLE postos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nome VARCHAR NOT NULL,
  codigo VARCHAR UNIQUE NOT NULL,
  equipe VARCHAR NOT NULL,
  ativo BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 3. cameras (Camera Management)
```sql
CREATE TABLE cameras (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nome VARCHAR NOT NULL,
  codigo VARCHAR UNIQUE NOT NULL,
  latitude DECIMAL(10, 8),
  longitude DECIMAL(11, 8),
  ativa BOOLEAN DEFAULT true,
  posto_id UUID REFERENCES postos(id),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 4. pausas (Break Management)
```sql
CREATE TABLE pausas (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  operador_id UUID REFERENCES usuarios(id) NOT NULL,
  posto_id UUID REFERENCES postos(id) NOT NULL,
  tipo VARCHAR CHECK (tipo IN ('almoco', 'lanche', 'banheiro', 'outro')) NOT NULL,
  inicio TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  fim TIMESTAMP WITH TIME ZONE,
  motivo TEXT,
  status VARCHAR CHECK (status IN ('ativa', 'finalizada')) DEFAULT 'ativa',
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 5. diario_obra (Work Diary)
```sql
CREATE TABLE diario_obra (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  data DATE NOT NULL,
  turno VARCHAR CHECK (turno IN ('manha', 'tarde', 'noite')) NOT NULL,
  operador_id UUID REFERENCES usuarios(id) NOT NULL,
  posto_id UUID REFERENCES postos(id) NOT NULL,
  checklist JSONB,
  ocorrencias TEXT,
  manutencao TEXT,
  anexos TEXT[], -- Array of file URLs
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  
  UNIQUE(data, turno, posto_id)
);
```

### 6. recados (Messages/Announcements)
```sql
CREATE TABLE recados (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  titulo VARCHAR NOT NULL,
  conteudo TEXT NOT NULL,
  autor_id UUID REFERENCES usuarios(id) NOT NULL,
  destinatario_equipe VARCHAR,
  prioridade VARCHAR CHECK (prioridade IN ('baixa', 'media', 'alta')) DEFAULT 'media',
  lido BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 7. chat_turnos (Shift Chat)
```sql
CREATE TABLE chat_turnos (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  turno VARCHAR CHECK (turno IN ('manha', 'tarde', 'noite')) NOT NULL,
  data DATE NOT NULL,
  autor_id UUID REFERENCES usuarios(id) NOT NULL,
  mensagem TEXT NOT NULL,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 8. solicitacoes (Internal Requests)
```sql
CREATE TABLE solicitacoes (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  tipo VARCHAR CHECK (tipo IN ('criar_usuario', 'alterar_usuario', 'trocar_posto', 'acesso')) NOT NULL,
  solicitante_id UUID REFERENCES usuarios(id) NOT NULL,
  dados JSONB NOT NULL,
  status VARCHAR CHECK (status IN ('pendente', 'aprovada', 'rejeitada')) DEFAULT 'pendente',
  aprovador_id UUID REFERENCES usuarios(id),
  motivo_rejeicao TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

### 9. handovers (Shift Handovers)
```sql
CREATE TABLE handovers (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  data DATE NOT NULL,
  turno_anterior VARCHAR NOT NULL,
  turno_atual VARCHAR NOT NULL,
  operador_anterior_id UUID REFERENCES usuarios(id) NOT NULL,
  operador_atual_id UUID REFERENCES usuarios(id) NOT NULL,
  posto_id UUID REFERENCES postos(id) NOT NULL,
  resumo_eventos TEXT,
  status_equipamentos TEXT,
  observacoes TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW(),
  
  UNIQUE(data, turno_atual, posto_id)
);
```

### 10. arquivos_kmz (KMZ Files)
```sql
CREATE TABLE arquivos_kmz (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  nome VARCHAR NOT NULL,
  url VARCHAR NOT NULL,
  autor_id UUID REFERENCES usuarios(id) NOT NULL,
  ativo BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT NOW()
);
```

## Configurações de Storage

### Bucket para anexos
```sql
-- Criar bucket para anexos do diário de obra
INSERT INTO storage.buckets (id, name, public) 
VALUES ('diario-anexos', 'diario-anexos', false);

-- Política para upload de anexos
CREATE POLICY "Users can upload diary attachments" ON storage.objects 
  FOR INSERT WITH CHECK (bucket_id = 'diario-anexos');

-- Política para visualizar anexos
CREATE POLICY "Users can view diary attachments" ON storage.objects 
  FOR SELECT USING (bucket_id = 'diario-anexos');
```

### Bucket para arquivos KMZ
```sql
-- Criar bucket para arquivos KMZ
INSERT INTO storage.buckets (id, name, public) 
VALUES ('kmz-files', 'kmz-files', false);

-- Política para upload de KMZ (apenas supervisores e admins)
CREATE POLICY "Supervisors can upload KMZ" ON storage.objects 
  FOR INSERT WITH CHECK (
    bucket_id = 'kmz-files' AND
    EXISTS (
      SELECT 1 FROM usuarios 
      WHERE id = auth.uid() AND perfil IN ('admin', 'supervisor')
    )
  );
```

## Triggers para updated_at

```sql
-- Função para atualizar updated_at
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = NOW();
    RETURN NEW;
END;
$$ language 'plpgsql';

-- Aplicar trigger nas tabelas necessárias
CREATE TRIGGER update_usuarios_updated_at 
  BEFORE UPDATE ON usuarios 
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_solicitacoes_updated_at 
  BEFORE UPDATE ON solicitacoes 
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

## Views Úteis

### View para dashboard - estatísticas em tempo real
```sql
CREATE VIEW dashboard_stats AS
SELECT 
  (SELECT COUNT(*) FROM usuarios WHERE ativo = true AND perfil = 'operador') as operadores_total,
  (SELECT COUNT(*) FROM pausas WHERE status = 'ativa') as pausas_ativas,
  (SELECT COUNT(*) FROM cameras WHERE ativa = true) as cameras_ativas,
  (SELECT COUNT(*) FROM cameras) as cameras_total,
  (SELECT COUNT(*) FROM solicitacoes WHERE status = 'pendente') as solicitacoes_pendentes;
```

### View para relatórios de pausas
```sql
CREATE VIEW relatorio_pausas AS
SELECT 
  p.id,
  u.nome as operador,
  pos.nome as posto,
  p.tipo,
  p.inicio,
  p.fim,
  EXTRACT(EPOCH FROM (p.fim - p.inicio))/60 as duracao_minutos
FROM pausas p
JOIN usuarios u ON p.operador_id = u.id
JOIN postos pos ON p.posto_id = pos.id
WHERE p.status = 'finalizada';
```
