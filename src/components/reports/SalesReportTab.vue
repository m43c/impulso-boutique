<script setup>
import { computed, onMounted, ref, watch } from 'vue'
import { useMediaQuery } from '@vueuse/core'
import { toast } from 'vue-sonner'
import { Banknote, ChevronLeft, ChevronRight, RefreshCw, Undo2, Wallet } from '@lucide/vue'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table'
import KpiCard from '@/components/analytics/KpiCard.vue'
import ReportToolbar from '@/components/reports/ReportToolbar.vue'
import { getReportPaymentStyle, salesCsvColumns } from '@/components/reports/columns'
import { useServerTable } from '@/composables/useServerTable'
import { useReportsStore } from '@/stores/reports'
import { formatCount } from '@/utils/analytics'
import { MAX_CSV_ROWS, exportCsv } from '@/utils/csv'
import { formatDateTimeLaPaz } from '@/utils/date'
import {
  REPORT_PAYMENT_METHODS,
  buildReportFilename,
  resolveReportDateRange,
} from '@/utils/reports'
import { formatPaymentMethod, formatSaleAmount } from '@/utils/sales'

const reportsStore = useReportsStore()
const isDesktop = useMediaQuery('(min-width: 768px)')

const sellerId = ref('all')
const paymentMethod = ref('all')
const isExporting = ref(false)

const pageSize = computed(() => (isDesktop.value ? 15 : 10))

function buildSalesParams(state) {
  const { from, to } = resolveReportDateRange(state.dateRange)

  return {
    p_from: from ? from.toISOString() : null,
    p_to: to ? to.toISOString() : null,
    p_profile_ids: sellerId.value !== 'all' ? [sellerId.value] : null,
    p_payment_methods: paymentMethod.value !== 'all' ? [paymentMethod.value] : null,
    p_page_index: state.pageIndex,
    p_page_size: state.pageSize,
  }
}

const table = useServerTable({
  fetcher: (params) => reportsStore.fetchSalesPage(params),
  buildParams: buildSalesParams,
  pageSize,
  initialSorting: [{ id: 'created_at', desc: true }],
  initialDateRange: { preset: '7d', from: null, to: null },
  errorMessage: 'No se pudo cargar el reporte de ventas',
})

const rows = table.rows
const isLoading = table.isLoading
const error = table.error
const pageIndex = table.pageIndex
const pageCount = table.pageCount
const totalCount = table.totalCount

const dateRange = computed({
  get: () => table.dateRange.value,
  set: (value) => table.setDateRange(value),
})

const totals = computed(
  () =>
    table.totals.value ?? {
      sales_count: 0,
      charged_amount: 0,
      refunded_amount: 0,
      net_amount: 0,
    },
)

const isInitialLoading = computed(
  () => isLoading.value && rows.value.length === 0 && totalCount.value === 0,
)

const chargedLabel = computed(() => formatSaleAmount(totals.value.charged_amount ?? 0))
const refundedLabel = computed(() => formatSaleAmount(totals.value.refunded_amount ?? 0))
const netLabel = computed(() => formatSaleAmount(totals.value.net_amount ?? 0))
const salesCountLabel = computed(() => {
  const count = Number(totals.value.sales_count ?? 0)

  return `${formatCount(count)} ${count === 1 ? 'venta' : 'ventas'}`
})
const recordsLabel = computed(() => {
  const count = Number(totalCount.value ?? 0)

  return `${formatCount(count)} ${count === 1 ? 'registro' : 'registros'}`
})

const exceedsLimit = computed(() => Number(totalCount.value ?? 0) > MAX_CSV_ROWS)
const limitMessage = `El rango supera el máximo de ${formatCount(MAX_CSV_ROWS)} ventas; reduce el período.`

const emptyDescription = computed(() =>
  sellerId.value !== 'all' || paymentMethod.value !== 'all'
    ? 'Ajusta los filtros o el período.'
    : 'Las ventas aparecerán aquí cuando existan registros.',
)

function reloadFromFirstPage() {
  if (table.pageIndex.value !== 0) {
    table.setPageIndex(0)
    return
  }

  table.refresh()
}

watch([sellerId, paymentMethod], reloadFromFirstPage)

async function handleExport() {
  if (exceedsLimit.value) {
    toast.warning(limitMessage)
    return
  }

  isExporting.value = true

  try {
    const params = buildSalesParams({
      dateRange: table.dateRange.value,
      pageIndex: 0,
      pageSize: MAX_CSV_ROWS,
    })
    const result = await reportsStore.fetchSalesPage(params)

    if (result.totalCount > MAX_CSV_ROWS) {
      toast.warning(limitMessage)
      return
    }

    const { from, to } = resolveReportDateRange(table.dateRange.value)
    const outcome = exportCsv({
      filename: buildReportFilename('reporte-ventas', from, to),
      columns: salesCsvColumns,
      rows: result.rows,
    })

    if (!outcome.ok) {
      toast.warning(outcome.message)
      return
    }

    toast.success('Reporte de ventas exportado')
  } catch (exportError) {
    console.error('Error al exportar el reporte de ventas:', exportError)
    toast.error('No se pudo exportar el reporte de ventas')
  } finally {
    isExporting.value = false
  }
}

onMounted(() => {
  table.load()
  reportsStore.fetchSellerOptions()
})
</script>

<template>
  <div class="flex flex-col gap-3">
    <ReportToolbar
      v-model:date-range="dateRange"
      :is-exporting="isExporting"
      @export="handleExport"
    >
      <!-- Sellers -->
      <Select v-model="sellerId">
        <SelectTrigger class="h-8! w-42 text-xs" aria-label="Filtrar por vendedor">
          <SelectValue placeholder="Todos los vendedores" />
        </SelectTrigger>
        <SelectContent>
          <SelectItem value="all">Todos los vendedores</SelectItem>
          <SelectItem
            v-for="option in reportsStore.sellerOptions"
            :key="option.value"
            :value="option.value"
          >
            {{ option.label }}
          </SelectItem>
        </SelectContent>
      </Select>
      <!-- Methods -->
      <Select v-model="paymentMethod">
        <SelectTrigger class="h-8! w-38 text-xs" aria-label="Filtrar por método de pago">
          <SelectValue placeholder="Todos los métodos" />
        </SelectTrigger>
        <SelectContent>
          <SelectItem value="all">Todos los métodos</SelectItem>
          <SelectItem
            v-for="option in REPORT_PAYMENT_METHODS"
            :key="option.value"
            :value="option.value"
          >
            {{ option.label }}
          </SelectItem>
        </SelectContent>
      </Select>
    </ReportToolbar>
    <!-- Limit message -->
    <p v-if="exceedsLimit" class="text-xs text-amber-500">{{ limitMessage }}</p>
    <!-- KPIs cards -->
    <div class="grid gap-3 sm:grid-cols-3">
      <KpiCard
        label="Cobrado"
        :value="isInitialLoading ? null : chargedLabel"
        :hint="salesCountLabel"
        :icon="Banknote"
        :is-loading="isInitialLoading"
      />
      <KpiCard
        label="Reembolsos"
        :value="isInitialLoading ? null : refundedLabel"
        hint="Atribuidos a la venta original"
        :icon="Undo2"
        :is-loading="isInitialLoading"
      />
      <KpiCard
        label="Neto"
        :value="isInitialLoading ? null : netLabel"
        hint="Cobrado menos reembolsos"
        :icon="Wallet"
        :is-loading="isInitialLoading"
      />
    </div>
    <!-- Refund message -->
    <p class="text-muted-foreground text-[11px]">
      Los reembolsos se atribuyen a la venta original. Las ventas de cambio se muestran como
      “Cambio” y no se incluyen en los totales.
    </p>
    <!-- Table -->
    <Card class="gap-0 overflow-hidden rounded-md p-0 shadow-sm">
      <div class="overflow-x-auto">
        <Table class="text-xs">
          <TableHeader>
            <TableRow class="hover:bg-transparent">
              <TableHead>Fecha</TableHead>
              <TableHead>Cajero</TableHead>
              <TableHead>Método</TableHead>
              <TableHead class="text-right">Total</TableHead>
              <TableHead class="text-right">Reembolsado</TableHead>
              <TableHead class="text-right">Neto</TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            <template v-if="isLoading && rows.length === 0">
              <TableRow v-for="index in 5" :key="`skeleton-${index}`">
                <TableCell><Skeleton class="h-3.5 w-28" /></TableCell>
                <TableCell><Skeleton class="h-3.5 w-24" /></TableCell>
                <TableCell><Skeleton class="h-5 w-16 rounded-full" /></TableCell>
                <TableCell><Skeleton class="ml-auto h-3.5 w-16" /></TableCell>
                <TableCell><Skeleton class="ml-auto h-3.5 w-16" /></TableCell>
                <TableCell><Skeleton class="ml-auto h-3.5 w-16" /></TableCell>
              </TableRow>
            </template>
            <TableRow v-else-if="error">
              <TableCell :colspan="6" class="h-32 text-center">
                <p class="text-destructive text-xs font-medium">{{ error }}</p>
                <Button
                  variant="outline"
                  size="sm"
                  class="mt-2 h-7 text-xs"
                  @click="table.refresh()"
                >
                  <RefreshCw class="h-3.5 w-3.5" />
                  Reintentar
                </Button>
              </TableCell>
            </TableRow>
            <TableRow v-else-if="rows.length === 0">
              <TableCell :colspan="6" class="h-32 text-center">
                <p class="text-sm font-medium">No hay ventas en el período</p>
                <p class="text-muted-foreground mt-1 text-xs">{{ emptyDescription }}</p>
              </TableCell>
            </TableRow>
            <template v-else>
              <TableRow v-for="row in rows" :key="row.sale_id">
                <TableCell>{{ formatDateTimeLaPaz(row.created_at) }}</TableCell>
                <TableCell>{{ row.seller_name?.trim() || '—' }}</TableCell>
                <TableCell>
                  <Badge
                    variant="outline"
                    :class="[getReportPaymentStyle(row.payment_method), 'text-[11px]']"
                  >
                    {{ formatPaymentMethod(row.payment_method) }}
                  </Badge>
                </TableCell>
                <TableCell class="text-right tabular-nums">
                  {{ formatSaleAmount(row.total_amount ?? 0) }}
                </TableCell>
                <TableCell class="text-right tabular-nums">
                  {{
                    Number(row.refunded_amount ?? 0) > 0
                      ? formatSaleAmount(row.refunded_amount)
                      : '—'
                  }}
                </TableCell>
                <TableCell class="text-right font-medium tabular-nums">
                  {{ formatSaleAmount(row.net_amount ?? 0) }}
                </TableCell>
              </TableRow>
            </template>
          </TableBody>
        </Table>
      </div>
      <div
        v-if="!error"
        class="flex flex-wrap items-center justify-between gap-2 border-t px-3 py-2"
      >
        <p class="text-muted-foreground text-[11px]">{{ recordsLabel }}</p>
        <div class="flex items-center gap-2">
          <Button
            variant="outline"
            size="icon"
            class="h-7 w-7"
            aria-label="Página anterior"
            :disabled="pageIndex === 0"
            @click="table.previousPage()"
          >
            <ChevronLeft class="h-3.5 w-3.5" />
          </Button>
          <span class="text-muted-foreground text-[11px]">
            Página {{ pageIndex + 1 }} de {{ pageCount || 1 }}
          </span>
          <Button
            variant="outline"
            size="icon"
            class="h-7 w-7"
            aria-label="Página siguiente"
            :disabled="pageIndex >= pageCount - 1 || pageCount === 0"
            @click="table.nextPage()"
          >
            <ChevronRight class="h-3.5 w-3.5" />
          </Button>
        </div>
      </div>
    </Card>
  </div>
</template>
