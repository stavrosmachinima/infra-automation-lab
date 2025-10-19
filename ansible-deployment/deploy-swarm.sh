#!/bin/bash
set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${GREEN}=== Docker Swarm Flask Deployment ===${NC}\n"

# Check if Docker is running
if ! docker info > /dev/null 2>&1; then
    echo -e "${RED}Error: Docker is not running${NC}"
    exit 1
fi

# Initialize Docker Swarm if not already initialized
if ! docker info 2>/dev/null | grep -q "Swarm: active"; then
    echo -e "${YELLOW}Initializing Docker Swarm...${NC}"
    docker swarm init
    echo -e "${GREEN}✓ Docker Swarm initialized${NC}\n"
else
    echo -e "${GREEN}✓ Docker Swarm already active${NC}\n"
fi

# Set default passwords (use environment variables if provided)
MYSQL_ROOT_PASSWORD="${MYSQL_ROOT_PASSWORD:-SecureRootPass123!}"
MYSQL_DB_PASSWORD="${MYSQL_DB_PASSWORD:-SecureDBPass456!}"
FLASK_SECRET_KEY="${FLASK_SECRET_KEY:-SecretFlaskKey789!}"

# Create or update secrets
echo -e "${YELLOW}Creating Docker secrets...${NC}"

# Remove existing secrets if they exist
docker secret rm mysql_root_password 2>/dev/null || true
docker secret rm mysql_db_password 2>/dev/null || true
docker secret rm flask_secret_key 2>/dev/null || true

# Create new secrets
echo "$MYSQL_ROOT_PASSWORD" | docker secret create mysql_root_password -
echo "$MYSQL_DB_PASSWORD" | docker secret create mysql_db_password -
echo "$FLASK_SECRET_KEY" | docker secret create flask_secret_key -

echo -e "${GREEN}✓ Secrets created${NC}\n"

# Build Flask application image
echo -e "${YELLOW}Building Flask application image...${NC}"
docker build -t flask-app:latest .
echo -e "${GREEN}✓ Image built successfully${NC}\n"

# Remove existing stack if it exists
if docker stack ls | grep -q flask-app; then
    echo -e "${YELLOW}Removing existing stack...${NC}"
    docker stack rm flask-app
    echo "Waiting for stack to be removed..."
    sleep 10
    echo -e "${GREEN}✓ Stack removed${NC}\n"
fi

# Deploy the stack
echo -e "${YELLOW}Deploying stack to Docker Swarm...${NC}"
docker stack deploy -c docker-stack.yml flask-app
echo -e "${GREEN}✓ Stack deployed${NC}\n"

# Wait for services to be ready
echo -e "${YELLOW}Waiting for services to be ready...${NC}"
sleep 5

# Monitor deployment
echo -e "\n${GREEN}=== Deployment Status ===${NC}"
docker stack services flask-app

echo -e "\n${YELLOW}Waiting for all replicas to be ready (this may take 30-60 seconds)...${NC}"
for i in {1..12}; do
    sleep 5
    READY=$(docker stack services flask-app --format "{{.Replicas}}" | grep -o '[0-9]*/[0-9]*' | awk -F'/' '{if ($1 == $2) print "ready"}' | wc -l)
    TOTAL=$(docker stack services flask-app | tail -n +2 | wc -l)
    echo -n "."
    if [ "$READY" -eq "$TOTAL" ]; then
        echo ""
        break
    fi
done

echo -e "\n${GREEN}=== Final Service Status ===${NC}"
docker stack services flask-app

echo -e "\n${GREEN}=== Testing Application ===${NC}"
sleep 10

# Test the application
echo -e "\n${YELLOW}Testing root endpoint...${NC}"
if curl -s http://localhost/ | grep -q "I have been seen"; then
    echo -e "${GREEN}✓ Root endpoint working${NC}"
    curl -s http://localhost/
else
    echo -e "${RED}✗ Root endpoint failed${NC}"
fi

echo -e "\n${YELLOW}Testing /add_user endpoint...${NC}"
if curl -s http://localhost/add_user | grep -q "Success"; then
    echo -e "${GREEN}✓ Add user working${NC}"
else
    echo -e "${YELLOW}Note: User may already exist${NC}"
fi

echo -e "\n${YELLOW}Testing /users endpoint...${NC}"
curl -s http://localhost/users
echo ""

echo -e "\n${GREEN}=== Deployment Complete! ===${NC}"
echo -e "Application is available at: ${GREEN}http://localhost/${NC}"
echo -e "\nUseful commands:"
echo -e "  ${YELLOW}docker stack services flask-app${NC}       - View service status"
echo -e "  ${YELLOW}docker stack ps flask-app${NC}             - View running tasks"
echo -e "  ${YELLOW}docker service logs -f flask-app_flask-app${NC}  - View Flask logs"
echo -e "  ${YELLOW}docker stack rm flask-app${NC}             - Remove the stack"
echo -e "  ${YELLOW}docker service scale flask-app_flask-app=5${NC}  - Scale Flask to 5 replicas"
