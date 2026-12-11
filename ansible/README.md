# Ansible y app de login (Semana 3)

## Qué se hizo
- **Ansible** configura las dos VMs web por SSH (usuario `azureuser`, llave `~/.ssh/azure_lab`).
- **NGINX** recibe las peticiones en el puerto 80 y las reenvía como proxy a la app.
- **App Flask** (`webapp-ad/`) con formulario de login. Valida usuario y contraseña haciendo un *bind* LDAP contra el AD con `ldap3`; muestra mensajes de acceso correcto, credenciales incorrectas o AD no disponible.
- La app corre con **gunicorn** como servicio **systemd**, solo en `127.0.0.1:8000`.

Flujo: Navegador -> NGINX :80 -> gunicorn 127.0.0.1:8000 -> Flask -> AD 10.0.2.10:389

## Archivos
| Archivo | Qué hace |
|---|---|
| `ansible.cfg` | Usuario, llave SSH e inventario por defecto |
| `inventory.ini` | Generado con `scripts/gen-inventory.sh` (no se sube a Git: las IPs cambian) |
| `playbooks/nginx.yml` | Instala NGINX |
| `playbooks/webapp.yml` | Despliega la app (venv, gunicorn, servicio systemd) |
| `playbooks/proxy.yml` | Configura NGINX como proxy hacia la app |
| `playbooks/site.yml` | Ejecuta los tres anteriores en orden |

## Cómo reconstruir tras un `terraform destroy`
1. `source scripts/start-session.sh`, luego `terraform apply` en `terraform/`.
2. Recrear el dominio y los usuarios en `lab-ad` (ver `terraform/README.md`: `ad-setup-1.ps1` y `ad-setup-2.ps1`).
3. `bash scripts/gen-inventory.sh`
4. `cd ansible && ansible-playbook playbooks/site.yml`

## Pruebas
- `ansible web -m ping` responde `pong` en las dos VMs.
- Segunda ejecución de `site.yml`: `changed=0` (idempotente).
- Login en `http://<IP_web>`: usuario del AD con contraseña correcta da acceso; con contraseña incorrecta, error.

## Pendiente
- **HTTPS** con dominio y certificado (Semana 4). La regla `allow-http-admin-temp` del NSG web (puerto 80 solo desde la IP del administrador) es **temporal** y se borra entonces.
- **Load Balancer** delante de las dos VMs (Semana 4).
- LDAPS (636): el AD aún no tiene certificado; la app usa LDAP simple en la red privada.
