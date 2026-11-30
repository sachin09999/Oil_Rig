<script lang="ts">
  import { onMount } from 'svelte';
  import {
    Activity,
    Wind,
    Thermometer,
    Droplets,
    Gauge,
    Zap,
    Power,
    ShieldAlert,
    Clock,
    RefreshCw,
    Server,
    Radio
  } from '@lucide/svelte';

  // State
  let data = $state<any>(null);
  let loading = $state(true);
  let motorSwitching = $state(false);
  let activeTab = $state('overview');
  let alerts = $state<any[]>([]);
  let lastUpdated = $state<string>('');

  async function fetchTelemetry() {
    try {
      const res = await fetch('/api/all');
      if (res.ok) {
        data = await res.json();
        lastUpdated = new Date().toLocaleTimeString();
        loading = false;
      }
    } catch (err) {
      console.error('Error fetching telemetry:', err);
    }
  }

  async function fetchAlerts() {
    try {
      const res = await fetch('/api/alerts');
      if (res.ok) {
        const json = await res.json();
        alerts = json.alerts || [];
      }
    } catch (err) {
      console.error('Error fetching alerts:', err);
    }
  }

  async function toggleMotor(targetState: boolean) {
    if (motorSwitching) return;
    motorSwitching = true;
    try {
      const endpoint = targetState ? '/api/motor/on' : '/api/motor/off';
      const res = await fetch(endpoint, { method: 'POST' });
      if (res.ok) {
        await fetchTelemetry();
      }
    } catch (err) {
      console.error('Error toggling motor:', err);
    } finally {
      motorSwitching = false;
    }
  }

  function formatRuntime(totalMin: number = 0) {
    const totalSec = Math.floor(totalMin * 60);
    const hrs = Math.floor(totalSec / 3600);
    const mins = Math.floor((totalSec % 3600) / 60);
    const secs = Math.floor(totalSec % 60);
    return `${hrs}h ${mins}m ${secs}s`;
  }

  onMount(() => {
    fetchTelemetry();
    fetchAlerts();
    const interval = setInterval(() => {
      fetchTelemetry();
      fetchAlerts();
    }, 2000);
    return () => clearInterval(interval);
  });
</script>

<div class="min-h-screen bg-slate-950 text-slate-100 flex flex-col selection:bg-cyan-500 selection:text-white">
  <!-- Top Navigation Bar -->
  <header class="border-b border-slate-800/80 bg-slate-900/60 backdrop-blur-md sticky top-0 z-50">
    <div class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 h-16 flex items-center justify-between">
      <div class="flex items-center space-x-3">
        <div class="w-10 h-10 rounded-xl bg-gradient-to-tr from-cyan-600 to-blue-500 flex items-center justify-center shadow-lg shadow-cyan-500/20">
          <Activity class="w-5 h-5 text-white" />
        </div>
        <div>
          <div class="flex items-center space-x-2">
            <span class="font-bold text-lg tracking-tight bg-gradient-to-r from-white via-slate-200 to-slate-400 bg-clip-text text-transparent">
              OIL RIG SCADA
            </span>
            <span class="inline-flex items-center px-2 py-0.5 rounded text-xs font-semibold bg-cyan-950 text-cyan-400 border border-cyan-800/50">
              PLC DVP-10SX
            </span>
          </div>
          <p class="text-xs text-slate-400 flex items-center space-x-1.5">
            <span class="w-2 h-2 rounded-full {data?.plc_connected ? 'bg-emerald-400 animate-pulse' : 'bg-rose-500'}"></span>
            <span>{data?.plc_connected ? 'Online (Modbus TCP)' : 'Disconnected'}</span>
            <span class="text-slate-600">•</span>
            <span>USR-W630 :8899</span>
          </p>
        </div>
      </div>

      <!-- Navigation Tabs -->
      <nav class="hidden md:flex space-x-1 bg-slate-950/60 p-1 rounded-xl border border-slate-800/80">
        {#each [
          { id: 'overview', label: 'Overview' },
          { id: 'pump', label: 'Pump & Motor' },
          { id: 'environment', label: 'Atmosphere' },
          { id: 'alerts', label: `Alerts (${alerts.length})` }
        ] as tab}
          <button
            onclick={() => activeTab = tab.id}
            class="px-3.5 py-1.5 rounded-lg text-sm font-medium transition-all duration-150 {
              activeTab === tab.id
                ? 'bg-gradient-to-b from-slate-800 to-slate-850 text-white shadow-sm border border-slate-700/60'
                : 'text-slate-400 hover:text-slate-200 hover:bg-slate-900/50'
            }"
          >
            {tab.label}
          </button>
        {/each}
      </nav>

      <!-- Right Status Controls -->
      <div class="flex items-center space-x-3">
        <div class="hidden sm:block text-right">
          <div class="text-xs font-mono text-slate-400">SYNC INTERVAL: 2.0s</div>
          <div class="text-[11px] text-slate-500 font-mono">{lastUpdated || 'Connecting...'}</div>
        </div>
        <button
          onclick={() => { fetchTelemetry(); fetchAlerts(); }}
          class="p-2 rounded-lg bg-slate-900 border border-slate-800 text-slate-400 hover:text-white hover:border-slate-700 transition"
          title="Refresh Data"
        >
          <RefreshCw class="w-4 h-4 {loading ? 'animate-spin' : ''}" />
        </button>
      </div>
    </div>
  </header>

  <!-- Main Body Content -->
  <main class="flex-1 max-w-7xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-8 space-y-6">
    {#if loading && !data}
      <div class="h-96 flex flex-col items-center justify-center space-y-3">
        <div class="w-10 h-10 border-2 border-cyan-500 border-t-transparent rounded-full animate-spin"></div>
        <p class="text-sm text-slate-400 font-mono">Connecting to SCADA Gateway...</p>
      </div>
    {:else}
      <!-- HERO MOTOR CONTROL CARD -->
      <div class="relative overflow-hidden rounded-2xl bg-gradient-to-b from-slate-900 to-slate-900/80 border border-slate-800/80 p-6 shadow-xl">
        <div class="absolute -right-16 -top-16 w-64 h-64 bg-cyan-500/10 rounded-full blur-3xl pointer-events-none"></div>
        <div class="flex flex-col md:flex-row md:items-center justify-between gap-6 relative z-10">
          <div class="space-y-1">
            <div class="flex items-center space-x-2">
              <span class="w-2.5 h-2.5 rounded-full {data?.motor_running ? 'bg-emerald-400 animate-ping' : 'bg-slate-600'}"></span>
              <h2 class="text-xl font-bold tracking-tight text-white">TOPSFLO TM30A Diaphragm Pump</h2>
            </div>
            <p class="text-sm text-slate-400">
              12V Rig Primary Motor • Modbus Register <code class="font-mono text-cyan-400">4107</code>
            </p>
          </div>

          <!-- Segmented Toggle Switch -->
          <div class="flex items-center space-x-3 bg-slate-950 p-1.5 rounded-xl border border-slate-800 shadow-inner">
            <button
              onclick={() => toggleMotor(false)}
              disabled={motorSwitching || !data?.motor_running}
              class="flex items-center space-x-2 px-5 py-2.5 rounded-lg text-sm font-semibold transition-all duration-200 {
                !data?.motor_running
                  ? 'bg-rose-500/20 text-rose-300 border border-rose-500/30 shadow-sm'
                  : 'text-slate-400 hover:text-slate-200 hover:bg-slate-900'
              }"
            >
              <Power class="w-4 h-4 text-rose-400" />
              <span>STOP MOTOR</span>
            </button>
            <button
              onclick={() => toggleMotor(true)}
              disabled={motorSwitching || data?.motor_running}
              class="flex items-center space-x-2 px-5 py-2.5 rounded-lg text-sm font-semibold transition-all duration-200 {
                data?.motor_running
                  ? 'bg-emerald-500/20 text-emerald-300 border border-emerald-500/30 shadow-sm ring-2 ring-emerald-500/10'
                  : 'text-slate-400 hover:text-slate-200 hover:bg-slate-900'
              }"
            >
              <Power class="w-4 h-4 text-emerald-400" />
              <span>START MOTOR</span>
            </button>
          </div>
        </div>

        <!-- Quick Motor Stats Row -->
        <div class="mt-6 pt-6 border-t border-slate-800/80 grid grid-cols-2 sm:grid-cols-4 gap-4">
          <div class="bg-slate-950/60 rounded-xl p-3 border border-slate-800/50">
            <span class="text-xs text-slate-400">Voltage</span>
            <div class="text-lg font-bold font-mono text-amber-300">
              {data?.motor_voltage?.toFixed?.(1) ?? '0.0'} <span class="text-xs text-slate-500 font-sans">V</span>
            </div>
          </div>
          <div class="bg-slate-950/60 rounded-xl p-3 border border-slate-800/50">
            <span class="text-xs text-slate-400">Current</span>
            <div class="text-lg font-bold font-mono text-cyan-300">
              {data?.motor_current?.toFixed?.(2) ?? '0.00'} <span class="text-xs text-slate-500 font-sans">A</span>
            </div>
          </div>
          <div class="bg-slate-950/60 rounded-xl p-3 border border-slate-800/50">
            <span class="text-xs text-slate-400">Active Power</span>
            <div class="text-lg font-bold font-mono text-emerald-300">
              {data?.motor_power?.toFixed?.(2) ?? '0.00'} <span class="text-xs text-slate-500 font-sans">W</span>
            </div>
          </div>
          <div class="bg-slate-950/60 rounded-xl p-3 border border-slate-800/50">
            <span class="text-xs text-slate-400">Run Time</span>
            <div class="text-sm font-mono text-slate-200 mt-1">
              {formatRuntime(data?.motor_total_running_min)}
            </div>
          </div>
        </div>
      </div>

      <!-- MAIN METRICS GRID -->
      <div class="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-5">
        <!-- CARD: WIND SPEED -->
        <div class="rounded-2xl bg-slate-900 border border-slate-800 p-5 flex flex-col justify-between hover:border-slate-700/80 transition-all shadow-md group">
          <div class="flex items-center justify-between">
            <span class="text-xs font-semibold uppercase tracking-wider text-slate-400 flex items-center space-x-2">
              <Wind class="w-4 h-4 text-cyan-400" />
              <span>Wind Speed</span>
            </span>
            <span class="px-2 py-0.5 rounded text-[10px] font-mono bg-cyan-950/80 text-cyan-400 border border-cyan-800/50">
              ANEMOMETER
            </span>
          </div>
          <div class="my-6">
            <div class="text-4xl font-extrabold font-mono tracking-tight text-white group-hover:text-cyan-400 transition-colors">
              {data?.wind_speed?.toFixed?.(1) ?? '0.0'}
              <span class="text-sm font-sans font-normal text-slate-400">m/s</span>
            </div>
            <div class="text-xs text-slate-400 mt-1 flex items-center space-x-1">
              <span>Limit: 2.2 m/s</span>
              <span>•</span>
              <span class="{data?.wind_speed >= 2.2 ? 'text-rose-400 font-semibold' : 'text-emerald-400'}">
                {data?.wind_speed >= 2.2 ? 'HIGH WIND ALERT' : 'Normal'}
              </span>
            </div>
          </div>
          <div class="w-full bg-slate-800 h-1.5 rounded-full overflow-hidden">
            <div
              class="h-full bg-cyan-500 transition-all duration-300"
              style="width: {Math.min(100, ((data?.wind_speed || 0) / 10) * 100)}%"
            ></div>
          </div>
        </div>

        <!-- CARD: AMBIENT TEMP -->
        <div class="rounded-2xl bg-slate-900 border border-slate-800 p-5 flex flex-col justify-between hover:border-slate-700/80 transition-all shadow-md group">
          <div class="flex items-center justify-between">
            <span class="text-xs font-semibold uppercase tracking-wider text-slate-400 flex items-center space-x-2">
              <Thermometer class="w-4 h-4 text-amber-400" />
              <span>Temperature</span>
            </span>
            <span class="px-2 py-0.5 rounded text-[10px] font-mono bg-amber-950/80 text-amber-400 border border-amber-800/50">
              ENV-485
            </span>
          </div>
          <div class="my-6">
            <div class="text-4xl font-extrabold font-mono tracking-tight text-white group-hover:text-amber-400 transition-colors">
              {data?.temperature?.toFixed?.(1) ?? '--'}
              <span class="text-sm font-sans font-normal text-slate-400">°C</span>
            </div>
            <div class="text-xs text-slate-400 mt-1">
              Atmospheric Rig Surface Temp
            </div>
          </div>
          <div class="w-full bg-slate-800 h-1.5 rounded-full overflow-hidden">
            <div
              class="h-full bg-amber-500 transition-all duration-300"
              style="width: {Math.min(100, Math.max(0, ((data?.temperature || 0) / 60) * 100))}%"
            ></div>
          </div>
        </div>

        <!-- CARD: HUMIDITY -->
        <div class="rounded-2xl bg-slate-900 border border-slate-800 p-5 flex flex-col justify-between hover:border-slate-700/80 transition-all shadow-md group">
          <div class="flex items-center justify-between">
            <span class="text-xs font-semibold uppercase tracking-wider text-slate-400 flex items-center space-x-2">
              <Droplets class="w-4 h-4 text-blue-400" />
              <span>Humidity</span>
            </span>
            <span class="px-2 py-0.5 rounded text-[10px] font-mono bg-blue-950/80 text-blue-400 border border-blue-800/50">
              ENV-485
            </span>
          </div>
          <div class="my-6">
            <div class="text-4xl font-extrabold font-mono tracking-tight text-white group-hover:text-blue-400 transition-colors">
              {data?.humidity?.toFixed?.(1) ?? '--'}
              <span class="text-sm font-sans font-normal text-slate-400">%RH</span>
            </div>
            <div class="text-xs text-slate-400 mt-1">
              Relative Relative Vapor Ratio
            </div>
          </div>
          <div class="w-full bg-slate-800 h-1.5 rounded-full overflow-hidden">
            <div
              class="h-full bg-blue-500 transition-all duration-300"
              style="width: {Math.min(100, (data?.humidity || 0))}%"
            ></div>
          </div>
        </div>

        <!-- CARD: BAROMETRIC PRESSURE -->
        <div class="rounded-2xl bg-slate-900 border border-slate-800 p-5 flex flex-col justify-between hover:border-slate-700/80 transition-all shadow-md group">
          <div class="flex items-center justify-between">
            <span class="text-xs font-semibold uppercase tracking-wider text-slate-400 flex items-center space-x-2">
              <Gauge class="w-4 h-4 text-purple-400" />
              <span>Pressure</span>
            </span>
            <span class="px-2 py-0.5 rounded text-[10px] font-mono bg-purple-950/80 text-purple-400 border border-purple-800/50">
              ENV-485
            </span>
          </div>
          <div class="my-6">
            <div class="text-4xl font-extrabold font-mono tracking-tight text-white group-hover:text-purple-400 transition-colors">
              {data?.pressure?.toFixed?.(1) ?? '--'}
              <span class="text-sm font-sans font-normal text-slate-400">hPa</span>
            </div>
            <div class="text-xs text-slate-400 mt-1">
              Barometric Atmospheric Level
            </div>
          </div>
          <div class="w-full bg-slate-800 h-1.5 rounded-full overflow-hidden">
            <div
              class="h-full bg-purple-500 transition-all duration-300"
              style="width: {Math.min(100, Math.max(0, (((data?.pressure || 900) - 900) / 300) * 100))}%"
            ></div>
          </div>
        </div>
      </div>

      <!-- SYSTEM HEALTH & DIAGNOSTICS MATRIX -->
      <div class="rounded-2xl bg-slate-900/60 border border-slate-800 p-6">
        <h3 class="text-sm font-semibold uppercase tracking-wider text-slate-400 mb-4 flex items-center space-x-2">
          <Server class="w-4 h-4 text-cyan-400" />
          <span>System Diagnostics & Communication Bus</span>
        </h3>
        <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
          <div class="bg-slate-950/80 p-4 rounded-xl border border-slate-800/60">
            <div class="text-xs text-slate-400">Modbus Gateway (USR-W630)</div>
            <div class="text-sm font-mono text-emerald-400 font-semibold mt-1">10.10.12.76:8899</div>
            <div class="text-[11px] text-slate-500 mt-0.5">TCP Server • Slave ID 1</div>
          </div>

          <div class="bg-slate-950/80 p-4 rounded-xl border border-slate-800/60">
            <div class="text-xs text-slate-400">Watchdog Relay Service</div>
            <div class="text-sm font-mono text-cyan-400 font-semibold mt-1">ARMED & ACTIVE</div>
            <div class="text-[11px] text-slate-500 mt-0.5">Stall & Wind Protection</div>
          </div>

          <div class="bg-slate-950/80 p-4 rounded-xl border border-slate-800/60">
            <div class="text-xs text-slate-400">SQLite Timeseries Log</div>
            <div class="text-sm font-mono text-slate-200 font-semibold mt-1">plc_data.db</div>
            <div class="text-[11px] text-slate-500 mt-0.5">2s Readings + Daily Rollup</div>
          </div>

          <div class="bg-slate-950/80 p-4 rounded-xl border border-slate-800/60">
            <div class="text-xs text-slate-400">Cumulative Idle Time</div>
            <div class="text-sm font-mono text-slate-200 font-semibold mt-1">
              {formatRuntime(data?.motor_total_idle_min)}
            </div>
            <div class="text-[11px] text-slate-500 mt-0.5">Survives system reboots</div>
          </div>
        </div>
      </div>
    {/if}
  </main>
</div>

