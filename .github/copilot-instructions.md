e# GitHub Copilot / AI agent instructions — ansible-deployment

Purpose: get any AI agent productive quickly in this **dual-deployment** Flask repository (Ansible + Docker Swarm).
Key files: `main.yml`, `inventory.yml`, `docker-stack.yml`, `deploy-swarm.sh`, `group_vars/all/vault.yml`, `roles/*/tasks/main.yml`, `roles/flask_app/files/{app.py,config.py,initdb.py}`

## Architecture Overview

This project has **TWO complete deployment methods**:

### Method 1: Ansible + Docker (Assignment 1)

- **Load balancer**: Nginx (lb01) reverse proxying to 3 Flask instances
- **Application tier**: 3 Flask webservers (web01-03) running the same app
- **Data tier**: MySQL database (db01) + Redis cache (redis01)
- **Runtime**: Docker containers (Ubuntu 24.04) with SSH, simulating VMs

**Data flow**: Client → Nginx LB (192.168.33.10) → Flask apps (192.168.33.11-13) → MySQL (192.168.33.20) + Redis (192.168.33.21)

### Method 2: Docker Swarm (Assignment 2)

- **Native Docker orchestration** with services, secrets, and overlay networks
- **Same architecture** but using Docker Swarm's built-in load balancing
- **Health checks** and rolling updates included

**Non-systemd environment**: All roles use manual process management (`nohup`, `mysqld --daemonize`, `redis-server --daemonize`, `nginx`) because Docker containers don't run systemd. Check for running processes with `pgrep` before starting services.

## Critical Developer Workflows

### Method 1: Ansible + Docker Deployment

```bash
# 1. Start Docker infrastructure
docker-compose up -d

# 2. Verify containers are running (should see 5 containers)
docker ps

# 3. Deploy with Ansible (vault password: SecureVaultPass123!)
ansible-playbook -i inventory.yml main.yml --ask-vault-pass -vvv

# 4. Test the application
curl http://192.168.33.10/              # Nginx LB → Flask (shows hostname + hit count)
curl http://192.168.33.10/add_user      # Adds user to MySQL
curl http://192.168.33.10/users         # Lists all users from MySQL
```

### Method 2: Docker Swarm Deployment

```bash
# Automated deployment
./deploy-swarm.sh

# Manual deployment
docker swarm init
echo "SecureVaultPass123!" | docker secret create mysql_root_password -
echo "flaskpass123" | docker secret create mysql_db_password -
echo "mysecret123" | docker secret create flask_secret_key -
docker stack deploy -c docker-stack.yml flask-app
```

### Vault management

```bash
ansible-vault edit group_vars/all/vault.yml      # Edit encrypted secrets
ansible-vault view group_vars/all/vault.yml      # View without editing
# Vault password: SecureVaultPass123! (see README.md)
```

### Local Flask development (no Docker/Ansible)

```bash
cd roles/flask_app/files
python3 -m venv .venv && source .venv/bin/activate
pip install Flask==2.3.3 flask-sqlalchemy==3.0.5 pymysql==1.1.0 redis==4.6.0 flask-marshmallow==0.15.0 marshmallow==3.19.0 cryptography==41.0.3

# Set environment variables (exact names from config.py)
export SECRET_KEY="mysecret" MYSQL_DB_USER=root DB_PASSWORD=root DB_HOST=localhost DB_NAME=myapp REDIS_HOST=localhost REDIS_PORT=6379

python3 initdb.py && python3 app.py
```

## Project-Specific Conventions

### Variable mapping: vault → inventory → Flask env vars

**Critical gotcha**: Vault variable names ≠ Flask environment variable names. Mapping happens in templates:

| Vault (encrypted)           | inventory.yml         | Flask config.py expects |
| --------------------------- | --------------------- | ----------------------- |
| `vault_secret_key`          | `secret_key`          | `SECRET_KEY`            |
| `vault_mysql_root_password` | `mysql_root_password` | N/A (root only)         |
| `vault_mysql_db_password`   | `mysql_db_password`   | `DB_PASSWORD`           |

Example: `roles/flask_app/templates/flask.env.j2` maps `{{ secret_key }}` → `SECRET_KEY=...`

### Flask app dependencies & initialization sequence

1. **MySQL must be running** before `initdb.py` (creates database/tables)
2. **Redis must be reachable** before app starts (hit counter fails otherwise)
3. **Database init runs once** on first webserver: `delegate_to: "{{ groups['webservers'][0] }}"` and `run_once: true`
4. **Flask runs as `flaskapp` user** in `/opt/flask` with venv at `/opt/flask/venv`

### Non-systemd process management pattern

All roles follow this pattern (see `roles/*/tasks/main.yml`):

```yaml
- name: Check if <service> is running
  command: pgrep -x <process_name>
  register: service_running
  failed_when: false
  changed_when: false

- name: Start <service> (non-systemd)
  shell: |
    if ! pgrep -x <process_name> > /dev/null; then
      <start_command> --daemonize
      sleep 2
    fi
  when: service_running.rc != 0
```

Handlers in `roles/*/handlers/main.yml` use `pkill -9` + restart (no systemctl).

### Nginx upstream configuration

`roles/nginx_lb/templates/flask-lb.conf.j2` dynamically builds upstream block from `groups['webservers']`:

```jinja
upstream flask_backend {
{% for host in groups['webservers'] %}
    server {{ hostvars[host]['ansible_host'] }}:{{ flask_port }};
{% endfor %}
}
```

Adding/removing webservers in `inventory.yml` automatically updates Nginx config.

### Flask app quirks

- **`app.py`** uses `getpass.getuser()` for username → depends on which OS user runs the process (currently `flaskapp`)
- **Marshmallow 3.x**: `users_schema.dump(all_users)` returns data directly (not `.data` attribute). Version pinned in `requirements.txt`
- **Redis connection**: `get_hit_count()` retries 5 times with 0.5s delay on `ConnectionError` before failing

## Integration Points & Debugging

### Service connectivity checks

- MySQL: `ansible database -i inventory.yml -m shell -a "mysql -u root -p'{{ vault_mysql_root_password }}' -e 'SHOW DATABASES;'"`
- Redis: `ansible cache -i inventory.yml -m shell -a "redis-cli ping"`
- Flask: `ansible webservers -i inventory.yml -m uri -a "url=http://127.0.0.1:5000/"`

### Log locations

- Flask: `/opt/flask/log/application.log` (each webserver)
- Nginx: `/var/log/nginx/flask_{access,error}.log`
- MySQL: `/var/log/mysql/error.log`

### Common failure points

1. **"Connection refused" when running deploy.sh on fresh containers**: SSH daemon takes 2-3 minutes to be ready after `docker compose up -d` because containers must complete apt package installations first. The deploy.sh script polls SSH connectivity every 3 seconds (up to 3 minutes) until all hosts respond. If manual deployment is needed, wait for containers to fully initialize before running ansible-playbook. Verify with: `for ip in 192.168.33.{10,11,12,13,20,21}; do ssh vagrant@$ip 'echo OK'; done`
2. **"No module named 'pymysql'"**: Ensure `roles/flask_app/tasks/main.yml` installs `pymysql` in venv and system has `libmysqlclient-dev`
3. **Flask binds to 127.0.0.1 instead of 0.0.0.0**: `.env` file not loaded - Flask falls back to defaults. Without `python-dotenv` package, environment variables must be exported before starting Flask. Use `set -a` before sourcing `.env` and `set +a` after to export all variables
4. **Flask restart handler fails with rc=-9**: Complex `su` command in handler times out. Solution: Split into two handlers - one to kill processes, one to start as the correct user with `become_user`. The `set -a && source .env && set +a` pattern inside `su -c` is fragile and causes timeouts. **CRITICAL**: Never use `pkill -9 -f "python.*app.py"` in handlers - it kills the Ansible shell process itself. Use `ps aux | grep '[v]env/bin/python3 app.py'` (brackets prevent grep from matching itself) with `awk '{print $2}'` to get PIDs safely
5. **Flask can't connect to MySQL**: Check `DB_HOST` resolves (use IP `192.168.33.20`, not hostname)
6. **Nginx 502 Bad Gateway**: Flask apps not accessible - check if Flask is binding to 0.0.0.0:5000 (not 127.0.0.1:5000). Verify with logs in `/opt/flask/log/application.log`
7. **Database init fails**: Run `initdb.py` must happen after MySQL user/database created; check task ordering in `main.yml`
8. **MySQL "not enough space in /var/lib/mysql/"**: Docker containers have limited disk space. Clean up with `docker system prune -f` or restart containers with `docker-compose down && docker-compose up -d`
9. **MySQL "unmet dependencies" error**: Previous installation failed, leaving broken packages. Fix with `docker exec -it db01 apt --fix-broken install -y` then retry deployment

## Key Files Reference

- **`main.yml`**: Main playbook with 5 plays (common setup → mysql → redis → flask_app → nginx_lb)
- **`inventory.yml`**: Defines 5 hosts + group_vars (IPs, passwords, ports)
- **`roles/flask_app/tasks/main.yml`**: 20-step deployment (install deps, create venv, copy files, init DB, start app)
- **`roles/flask_app/templates/flask.env.j2`**: Environment variable mapping (uses `hostvars[groups['database'][0]]` for DB_HOST)
- **`roles/mysql/tasks/main.yml`**: Manual MySQL start + config for remote connections (`bind-address = 0.0.0.0`)
- **`roles/nginx_lb/templates/flask-lb.conf.j2`**: Reverse proxy config with dynamic upstream block

## Testing & Validation

After deployment, validate each tier:

```bash
# Test load balancer distributes requests (hostname changes per request)
for i in {1..6}; do curl -s http://192.168.33.10/ | grep hostname; done

# Test database write/read
curl http://192.168.33.10/add_user && curl http://192.168.33.10/users

# Test Redis hit counter increments
curl -s http://192.168.33.10/ | grep -o 'visits: [0-9]*'
```
