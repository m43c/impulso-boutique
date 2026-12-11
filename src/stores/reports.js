import { computed, reactive, ref } from 'vue'
import { defineStore } from 'pinia'
import { supabase } from '@/lib/supabase'
import { getAnalyticsErrorMessage } from '@/utils/analytics'
import { toReportRangeParams } from '@/utils/reports'

const SECTION_KEYS = ['inventory', 'products', 'sellers', 'sellerOptions']

function normalizeRows(data) {
  return Array.isArray(data) ? data : []
}

function normalizeTotals(value) {
  const totals = typeof value === 'string' ? JSON.parse(value) : value

  return {
    sales_count: Number(totals?.sales_count ?? 0),
    charged_amount: Number(totals?.charged_amount ?? 0),
    refunded_amount: Number(totals?.refunded_amount ?? 0),
    net_amount: Number(totals?.net_amount ?? 0),
  }
}

function normalizeSalesPage(data) {
  const rows = normalizeRows(data)
  const firstRow = rows[0] ?? null

  return {
    rows,
    totalCount: Number(firstRow?.total_count ?? 0),
    totals: normalizeTotals(firstRow?.totals),
  }
}

export const useReportsStore = defineStore('reports', () => {
  const inventory = ref([])
  const products = ref([])
  const sellers = ref([])
  const sellerOptions = ref([])

  const isLoading = reactive(Object.fromEntries(SECTION_KEYS.map((key) => [key, false])))
  const errors = reactive(Object.fromEntries(SECTION_KEYS.map((key) => [key, null])))
  const requestIds = Object.fromEntries(SECTION_KEYS.map((key) => [key, 0]))

  const isLoadingAny = computed(() => SECTION_KEYS.some((key) => isLoading[key]))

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
        console.error(`Error al cargar reportes (${key}):`, error)
        errors[key] = getAnalyticsErrorMessage(
          error,
          'No se pudo cargar la información del reporte',
        )
      }

      return null
    } finally {
      if (requestId === requestIds[key]) {
        isLoading[key] = false
      }
    }
  }

  async function fetchSalesPage(params) {
    const { data, error } = await supabase.rpc('get_report_sales', params)

    if (error) {
      throw error
    }

    return normalizeSalesPage(data)
  }

  async function fetchInventory(dateRange) {
    const params = toReportRangeParams(dateRange)
    const result = await runSection('inventory', async () => {
      const { data, error } = await supabase.rpc('get_report_inventory', params)

      if (error) {
        throw error
      }

      return normalizeRows(data)
    })

    if (result !== null) {
      inventory.value = result
    }

    return inventory.value
  }

  async function fetchProducts(dateRange) {
    const params = toReportRangeParams(dateRange)
    const result = await runSection('products', async () => {
      const { data, error } = await supabase.rpc('get_report_products', params)

      if (error) {
        throw error
      }

      return normalizeRows(data)
    })

    if (result !== null) {
      products.value = result
    }

    return products.value
  }

  async function fetchSellers(dateRange) {
    const params = toReportRangeParams(dateRange)
    const result = await runSection('sellers', async () => {
      const { data, error } = await supabase.rpc('get_report_sales_by_seller', params)

      if (error) {
        throw error
      }

      return normalizeRows(data)
    })

    if (result !== null) {
      sellers.value = result
    }

    return sellers.value
  }

  async function fetchSellerOptions() {
    const result = await runSection('sellerOptions', async () => {
      const { data, error } = await supabase
        .from('profiles')
        .select('id, full_name')
        .eq('is_active', true)
        .order('full_name', { ascending: true })

      if (error) {
        throw error
      }

      return normalizeRows(data).map((profile) => ({
        value: profile.id,
        label: profile.full_name?.trim() || 'Sin nombre',
      }))
    })

    if (result !== null) {
      sellerOptions.value = result
    }

    return sellerOptions.value
  }

  function clear() {
    inventory.value = []
    products.value = []
    sellers.value = []
    sellerOptions.value = []

    for (const key of SECTION_KEYS) {
      isLoading[key] = false
      errors[key] = null
      requestIds[key] += 1
    }
  }

  return {
    inventory,
    products,
    sellers,
    sellerOptions,
    isLoading,
    errors,
    isLoadingAny,
    fetchSalesPage,
    fetchInventory,
    fetchProducts,
    fetchSellers,
    fetchSellerOptions,
    clear,
  }
})
