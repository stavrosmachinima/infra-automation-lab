#!/bin/bash
# Clean deployment script for Flask Ansible project

echo "=== Stopping existing containers ==="
docker compose down

echo "=== Starting fresh containers ==="
docker compose up -d

echo "=== Waiting for containers to complete initialization ==="
echo "This takes approximately 2-3 minutes for SSH to be ready..."

# Wait for all containers to finish their startup scripts
for i in {1..60}; do
    echo -n "."
    sleep 3
    # Check if SSH is ready on all hosts
    all_ready=true
    for ip in 192.168.33.{10,11,12,13,20,21}; do
        timeout 2 ssh -o StrictHostKeyChecking=no -o ConnectTimeout=1 -o BatchMode=yes vagrant@$ip 'exit' 2>/dev/null || all_ready=false
    done
    if [ "$all_ready" = true ]; then
        echo ""
        echo "All containers are ready!"
        break
    fi
done
echo ""

if [ "$all_ready" != true ]; then
    echo "WARNING: Some containers may not be ready yet. Continuing anyway..."
fi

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
