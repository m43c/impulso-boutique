<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { toast } from 'vue-sonner'
import ReportTable from '@/components/reports/ReportTable.vue'
import ReportToolbar from '@/components/reports/ReportToolbar.vue'
import {
  sellersCsvColumns,
  sellersReportColumns,
} from '@/components/reports/columns'
import { useReportsStore } from '@/stores/reports'
import { formatCount } from '@/utils/analytics'
import { MAX_CSV_ROWS, exportCsv } from '@/utils/csv'
import { buildReportFilename, resolveReportDateRange } from '@/utils/reports'

const reportsStore = useReportsStore()

const dateRange = ref({ preset: '7d', from: null, to: null })
const isExporting = ref(false)

const rows = computed(() => reportsStore.sellers)
const isLoading = computed(() => reportsStore.isLoading.sellers)
const error = computed(() => reportsStore.errors.sellers)
const isInitialLoading = computed(() => isLoading.value && rows.value.length === 0)
const exceedsLimit = computed(() => rows.value.length > MAX_CSV_ROWS)
const limitMessage = `El resultado supera el máximo de ${formatCount(MAX_CSV_ROWS)} filas; reduce el período.`

function load() {
  return reportsStore.fetchSellers(dateRange.value)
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
      filename: buildReportFilename('reporte-vendedores', from, to),
      columns: sellersCsvColumns,
      rows: rows.value,
    })

    if (!outcome.ok) {
      toast.warning(outcome.message)
      return
    }

    toast.success('Reporte de vendedores exportado')
  } catch (exportError) {
    console.error('Error al exportar el reporte de vendedores:', exportError)
    toast.error('No se pudo exportar el reporte de vendedores')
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

    <p class="text-muted-foreground text-[11px]">
      Solo se incluyen ventas cobradas; las ventas de cambio no suman en los montos.
    </p>

    <ReportTable
      :columns="sellersReportColumns"
      :rows="rows"
      :is-loading="isLoading"
      :error="error"
      :initial-sorting="{ key: 'sales_amount', direction: 'desc' }"
      row-key="profile_id"
      empty-title="No hay ventas de vendedores"
      empty-description="Los vendedores con ventas en el período aparecerán aquí."
    />
  </div>
</template>
