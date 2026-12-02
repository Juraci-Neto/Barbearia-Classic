import os
import sqlite3
from flask import Flask, g, jsonify, request
from flask_cors import CORS
from werkzeug.security import check_password_hash, generate_password_hash

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DB_PATH = os.path.join(BASE_DIR, "barbearia_classic.db")

app = Flask(__name__)
CORS(app)

ACTIVE_TOKENS = {}


def get_db():
    if "db" not in g:
        conn = sqlite3.connect(DB_PATH)
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA foreign_keys = ON;")
        g.db = conn
    return g.db


@app.teardown_appcontext
def close_db(error):
    db = g.pop("db", None)
    if db is not None:
        db.close()


def init_db():
    conn = sqlite3.connect(DB_PATH)
    conn.execute("PRAGMA foreign_keys = ON;")
    cursor = conn.cursor()

    cursor.executescript(
        """
        CREATE TABLE IF NOT EXISTS usuarios (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nome TEXT NOT NULL,
            email TEXT NOT NULL UNIQUE,
            senha_hash TEXT NOT NULL,
            telefone TEXT DEFAULT '',
            role TEXT NOT NULL DEFAULT 'cliente'
        );

        CREATE TABLE IF NOT EXISTS barbeiros (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nome TEXT NOT NULL,
            especialidade TEXT NOT NULL DEFAULT 'Cortes & Barba',
            email TEXT NOT NULL UNIQUE,
            senha_hash TEXT NOT NULL,
            telefone TEXT DEFAULT '',
            role TEXT NOT NULL DEFAULT 'barbeiro'
        );

        CREATE TABLE IF NOT EXISTS servicos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nome TEXT NOT NULL UNIQUE,
            preco REAL NOT NULL,
            duracao_minutos INTEGER NOT NULL DEFAULT 30
        );

        CREATE TABLE IF NOT EXISTS agendamentos (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            usuario_id INTEGER NOT NULL,
            barbeiro_id INTEGER NOT NULL,
            servico_id INTEGER NOT NULL,
            data_hora TEXT NOT NULL,
            status TEXT NOT NULL DEFAULT 'Agendado',
            FOREIGN KEY (usuario_id) REFERENCES usuarios (id) ON DELETE CASCADE,
            FOREIGN KEY (barbeiro_id) REFERENCES barbeiros (id) ON DELETE CASCADE,
            FOREIGN KEY (servico_id) REFERENCES servicos (id) ON DELETE RESTRICT
        );
        """
    )

    # Seed inicial de cliente
    cursor.execute("SELECT COUNT(*) AS total FROM usuarios;")
    if cursor.fetchone()[0] == 0:
        cursor.execute(
            """
            INSERT INTO usuarios (nome, email, senha_hash, telefone, role)
            VALUES (?, ?, ?, ?, 'cliente')
            """,
            (
                "Carlos Silva",
                "cliente@barbearia.com",
                generate_password_hash("123"),
                "(83) 99999-0000",
            ),
        )

    # Seed inicial de barbeiros
    cursor.execute("SELECT COUNT(*) AS total FROM barbeiros;")
    if cursor.fetchone()[0] == 0:
        barbers_seed = [
            (
                "João Navalha",
                "Degradê & Navalhado",
                "joao@barbearia.com",
                generate_password_hash("123"),
                "(83) 99999-1111",
            ),
            (
                "Marcos Tesoura",
                "Barba Terapia & Clássico",
                "marcos@barbearia.com",
                generate_password_hash("123"),
                "(83) 99999-2222",
            ),
            (
                "Rafael Fade",
                "Cortes Modernos & Pigmentação",
                "rafael@barbearia.com",
                generate_password_hash("123"),
                "(83) 99999-3333",
            ),
        ]
        cursor.executemany(
            """
            INSERT INTO barbeiros (nome, especialidade, email, senha_hash, telefone, role)
            VALUES (?, ?, ?, ?, ?, 'barbeiro')
            """,
            [(b[0], b[1], b[2], b[3], b[4]) for b in barbers_seed],
        )

    # Seed inicial de serviços
    cursor.execute("SELECT COUNT(*) AS total FROM servicos;")
    if cursor.fetchone()[0] == 0:
        services_seed = [
            ("Corte Degradê", 40.0, 40),
            ("Barba Completa", 30.0, 30),
            ("Combo Corte + Barba", 65.0, 60),
            ("Sobrancelha na Navalha", 15.0, 15),
        ]
        cursor.executemany(
            "INSERT INTO servicos (nome, preco, duracao_minutos) VALUES (?, ?, ?);",
            services_seed,
        )

    # Seed inicial de agendamento
    cursor.execute("SELECT COUNT(*) AS total FROM agendamentos;")
    if cursor.fetchone()[0] == 0:
        cursor.execute(
            """
            INSERT INTO agendamentos (usuario_id, barbeiro_id, servico_id, data_hora, status)
            VALUES (1, 1, 3, '2026-11-30 14:00', 'Agendado')
            """
        )

    conn.commit()
    conn.close()


def serialize_appointment(row):
    return {
        "id": row["id"],
        "usuario_id": row["usuario_id"],
        "barbeiro_id": row["barbeiro_id"],
        "servico_id": row["servico_id"],
        "barbeiro_nome": row["barbeiro_nome"],
        "servico_nome": row["servico_nome"],
        "servico_preco": float(row["servico_preco"]),
        "data_hora": row["data_hora"],
        "status": row["status"],
    }


def fetch_appointment_by_id(appointment_id):
    db = get_db()
    row = db.execute(
        """
        SELECT
            a.id,
            a.usuario_id,
            a.barbeiro_id,
            a.servico_id,
            b.nome AS barbeiro_nome,
            s.nome AS servico_nome,
            s.preco AS servico_preco,
            a.data_hora,
            a.status
        FROM agendamentos a
        JOIN barbeiros b ON b.id = a.barbeiro_id
        JOIN servicos s ON s.id = a.servico_id
        WHERE a.id = ?
        """,
        (appointment_id,),
    ).fetchone()
    return row


def is_slot_reserved(barbeiro_id, data_hora, ignore_appointment_id=None):
    db = get_db()
    query = """
        SELECT id FROM agendamentos
        WHERE barbeiro_id = ?
          AND TRIM(data_hora) = ?
          AND LOWER(TRIM(status)) != 'cancelado'
    """
    params = [barbeiro_id, data_hora.strip()]
    if ignore_appointment_id is not None:
        query += " AND id != ?"
        params.append(ignore_appointment_id)
    return db.execute(query, params).fetchone() is not None


def get_authenticated_barber_id(data=None):
    auth_header = request.headers.get("Authorization", "")
    if auth_header.startswith("Bearer "):
        token = auth_header.replace("Bearer ", "", 1).strip()
        session = ACTIVE_TOKENS.get(token)
        if session and session.get("role") == "barbeiro":
            return session.get("id")
    if isinstance(data, dict):
        raw_id = data.get("barbeiro_id") or data.get("barbeiroId")
        if raw_id is not None:
            try:
                return int(raw_id)
            except (TypeError, ValueError):
                return None
    return None


@app.route("/", methods=["GET"])
def index():
    return jsonify(
        {
            "sistema": "Barbearia Classic API",
            "status": "online",
            "endpoints": [
                "/api/health",
                "/api/login",
                "/api/logout",
                "/api/recuperar-senha",
                "/api/usuarios",
                "/api/barbeiros",
                "/api/barbeiros/cadastro",
                "/api/servicos",
                "/api/agendamentos",
                "/api/debug/banco",
            ],
        }
    ), 200


@app.route("/api/debug/banco", methods=["GET"])
def debug_banco():
    db = get_db()

    usuarios = [
        dict(r)
        for r in db.execute(
            "SELECT id, nome, email, telefone, role FROM usuarios ORDER BY id ASC"
        ).fetchall()
    ]

    barbeiros = [
        dict(r)
        for r in db.execute(
            "SELECT id, nome, especialidade, email, telefone, role FROM barbeiros ORDER BY id ASC"
        ).fetchall()
    ]

    servicos = [
        dict(r)
        for r in db.execute(
            "SELECT id, nome, preco, duracao_minutos FROM servicos ORDER BY id ASC"
        ).fetchall()
    ]

    agendamentos = [
        dict(r)
        for r in db.execute(
            """
            SELECT
                a.id,
                a.usuario_id,
                u.nome AS cliente_nome,
                a.barbeiro_id,
                b.nome AS barbeiro_nome,
                a.servico_id,
                s.nome AS servico_nome,
                s.preco AS servico_preco,
                a.data_hora,
                a.status
            FROM agendamentos a
            LEFT JOIN usuarios u ON u.id = a.usuario_id
            JOIN barbeiros b ON b.id = a.barbeiro_id
            JOIN servicos s ON s.id = a.servico_id
            ORDER BY a.id ASC
            """
        ).fetchall()
    ]

    return jsonify(
        {
            "banco": "barbearia_classic.db",
            "totais": {
                "usuarios": len(usuarios),
                "barbeiros": len(barbeiros),
                "servicos": len(servicos),
                "agendamentos": len(agendamentos),
            },
            "tabelas": {
                "usuarios": usuarios,
                "barbeiros": barbeiros,
                "servicos": servicos,
                "agendamentos": agendamentos,
            },
        }
    ), 200


@app.route("/api/health", methods=["GET"])
def health():
    return jsonify({"status": "ok", "database": "sqlite"}), 200


@app.route("/api/login", methods=["POST"])
def login():
    data = request.get_json(silent=True) or {}
    email = (data.get("email") or "").strip().lower()
    senha = (data.get("senha") or "").strip()

    if not email or not senha:
        return jsonify({"erro": "Informe e-mail e senha."}), 400

    db = get_db()

    user = db.execute(
        "SELECT id, nome, email, senha_hash, telefone, role FROM usuarios WHERE LOWER(email) = ?",
        (email,),
    ).fetchone()
    if user and check_password_hash(user["senha_hash"], senha):
        token = f"token_cliente_{user['id']}"
        ACTIVE_TOKENS[token] = {"id": user["id"], "role": "cliente"}
        return jsonify(
            {
                "token": token,
                "usuario": {
                    "id": user["id"],
                    "nome": user["nome"],
                    "email": user["email"],
                    "telefone": user["telefone"],
                    "role": "cliente",
                },
            }
        ), 200

    barber = db.execute(
        "SELECT id, nome, especialidade, email, senha_hash, telefone, role FROM barbeiros WHERE LOWER(email) = ?",
        (email,),
    ).fetchone()
    if barber and check_password_hash(barber["senha_hash"], senha):
        token = f"token_barbeiro_{barber['id']}"
        ACTIVE_TOKENS[token] = {"id": barber["id"], "role": "barbeiro"}
        return jsonify(
            {
                "token": token,
                "usuario": {
                    "id": barber["id"],
                    "nome": barber["nome"],
                    "especialidade": barber["especialidade"],
                    "email": barber["email"],
                    "telefone": barber["telefone"],
                    "role": "barbeiro",
                },
            }
        ), 200

    return jsonify({"erro": "E-mail ou senha inválidos."}), 401


@app.route("/api/logout", methods=["POST"])
def logout():
    auth_header = request.headers.get("Authorization", "")
    if auth_header.startswith("Bearer "):
        token = auth_header.replace("Bearer ", "", 1).strip()
        ACTIVE_TOKENS.pop(token, None)
    return jsonify({"mensagem": "Logout realizado com sucesso."}), 200


@app.route("/api/recuperar-senha", methods=["POST"])
def recover_password():
    data = request.get_json(silent=True) or {}
    email = (data.get("email") or "").strip().lower()
    nova_senha = (data.get("nova_senha") or data.get("novaSenha") or "").strip()

    if not email:
        return jsonify({"erro": "Informe um e-mail válido."}), 400

    db = get_db()
    in_users = db.execute(
        "SELECT id FROM usuarios WHERE LOWER(email) = ?", (email,)
    ).fetchone()
    in_barbers = db.execute(
        "SELECT id FROM barbeiros WHERE LOWER(email) = ?", (email,)
    ).fetchone()

    if not in_users and not in_barbers:
        return jsonify({"erro": "E-mail não encontrado na base."}), 404

    if nova_senha:
        if len(nova_senha) < 3:
            return jsonify(
                {"erro": "A nova senha deve ter pelo menos 3 caracteres."}
            ), 400

        senha_hash = generate_password_hash(nova_senha)
        if in_users:
            db.execute(
                "UPDATE usuarios SET senha_hash = ? WHERE LOWER(email) = ?",
                (senha_hash, email),
            )
        if in_barbers:
            db.execute(
                "UPDATE barbeiros SET senha_hash = ? WHERE LOWER(email) = ?",
                (senha_hash, email),
            )
        db.commit()

        return jsonify(
            {"mensagem": f"Senha redefinida com sucesso para {email}."}
        ), 200

    return jsonify(
        {"mensagem": f"Instruções de recuperação enviadas para {email}."}
    ), 200


@app.route("/api/usuarios", methods=["POST"])
def register_client():
    data = request.get_json(silent=True) or {}
    nome = (data.get("nome") or "").strip()
    email = (data.get("email") or "").strip().lower()
    senha = (data.get("senha") or "").strip()
    telefone = (data.get("telefone") or "").strip()

    if not nome or not email or not senha:
        return jsonify({"erro": "Preencha nome, e-mail e senha."}), 400

    db = get_db()
    existing = db.execute(
        "SELECT id FROM usuarios WHERE LOWER(email) = ?", (email,)
    ).fetchone()
    if existing:
        return jsonify({"erro": "Este e-mail já está cadastrado."}), 400

    cursor = db.execute(
        """
        INSERT INTO usuarios (nome, email, senha_hash, telefone, role)
        VALUES (?, ?, ?, ?, 'cliente')
        """,
        (nome, email, generate_password_hash(senha), telefone),
    )
    db.commit()

    new_id = cursor.lastrowid
    user = {
        "id": new_id,
        "nome": nome,
        "email": email,
        "telefone": telefone,
        "role": "cliente",
    }
    return jsonify(
        {
            "mensagem": "Usuário cadastrado com sucesso.",
            "token": f"token_cliente_{new_id}",
            "usuario": user,
        }
    ), 201


@app.route("/api/barbeiros", methods=["GET"])
def get_barbers():
    db = get_db()
    rows = db.execute(
        "SELECT id, nome, especialidade, email, telefone, role FROM barbeiros ORDER BY id ASC"
    ).fetchall()
    return jsonify([dict(r) for r in rows]), 200


@app.route("/api/barbeiros/cadastro", methods=["POST"])
def register_barber():
    data = request.get_json(silent=True) or {}
    nome = (data.get("nome") or "").strip()
    especialidade = (data.get("especialidade") or "Cortes & Barba").strip()
    email = (data.get("email") or "").strip().lower()
    senha = (data.get("senha") or "").strip()
    telefone = (data.get("telefone") or "").strip()

    if not nome or not email or not senha:
        return jsonify({"erro": "Preencha nome, e-mail e senha."}), 400

    db = get_db()
    existing = db.execute(
        "SELECT id FROM barbeiros WHERE LOWER(email) = ?", (email,)
    ).fetchone()
    if existing:
        return jsonify({"erro": "Já existe um barbeiro cadastrado com este e-mail."}), 400

    cursor = db.execute(
        """
        INSERT INTO barbeiros (nome, especialidade, email, senha_hash, telefone, role)
        VALUES (?, ?, ?, ?, ?, 'barbeiro')
        """,
        (nome, especialidade, email, generate_password_hash(senha), telefone),
    )
    db.commit()

    new_id = cursor.lastrowid
    barber = {
        "id": new_id,
        "nome": nome,
        "especialidade": especialidade,
        "email": email,
        "telefone": telefone,
        "role": "barbeiro",
    }
    return jsonify(
        {
            "mensagem": "Barbeiro cadastrado com sucesso.",
            "token": f"token_barbeiro_{new_id}",
            "usuario": barber,
        }
    ), 201


@app.route("/api/servicos", methods=["GET"])
def get_services():
    db = get_db()
    rows = db.execute(
        "SELECT id, nome, preco, duracao_minutos FROM servicos ORDER BY id ASC"
    ).fetchall()
    return jsonify([dict(r) for r in rows]), 200


@app.route("/api/agendamentos", methods=["GET"])
def get_appointments():
    db = get_db()
    barbeiro_id_param = request.args.get("barbeiro_id")
    usuario_id_param = request.args.get("usuario_id")

    query = """
        SELECT
            a.id,
            a.usuario_id,
            a.barbeiro_id,
            a.servico_id,
            b.nome AS barbeiro_nome,
            s.nome AS servico_nome,
            s.preco AS servico_preco,
            a.data_hora,
            a.status
        FROM agendamentos a
        JOIN barbeiros b ON b.id = a.barbeiro_id
        JOIN servicos s ON s.id = a.servico_id
        WHERE 1=1
    """
    params = []

    if barbeiro_id_param:
        try:
            query += " AND a.barbeiro_id = ?"
            params.append(int(barbeiro_id_param))
        except ValueError:
            return jsonify({"erro": "barbeiro_id inválido."}), 400

    if usuario_id_param:
        try:
            query += " AND a.usuario_id = ?"
            params.append(int(usuario_id_param))
        except ValueError:
            return jsonify({"erro": "usuario_id inválido."}), 400

    query += " ORDER BY a.id ASC"
    rows = db.execute(query, params).fetchall()
    return jsonify([serialize_appointment(r) for r in rows]), 200


@app.route("/api/agendamentos", methods=["POST"])
def create_appointment():
    data = request.get_json(silent=True) or {}
    usuario_id = data.get("usuario_id") or data.get("usuarioId") or 1
    barbeiro_id = data.get("barbeiro_id") or data.get("barbeiroId")
    servico_id = data.get("servico_id") or data.get("servicoId")
    data_hora = (data.get("data_hora") or data.get("dataHora") or "").strip()
    status = (data.get("status") or "Agendado").strip()

    if not barbeiro_id or not servico_id or not data_hora:
        return jsonify({"erro": "Informe barbeiro, serviço e data/hora."}), 400

    db = get_db()
    barber = db.execute("SELECT id FROM barbeiros WHERE id = ?", (barbeiro_id,)).fetchone()
    if not barber:
        return jsonify({"erro": "Barbeiro não encontrado."}), 404

    service = db.execute("SELECT id FROM servicos WHERE id = ?", (servico_id,)).fetchone()
    if not service:
        return jsonify({"erro": "Serviço não encontrado."}), 404

    if is_slot_reserved(barbeiro_id, data_hora):
        return jsonify({"erro": "Este horário já está reservado para este barbeiro."}), 409

    cursor = db.execute(
        """
        INSERT INTO agendamentos (usuario_id, barbeiro_id, servico_id, data_hora, status)
        VALUES (?, ?, ?, ?, ?)
        """,
        (usuario_id, barbeiro_id, servico_id, data_hora, status),
    )
    db.commit()

    created = fetch_appointment_by_id(cursor.lastrowid)
    return jsonify(serialize_appointment(created)), 201


@app.route("/api/agendamentos/<int:appointment_id>", methods=["PUT"])
def update_appointment(appointment_id):
    data = request.get_json(silent=True) or {}
    db = get_db()

    current = db.execute(
        "SELECT * FROM agendamentos WHERE id = ?", (appointment_id,)
    ).fetchone()
    if not current:
        return jsonify({"erro": "Agendamento não encontrado."}), 404

    barber_actor_id = get_authenticated_barber_id(data)
    if barber_actor_id is not None and current["barbeiro_id"] != barber_actor_id:
        return jsonify(
            {"erro": "Você só pode gerenciar agendamentos atribuídos a você."}
        ), 403

    barbeiro_id = current["barbeiro_id"]
    if barber_actor_id is None and (data.get("barbeiro_id") or data.get("barbeiroId")):
        barbeiro_id = data.get("barbeiro_id") or data.get("barbeiroId")

    servico_id = data.get("servico_id") or data.get("servicoId") or current["servico_id"]
    data_hora = (
        data.get("data_hora") or data.get("dataHora") or current["data_hora"]
    ).strip()
    status = (data.get("status") or current["status"]).strip()

    if is_slot_reserved(barbeiro_id, data_hora, ignore_appointment_id=appointment_id):
        return jsonify({"erro": "Este horário já está reservado para este barbeiro."}), 409

    db.execute(
        """
        UPDATE agendamentos
        SET barbeiro_id = ?, servico_id = ?, data_hora = ?, status = ?
        WHERE id = ?
        """,
        (barbeiro_id, servico_id, data_hora, status, appointment_id),
    )
    db.commit()

    updated = fetch_appointment_by_id(appointment_id)
    return jsonify(serialize_appointment(updated)), 200


@app.route("/api/agendamentos/<int:appointment_id>", methods=["DELETE"])
def delete_appointment(appointment_id):
    db = get_db()
    existing = db.execute(
        "SELECT id FROM agendamentos WHERE id = ?", (appointment_id,)
    ).fetchone()
    if not existing:
        return jsonify({"erro": "Agendamento não encontrado."}), 404

    db.execute("DELETE FROM agendamentos WHERE id = ?", (appointment_id,))
    db.commit()
    return jsonify({"mensagem": "Agendamento excluído com sucesso."}), 200


init_db()

if __name__ == "__main__":
    app.run(host="127.0.0.1", port=5000, debug=True)