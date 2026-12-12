# 🏛️ GMI — Gestão Municipal Integrada

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?logo=dart)](https://dart.dev)
[![Firebase](https://img.shields.io/badge/Firebase-Firestore%20%26%20Storage-FFCA28?logo=firebase)](https://firebase.google.com)
[![License](https://img.shields.io/badge/Licen%C3%A7a-Propriet%C3%A1ria%20%2F%20GovTech-blue)](#)

O **GMI (Gestão Municipal Integrada)** é uma plataforma **GovTech** desenvolvida em **Flutter** e **Firebase** para modernização da administração pública municipal, gestão fiscal, compliance, transparência e controle orçamentário dos municípios brasileiros.

---

## 🚀 Funcionalidades & Módulos do Sistema

O sistema conta com 10 módulos integrados para atendimento a prefeituras, câmaras municipais e autarquias:

* 📊 **Dashboard Executivo**: Visão consolidada em tempo real com métricas de licitações, saldo orçamentário e atalhos rápidos.
* 📜 **Licitações & Contratos**: Gestão completa de processos licitatórios (Pregão, Concorrência, Dispensa, Inexigibilidade), vigência de contratos, fornecedores e atas de homologação.
* 📂 **Biblioteca de Despesas & Empenhos**: Catálogo padronizado de empenhos, liquidações, pagamentos, elementos de despesa pública e centros de custo.
* ⚖️ **Leis, Decretos e Convênios**: Repositório normativo municipal com busca por ementa, controle de vigência (*Em Vigor*, *Revogado*, *Alterado*) e acervo do Diário Oficial.
* 👥 **Recursos Humanos & Servidores**: Cadastro de servidores públicos (concursados, comissionados, temporários), matrículas, lotação por secretaria e estimativa de folha base.
* 💰 **Financeiro & Execução Orçamentária**: Acompanhamento de receitas previstas e arrecadadas, dotações orçamentárias, fontes de recurso e resultado financeiro.
* 📈 **Relatórios & Prestação de Contas (LRF)**: Módulo preparado para emissão de demonstrativos oficiais de transparência fiscal (**RREO**, **RGF**, limite prudencial da LRF de 54% com pessoal e dados para o Tribunal de Contas).
* 🛡️ **Auditoria & Conformidade**: Trilha de auditoria automática em tempo real (`auditoria_logs`) registrando todas as ações (inclusão, edição, exclusão) com usuário, data e resumo.
* ⚙️ **Configurações Municipais**: Parâmetros do ente municipal, alertas automáticos para vencimento de contratos (90 dias) e limite prudencial da LRF.
* 👤 **Administração & Controle de Acesso**: Gerenciamento de entidades/órgãos municipais e liberação de acesso de novos usuários por perfil de função (*Administrador*, *Gestor*, *Operador*, *Auditor*).

---

## ⭐ Recursos de Destaque

* 📄 **GED — Gestão Eletrônica de Documentos (`Firebase Storage`)**:
  Upload direto e armazenamento em nuvem de arquivos PDF e imagens (Editais, Notas Fiscais, Diário Oficial, Portarias e Contratos).
* 📊 **Exportador Universal para CSV / Excel (`CsvExporter`)**:
  Geração com um clique de relatórios em CSV codificados com **UTF-8 BOM** (`0xEF, 0xBB, 0xBF`), garantindo compatibilidade total com o Microsoft Excel sem erros de acentuação.
* 🔐 **Segurança & Permissões**:
  Autenticação via **Firebase Auth**, controle de perfis de usuário (`UserProfile`), tela de aprovação pendente (`PendingApprovalPage`) e regras de acesso Firestore.
* 🌙 **Tema Adaptativo Dinâmico (`GmiTheme`)**:
  Suporte completo a **Modo Claro (Light Mode)** e **Modo Escuro (Dark Mode)**, layout responsivo adaptável para Web, Desktop e Mobile.

---

## 🛠️ Tecnologias Utilizadas

* **Linguagem**: [Dart](https://dart.dev/)
* **Framework**: [Flutter](https://flutter.dev/) (Multi-platform: Web, Linux Desktop, Android, iOS)
* **Backend & Banco de Dados**: [Cloud Firestore](https://firebase.google.com/docs/firestore)
* **Armazenamento de Arquivos**: [Firebase Storage](https://firebase.google.com/docs/storage)
* **Autenticação**: [Firebase Auth](https://firebase.google.com/docs/auth)
* **Internacionalização & Formatação**: `intl` (Moeda `R$` e datas `dd/MM/yyyy`)
* **Gerenciador de Arquivos**: `file_picker`

---

## 💻 Como Rodar o Projeto Localmente

### Pré-requisitos
* Flutter SDK (versão 3.x ou superior) instalado e configurado no `PATH`.
* Google Chrome (para rodar no navegador) ou ambiente Desktop Linux/Windows.

### Passos de Instalação

1. **Clonar o repositório:**
   ```bash
   git clone https://github.com/SEU_USUARIO/gmi.git
   cd gmi
   ```

2. **Instalar as dependências:**
   ```bash
   flutter pub get
   ```

3. **Executar a aplicação:**

   * **No Navegador Web (Chrome):**
     ```bash
     flutter run -d chrome
     ```

   * **Como Aplicativo Linux Desktop:**
     ```bash
     flutter run -d linux
     ```

   * **No Emulador Android:**
     ```bash
     flutter emulators --launch <nome_do_emulador>
     flutter run
     ```

---

## 📁 Estrutura de Pastas

```text
lib/
├── core/
│   ├── models/            # Modelo de Perfil de Usuário (UserProfile, UserRole)
│   ├── navigation/        # Enums de Módulos (GmiModule)
│   ├── storage/           # Serviço de Upload (DocumentStorageService, DocumentUploaderWidget)
│   ├── theme/             # Tema do App (GmiTheme, GmiColors)
│   └── utils/             # Utilitários (CsvExporter)
├── features/
│   ├── admin/             # Módulo de Administração & Entidades
│   ├── auth/              # Autenticação e Login
│   ├── configuracoes/     # Configurações & Parâmetros Municipais
│   ├── dashboard/         # Dashboard Executivo
│   ├── despesas/          # Biblioteca de Despesas & Empenhos
│   ├── financeiro/        # Financeiro & Orçamento
│   ├── licitacoes/        # Processos Licitatórios & Contratos
│   ├── normativos/        # Leis, Decretos e Convênios
│   ├── relatorios/        # Relatórios LRF (RREO, RGF)
│   ├── rh/                # Recursos Humanos & Servidores
│   └── shell/             # Casca Principal (GmiShell, Sidebar, TopBar)
├── firebase_options.dart  # Configuração do Firebase
└── main.dart              # Ponto de entrada da aplicação
```

---

## 📄 Licença

Este projeto é de uso exclusivo para **Gestão Municipal Integrada (GMI)**. Todos os direitos reservados.
