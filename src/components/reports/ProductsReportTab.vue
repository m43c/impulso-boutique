<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { toast } from 'vue-sonner'
import { CircleDollarSign, TrendingUp } from '@lucide/vue'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import KpiCard from '@/components/analytics/KpiCard.vue'
import ReportTable from '@/components/reports/ReportTable.vue'
import ReportToolbar from '@/components/reports/ReportToolbar.vue'
import {
  productsCsvColumns,
  productsReportColumns,
} from '@/components/reports/columns'
import { useReportsStore } from '@/stores/reports'
import { formatCount } from '@/utils/analytics'
import { MAX_CSV_ROWS, exportCsv } from '@/utils/csv'
import { buildReportFilename, resolveReportDateRange } from '@/utils/reports'
import { formatSaleAmount } from '@/utils/sales'

const reportsStore = useReportsStore()

const dateRange = ref({ preset: '7d', from: null, to: null })
const isExporting = ref(false)

const rows = computed(() => reportsStore.products)
const isLoading = computed(() => reportsStore.isLoading.products)
const error = computed(() => reportsStore.errors.products)
const isInitialLoading = computed(() => isLoading.value && rows.value.length === 0)
const exceedsLimit = computed(() => rows.value.length > MAX_CSV_ROWS)
const limitMessage = `El resultado supera el máximo de ${formatCount(MAX_CSV_ROWS)} filas; reduce el período.`

const productsWithCost = computed(
  () =>
    rows.value.filter(
      (row) => row.estimated_margin !== null && row.estimated_margin !== undefined,
    ).length,
)
const productsWithoutCost = computed(() => rows.value.length - productsWithCost.value)
const marginTotal = computed(() =>
  rows.value.reduce((total, row) => {
    if (row.estimated_margin === null || row.estimated_margin === undefined) {
      return total
    }

    return total + Number(row.estimated_margin)
  }, 0),
)
const marginLabel = computed(() =>
  productsWithCost.value > 0 ? formatSaleAmount(marginTotal.value) : null,
)
const coverageValue = computed(() => {
  if (rows.value.length === 0) {
    return null
  }

  return `${formatCount(productsWithCost.value)} / ${formatCount(rows.value.length)}`
})
const coverageHint = computed(() => {
  if (rows.value.length === 0) {
    return ''
  }

  if (productsWithCost.value === 0) {
    return 'Sin costos cargados'
  }

  if (productsWithoutCost.value === 0) {
    return 'Todos los productos tienen costo'
  }

  const missing = productsWithoutCost.value

  return `${formatCount(missing)} ${missing === 1 ? 'producto sin costo' : 'productos sin costo'}`
})

const categorySummary = computed(() => {
  const groups = new Map()

  for (const row of rows.value) {
    const key = String(row.category ?? '')
      .trim()
      .toLowerCase()

    if (!key) {
      continue
    }

    const current = groups.get(key) ?? {
      key,
      label: String(row.category).trim(),
      units: 0,
      amount: 0,
    }

    current.units += Number(row.units_sold ?? 0)
    current.amount += Number(row.sales_amount ?? 0)
    groups.set(key, current)
  }

  return [...groups.values()]
    .filter((group) => group.units > 0 || group.amount > 0)
    .sort((first, second) => second.amount - first.amount)
})

function load() {
  return reportsStore.fetchProducts(dateRange.value)
}

watch(dateRange, load)

async function handleExport() {
  if (exceedsLimit.value) {
    toast.warning(limitMessage)
    return
  }

  isExporting.value = true

  try {
    const { from, to } = resolveReportDateRange(dateRange.value)
    const outcome = exportCsv({
      filename: buildReportFilename('reporte-productos', from, to),
      columns: productsCsvColumns,
      rows: rows.value,
    })

    if (!outcome.ok) {
      toast.warning(outcome.message)
      return
    }

    toast.success('Reporte de productos exportado')
  } catch (exportError) {
    console.error('Error al exportar el reporte de productos:', exportError)
    toast.error('No se pudo exportar el reporte de productos')
  } finally {
    isExporting.value = false
  }
}

onMounted(load)
</script>

<template>
  <div class="flex flex-col gap-3">
    <ReportToolbar
      v-model:date-range="dateRange"
      :is-exporting="isExporting"
      :export-disabled="isInitialLoading"
      @export="handleExport"
    />

    <p v-if="exceedsLimit" class="text-xs text-amber-500">{{ limitMessage }}</p>

    <div class="grid gap-3 sm:grid-cols-2">
      <KpiCard
        label="Margen estimado"
        :value="isInitialLoading ? null : marginLabel"
        hint="Ventas netas · costo actual · devoluciones reincorporadas no descuentan costo"
        :icon="TrendingUp"
        :is-loading="isInitialLoading"
      />
      <KpiCard
        label="Cobertura de costos"
        :value="isInitialLoading ? null : coverageValue"
        :hint="coverageHint"
        :icon="CircleDollarSign"
        :is-loading="isInitialLoading"
      />
    </div>

    <Card v-if="categorySummary.length > 0" class="gap-3 rounded-md p-0 shadow-sm">
      <CardHeader class="px-4 pt-4">
        <CardTitle class="text-xs">Ventas por categoría</CardTitle>
      </CardHeader>
      <CardContent class="grid gap-2 px-4 pb-4 sm:grid-cols-2">
        <div
          v-for="category in categorySummary"
          :key="category.key"
          class="flex items-center justify-between gap-3 text-xs"
        >
          <span class="min-w-0 truncate">{{ category.label }}</span>
          <span class="text-muted-foreground shrink-0 tabular-nums">
            {{ formatCount(category.units) }} u. · {{ formatSaleAmount(category.amount) }}
          </span>
        </div>
      </CardContent>
    </Card>

    <p class="text-muted-foreground text-[11px]">
      Ordena por unidades para ver los productos más o menos vendidos del período.
    </p>

    <ReportTable
      :columns="productsReportColumns"
      :rows="rows"
      :is-loading="isLoading"
      :error="error"
      :initial-sorting="{ key: 'units_sold', direction: 'desc' }"
      row-key="product_id"
      empty-title="No hay productos para el período"
      empty-description="Los productos activos aparecerán aquí aunque no tengan ventas."
    />
  </div>
</template>
