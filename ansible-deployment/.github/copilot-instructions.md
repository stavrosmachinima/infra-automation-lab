# GitHub Copilot / AI agent instructions — ansible-deployment

Purpose: get any AI agent productive quickly in this Ansible-based Flask deployment repository.
Reference files: `ansible.cfg`, `group_vars/all/vault.yml`, `roles/` (especially `roles/flask_app/files/{app.py,config.py,initdb.py}`) and `roles/nginx_lb/handlers/main.yml`.

1. Big picture (what this repo is)

- This is an Ansible deployment repo that intends to provision and run a tiny Flask application plus supporting services.
- Roles present: `flask_app`, `mysql`, `nginx_lb`, `redis` under `roles/`. Many `tasks/` files are not present — the repo currently contains the Flask app source in `roles/flask_app/files/` and a small nginx handler.
- App runtime expectations (inspect `roles/flask_app/files/config.py` and `app.py`): the app reads configuration from environment variables and connects to MySQL (SQLAlchemy with `mysql+pymysql`) and Redis for a hit counter.

2. Critical developer workflows and commands (explicit, reproducible)

- Edit vault (file already contains the hint):

  ansible-vault create group_vars/all/vault.yml
  ansible-vault edit group_vars/all/vault.yml

- Local dev / quick sanity check of the Flask app (no playbook required):

  - create venv, install deps and run locally:

    cd roles/flask_app/files
    python3 -m venv .venv && source .venv/bin/activate
    pip install Flask Flask-SQLAlchemy Flask-Marshmallow pymysql redis

    # set env vars matching `config.py` (exact names required)

    export SECRET_KEY="mysecret"
    export MYSQL_DB_USER=root
    export DB_PASSWORD=root
    export DB_HOST=localhost
    export DB_NAME=myapp
    export REDIS_HOST=localhost
    export REDIS_PORT=6379

    # create DB and tables, then run app

    python3 initdb.py
    python3 app.py

  - smoke test endpoints:

    curl http://127.0.0.1:5000/
    curl http://127.0.0.1:5000/add_user
    curl http://127.0.0.1:5000/users

- Ansible deploy pattern (note: repository has no root playbook or `inventory.yml` checked in):
  Typical command when a playbook exists in this repo:

  ansible-playbook -i inventory.yml <deploy_playbook>.yml --ask-vault-pass -vvv

  (Inspect `ansible.cfg` — it sets `inventory = inventory.yml`, `host_key_checking = False`, `become = True`, and a fact cache at `/tmp/ansible_facts`.)

3. Project-specific conventions and gotchas (explicit)

- Secrets in `group_vars/all/vault.yml` use keys prefixed with `vault_` (e.g. `vault_mysql_db_password`, `vault_secret_key`). Ansible tasks or templates must explicitly map those vault variables to the environment variable names the Flask app expects (`SECRET_KEY`, `DB_PASSWORD`, `MYSQL_DB_USER`, etc.). Example mapping in a systemd unit or template: `Environment=SECRET_KEY={{ vault_secret_key }}`.
- `config.py` expects `DB_PASSWORD` (env var) while `vault.yml` uses `vault_mysql_db_password`. Do not assume names match—map them in Ansible.
- `initdb.py` connects using `mysql+pymysql` and issues `CREATE DATABASE IF NOT EXISTS ...` — the MySQL role must ensure connectivity and correct credentials before `initdb.py` runs.
- `app.py` uses `getpass.getuser()` to name users added via `/add_user` — behavior depends on the OS user the process runs as (systemd vs container user).
- Marshmallow compatibility: `app.py` uses `users_schema.dump(all_users)` and then references `result.data`. That shape is version-dependent (Marshmallow 3 returns the data directly). Be ready to adjust to the installed Marshmallow version.

4. Integration points to pay attention to

- MySQL: SQLAlchemy URI built in `config.py` uses `pymysql` driver — ensure `pymysql` is installed or use a different SQL driver consistently.
- Redis: `get_hit_count()` relies on a reachable Redis host/port from `config.py` env vars.
- Nginx role: a handler to restart nginx exists at `roles/nginx_lb/handlers/main.yml` — if you add templates for reverse proxy, trigger this handler on change.

5. Where to look / minimal tasks to implement first

- Implement `roles/flask_app/tasks/main.yml` to:
  - install python packages, place app files, create a service that sets the app's environment variables from vault variables, call `initdb.py`, and enable/start the service.
- Create a top-level playbook (e.g. `site.yml` or `deploy.yml`) and `inventory.yml` if you need to run deployments.

6. Good first PRs for an AI agent

- Add a minimal `roles/flask_app/tasks/main.yml` + a `templates/flask-app.service.j2` that maps `vault_*` variables to the env names used by `config.py`.
- Add a small `README.md` at repo root describing how to run the app locally (use the explicit commands above).

7. Known issues / workarounds (Vagrant + libvirt)

- **"Waiting for domain to get an IP address" hangs**: vagrant-libvirt + QEMU guest agent timeout (common on Arch with yay-installed Vagrant).
  - **Workaround 1**: Static IPs are configured in Vagrantfile (`lb01=192.168.121.10`, `web*=.11-.13`, `db01=.20`, `redis01=.21`).
  - **Workaround 2**: After 60s hang, `Ctrl+C` to kill vagrant, then SSH directly: `ssh vagrant@192.168.121.10` (password: `vagrant`) or use `virsh console ansible-deployment_lb01`.
  - **Workaround 3**: Run `vagrant up --no-parallel; sleep 90; pkill -USR1 -f vagrant` to let VMs boot then signal vagrant.
  - Root cause: `qemu-guest-agent` not responding or vagrant-libvirt/Fog gem version mismatch.

If anything above is unclear or you want me to expand specific examples (systemd unit template, an Ansible task that creates the venv + installs deps, or a playbook skeleton), tell me which section to expand.
