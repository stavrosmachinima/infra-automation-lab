# Flask Application DevOps Assignment

This repository contains the complete solution for deploying a multi-tier Flask application using two approaches:

1. **Assignment 1**: Ansible + Docker containers (VM simulation)
2. **Assignment 2**: Docker Swarm orchestration

## Repository Structure

```
ansible-deployment/
├── DEPLOYMENT-GUIDE.md          # Assignment 1: Ansible deployment guide
├── SWARM-README.md              # Assignment 2: Docker Swarm guide
├── ARCHITECTURE.md              # Architecture diagrams for both assignments
├── inventory.yml                # Ansible inventory (192.168.33.x IPs)
├── main.yml                     # Main Ansible playbook
├── docker-compose.yml           # Infrastructure containers for Ansible
├── roles/                       # Ansible roles (mysql, redis, flask_app, nginx_lb, common)
├── Dockerfile                   # Flask app container for Swarm
├── docker-stack.yml             # Docker Swarm stack definition
├── deploy-swarm.sh              # Automated Swarm deployment script
└── group_vars/all/vault.yml     # Encrypted secrets
```

## Quick Start

### Assignment 1: Ansible Deployment

See [DEPLOYMENT-GUIDE.md](DEPLOYMENT-GUIDE.md)

### Assignment 2: Docker Swarm

See [SWARM-README.md](SWARM-README.md)

## Key Features

- **High Availability**: 3 Flask replicas with round-robin load balancing
- **Security**: Ansible Vault for secrets, non-privileged user execution
- **Scalability**: Easy to add more web servers
- **Monitoring**: Centralized logging at `/opt/flask/log/application.log`
- **DevOps Best Practices**: Infrastructure as Code, idempotent deployments

## Accessing the Application

- **Load Balancer**: http://192.168.33.10
- **Custom Domain**: http://devops.myapp.com (after adding to /etc/hosts)

## Endpoints

- `GET /` - Shows hostname and visit count (Redis-backed)
- `GET /add_user` - Registers current user to MySQL
- `GET /users` - Lists all registered users

## Requirements Met

✓ Application installed in `/opt/flask`  
✓ Ubuntu 24.04 base containers  
✓ Database initialized via `initdb.py`  
✓ 3 Flask instances on separate "VMs"  
✓ Auto-registration via `/add_user` endpoint  
✓ Nginx load balancer on port 80  
✓ Round-robin load balancing  
✓ Non-privileged user (`flaskapp`)  
✓ Logs in `/opt/flask/log/application.log`  
✓ Configuration overridable via environment variables  
✓ No application code changes required

## vault Password

Vault password: `SecureVaultPass123!`

(In production, this would be securely shared separately)

```

### 3. Add .gitignore

Create **`.gitignore`**:
```

.vagrant/
_.retry
_.pyc
**pycache**/
.venv/
\*.log
/tmp/
.ansible_facts/
vagrant-alternative.sh
validate-deployment.sh
Vagrantfile

## License

MIT, see [LICENSE](LICENSE).
