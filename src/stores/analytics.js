import { computed, reactive, ref } from 'vue'
import { defineStore } from 'pinia'
import { supabase } from '@/lib/supabase'
import { getAnalyticsErrorMessage } from '@/utils/analytics'

const SECTION_KEYS = [
  'kpis',
  'salesByDay',
  'salesByMethod',
  'topProducts',
  'inventoryValue',
  'staleProducts',
  'restockSuggestions',
]

export const useAnalyticsStore = defineStore('analytics', () => {
  const kpis = ref(null)
  const salesByDay = ref([])
  const salesByMethod = ref([])
  const topProducts = ref([])
  const inventoryValue = ref(null)
  const staleProducts = ref([])
  const restockSuggestions = ref([])

  const isLoading = reactive(Object.fromEntries(SECTION_KEYS.map((key) => [key, false])))
  const errors = reactive(Object.fromEntries(SECTION_KEYS.map((key) => [key, null])))
  const requestIds = Object.fromEntries(SECTION_KEYS.map((key) => [key, 0]))

  const isLoadingAny = computed(() => SECTION_KEYS.some((key) => isLoading[key]))

  function normalizeRow(data) {
    if (Array.isArray(data)) {
      return data[0] ?? null
    }

    return data ?? null
  }

  async function runSection(key, task) {
    const requestId = ++requestIds[key]

    isLoading[key] = true
    errors[key] = null

    try {
      const result = await task()

      if (requestId !== requestIds[key]) {
        return null
      }

      return result
    } catch (error) {
      if (requestId === requestIds[key]) {
        console.error(`Error al cargar analytics (${key}):`, error)
        errors[key] = getAnalyticsErrorMessage(error, 'No se pudo cargar la información')
      }

      return null
    } finally {
      if (requestId === requestIds[key]) {
        isLoading[key] = false
      }
    }
  }

  async function fetchKpis({ from, to }) {
    const result = await runSection('kpis', async () => {
      const { data, error } = await supabase.rpc('get_dashboard_kpis', {
        p_from: from,
        p_to: to,
      })

      if (error) {
        throw error
      }

      return normalizeRow(data)
    })

    if (result !== null || !errors.kpis) {
      kpis.value = result
    }

    return kpis.value
  }

  async function fetchSalesByDay({ from, to }) {
    const result = await runSection('salesByDay', async () => {
      const { data, error } = await supabase.rpc('get_dashboard_sales_by_day', {
        p_from: from,
        p_to: to,
      })

      if (error) {
        throw error
      }

      return Array.isArray(data) ? data : []
    })

    if (result !== null) {
      salesByDay.value = result
    }

    return salesByDay.value
  }

  async function fetchSalesByMethod({ from, to }) {
    const result = await runSection('salesByMethod', async () => {
      const { data, error } = await supabase.rpc('get_dashboard_sales_by_method', {
        p_from: from,
        p_to: to,
      })

      if (error) {
        throw error
      }

      return Array.isArray(data) ? data : []
    })

    if (result !== null) {
      salesByMethod.value = result
    }

    return salesByMethod.value
  }

  async function fetchTopProducts({ from, to, limit = 5 }) {
    const result = await runSection('topProducts', async () => {
      const { data, error } = await supabase.rpc('get_dashboard_top_products', {
        p_from: from,
        p_to: to,
        p_limit: limit,
      })

      if (error) {
        throw error
      }

      return Array.isArray(data) ? data : []
    })

    if (result !== null) {
      topProducts.value = result
    }

    return topProducts.value
  }

  async function fetchInventoryValue({ days = 30 }) {
    const result = await runSection('inventoryValue', async () => {
      const { data, error } = await supabase.rpc('get_dashboard_inventory_value', {
        p_days: days,
      })

      if (error) {
        throw error
      }

      return normalizeRow(data)
    })

    if (result !== null || !errors.inventoryValue) {
      inventoryValue.value = result
    }

    return inventoryValue.value
  }

  async function fetchStaleProducts({ limit = 50 } = {}) {
    const result = await runSection('staleProducts', async () => {
      const { data, error } = await supabase.rpc('get_inventory_suggestions', {
        p_kind: 'stale',
        p_limit: limit,
      })

      if (error) {
        throw error
      }

      return Array.isArray(data) ? data : []
    })

    if (result !== null) {
      staleProducts.value = result
    }

    return staleProducts.value
  }

  async function fetchRestockSuggestions({ limit = 50 } = {}) {
    const result = await runSection('restockSuggestions', async () => {
      const { data, error } = await supabase.rpc('get_inventory_suggestions', {
        p_kind: 'restock',
        p_limit: limit,
      })

      if (error) {
        throw error
      }

      return Array.isArray(data) ? data : []
    })

    if (result !== null) {
      restockSuggestions.value = result
    }

    return restockSuggestions.value
  }

  function clear() {
    kpis.value = null
    salesByDay.value = []
    salesByMethod.value = []
    topProducts.value = []
    inventoryValue.value = null
    staleProducts.value = []
    restockSuggestions.value = []

    for (const key of SECTION_KEYS) {
      isLoading[key] = false
      errors[key] = null
      requestIds[key] += 1
    }
  }

  return {
    kpis,
    salesByDay,
    salesByMethod,
    topProducts,
    inventoryValue,
    staleProducts,
    restockSuggestions,
    isLoading,
    errors,
    isLoadingAny,
    fetchKpis,
    fetchSalesByDay,
    fetchSalesByMethod,
    fetchTopProducts,
    fetchInventoryValue,
    fetchStaleProducts,
    fetchRestockSuggestions,
    clear,
  }
})
