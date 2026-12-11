import os
import socket

from flask import Flask, request, render_template_string
from ldap3 import Server, Connection

AD_HOST = os.environ.get("AD_HOST", "10.0.2.10")
AD_DOMAIN = os.environ.get("AD_DOMAIN", "lab.internal")

app = Flask(__name__)

PAGE = """<!doctype html>
<html lang="es"><head><meta charset="utf-8"><title>Login AD</title></head>
<body style="font-family: sans-serif; max-width: 360px; margin: 3rem auto;">
  <h2>Acceso con Active Directory</h2>
  {% if estado == "ok" %}
    <p style="color: green;">Bienvenido, {{ usuario }}. Autenticación correcta.</p>
  {% elif estado == "bad" %}
    <p style="color: red;">Usuario o contraseña incorrectos.</p>
  {% elif estado == "error" %}
    <p style="color: darkorange;">No se pudo contactar al servidor de autenticación.</p>
  {% endif %}
  {% if estado != "ok" %}
  <form method="post">
    <p><input name="usuario" placeholder="Usuario" value="{{ usuario }}" required></p>
    <p><input name="clave" type="password" placeholder="Contraseña" required></p>
    <p><button type="submit">Entrar</button></p>
  </form>
  {% endif %}
  <small>Servidor: {{ servidor }}</small>
</body></html>"""


def autenticar(usuario, clave):
    """Devuelve 'ok', 'bad' o 'error'."""
    if not usuario or not clave:
        return "bad"
    try:
        server = Server(AD_HOST, port=389, connect_timeout=5)
        conn = Connection(server, user=f"{usuario}@{AD_DOMAIN}", password=clave)
        valido = conn.bind()
        conn.unbind()
        return "ok" if valido else "bad"
    except Exception:
        return "error"


@app.route("/", methods=["GET", "POST"])
def inicio():
    usuario = ""
    estado = None
    if request.method == "POST":
        usuario = request.form.get("usuario", "").strip()
        clave = request.form.get("clave", "")
        estado = autenticar(usuario, clave)
    return render_template_string(
        PAGE, estado=estado, usuario=usuario, servidor=socket.gethostname()
    )


@app.route("/health")
def health():
    return "ok"
