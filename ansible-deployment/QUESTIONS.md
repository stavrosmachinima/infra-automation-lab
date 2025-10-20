# Assignment Questions - Answers

## Question 1: Production API Malfunction Response

If I get notified that our production API is unreachable, my first goal is to confirm whether it's a real issue or just a false alarm.

## Step 1: Verify the problem

I'd check our monitoring dashboards (Grafana, CloudWatch, or whatever we use) to confirm that the service health checks are failing. Then I'd manually hit the health endpoint (`curl -v https://api.example.com/health`) to see the actual response.

## Step 2: Check the infrastructure

If it's really down, I'd inspect the key components:

- Is the load balancer (like Nginx) running?
- Are the application services (Flask app, containers, etc.) healthy?
- Can the API still connect to the database?

## Step 3: Review recent changes

Production systems rarely break "out of nowhere." So I'd look for any recent deployments, config updates, or infrastructure changes that might have caused instability.

## Step 4: Inspect logs

Next, I'd go through the application, load balancer, and system logs to find errors, exceptions, or crash traces that might explain what's going on.

## Diagnosis (within 15 minutes)

Once I've confirmed the symptoms, I'd try to pinpoint the root cause. Common suspects include:

- Network or DNS issues
- Application crashes (out-of-memory, unhandled exceptions)
- Database or cache connection failures
- Resource exhaustion (high CPU/memory/disk usage)
- Third-party dependency failures

**Typical clues:**

- **502 Bad Gateway**: app not responding → restart the service
- **Timeouts**: network or database issue → check connections/firewall
- **High latency**: resource bottleneck → scale up or tune performance
- **404s**: bad deployment → rollback

## Resolution

Once the cause is clear, I'd apply the quickest safe fix — restart a failed service, roll back a faulty deployment, scale resources, or switch to maintenance mode if needed. Then I'd test the API repeatedly and watch the metrics until it's stable again.

## After the system recovers

I'd document the full timeline and perform a proper root cause analysis. That includes identifying what went wrong, what was just a symptom, and how to prevent it from happening again. Follow-up actions might include adding new alerts, implementing circuit breakers, or updating runbooks so the next incident gets resolved faster.

## Communication

Throughout the process, I'd keep stakeholders updated every 15–30 minutes — what's happening, what's being done, and what the ETA looks like. Once resolved, I'd share a summary and any preventive measures we're implementing.

## Question 2: Library Version Mismatch Between Environments

## Root Causes

- Dependencies were not consistently managed or pinned.
- No lock file (or the lock file wasn't used).
- Different install methods or environment setups between dev and prod.

## Recommended Approach (Simple, Practical, and Actually Usable)

### 1) Lock Your Dependencies — This Is the Most Important Step

Record exact versions in a lock file and use it everywhere. For Python, generate a `requirements.txt` (or use `pip-tools`/Poetry/Poetry lock) and install from it in every environment. Example:

```bash
pip freeze > requirements.txt   # one-time example — keep this file committed
pip install -r requirements.txt
```

For Node.js use the lockfile (`package-lock.json` or `yarn.lock`) and install with `npm ci` (or `yarn --frozen-lockfile`) so installs are deterministic.

### 2) Use the Same Runtime & OS Surface Area (Containerize)

Build and run a container image for both development and production. That makes the OS, system libs, and Python/Node runtime identical. A tiny Dockerfile example:

```dockerfile
FROM python:3.11-slim
COPY requirements.txt .
RUN pip install -r requirements.txt
COPY . /app
WORKDIR /app
CMD ["python","app.py"]
```

You don't need to write one immediately for every service, but prioritize critical services.

### 3) CI/CD Should Reproduce the Deployment Path

Have your CI install dependencies exactly the same way production does, run tests, and fail the build on dependency issues. Make the pipeline use the same lockfile and runtime version that production uses.

### 4) Enforce Environment Parity (Dev → Staging → Prod)

Run a staging environment that mirrors production (same images, same config). If it passes in staging, the chance of surprises in prod drops dramatically.

### 5) Automate Environment Setup with IaC or Config Management

Use Terraform/Ansible/your IaC of choice so host-level differences don't creep in (system packages, Python location, environment variables). Keep those configs versioned.

### 6) Add Lightweight Runtime Checks & Scans

- Run `pip check` / `npm audit` in CI to detect mismatches or conflicts.
- Use a dependency-scanning tool (e.g., `pip-audit`, `safety`, or your platform scanner) so vulnerabilities and unexpected transitive upgrades surface early.

## Quick, Minimal Checklist to Include in PRs and Deployments

1. Commit and update lockfile (`requirements.txt` / `poetry.lock` / `package-lock.json`) when dependencies change.
2. Ensure CI uses the lockfile and the same runtime (Python/Node version).
3. Build/push Docker image in CI and deploy that image through staging to production.
4. Run automated tests and dependency checks in CI.
5. Document required versions in the repo README.

Do that, and you'll stop shipping "works-on-my-machine" surprises to production.
