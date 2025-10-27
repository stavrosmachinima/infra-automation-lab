#!/bin/bash
# Clean deployment script for Flask Ansible project

echo "=== Stopping existing containers ==="
docker-compose down

echo "=== Starting fresh containers ==="
docker-compose up -d

echo "=== Waiting 45 seconds for containers to initialize and SSH to be ready ==="
sleep 45

echo "=== Clearing old SSH host keys ==="
for ip in 192.168.33.{10,11,12,13,20,21}; do
    ssh-keygen -f "$HOME/.ssh/known_hosts" -R "$ip" 2>/dev/null
done

echo "=== Running Ansible playbook ==="
echo "You will be prompted for the vault password"
ansible-playbook -i inventory.yml main.yml --ask-vault-pass

echo "=== Deployment complete! ==="
echo "Test with: curl http://192.168.33.10/"
echo "Test with: curl http://192.168.33.10/users"
echo ""
echo "To test devops.myapp.com, add to your /etc/hosts:"
echo "192.168.33.10 devops.myapp.com"
