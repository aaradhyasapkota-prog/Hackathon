import os
import sqlite3
from functools import wraps

from flask import (Flask, abort, g, jsonify, redirect, request, send_from_directory,
                   session)
from werkzeug.security import check_password_hash, generate_password_hash

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
PAGES_DIR = os.path.join(BASE_DIR, "pages")
DB_PATH = os.path.join(BASE_DIR, "padhai.db")

app = Flask(__name__, static_folder=None)  
app.secret_key = os.environ.get("SECRET_KEY", "change-me-before-deploying")


SCHEMA = """
CREATE TABLE IF NOT EXISTS users (
    id            INTEGER PRIMARY KEY AUTOINCREMENT,
    name          TEXT NOT NULL,
    email         TEXT NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    interests     TEXT,
    topics        TEXT,
    created_at    TEXT DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS questions (
    id         INTEGER PRIMARY KEY AUTOINCREMENT,
    user_id    INTEGER NOT NULL REFERENCES users(id),
    title      TEXT NOT NULL,
    topic      TEXT NOT NULL,
    details    TEXT,
    level      TEXT,
    created_at TEXT DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS answers (
    id          INTEGER PRIMARY KEY AUTOINCREMENT,
    question_id INTEGER NOT NULL REFERENCES questions(id),
    user_id     INTEGER NOT NULL REFERENCES users(id),
    body        TEXT NOT NULL,
    is_helpful  INTEGER DEFAULT 0,
    created_at  TEXT DEFAULT CURRENT_TIMESTAMP
);
"""


def get_db():
    if "db" not in g:
        g.db = sqlite3.connect(DB_PATH)
        g.db.row_factory = sqlite3.Row
    return g.db


@app.teardown_appcontext
def close_db(exc):
    db = g.pop("db", None)
    if db is not None:
        db.close()


def init_db():
    with sqlite3.connect(DB_PATH) as conn:
        conn.executescript(SCHEMA)



def login_required(view):
    @wraps(view)
    def wrapped(*args, **kwargs):
        if "user_id" not in session:
            return redirect("/login.html")
        return view(*args, **kwargs)
    return wrapped


def page(filename):
    return send_from_directory(PAGES_DIR, filename)



@app.route("/")
def home():
    return page("index.html")


@app.route("/style.css")
def stylesheet():
    return page("style.css")


@app.route("/ask.html")
@login_required
def ask_page():
    return page("ask.html")


@app.route("/login.html")
def login_page():
    if "user_id" in session:
        return redirect("/ask.html")
    return page("login.html")


@app.route("/signup.html")
def signup_page():
    if "user_id" in session:
        return redirect("/ask.html")
    return page("signup.html")


@app.route("/logout.html")
def logout():
    session.clear()
    return redirect("/")


@app.route("/signup-submit.html", methods=["POST"])
def signup_submit():
    name = request.form.get("name", "").strip()
    email = request.form.get("email", "").strip().lower()
    password = request.form.get("password", "")
    confirm = request.form.get("confirm_password", "")
    interests = ",".join(request.form.getlist("interests"))
    topics = request.form.get("topics", "").strip()

    if not (name and email and len(password) >= 8):
        abort(400, "Missing or invalid fields.")
    if password != confirm:
        abort(400, "Passwords do not match.")
    if not request.form.get("agree"):
        abort(400, "You must agree to the guidelines.")

    db = get_db()
    try:
        cur = db.execute(
            "INSERT INTO users (name, email, password_hash, interests, topics) "
            "VALUES (?, ?, ?, ?, ?)",
            (name, email, generate_password_hash(password), interests, topics),
        )
        db.commit()
    except sqlite3.IntegrityError:
        abort(400, "That email is already registered.")

    session["user_id"] = cur.lastrowid
    return redirect("/ask.html")


@app.route("/login-submit.html", methods=["POST"])
def login_submit():
    email = request.form.get("email", "").strip().lower()
    password = request.form.get("password", "")

    user = get_db().execute(
        "SELECT * FROM users WHERE email = ?", (email,)
    ).fetchone()

    if user is None or not check_password_hash(user["password_hash"], password):
        abort(401, "Wrong email or password.")

    session["user_id"] = user["id"]
    session.permanent = bool(request.form.get("remember"))  # "Keep me logged in"
    return redirect("/ask.html")


@app.route("/submit-question.html", methods=["POST"])
@login_required
def submit_question():
    title = request.form.get("title", "").strip()
    topic = request.form.get("topic", "").strip()
    details = request.form.get("details", "").strip()
    level = request.form.get("level", "")

    if not (title and topic):
        abort(400, "Title and topic are required.")

    cur = get_db().execute(
        "INSERT INTO questions (user_id, title, topic, details, level) "
        "VALUES (?, ?, ?, ?, ?)",
        (session["user_id"], title, topic, details, level),
    )
    get_db().commit()
    return redirect(f"/question.html?id={cur.lastrowid}")



@app.route("/api/questions")
def api_questions():
    rows = get_db().execute(
        "SELECT q.id, q.title, q.topic, q.created_at, u.name AS author, "
        "(SELECT COUNT(*) FROM answers a WHERE a.question_id = q.id) AS answer_count "
        "FROM questions q JOIN users u ON u.id = q.user_id "
        "ORDER BY q.created_at DESC LIMIT 20"
    ).fetchall()
    return jsonify([dict(r) for r in rows])


@app.route("/api/questions/<int:qid>")
def api_question(qid):
    db = get_db()
    q = db.execute(
        "SELECT q.*, u.name AS author FROM questions q "
        "JOIN users u ON u.id = q.user_id WHERE q.id = ?", (qid,)
    ).fetchone()
    if q is None:
        abort(404)
    answers = db.execute(
        "SELECT a.*, u.name AS author FROM answers a "
        "JOIN users u ON u.id = a.user_id WHERE a.question_id = ? "
        "ORDER BY a.created_at", (qid,)
    ).fetchall()
    return jsonify({"question": dict(q), "answers": [dict(a) for a in answers]})


@app.route("/api/me")
def api_me():
    if "user_id" not in session:
        return jsonify({"logged_in": False})
    u = get_db().execute(
        "SELECT id, name FROM users WHERE id = ?", (session["user_id"],)
    ).fetchone()
    return jsonify({"logged_in": True, "user": dict(u)})


@app.route("/<path:filename>.html")
def any_page(filename):
    full = f"{filename}.html"
    if not os.path.isfile(os.path.join(PAGES_DIR, full)):
        abort(404)
    return page(full)


if __name__ == "__main__":
    init_db()
    app.run(debug=True)
