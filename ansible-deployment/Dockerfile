# Multi-stage build for Flask application
FROM python:3.11-slim as builder

WORKDIR /build

# Install build dependencies
RUN apt-get update && apt-get install -y \
    gcc \
    g++ \
    default-libmysqlclient-dev \
    pkg-config \
    && rm -rf /var/lib/apt/lists/*

# Copy requirements and install Python dependencies
COPY requirements.txt .
RUN pip install --user --no-cache-dir -r requirements.txt

# Final stage
FROM python:3.11-slim

# Install runtime dependencies only
RUN apt-get update && apt-get install -y \
    default-mysql-client \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Create non-privileged user
RUN useradd -m -u 1000 -s /bin/bash flaskapp

# Set working directory
WORKDIR /opt/flask

# Copy Python packages from builder
COPY --from=builder /root/.local /home/flaskapp/.local

# Copy entrypoint script
COPY docker-entrypoint.sh /usr/local/bin/
RUN chmod +x /usr/local/bin/docker-entrypoint.sh

# Copy application files
COPY --chown=flaskapp:flaskapp roles/flask_app/files/ .

# Create log directory
RUN mkdir -p /opt/flask/log && chown -R flaskapp:flaskapp /opt/flask

# Switch to non-privileged user
USER flaskapp

# Add Python packages to PATH
ENV PATH=/home/flaskapp/.local/bin:$PATH
ENV PYTHONUNBUFFERED=1

# Health check
HEALTHCHECK --interval=30s --timeout=10s --start-period=40s --retries=3 \
    CMD curl -f http://localhost:5000/ || exit 1

# Expose Flask port
EXPOSE 5000

# Use entrypoint to read secrets and set env vars
ENTRYPOINT ["/usr/local/bin/docker-entrypoint.sh"]

# Run application
CMD ["python3", "app.py"]