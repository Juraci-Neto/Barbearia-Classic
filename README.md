@'
# Barbearia Classic — Sistema de Agendamento

Sistema full-stack de gerenciamento e agendamento de serviços de barbearia, desenvolvido com **Flutter** (arquitetura MVVM + Provedor) sem frontend e **Python (Frasco)** com persistência relacional em **SQLite** backend sem.

---

## Funções Principais

* **Autenticação e Perfis de Acesso:** Login e cadastro separados para **Clientes** e **Barbeiros**, com senhas criptografadas (`gerar_senha_hash` / `verificar_senha_hash`).
* **Recuperação e Redefinição de Senha:** Fluxo integrado entre app e API para redefinir a mensagem diretamente no banco SQLite.
* **Acordo de Serviços (Cliente):** Criação, edição, visualização e cancelamento de acordes com seleção de barbeiro, serviço e data/hora.
* **Portal do Barbeiro:** Visualização isolada apenas dos acordes atribuídos ao barbeiro autenticado, com ação para concluir atendimentos.
* **Regras de Negócio e Integridade:**
  * Bloco de conflito de horários para o mesmo barbeiro (`409 Conflito`).
  * Restrição de alteração de acordes de terceiros (`403 Proibido`).
  * Integridade referencial via `PRAGMA foreign_keys = LIGADO` sem SQLite.
* **Inspeção do Banco:** Ponto final de diagnóstico (`/api/depurar/banco`) para visualização em tempo real das tabelas e registros.

---

## Tecnologias Utilizadas

* **Frontend:** Flutter, Dart, Provedor (MVVM), HTTP.
* **Backend:** Python 3, Flask, Flask-CORS, Segurança Werkzeug.
* **Banco de Dados:** SQLite (`barbearia_classic.db`).

1. Backend (Flask + SQLite + Ambiente Virtual venv)
cd backend
py -m venv venv
.\venv\Scripts\Activate.ps1

Com o (venv) ativo no início da linha do terminal, instale as dependências e inicie o servidor:
pip install -r requirements.txt
python app.py


2. Frontend (Flutter)
Em outro terminal, acesse a pasta frontend/, baixe os pacotes e execute o aplicativo:
cd frontend
flutter pub get
flutter run (flutter run -d edge é o mais utilizado)
