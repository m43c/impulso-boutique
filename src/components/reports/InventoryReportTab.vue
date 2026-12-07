<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { toast } from 'vue-sonner'
import { Boxes, Tags, Wallet } from '@lucide/vue'
import { Badge } from '@/components/ui/badge'
import KpiCard from '@/components/analytics/KpiCard.vue'
import ReportTable from '@/components/reports/ReportTable.vue'
import ReportToolbar from '@/components/reports/ReportToolbar.vue'
import { inventoryCsvColumns, inventoryReportColumns } from '@/components/reports/columns'
import { useReportsStore } from '@/stores/reports'
import { formatCount } from '@/utils/analytics'
import { MAX_CSV_ROWS, exportCsv } from '@/utils/csv'
import {
  buildReportFilename,
  formatCostCoverage,
  getInventoryStatusMeta,
  resolveReportDateRange,
} from '@/utils/reports'
import { formatSaleAmount } from '@/utils/sales'

const reportsStore = useReportsStore()

const dateRange = ref({ preset: '7d', from: null, to: null })
const isExporting = ref(false)

const rows = computed(() => reportsStore.inventory)
const isLoading = computed(() => reportsStore.isLoading.inventory)
const error = computed(() => reportsStore.errors.inventory)
const isInitialLoading = computed(() => isLoading.value && rows.value.length === 0)

const totals = computed(() =>
  rows.value.reduce(
    (accumulator, row) => ({
      retail: accumulator.retail + Number(row.retail_value ?? 0),
      cost:
        accumulator.cost +
        (row.cost_value === null || row.cost_value === undefined ? 0 : Number(row.cost_value)),
      units: accumulator.units + Number(row.stock ?? 0),
      missingCosts:
        accumulator.missingCosts +
        (row.cost_value === null || row.cost_value === undefined ? 1 : 0),
    }),
    { retail: 0, cost: 0, units: 0, missingCosts: 0 },
  ),
)
const retailLabel = computed(() => formatSaleAmount(totals.value.retail))
const productsWithCost = computed(() => Math.max(rows.value.length - totals.value.missingCosts, 0))
const costLabel = computed(() =>
  productsWithCost.value === 0 ? '—' : formatSaleAmount(totals.value.cost),
)
const costCoverageLabel = computed(() =>
  formatCostCoverage(productsWithCost.value, rows.value.length),
)
const unitsLabel = computed(() => formatCount(totals.value.units))
const productsLabel = computed(() => {
  const count = rows.value.length

  return `${formatCount(count)} ${count === 1 ? 'producto' : 'productos'}`
})
const exceedsLimit = computed(() => rows.value.length > MAX_CSV_ROWS)
const limitMessage = `El resultado supera el máximo de ${formatCount(MAX_CSV_ROWS)} filas; reduce el período.`

function load() {
  return reportsStore.fetchInventory(dateRange.value)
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
      filename: buildReportFilename('reporte-inventario', from, to),
      columns: inventoryCsvColumns,
      rows: rows.value,
    })

    if (!outcome.ok) {
      toast.warning(outcome.message)
      return
    }

    toast.success('Reporte de inventario exportado')
  } catch (exportError) {
    console.error('Error al exportar el reporte de inventario:', exportError)
    toast.error('No se pudo exportar el reporte de inventario')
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
    <div class="grid gap-3 sm:grid-cols-3">
      <KpiCard
        label="Valor a venta"
        :value="isInitialLoading ? null : retailLabel"
        :hint="productsLabel"
        :icon="Tags"
        :is-loading="isInitialLoading"
      />
      <KpiCard
        label="Valor a costo"
        :value="isInitialLoading ? null : costLabel"
        :hint="costCoverageLabel"
        :icon="Wallet"
        :is-loading="isInitialLoading"
      />
      <KpiCard
        label="Unidades en stock"
        :value="isInitialLoading ? null : unitsLabel"
        hint="Solo unidades disponibles"
        :icon="Boxes"
        :is-loading="isInitialLoading"
      />
    </div>
    <p class="text-muted-foreground text-[11px]">
      Foto actual del inventario: el período seleccionado solo afecta las unidades vendidas y la
      rotación.
    </p>
    <ReportTable
      :columns="inventoryReportColumns"
      :rows="rows"
      :is-loading="isLoading"
      :error="error"
      :initial-sorting="{ key: 'product_name', direction: 'asc' }"
      row-key="product_id"
      empty-title="No hay productos activos"
      empty-description="Los productos activos y su inventario aparecerán aquí."
    >
      <template #cell-status="{ row }">
        <Badge variant="outline" :class="[getInventoryStatusMeta(row.status).class, 'text-[11px]']">
          {{ getInventoryStatusMeta(row.status).label }}
        </Badge>
      </template>
    </ReportTable>
  </div>
</template>
