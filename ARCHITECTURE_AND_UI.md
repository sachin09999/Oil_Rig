# Oil Rig Monitoring & Control System — Architecture & UI Guide

This document describes the complete hardware, network, software architecture, and available User Interfaces (UI) for the Oil Rig Monitoring & Control System.

---

## 1. Do We Have a UI?

**Yes, absolutely.** You have **two separate UIs**:

### UI Option A: Built-in Local Web Dashboard (`PLC.py`)
A comprehensive, responsive web dashboard built natively into [PLC.py](file:///home/dts-sachin/wafi/Oil_Rig/PLC.py) using Flask, HTML5, CSS3, and JavaScript with embedded SVG gauges and live polling.

- **How to start:**
  ```bash
  python PLC.py
  ```
- **Access URL:** Open your browser and navigate to `http://localhost:5000` (or `http://<machine-ip>:5000`).
- **Dashboard Pages & Features:**
  - **Overview (`/`):** Unified multi-widget dashboard displaying all gauges, live trends, alarm inbox, and System Health matrix.
  - **Pump Control (`/motor`):** Segmented ON/OFF switch with real-time feedback and state verification.
  - **Wind Monitoring (`/anemometer`):** Wind speed gauge, Beaufort scale indicator, stats, and historical wind speed trends.
  - **Environment (`/temperature`):** Thermometer display (°C), humidity ring (%RH), barometric pressure gauge (hPa), and environment trends.
  - **Pump Diagnostics (`/pump`):** Motor voltage, current (Amps), power (Watts), cumulative running time, and idle time counters.
  - **Alarm Center & Audio Alerts:** Visual notification inbox and audible alarm (`/audio/audio_alert.mp3`) triggered when wind speed exceeds safety limits (e.g., > 2.2 m/s).

### UI Option B: Cloud/Remote IoT Dashboard (`oil_rig.py` + ThingsBoard)
A cloud/server dashboard hosted on **ThingsBoard Community Edition (CE)**.
- Telemetry data is pushed via MQTT broker at `allcad-chennai.selfip.com:1883`.
- Allows remote web monitoring, remote RPC motor switching, customizable telemetry charts, and mobile-friendly layouts.

---

## 2. System Architecture

```
                                  PHYSICAL SENSORS & ACTUATORS
                               +--------------------------------+
                               | - ENV-485 (Temp/Hum/Press/Gas) |
                               | - Anemometer (Wind Speed/Dir)  |
                               | - Motor Voltage & Current Amps |
                               | - TOPSFLO TM30A Diaphragm Pump |
                               +---------------+----------------+
                                               |
                                     (RS-485 / Analogue / I/O)
                                               |
                                               v
                                    DELTA DVP-10SX PLC
                           (Mirrors sensor values to Regs 4096-4107)
                                               |
                                      (RS-232 Serial Port)
                                               |
                                               v
                                     USR-W630 GATEWAY
                              (Serial to TCP Server on port 8899)
                                               |
                        +----------------------+----------------------+
                        | (Modbus TCP)                                | (Modbus TCP)
                        v                                             v
              +-------------------+                         +-------------------+
              |      PLC.py       |                         |    oil_rig.py     |
              | (Local Full UI &  |                         |  (ThingsBoard     |
              | SQLite Database)  |                         |   MQTT Gateway)   |
              +---------+---------+                         +---------+---------+
                        |                                             |
            +-----------+-----------+                         (MQTT / JSON)
            |                       |                                 |
            v                       v                                 v
     +--------------+      +------------------+             +-------------------+
     | Local SQLite |      | Web Browser UI   |             | ThingsBoard Cloud |
     | (plc_data.db)|      | (Port 5000)      |             | Dashboard & RPC   |
     +--------------+      | Gauges & Control |             +-------------------+
                           +------------------+
```

---

## 3. Communication & Data Flow

1. **Sensor Layer:**
   - **ENV-485 Sensor:** Measures Ambient Temperature (°C), Relative Humidity (%RH), Barometric Pressure (hPa), and Gas Resistance (Ω).
   - **Anemometer:** Captures Wind Speed (m/s) and Wind Direction (rotation code).
   - **Power Monitoring:** Shunt current amplifier and voltage divider capture DC motor voltage (V) and current (A).
   - **Actuator:** 12V DC TOPSFLO TM30A diaphragm pump.

2. **PLC Layer (Delta DVP-10SX):**
   - Accumulates sensor readings and updates internal holding registers (addresses `4096` to `4107`).
   - Receives motor switch instructions via register `4107`.

3. **Gateway Layer (USR-W630):**
   - Converts the PLC's RS-232 serial interface into Ethernet/WiFi TCP sockets.
   - Listens on TCP port `8899`.

4. **Software Application Layer:**
   - **`PLC.py` (Primary Local Web App):**
     - Background thread polls registers every 2 seconds via Modbus TCP.
     - Performs conversion scaling (e.g., temperature/humidity divide by 100, pressure combining high/low 16-bit words, current scaling).
     - Logs readings into SQLite (`plc_data.db`): raw 2s readings, hourly aggregates, and daily summaries.
     - Tracks cumulative motor running and idle time in `motor_runtime_state.json`.
     - Built-in Wind Watchdog: detects abnormal conditions (e.g., motor running with no wind or motor off with high wind) and can trigger smart relay power cycles.
     - Serves the HTML5 UI and REST endpoints on `0.0.0.0:5000`.
   - **`oil_rig.py` (Secondary MQTT Bridge):**
     - Alternative lightweight script that reads PLC Modbus registers and publishes JSON telemetry payloads directly to ThingsBoard MQTT broker.

---

## 4. Modbus Register Mapping

| Register Index | Address | Parameter | Unit | Scaling / Type |
|---|---|---|---|---|
| 0 | 4096 | Temperature | °C | `raw * 0.01` |
| 1 | 4097 | Relative Humidity | %RH | `raw * 0.01` |
| 2 & 3 | 4098-4099 | Pressure | hPa | 32-bit: `((High << 16) \| Low) * 0.01` |
| 4 & 5 | 4100-4101 | Gas Resistance | Ω | 32-bit: `((High << 16) \| Low)` |
| 6 | 4102 | Wind Speed | m/s | `raw * 0.1` |
| 7 | 4103 | Wind Direction | - | Code: `2 = Right (CW)`, `3 = Left (CCW)` |
| 8 | 4104 | Motor Voltage | V | `raw * 1.0` |
| 9 | 4105 | Motor Current | A | `raw * 0.08` |
| 10 | 4106 | Motor Power (PLC raw) | W | `raw * 1.0` (Calculated `V * A` also used) |
| 11 | 4107 | Motor Control / State | - | `0 = OFF`, `1 = ON` (Read / Write) |

---

## 5. Quick Start Instructions

### Running the Local Web UI
```bash
# 1. Activate python environment
source venv/bin/activate   # or use system python

# 2. Run the web dashboard
python PLC.py
```
Open your browser at **`http://localhost:5000`** to access the live dashboard and motor controls.

### Running the ThingsBoard Cloud Bridge
```bash
python oil_rig.py
```
View telemetry and RPC controls on your ThingsBoard instance.

