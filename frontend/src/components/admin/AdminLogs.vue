<script setup>
import { computed, onMounted, onUnmounted, ref } from 'vue'
import { API_BASE_URL } from '../../config'
import { adminRequestHeaders } from '../../composables/apiAuth'
import { formatTimestamp } from '../../utils/adminFormatting'

const snapshot = ref(null)
const loading = ref(false)
const error = ref('')
const lineLimit = ref(500)
const search = ref('')
const autoRefresh = ref(false)
const visibleLines = computed(() => {
  const lines = snapshot.value?.lines || []
  const query = search.value.trim().toLowerCase()
  return query ? lines.filter((line) => line.toLowerCase().includes(query)) : lines
})
let timer
let controller

async function refresh() {
  if (loading.value) return
  loading.value = true
  error.value = ''
  controller = new AbortController()
  try {
    const response = await fetch(`${API_BASE_URL}/api/admin/logs?lines=${lineLimit.value}`, {
      headers: adminRequestHeaders({ Accept: 'application/json' }),
      cache: 'no-store',
      signal: controller.signal,
    })
    const payload = await response.json()
    if (!response.ok) throw new Error(payload.message || 'Unable to load application logs.')
    snapshot.value = payload.data
  } catch (requestError) {
    if (requestError.name !== 'AbortError') error.value = requestError.message
  } finally {
    loading.value = false
  }
}

onMounted(() => {
  refresh()
  timer = setInterval(() => {
    if (autoRefresh.value && !document.hidden) refresh()
  }, 10000)
})
onUnmounted(() => {
  clearInterval(timer)
  controller?.abort()
})
</script>

<template>
  <section id="admin-panel-logs" class="admin-logs" role="tabpanel" aria-labelledby="admin-tab-logs" :aria-busy="loading">
    <header>
      <div>
        <p class="eyebrow">Application diagnostics</p>
        <h2>Latest logs</h2>
        <p>Recent Rails requests and background-job activity, oldest to newest.</p>
      </div>
      <button type="button" :disabled="loading" @click="refresh">{{ loading ? 'Refreshing…' : 'Refresh logs' }}</button>
    </header>
    <div class="admin-logs__controls">
      <label>Recent lines
        <select v-model="lineLimit" :disabled="loading" @change="refresh">
          <option :value="200">200</option>
          <option :value="500">500</option>
          <option :value="1000">1,000</option>
          <option :value="2000">2,000</option>
        </select>
      </label>
      <label class="admin-logs__search">Search loaded lines
        <input v-model="search" type="search" placeholder="Error, request ID, task name…" />
      </label>
      <label class="admin-logs__auto"><input v-model="autoRefresh" type="checkbox" /> Auto-refresh every 10 seconds</label>
    </div>
    <p v-if="error" role="alert" class="admin-logs__error">{{ error }} Previously loaded logs may be out of date.</p>
    <p v-if="snapshot" class="admin-logs__status" role="status">
      {{ snapshot.environment }} · Updated {{ formatTimestamp(snapshot.fetched_at) }} · {{ visibleLines.length }} lines shown
      <span v-if="snapshot.truncated"> · Latest portion only (up to 512 KB)</span>
    </p>
    <p v-if="snapshot && !snapshot.available">No application log file is available yet. Logs will appear after the application writes its first entries.</p>
    <p v-else-if="snapshot && !visibleLines.length">{{ search ? 'No loaded lines match your search.' : 'No log entries yet.' }}</p>
    <pre v-else-if="snapshot" class="admin-logs__output" tabindex="0" aria-label="Recent application logs">{{ visibleLines.join('\n') }}</pre>
    <p class="admin-logs__note">Logs are available to administrators only. Production history rotates automatically and resets when the backend container is replaced. Proxy, database, and relay logs remain in their hosting tools.</p>
  </section>
</template>

<style scoped>
.admin-logs { min-width: 0; margin-top: 1rem; padding: 1.5rem; border: 1px solid #d8dce0; border-radius: 22px; background: #fffcf5; }
header { display: flex; justify-content: space-between; align-items: center; gap: 1rem; flex-wrap: wrap; }
h2 { color: #10263d; font-size: 1.8rem; }
header p, .admin-logs__note, .admin-logs__status { color: #53616b; }
button { padding: .7rem 1rem; border: 0; border-radius: 10px; background: #10263d; color: #fff; cursor: pointer; }
button:disabled { opacity: .6; cursor: wait; }
.admin-logs__controls { display: flex; flex-wrap: wrap; gap: 1rem; align-items: end; margin: 1.2rem 0; }
label { display: grid; gap: .4rem; color: #465662; font-size: .85rem; }
input[type='search'], select { min-height: 42px; padding: .6rem; border: 1px solid #b6c0c8; border-radius: 8px; background: white; color: #10263d; }
.admin-logs__search { flex: 1; min-width: 180px; }
.admin-logs__auto { display: flex; align-items: center; min-height: 42px; }
.admin-logs__error { color: #992e26; margin-bottom: .8rem; }
.admin-logs__status, .admin-logs__note { margin: .8rem 0; font-size: .8rem; }
.admin-logs__output { max-height: 65vh; overflow: auto; padding: 1rem; border-radius: 12px; background: #102030; color: #e4ebf1; font: .75rem/1.6 'SFMono-Regular', Consolas, monospace; white-space: pre; }
</style>
