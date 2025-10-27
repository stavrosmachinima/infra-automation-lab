# Docker Swarm Deployment Guide

Complete guide to deploy the Flask application stack using Docker Swarm with high availability and load balancing.

## Architecture Overview

```
                    ┌─────────────────┐
                    │   Nginx (LB)    │ :80
                    │    (1 replica)  │
                    └────────┬────────┘
                             │
              ┌──────────────┼──────────────┐
              │              │              │
         ┌────▼───┐    ┌────▼───┐    ┌────▼───┐
         │ Flask  │    │ Flask  │    │ Flask  │
         │ App #1 │    │ App #2 │    │ App #3 │
         └───┬──┬─┘    └───┬──┬─┘    └───┬──┬─┘
             │  │          │  │          │  │
        ┌────▼──▼──────────▼──▼──────────▼──▼────┐
        │              Backend Network            │
        └────┬─────────────────────────────┬──────┘
             │                             │
        ┌────▼──────┐               ┌─────▼──────┐
        │   MySQL   │               │   Redis    │
        │ (db:3306) │               │ (redis:63  79)│
        └───────────┘               └────────────┘
```

## Components

- **Nginx Load Balancer**: 1 replica, exposes port 80
- **Flask Application**: 3 replicas (scalable)
- **MySQL Database**: 1 replica with persistent storage
- **Redis Cache**: 1 replica with persistent storage
- **Networks**:
  - `frontend`: Nginx ↔ Flask
  - `backend`: Flask ↔ MySQL/Redis

## Prerequisites

```bash
# Install Docker (Arch Linux)
sudo pacman -S docker docker-compose

# Start Docker service
sudo systemctl enable --now docker

# Add user to docker group
sudo usermod -aG docker $USER
newgrp docker

# Verify installation
docker --version
docker-compose --version
```

## Project Structure

```
ansible-deployment/
├── Dockerfile                 # Flask app container image
├── docker-stack.yml          # Docker Swarm stack definition
├── requirements.txt          # Python dependencies
├── nginx.conf                # Nginx load balancer config
├── mysql-init.sql           # Database initialization
├── deploy-swarm.sh          # Deployment automation script
└── roles/flask_app/files/
    ├── app.py               # Flask application (with secrets support)
    ├── config.py            # Configuration
    └── initdb.py            # Database initializer (with secrets support)
```

## Setup Instructions

### 1. Update Flask Application Files

Replace `roles/flask_app/files/app.py` and `roles/flask_app/files/initdb.py` with the Docker-aware versions that support reading secrets from files.

### 2. Create Required Files

```bash
cd ansible-deployment

# Create requirements.txt (use artifact above)
cat > requirements.txt <<'EOF'
Flask==2.3.3
flask-sqlalchemy==3.0.5
SQLAlchemy==1.4.53
marshmallow==2.21.0
flask-marshmallow==0.14.0
marshmallow-sqlalchemy==0.13.2
pymysql==1.1.0
redis==4.6.0
cryptography==41.0.3
EOF

# Create Dockerfile (use artifact above)

# Create docker-stack.yml (use artifact above)

# Create nginx.conf (use artifact above)

# Create mysql-init.sql (use artifact above)

# Create deploy-swarm.sh (use artifact above)
chmod +x deploy-swarm.sh
```

### 3. Deploy to Docker Swarm

#### Option A: Automated Deployment (Recommended)

```bash
# Run the deployment script
./deploy-swarm.sh

# Or with custom passwords
MYSQL_ROOT_PASSWORD="MyRootPass" \
MYSQL_DB_PASSWORD="MyDBPass" \
FLASK_SECRET_KEY="MySecretKey" \
./deploy-swarm.sh
```

#### Option B: Manual Deployment

```bash
# 1. Initialize Docker Swarm
docker swarm init

# 2. Create secrets
echo "SecureRootPass123!" | docker secret create mysql_root_password -
echo "SecureDBPass456!" | docker secret create mysql_db_password -
echo "SecretFlaskKey789!" | docker secret create flask_secret_key -

# 3. Build Flask image
docker build -t flask-app:latest .

# 4. Deploy stack
docker stack deploy -c docker-stack.yml flask-app

# 5. Monitor deployment
watch docker stack services flask-app
```

## Verification & Testing

### Check Service Status

```bash
# List all services
docker stack services flask-app

# Expected output:
# ID            NAME                   MODE        REPLICAS  IMAGE
# xxx           flask-app_db           replicated  1/1       mysql:8.0
# xxx           flask-app_redis        replicated  1/1       redis:7-alpine
# xxx           flask-app_flask-app    replicated  3/3       flask-app:latest
# xxx           flask-app_nginx        replicated  1/1       nginx:alpine
```

### View Service Logs

```bash
# Flask application logs
docker service logs -f flask-app_flask-app

# Nginx logs
docker service logs -f flask-app_nginx

# MySQL logs
docker service logs -f flask-app_db

# Redis logs
docker service logs -f flask-app_redis
```

### Test Application Endpoints

```bash
# 1. Test root endpoint (shows hostname and hit count)
curl http://localhost/

# Example output: "This is flask-app_flask-app.1.abc123 I have been seen 1 times."

# 2. Test round-robin load balancing (hostname should change)
for i in {1..9}; do
    curl -s http://localhost/ | grep "This is"
done

# 3. Add a user
curl http://localhost/add_user
# Output: "Success."

# 4. List all users
curl http://localhost/users
# Output: [{"username": "flaskapp", "email": "flaskapp@hostname"}]

# 5. Test health check
curl http://localhost/health
# Output: "healthy"
```

### Inspect Running Tasks

```bash
# View all tasks in the stack
docker stack ps flask-app

#
```
