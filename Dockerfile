FROM python:3.11-slim

ENV PYTHONUNBUFFERED=1 \
    PYTHONDONTWRITEBYTECODE=1

WORKDIR /app

# Install system dependencies if required
RUN apt-get update && apt-get install -y --no-install-recommends \
    curl \
    && rm -rf /var/lib/apt/lists/*

# Install python dependencies
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt

# Copy application source code and assets
COPY PLC.py oil_rig.py wind_speed.py hud_dashboard.html hud_widget.html widget_studio.html pump.png energy.png ./
COPY audio/ ./audio/
COPY test_html/ ./test_html/

# Expose web dashboard port
EXPOSE 5000

# Default command: launch the Flask Web Dashboard & Modbus poller
CMD ["python", "PLC.py"]

