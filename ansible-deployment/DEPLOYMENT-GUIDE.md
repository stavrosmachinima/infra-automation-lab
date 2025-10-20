# Flask Application Deployment - Assignment 1

## Quick Start

### Prerequisites

- Docker & Docker Compose installed
- Ansible 2.9+ installed
- Python 3.8+

### Deployment Steps

```bash
# 1. Start infrastructure containers
docker-compose up -d

# 2. Wait for containers to be ready (30 seconds)
sleep 30

# 3. Test SSH connectivity
ansible all -m ping

# 4. Deploy application
ansible-playbook main.yml --ask-vault-pass
# Password: SecureVaultPass123!

# 5. Access application
curl http://192.168.33.10/
curl http://devops.myapp.com/  # Add to /etc/hosts first
```

### Add devops.myapp.com to /etc/hosts

```bash
echo "192.168.33.10 devops.myapp.com" | sudo tee -a /etc/hosts
```

### Verification

```bash
# Test endpoints
curl http://192.168.33.10/
curl http://192.168.33.10/add_user
curl http://192.168.33.10/users

# Test load balancing (hostnames should rotate)
for i in {1..6}; do curl -s http://192.168.33.10/ | grep "This is"; done
```

### Troubleshooting

**Containers not starting:**

```bash
docker-compose logs
docker-compose restart
```

**Ansible can't connect:**

```bash
# Check containers are running
docker ps

# Test SSH manually
ssh vagrant@192.168.33.10  # password: vagrant
```

**Application not accessible:**

```bash
# Check Flask logs on web servers
ansible webservers -m shell -a "tail -20 /opt/flask/log/application.log"

# Check Nginx on load balancer
ansible loadbalancer -m shell -a "nginx -t && pgrep nginx"
```

## Architecture

See ARCHITECTURE.md for detailed topology diagram.

## Docker Swarm Deployment (Assignment 2)

See README.md for Docker Swarm deployment instructions.
