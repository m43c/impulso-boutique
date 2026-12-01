<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue'
import { useMediaQuery } from '@vueuse/core'
import { useRoute, useRouter } from 'vue-router'
import { useAlertsStore } from '@/stores/alerts'
import { useReturnsStore } from '@/stores/returns'
import { supabase } from '@/lib/supabase'
import { toast } from 'vue-sonner'
import { Plus } from '@lucide/vue'
import { Button } from '@/components/ui/button'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import SalesList from '@/components/sales/SalesList.vue'
import SalesModeTabs from '@/components/sales/SalesModeTabs.vue'
import SaleDetail from '@/components/sales/SaleDetail.vue'
import ReturnedUnitsList from '@/components/sales/returns/ReturnedUnitsList.vue'
import ReturnReviewModal from '@/components/sales/returns/ReturnReviewModal.vue'
import ProductUnitsLabelsModal from '@/components/products/units/modals/ProductUnitsLabelsModal.vue'
import { usePermissions } from '@/composables/usePermissions'
import { useServerTable } from '@/composables/useServerTable'
import { resolveLaPazDateRange } from '@/utils/date'

const route = useRoute()
const router = useRouter()
const alertsStore = useAlertsStore()
const returnsStore = useReturnsStore()
const { can } = usePermissions()

const selectedSale = ref(null)
const isDetailOpen = ref(false)
const salesMode = ref('recent')
const detailMode = ref('recent')

const saleIdFromQuery = computed(() => {
  const value = Array.isArray(route.query.sale) ? route.query.sale[0] : route.query.sale

  return typeof value === 'string' && value.trim() ? value.trim() : null
})

let detailRequestId = 0

const returnedUnits = ref([])
const returnedUnitsError = ref(null)
const hasLoadedReturnedUnits = ref(false)
const isLoadingReturnedUnits = ref(false)
const isReturnedListDirty = ref(false)

const isReviewModalOpen = ref(false)
const reviewTarget = ref(null)
const reviewApprove = ref(true)
const reviewError = ref(null)

const isLabelsModalOpen = ref(false)
const labelsProduct = ref(null)
const labelsUnitIds = ref([])

const availableTabs = computed(() => {
  const tabs = []

  if (can('sales:view-recent')) {
    tabs.push('sales')
  }

  if (can('returns:review')) {
    tabs.push('returns')
  }

  return tabs
})

const showTabs = computed(() => availableTabs.value.length > 1)
const activeTab = ref(resolveTab())
const isSalesTab = computed(() => activeTab.value === 'sales')
const isReturnsTab = computed(() => activeTab.value === 'returns')
const MODE_LABELS = {
  recent: 'Ventas recientes',
  history: 'Historial de ventas',
}
const modeLabel = computed(() => MODE_LABELS[salesMode.value] ?? '')
const showModeLabel = computed(() => isSalesTab.value && can('sales:view-history'))

const returnedTabLabel = computed(() => {
  const count = alertsStore.returnedCount

  return count > 0 ? `Devoluciones (${count})` : 'Devoluciones'
})

const isDesktop = useMediaQuery('(min-width: 768px)')
const pageSize = computed(() => (isDesktop.value ? 15 : 10))
const searchDebounceMs = computed(() => (isDesktop.value ? 300 : 400))

let returnedRequestId = 0
let pendingReturnedLoad = null
let returnedRefreshPending = false
let unregisterReturnedListener = null

function resolveTab() {
  return route.query.tab === 'returns' && can('returns:review') ? 'returns' : 'sales'
}

function replaceTabQuery(tab) {
  if (tab === resolveTab()) {
    return
  }

  const query = { ...route.query }

  if (tab === 'returns') {
    query.tab = 'returns'
  } else {
    delete query.tab
  }

  router.replace({ name: 'sales', query })
}

function clearSaleQuery() {
  if (!route.query.sale) {
    return
  }

  const query = { ...route.query }
  delete query.sale
  router.replace({ name: 'sales', query })
}

async function openSaleFromQuery() {
  const saleId = saleIdFromQuery.value

  if (!saleId) {
    return
  }

  if (!can('sales:view-history')) {
    clearSaleQuery()
    return
  }

  if (activeTab.value !== 'sales') {
    activeTab.value = 'sales'
  }

  detailMode.value = 'history'
  salesMode.value = 'history'
  loadHistoryIfNeeded()

  const requestId = ++detailRequestId
  const { data, error } = await supabase.rpc('get_sale_detail', { p_sale_id: saleId })

  if (requestId !== detailRequestId) {
    return
  }

  if (error) {
    toast.error('No se pudo abrir la venta')
    clearSaleQuery()
    return
  }

  const sale = Array.isArray(data) ? data[0] : data

  if (!sale) {
    toast.error('Venta no encontrada')
    clearSaleQuery()
    return
  }

  selectedSale.value = sale
  isDetailOpen.value = true
  clearSaleQuery()
}

function filterValues(state, columnId) {
  const filters = state.columnFilters ?? []
  const filter = filters.find((item) => item.id === columnId)

  return Array.isArray(filter?.value) ? filter.value : []
}

function buildSalesParams(state) {
  const { from, to } = resolveLaPazDateRange(state.dateRange)
  const paymentMethods = filterValues(state, 'payment_method')
  const returnStatuses = filterValues(state, 'return_status')
  const profileIds = filterValues(state, 'profile_id')
  const sort = state.sorting?.[0]
  const sortBy = sort?.id === 'total_amount' ? 'total_amount' : 'created_at'
  const sortDir = sort?.desc === false ? 'asc' : 'desc'

  return {
    p_search: state.search?.trim() || null,
    p_from: from ? from.toISOString() : null,
    p_to: to ? to.toISOString() : null,
    p_payment_methods: paymentMethods.length ? paymentMethods : null,
    p_return_statuses: returnStatuses.length ? returnStatuses : null,
    p_profile_ids: profileIds.length ? profileIds : null,
    p_sort_by: sortBy,
    p_sort_dir: sortDir,
    p_page_index: state.pageIndex,
    p_page_size: state.pageSize,
  }
}

function buildSalesHistoryParams(state) {
  const { from, to } = resolveLaPazDateRange(state.dateRange)
  const paymentMethods = filterValues(state, 'payment_method')
  const returnStatuses = filterValues(state, 'return_status')
  const profileIds = filterValues(state, 'profile_id')
  const sort = state.sorting?.[0]
  const sortBy = ['created_at', 'total_amount', 'net_amount'].includes(sort?.id)
    ? sort.id
    : 'created_at'
  const sortDir = sort?.desc === false ? 'asc' : 'desc'

  return {
    p_search: state.search?.trim() || null,
    p_from: from ? from.toISOString() : null,
    p_to: to ? to.toISOString() : null,
    p_payment_methods: paymentMethods.length ? paymentMethods : null,
    p_return_statuses: returnStatuses.length ? returnStatuses : null,
    p_profile_ids: profileIds.length ? profileIds : null,
    p_sort_by: sortBy,
    p_sort_dir: sortDir,
    p_page_index: state.pageIndex,
    p_page_size: state.pageSize,
  }
}

async function fetchSalesPage(params) {
  const [pageResult, facetsResult] = await Promise.all([
    supabase.rpc('get_sales_page', params),
    supabase.rpc('get_sales_facets', {
      p_search: params.p_search,
      p_from: params.p_from,
      p_to: params.p_to,
      p_payment_methods: params.p_payment_methods,
      p_return_statuses: params.p_return_statuses,
      p_profile_ids: params.p_profile_ids,
    }),
  ])

  if (pageResult.error) {
    throw pageResult.error
  }

  if (facetsResult.error) {
    throw facetsResult.error
  }

  const rows = pageResult.data ?? []

  return {
    rows,
    totalCount: Number(rows[0]?.total_count ?? 0),
    facets: facetsResult.data ?? null,
  }
}

async function fetchSalesHistoryPage(params) {
  if (!can('sales:view-history')) {
    return { rows: [], totalCount: 0, totals: null, facets: null }
  }

  const [pageResult, facetsResult] = await Promise.all([
    supabase.rpc('get_sales_history_page', params),
    supabase.rpc('get_sales_history_facets', {
      p_search: params.p_search,
      p_from: params.p_from,
      p_to: params.p_to,
      p_payment_methods: params.p_payment_methods,
      p_return_statuses: params.p_return_statuses,
      p_profile_ids: params.p_profile_ids,
    }),
  ])

  if (pageResult.error) {
    throw pageResult.error
  }

  if (facetsResult.error) {
    throw facetsResult.error
  }

  const rows = pageResult.data ?? []

  return {
    rows,
    totalCount: Number(rows[0]?.total_count ?? 0),
    totals: rows[0]?.totals ?? {
      total_amount: 0,
      refunded_amount: 0,
      net_amount: 0,
      sales_count: 0,
    },
    facets: facetsResult.data ?? null,
  }
}

const recentTable = useServerTable({
  fetcher: fetchSalesPage,
  buildParams: buildSalesParams,
  pageSize,
  debounceMs: searchDebounceMs,
  errorMessage: 'No se pudieron cargar las ventas',
})

const historyTable = useServerTable({
  fetcher: fetchSalesHistoryPage,
  buildParams: buildSalesHistoryParams,
  pageSize,
  debounceMs: searchDebounceMs,
  initialSorting: [{ id: 'created_at', desc: true }],
  initialDateRange: { preset: 'all', from: null, to: null },
  errorMessage: 'No se pudo cargar el historial de ventas',
})

const activeTable = computed(() => (salesMode.value === 'history' ? historyTable : recentTable))
const hasLoadedHistory = ref(false)

function loadHistoryIfNeeded() {
  if (hasLoadedHistory.value) {
    return
  }

  hasLoadedHistory.value = true

  if (!historyTable.isLoading.value) {
    historyTable.load()
  }
}

watch(salesMode, (mode) => {
  isDetailOpen.value = false

  if (mode === 'history') {
    loadHistoryIfNeeded()
  }
})

function handleDateRangeChange(value) {
  return recentTable.setDateRange(
    can('sales:view-history') ? value : { preset: '24h', from: null, to: null },
  )
}

const activeSales = computed(() => {
  const isHistory = salesMode.value === 'history'
  const table = isHistory ? historyTable : recentTable

  return {
    rows: table.rows.value,
    isLoading: table.isLoading.value,
    error: table.error.value,
    search: table.search.value,
    dateRange: table.dateRange.value,
    facets: table.facets.value,
    sorting: table.sorting.value,
    columnFilters: table.columnFilters.value,
    pageIndex: table.pageIndex.value,
    pageCount: table.pageCount.value,
    totals: table.totals.value,
    setSearch: table.setSearch,
    clearSearch: table.clearSearch,
    refresh: table.refresh,
    setSorting: table.setSorting,
    setColumnFilters: table.setColumnFilters,
    setPagination: table.setPagination,
    handleDateRangeChange: isHistory ? table.setDateRange : handleDateRangeChange,
  }
})

async function loadOpenSaleDetail(saleId) {
  const requestId = ++detailRequestId
  const { data, error } = await supabase.rpc('get_sale_detail', { p_sale_id: saleId })

  if (requestId !== detailRequestId || !isDetailOpen.value) {
    return
  }

  if (error) {
    return
  }

  const detail = Array.isArray(data) ? data[0] : data

  if (detail && selectedSale.value?.id === saleId) {
    selectedSale.value = detail
  }
}

async function handleOpenSale(sale) {
  const mode = salesMode.value === 'history' ? 'history' : 'recent'

  detailMode.value = mode
  selectedSale.value = sale
  isDetailOpen.value = true

  if (mode !== 'history') {
    detailRequestId++
    return
  }

  await loadOpenSaleDetail(sale.id)
}

function handleNewSale() {
  router.push({ name: 'sale-new' })
}

async function handleReturnRegistered(payload) {
  detailRequestId++

  const refreshes = [activeTable.value.refresh()]

  if (salesMode.value === 'history') {
    refreshes.push(recentTable.refresh())
  } else if (hasLoadedHistory.value) {
    refreshes.push(historyTable.refresh())
  }

  await Promise.all(refreshes)

  if (can('returns:review')) {
    alertsStore.fetchReturnedCount({ queueIfLoading: true })
  }

  const saleId = payload?.saleId

  if (!saleId) {
    return
  }

  const updated = activeTable.value.rows.value.find((sale) => sale.id === saleId)

  if (updated) {
    selectedSale.value = updated

    if (detailMode.value === 'history') {
      await loadOpenSaleDetail(updated.id)
    }
  } else {
    isDetailOpen.value = false
    selectedSale.value = null
  }
}

async function loadReturnedUnits() {
  if (!can('returns:review')) {
    return
  }

  if (pendingReturnedLoad) {
    returnedRefreshPending = true
    return
  }

  const id = ++returnedRequestId

  isLoadingReturnedUnits.value = true
  returnedUnitsError.value = null
  isReturnedListDirty.value = false

  pendingReturnedLoad = returnsStore.fetchReturnedUnits()

  try {
    const result = await pendingReturnedLoad

    if (id !== returnedRequestId) {
      return
    }

    if (!result.ok) {
      returnedUnitsError.value = result.message
      return
    }

    returnedUnits.value = result.units
    hasLoadedReturnedUnits.value = true
  } finally {
    if (id === returnedRequestId) {
      isLoadingReturnedUnits.value = false
    }

    pendingReturnedLoad = null

    if (returnedRefreshPending) {
      returnedRefreshPending = false
      loadReturnedUnits()
    }
  }
}

function handleReturnedUnitsChanged() {
  if (isReturnsTab.value) {
    loadReturnedUnits()
  } else {
    isReturnedListDirty.value = true
  }
}

function openReview(unit, approve) {
  if (returnsStore.isReviewing) {
    return
  }

  reviewTarget.value = unit
  reviewApprove.value = approve
  reviewError.value = null
  isReviewModalOpen.value = true
}

async function handleReviewConfirm(note) {
  const unit = reviewTarget.value

  if (!unit || returnsStore.isReviewing) {
    return
  }

  reviewError.value = null

  const result = await returnsStore.reviewReturnedUnit({
    unitId: unit.unit_id,
    approve: reviewApprove.value,
    note,
  })

  if (!result.ok) {
    if (result.code === 'S7008') {
      isReviewModalOpen.value = false
      toast.error(result.message)
      loadReturnedUnits()
      alertsStore.fetchReturnedCount({ queueIfLoading: true })
      return
    }

    reviewError.value = result.message
    return
  }

  isReviewModalOpen.value = false
  returnedUnits.value = returnedUnits.value.filter((item) => item.unit_id !== unit.unit_id)

  toast.success(reviewApprove.value ? 'Unidad aprobada: vuelve al stock' : 'Unidad descartada')

  await Promise.all([loadReturnedUnits(), alertsStore.fetchReturnedCount({ queueIfLoading: true })])
}

function handleReprint(unit) {
  labelsProduct.value = { name: unit.product_name }
  labelsUnitIds.value = [unit.unit_id]
  isLabelsModalOpen.value = true
}

const isScrollingDown = ref(false)
let lastScrollY = 0

function handleScroll() {
  const currentScrollY = window.scrollY

  if (currentScrollY <= 0) {
    isScrollingDown.value = false
    lastScrollY = currentScrollY
    return
  }

  const diff = currentScrollY - lastScrollY

  if (diff > 10) {
    isScrollingDown.value = true
  } else if (diff < -10) {
    isScrollingDown.value = false
  }

  if (Math.abs(diff) > 2) {
    lastScrollY = currentScrollY
  }
}

watch(
  () => route.query.tab,
  () => {
    const nextTab = resolveTab()

    if (nextTab !== activeTab.value) {
      activeTab.value = nextTab
    }
  },
)

watch(
  () => route.query.sale,
  () => {
    openSaleFromQuery()
  },
)

watch(
  activeTab,
  (tab) => {
    replaceTabQuery(tab)

    if (tab === 'returns') {
      isDetailOpen.value = false

      if (!hasLoadedReturnedUnits.value || isReturnedListDirty.value) {
        loadReturnedUnits()
      }
    } else {
      isReviewModalOpen.value = false
    }
  },
  { immediate: true },
)

onMounted(() => {
  recentTable.load()
  openSaleFromQuery()
  window.addEventListener('scroll', handleScroll, { passive: true })

  if (can('returns:review')) {
    unregisterReturnedListener = alertsStore.subscribeToReturnedUnits(handleReturnedUnitsChanged)
  }
})

onBeforeUnmount(() => {
  returnedRequestId++
  detailRequestId++
  returnedRefreshPending = false
  unregisterReturnedListener?.()
  unregisterReturnedListener = null
  window.removeEventListener('scroll', handleScroll)
})
</script>

<template>
  <div class="flex min-h-0 flex-1 flex-col gap-4 px-6">
    <Tabs v-model="activeTab" class="flex min-h-0 flex-1 flex-col gap-4">
      <div v-if="showTabs" class="flex items-center justify-between gap-3">
        <TabsList
          class="border-border/60 inline-flex h-auto w-full items-center justify-start gap-0 rounded-md border bg-transparent p-0.5 lg:w-auto"
        >
          <TabsTrigger
            value="sales"
            class="text-muted-foreground hover:text-foreground data-[state=active]:text-foreground dark:data-[state=active]:bg-muted flex-1 rounded px-3 py-2 text-xs font-medium transition data-[state=active]:bg-zinc-100 data-[state=active]:shadow-none lg:flex-none lg:py-1.5"
          >
            Ventas
          </TabsTrigger>
          <TabsTrigger
            v-if="can('returns:review')"
            value="returns"
            class="text-muted-foreground hover:text-foreground data-[state=active]:text-foreground dark:data-[state=active]:bg-muted flex-1 rounded px-3 py-2 text-xs font-medium transition data-[state=active]:bg-zinc-100 data-[state=active]:shadow-none lg:flex-none lg:py-1.5"
          >
            {{ returnedTabLabel }}
          </TabsTrigger>
        </TabsList>
        <p v-if="showModeLabel" class="text-muted-foreground hidden text-[13px] lg:block">
          {{ modeLabel }}
        </p>
      </div>
      <!-- Sales -->
      <TabsContent
        value="sales"
        class="m-0 flex min-h-0 flex-1 flex-col gap-3 overflow-hidden p-0 focus-visible:outline-none"
      >
        <SalesList
          :mode="salesMode"
          :rows="activeSales.rows"
          :is-loading="activeSales.isLoading"
          :error="activeSales.error"
          :search="activeSales.search"
          :date-range="activeSales.dateRange"
          :facets="activeSales.facets"
          :sorting="activeSales.sorting"
          :column-filters="activeSales.columnFilters"
          :page-index="activeSales.pageIndex"
          :page-size="pageSize"
          :page-count="activeSales.pageCount"
          :totals="activeSales.totals"
          :show-new-sale="isSalesTab"
          @search-input="activeSales.setSearch"
          @clear-search="activeSales.clearSearch"
          @refresh="activeSales.refresh"
          @retry="activeSales.refresh"
          @sorting-change="activeSales.setSorting"
          @column-filters-change="activeSales.setColumnFilters"
          @pagination-change="activeSales.setPagination"
          @date-range-change="activeSales.handleDateRangeChange"
          @open-sale="handleOpenSale"
          @new-sale="handleNewSale"
        >
          <template v-if="can('sales:view-history')" #toolbar-start>
            <SalesModeTabs v-model="salesMode" :label="modeLabel" />
          </template>
        </SalesList>
      </TabsContent>
      <!-- Returns -->
      <TabsContent
        v-if="can('returns:review')"
        value="returns"
        class="m-0 flex min-h-0 flex-1 flex-col overflow-hidden p-0 focus-visible:outline-none"
      >
        <ReturnedUnitsList
          :units="returnedUnits"
          :is-loading="isLoadingReturnedUnits"
          :is-reviewing="returnsStore.isReviewing"
          :error="returnedUnitsError"
          @refresh="loadReturnedUnits"
          @retry="loadReturnedUnits"
          @approve="(unit) => openReview(unit, true)"
          @discard="(unit) => openReview(unit, false)"
          @reprint="handleReprint"
        />
      </TabsContent>
    </Tabs>
    <!-- Floating new sale button -->
    <Button
      v-if="isSalesTab && can('sales:create') && !activeSales.error"
      size="icon"
      :class="[
        'fixed right-4 bottom-4 z-50 h-12 w-12 rounded-full shadow-lg transition-all duration-300 md:hidden',
        isScrollingDown
          ? 'pointer-events-none translate-y-4 opacity-0'
          : 'translate-y-0 opacity-100',
      ]"
      aria-label="Nueva venta"
      :disabled="activeSales.isLoading"
      @click="handleNewSale"
    >
      <Plus class="size-5" />
    </Button>
    <!-- Sale detail (sheet/drawer) -->
    <SaleDetail
      v-model:open="isDetailOpen"
      :sale="selectedSale"
      :mode="detailMode"
      @return-registered="handleReturnRegistered"
    />
    <!-- Review confirmation -->
    <ReturnReviewModal
      v-model:open="isReviewModalOpen"
      :unit="reviewTarget"
      :approve="reviewApprove"
      :is-submitting="returnsStore.isReviewing"
      :error="reviewError"
      @confirm="handleReviewConfirm"
    />
    <!-- QR reprint -->
    <ProductUnitsLabelsModal
      v-model:open="isLabelsModalOpen"
      :product="labelsProduct"
      :unit-ids="labelsUnitIds"
    />
  </div>
</template>
