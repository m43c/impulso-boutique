<script setup>
import { computed, onMounted, onUnmounted, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import {
  Banknote,
  Boxes,
  Package,
  QrCode,
  ReceiptText,
  RefreshCw,
  ShoppingCart,
  Undo2,
  Zap,
} from '@lucide/vue'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import AttentionAlerts from '@/components/analytics/AttentionAlerts.vue'
import KpiCard from '@/components/analytics/KpiCard.vue'
import RangeToggle from '@/components/analytics/RangeToggle.vue'
import RestockSuggestionsCard from '@/components/analytics/RestockSuggestionsCard.vue'
import SalesByDayChart from '@/components/analytics/SalesByDayChart.vue'
import SalesByMethodChart from '@/components/analytics/SalesByMethodChart.vue'
import TopProductsCard from '@/components/analytics/TopProductsCard.vue'
import { usePermissions } from '@/composables/usePermissions'
import { useAnalyticsStore } from '@/stores/analytics'
import { useAuthStore } from '@/stores/auth'
import { useCashStore } from '@/stores/cash'
import { DASHBOARD_PERIOD_OPTIONS, formatCount } from '@/utils/analytics'
import { formatCashAmount } from '@/utils/cash'
import { LA_PAZ_TZ, formatDateTimeLaPaz, resolveLaPazDayRange } from '@/utils/date'
import { formatCostCoverage } from '@/utils/reports'
import { formatSaleAmount } from '@/utils/sales'

const router = useRouter()
const authStore = useAuthStore()
const analyticsStore = useAnalyticsStore()
const cashStore = useCashStore()
const { can } = usePermissions()

const canViewSales = computed(() => can('dashboard:view-sales'))
const canViewCharts = computed(() => can('dashboard:view-sales-charts'))
const canViewTopProducts = computed(() => can('dashboard:view-top-products'))
const canViewInventory = computed(() => can('dashboard:view-inventory-insights'))
const canViewCash = computed(() => can('cash:view'))
const canViewAlerts = computed(
  () =>
    can('dashboard:view-low-stock-alerts') ||
    can('returns:review') ||
    can('dashboard:view-inventory-insights'),
)

const isAdmin = computed(() => authStore.role === 'admin')
const isCashier = computed(() => authStore.role === 'cashier')

const now = ref(new Date())
const periodDays = ref(1)
const chartDays = ref(7)
const isRefreshing = ref(false)
const lastUpdatedAt = ref(null)
const cashError = ref(null)
const attentionAlertsRef = ref(null)

const periodRange = computed(() => resolveLaPazDayRange(periodDays.value, now.value))
const chartRange = computed(() => resolveLaPazDayRange(chartDays.value, now.value))
const topRange = computed(() => resolveLaPazDayRange(chartDays.value, now.value))

const periodLabel = computed(() => {
  if (!isAdmin.value) {
    return 'Hoy'
  }

  return periodDays.value === 1 ? 'Hoy' : `Últimos ${periodDays.value} días`
})
const chartRangeLabel = computed(() => `Últimos ${chartDays.value} días`)
const topRangeLabel = computed(() => chartRangeLabel.value)
const bottomGridClass = computed(() => {
  if (isCashier.value) {
    return 'xl:grid-cols-[minmax(0,1.6fr)_minmax(0,1fr)]'
  }

  if (canViewInventory.value) {
    return 'xl:grid-cols-2'
  }

  return ''
})
const bottomSectionTitle = computed(() => {
  if (isCashier.value) {
    return 'Productos y atajos'
  }

  if (canViewInventory.value) {
    return 'Productos y reposición'
  }

  return 'Productos'
})
const pageSubtitle = computed(() => {
  if (isAdmin.value) {
    return 'Resumen operativo del negocio'
  }

  if (isCashier.value) {
    return 'Solo tus propias ventas'
  }

  return 'Top de productos más vendidos'
})

const kpis = computed(() => analyticsStore.kpis)
const hasKpis = computed(() => !!kpis.value)
const salesAmountLabel = computed(() =>
  hasKpis.value ? formatSaleAmount(kpis.value.sales_amount ?? 0) : null,
)
const salesCountLabel = computed(() => {
  if (!hasKpis.value) {
    return ''
  }

  const count = Number(kpis.value.sales_count ?? 0)
  return `${formatCount(count)} ${count === 1 ? 'venta' : 'ventas'}`
})
const averageSaleLabel = computed(() =>
  hasKpis.value ? formatSaleAmount(kpis.value.avg_sale_amount ?? 0) : null,
)
const cashAmountLabel = computed(() =>
  hasKpis.value ? formatSaleAmount(kpis.value.cash_amount ?? 0) : null,
)
const qrAmountLabel = computed(() =>
  hasKpis.value ? formatSaleAmount(kpis.value.qr_amount ?? 0) : null,
)
const qrCashLabel = computed(() =>
  hasKpis.value ? `${cashAmountLabel.value} / ${qrAmountLabel.value}` : null,
)
const refundsLabel = computed(() => {
  if (!hasKpis.value) {
    return null
  }

  const refunds = kpis.value.refunds_amount

  return refunds === null || refunds === undefined ? '—' : formatSaleAmount(refunds)
})

const cashSummary = computed(() => cashStore.summary)
const expectedCashLabel = computed(() =>
  cashSummary.value ? formatCashAmount(cashSummary.value.expected_cash ?? 0) : '—',
)
const lastClosingLabel = computed(() => {
  const value = cashSummary.value?.last_closing_at
  return value ? `Último cierre: ${formatDateTimeLaPaz(value)}` : 'Sin cierres registrados'
})

const inventory = computed(() => analyticsStore.inventoryValue)
const inventoryRetailLabel = computed(() =>
  inventory.value ? formatSaleAmount(inventory.value.retail_value ?? 0) : '—',
)
const inventoryUnitsLabel = computed(() =>
  inventory.value ? `${formatCount(inventory.value.units_in_stock ?? 0)} unidades en stock` : '—',
)
const inventoryProductsTotal = computed(() => Number(inventory.value?.products_total ?? 0))
const inventoryProductsWithCost = computed(() =>
  Math.max(inventoryProductsTotal.value - Number(inventory.value?.products_without_cost ?? 0), 0),
)
const inventoryCostLabel = computed(() => {
  const value = inventory.value?.cost_value

  return value === null || value === undefined ? '—' : formatSaleAmount(value)
})
const inventoryCostCoverageLabel = computed(() => {
  if (!inventory.value) {
    return ''
  }

  return formatCostCoverage(inventoryProductsWithCost.value, inventoryProductsTotal.value)
})
const inventoryCoverageLabel = computed(() => {
  if (!inventory.value) return '—'

  const days = inventory.value.coverage_days

  if (days === null || days === undefined) return 'Sin ventas recientes'

  return `Alcanza para aprox. ${formatCount(days)} ${days === 1 ? 'día' : 'días'} de ventas`
})
const isInventoryCoverageLow = computed(() => {
  const days = inventory.value?.coverage_days

  return days !== null && days !== undefined && days < 10
})
const isBusy = computed(
  () => isRefreshing.value || analyticsStore.isLoadingAny || cashStore.isLoadingSummary,
)
const lastUpdatedLabel = computed(() => {
  if (!lastUpdatedAt.value) {
    return ''
  }
  return `Actualizado ${lastUpdatedAt.value.toLocaleTimeString('es-BO', {
    hour: '2-digit',
    minute: '2-digit',
    timeZone: LA_PAZ_TZ,
  })}`
})
const isCostComplete = computed(
  () =>
    inventoryProductsTotal.value > 0 &&
    inventoryProductsWithCost.value >= inventoryProductsTotal.value,
)

function getRangeParams(range) {
  return {
    from: range.from.toISOString(),
    to: range.to.toISOString(),
  }
}

function setCashError(error) {
  console.error('Error al cargar el resumen de caja:', error)
  cashError.value = 'No se pudo cargar el resumen de caja'
}

async function loadKpis() {
  now.value = new Date()
  const tasks = []

  if (canViewSales.value) {
    tasks.push(analyticsStore.fetchKpis(getRangeParams(periodRange.value)))
  }

  await Promise.allSettled(tasks)
  lastUpdatedAt.value = new Date()
}

async function loadChartsAndTop() {
  now.value = new Date()
  const tasks = []

  if (canViewCharts.value) {
    const params = getRangeParams(chartRange.value)
    tasks.push(analyticsStore.fetchSalesByDay(params))
    tasks.push(analyticsStore.fetchSalesByMethod(params))
  }

  if (canViewTopProducts.value) {
    tasks.push(
      analyticsStore.fetchTopProducts({
        ...getRangeParams(topRange.value),
        limit: 5,
      }),
    )
  }

  await Promise.allSettled(tasks)
  lastUpdatedAt.value = new Date()
}

async function loadDashboard({ includeAlerts = true } = {}) {
  if (isRefreshing.value) {
    return
  }

  isRefreshing.value = true
  now.value = new Date()
  cashError.value = null

  const tasks = []

  if (canViewSales.value) {
    tasks.push(analyticsStore.fetchKpis(getRangeParams(periodRange.value)))
  }

  if (canViewCash.value) {
    tasks.push(
      cashStore.fetchSummary().catch((error) => {
        setCashError(error)
        return null
      }),
    )
  }

  if (canViewCharts.value) {
    const params = getRangeParams(chartRange.value)
    tasks.push(analyticsStore.fetchSalesByDay(params))
    tasks.push(analyticsStore.fetchSalesByMethod(params))
  }

  if (canViewInventory.value) {
    tasks.push(analyticsStore.fetchInventoryValue({ days: 30 }))
    tasks.push(analyticsStore.fetchStaleProducts())
    tasks.push(analyticsStore.fetchRestockSuggestions())
  }

  if (canViewTopProducts.value) {
    tasks.push(
      analyticsStore.fetchTopProducts({
        ...getRangeParams(topRange.value),
        limit: 5,
      }),
    )
  }

  if (includeAlerts && canViewAlerts.value && attentionAlertsRef.value) {
    tasks.push(attentionAlertsRef.value.refresh())
  }

  await Promise.allSettled(tasks)
  lastUpdatedAt.value = new Date()
  isRefreshing.value = false
}

function handleVisibilityChange() {
  if (document.visibilityState === 'visible') {
    loadDashboard()
  }
}

watch(periodDays, loadKpis)
watch(chartDays, loadChartsAndTop)

onMounted(() => {
  loadDashboard({ includeAlerts: false })
  document.addEventListener('visibilitychange', handleVisibilityChange)
})

onUnmounted(() => {
  document.removeEventListener('visibilitychange', handleVisibilityChange)
  analyticsStore.clear()
})
</script>

<template>
  <div class="flex min-h-0 min-w-0 flex-1 flex-col gap-4 overflow-y-auto px-6 pb-5">
    <!-- Header -->
    <div class="flex flex-col gap-3 sm:flex-row sm:flex-wrap sm:items-center sm:justify-between">
      <div class="flex items-center gap-3">
        <RangeToggle v-if="isAdmin" v-model="periodDays" :options="DASHBOARD_PERIOD_OPTIONS" />
        <p class="text-muted-foreground ml-auto text-right text-xs sm:ml-0 sm:text-left">
          {{ pageSubtitle }}
        </p>
      </div>
      <div class="flex items-center justify-between gap-2 sm:justify-end">
        <span v-if="lastUpdatedLabel" class="text-muted-foreground text-xs">
          {{ lastUpdatedLabel }}
        </span>
        <Button
          class="ml-auto"
          variant="outline"
          size="sm"
          :disabled="isBusy"
          @click="loadDashboard()"
        >
          <RefreshCw class="h-4 w-4" :class="{ 'animate-spin': isBusy }" />
          <span class="text-xs">Actualizar</span>
        </Button>
      </div>
    </div>
    <!-- KPIs -->
    <section v-if="canViewSales" class="flex flex-col gap-2">
      <h2 class="text-muted-foreground text-xs font-medium tracking-wide">
        {{ periodLabel }}
      </h2>
      <div class="grid gap-3 sm:grid-cols-2" :class="isAdmin ? 'xl:grid-cols-4' : 'xl:grid-cols-3'">
        <KpiCard
          :label="isAdmin ? 'Ventas' : 'Mis ventas'"
          :value="salesAmountLabel"
          :hint="salesCountLabel"
          :icon="ShoppingCart"
          :is-loading="analyticsStore.isLoading.kpis"
        />
        <KpiCard
          :label="isAdmin ? 'Venta promedio' : 'Mi venta promedio'"
          :value="averageSaleLabel"
          :hint="periodLabel"
          :icon="ReceiptText"
          :is-loading="analyticsStore.isLoading.kpis"
        />
        <KpiCard
          label="Efectivo / QR"
          :value="qrCashLabel"
          :hint="periodLabel"
          :icon="QrCode"
          :is-loading="analyticsStore.isLoading.kpis"
        />
        <KpiCard
          v-if="isAdmin"
          label="Reembolsos"
          :value="refundsLabel"
          :hint="periodLabel"
          :icon="Undo2"
          :is-loading="analyticsStore.isLoading.kpis"
        />
      </div>
      <p v-if="analyticsStore.errors.kpis" class="text-destructive text-xs">
        {{ analyticsStore.errors.kpis }}
      </p>
    </section>
    <!-- Cash + Inventory -->
    <section v-if="canViewCash || canViewInventory" class="flex flex-col gap-2">
      <h2 class="text-muted-foreground text-xs font-medium tracking-wide">Estado actual</h2>
      <div class="grid gap-3 md:grid-cols-2">
        <!-- Cash -->
        <Card v-if="canViewCash" class="gap-3 rounded-md p-0 shadow-sm">
          <CardHeader class="flex flex-row items-start justify-between px-4 pt-4">
            <div class="min-w-0">
              <CardTitle class="text-xs">Caja</CardTitle>
              <p class="text-muted-foreground mt-1 text-[11px]">Efectivo esperado en caja</p>
            </div>
            <div
              class="bg-primary/10 text-primary flex h-9 w-9 shrink-0 items-center justify-center rounded-md"
            >
              <Banknote class="h-5 w-5" />
            </div>
          </CardHeader>
          <CardContent class="flex flex-1 flex-col px-4 pb-4">
            <!-- Skeleton -->
            <div v-if="cashStore.isLoadingSummary && !cashSummary" class="space-y-3">
              <Skeleton class="h-8 w-36" />
              <Skeleton class="h-3 w-44" />
            </div>
            <template v-else>
              <p class="text-2xl font-semibold tracking-tight">{{ expectedCashLabel }}</p>
              <p class="text-muted-foreground mt-4 text-[11px] md:mt-auto">
                Desde el último cierre
              </p>
              <p class="text-muted-foreground mt-0.5 text-[10px]">{{ lastClosingLabel }}</p>
            </template>
            <p v-if="cashError" class="text-destructive mt-2 text-xs">{{ cashError }}</p>
          </CardContent>
        </Card>
        <!-- Inventory -->
        <Card v-if="canViewInventory" class="gap-3 rounded-md p-0 shadow-sm">
          <CardHeader class="flex flex-row items-start justify-between px-4 pt-4">
            <div class="min-w-0">
              <CardTitle class="text-xs">Inventario</CardTitle>
              <p class="text-muted-foreground mt-1 text-[11px]">Valor a precio de venta</p>
            </div>
            <div
              class="bg-primary/10 text-primary flex h-9 w-9 shrink-0 items-center justify-center rounded-md"
            >
              <Boxes class="h-5 w-5" />
            </div>
          </CardHeader>
          <CardContent class="mt-auto px-4 pb-4">
            <!-- Skeleton -->
            <div v-if="analyticsStore.isLoading.inventoryValue && !inventory" class="space-y-3">
              <Skeleton class="h-8 w-36" />
              <Skeleton class="h-3 w-44" />
            </div>
            <template v-else>
              <p class="text-2xl font-semibold tracking-tight">{{ inventoryRetailLabel }}</p>
              <div
                class="text-muted-foreground mt-1 flex flex-wrap items-center gap-x-1.5 gap-y-1 text-[11px]"
              >
                <span class="flex items-center gap-1">
                  <Package class="h-3 w-3" />
                  {{ inventoryUnitsLabel }}
                </span>
                <span aria-hidden="true" class="bg-border h-3 w-px"></span>
                <span
                  :class="{ 'text-amber-500': isInventoryCoverageLow }"
                  title="Calculado con las ventas de los últimos 30 días"
                >
                  {{ inventoryCoverageLabel }}
                </span>
              </div>
              <div
                class="border-border/60 mt-2 flex flex-wrap items-center justify-between gap-x-2 gap-y-1 border-t pt-2 text-[11px]"
              >
                <span class="text-muted-foreground">
                  {{ isCostComplete ? 'Valor a costo' : 'Costo registrado' }}
                </span>
                <span class="font-medium tabular-nums">{{ inventoryCostLabel }}</span>
              </div>
              <p v-if="!isCostComplete" class="text-muted-foreground mt-0.5 text-[10px]">
                {{ inventoryCostCoverageLabel }}
              </p>
            </template>
            <p v-if="analyticsStore.errors.inventoryValue" class="text-destructive mt-2 text-xs">
              {{ analyticsStore.errors.inventoryValue }}
            </p>
          </CardContent>
        </Card>
      </div>
    </section>
    <!-- Needs attention -->
    <section v-if="canViewAlerts" class="flex flex-col gap-2">
      <h2 class="text-muted-foreground text-xs font-medium tracking-wide">Requiere atención</h2>
      <AttentionAlerts
        ref="attentionAlertsRef"
        :stale-products="analyticsStore.staleProducts"
        :is-loading-stale="analyticsStore.isLoading.staleProducts"
        :error-stale="analyticsStore.errors.staleProducts"
      />
    </section>
    <!-- Charts -->
    <section v-if="canViewCharts" class="flex flex-col gap-2">
      <h2 class="text-muted-foreground text-xs font-medium tracking-wide">Tendencias</h2>
      <div class="grid grid-cols-1 gap-3 xl:grid-cols-[minmax(0,2fr)_minmax(0,1fr)]">
        <SalesByDayChart
          v-model:days="chartDays"
          :data="analyticsStore.salesByDay"
          :is-loading="analyticsStore.isLoading.salesByDay"
          :error="analyticsStore.errors.salesByDay"
        />
        <SalesByMethodChart
          :data="analyticsStore.salesByMethod"
          :is-loading="analyticsStore.isLoading.salesByMethod"
          :error="analyticsStore.errors.salesByMethod"
          :range-label="chartRangeLabel"
        />
      </div>
    </section>
    <!-- Top + Restock + Shortcuts -->
    <section v-if="canViewTopProducts || canViewInventory" class="flex flex-col gap-2">
      <h2 class="text-muted-foreground text-xs font-medium tracking-wide">
        {{ bottomSectionTitle }}
      </h2>
      <div class="grid grid-cols-1 gap-3" :class="bottomGridClass">
        <TopProductsCard
          :products="analyticsStore.topProducts"
          :is-loading="analyticsStore.isLoading.topProducts"
          :error="analyticsStore.errors.topProducts"
          :range-label="topRangeLabel"
        />
        <RestockSuggestionsCard
          v-if="canViewInventory"
          :products="analyticsStore.restockSuggestions"
          :is-loading="analyticsStore.isLoading.restockSuggestions"
          :error="analyticsStore.errors.restockSuggestions"
        />
        <Card v-if="isCashier" class="gap-3 rounded-md p-0 shadow-sm">
          <CardHeader class="px-4 pt-4">
            <CardTitle class="flex items-center gap-1.5 text-xs">
              <Zap class="h-4 w-4" />
              Atajos
            </CardTitle>
          </CardHeader>
          <CardContent class="grid gap-2 px-4 pb-4">
            <Button
              v-if="can('sales:create')"
              variant="secondary"
              size="sm"
              class="justify-start text-xs"
              @click="router.push('/sales/new')"
            >
              <ShoppingCart class="h-4 w-4" />
              Nueva venta
            </Button>
            <Button
              v-if="can('cash:view')"
              variant="outline"
              size="sm"
              class="justify-start text-xs"
              @click="router.push('/cash')"
            >
              <Banknote class="h-4 w-4" />
              Ir a Caja
            </Button>
            <Button
              v-if="can('sales:view-recent')"
              variant="outline"
              size="sm"
              class="justify-start text-xs"
              @click="router.push('/sales')"
            >
              <ReceiptText class="h-4 w-4" />
              Ventas 24 horas
            </Button>
          </CardContent>
        </Card>
      </div>
    </section>
  </div>
</template>
