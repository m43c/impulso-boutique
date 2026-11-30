<script setup>
import { computed, nextTick, ref, watch } from 'vue'
import { useMediaQuery } from '@vueuse/core'
import {
  ArrowDown,
  ArrowUp,
  ArrowUpDown,
  ChevronDown,
  ChevronLeft,
  ChevronRight,
  CircleAlert,
  History,
  Loader2,
  RefreshCw,
  Search,
  SearchX,
  X,
} from '@lucide/vue'
import { FlexRender, useTable } from '@tanstack/vue-table'
import { Button } from '@/components/ui/button'
import { Card, CardContent } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Skeleton } from '@/components/ui/skeleton'
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table'
import { Tooltip, TooltipContent, TooltipProvider, TooltipTrigger } from '@/components/ui/tooltip'
import DateRangeFilter from '@/components/common/DateRangeFilter.vue'
import TableFacetedFilters from '@/components/common/TableFacetedFilters.vue'
import TableSortDropdown from '@/components/common/TableSortDropdown.vue'
import { features } from '@/components/common/tableFeatures'
import CashClosingBreakdown from '@/components/cash/closing/CashClosingBreakdown.vue'
import { cashClosingsColumns } from '@/components/cash/columns'
import { cashDifferenceClass, formatCashAmount, formatCashDifference } from '@/utils/cash'
import { formatDateTime } from '@/utils/date'

const props = defineProps({
  rows: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  error: { type: String, default: null },
  search: { type: String, default: '' },
  dateRange: {
    type: Object,
    default: () => ({ preset: 'all', from: null, to: null }),
  },
  facets: { type: Object, default: null },
  sorting: { type: Array, default: () => [] },
  columnFilters: { type: Array, default: () => [] },
  pageIndex: { type: Number, default: 0 },
  pageSize: { type: Number, default: 10 },
  pageCount: { type: Number, default: 0 },
})

const emit = defineEmits([
  'search-input',
  'clear-search',
  'refresh',
  'retry',
  'sorting-change',
  'column-filters-change',
  'pagination-change',
  'date-range-change',
])

const isDesktop = useMediaQuery('(min-width: 768px)')
const inputRef = ref(null)

const cashPresets = [
  { value: 'all', label: 'Todo' },
  { value: '7d', label: 'Últimos 7 días' },
  { value: '30d', label: 'Últimos 30 días' },
  { value: 'today', label: 'Hoy' },
  { value: 'yesterday', label: 'Ayer' },
]

const sortOptions = [
  { label: 'Fecha: más recientes', columnId: 'created_at', desc: true },
  { label: 'Fecha: más antiguos', columnId: 'created_at', desc: false, separator: true },
  { label: 'Diferencia: mayor a menor', columnId: 'difference', desc: true },
  { label: 'Diferencia: menor a mayor', columnId: 'difference', desc: false, separator: true },
  { label: 'Esperado: mayor a menor', columnId: 'expected_cash', desc: true },
  { label: 'Esperado: menor a mayor', columnId: 'expected_cash', desc: false, separator: true },
  { label: 'Contado: mayor a menor', columnId: 'counted_cash', desc: true },
  { label: 'Contado: menor a mayor', columnId: 'counted_cash', desc: false },
]

const filterableColumns = [{ columnId: 'profile_id', label: 'Responsable' }]

const serverFacetGroups = computed(() => {
  if (!props.facets) {
    return null
  }

  return [{ columnId: 'profile_id', options: props.facets.profile ?? [] }]
})

const tableState = computed(() => ({
  sorting: props.sorting,
  columnFilters: props.columnFilters,
  pagination: {
    pageIndex: props.pageIndex,
    pageSize: props.pageSize,
  },
}))

const table = useTable({
  features,
  get data() {
    return props.rows
  },
  columns: cashClosingsColumns,
  enableMultiSort: false,
  initialState: {
    sorting: [{ id: 'created_at', desc: true }],
  },
  state: tableState,
  manualPagination: true,
  manualSorting: true,
  manualFiltering: true,
  pageCount: computed(() => props.pageCount),
  onSortingChange: (updater) => emit('sorting-change', updater),
  onColumnFiltersChange: (updater) => emit('column-filters-change', updater),
  onPaginationChange: (updater) => emit('pagination-change', updater),
})

const hasSearch = computed(() => props.search.trim().length > 0)

const hasActiveFilters = computed(
  () =>
    filterableColumns.reduce((total, { columnId }) => {
      const value = table.getColumn(columnId)?.getFilterValue()

      return total + (Array.isArray(value) ? value.length : 0)
    }, 0) > 0,
)

const hasQuery = computed(() => hasSearch.value || hasActiveFilters.value)
const isAllDateRange = computed(() => (props.dateRange?.preset ?? 'all') === 'all')

const emptyTitle = computed(() => {
  if (hasQuery.value) {
    return 'No se encontraron cierres'
  }

  return isAllDateRange.value
    ? 'Aún no hay cierres de caja'
    : 'No hay cierres en el rango seleccionado'
})

const emptyDescription = computed(() => {
  if (hasQuery.value) {
    return 'Ajusta los filtros o la búsqueda.'
  }

  return isAllDateRange.value
    ? 'Los cierres diarios aparecerán aquí.'
    : 'Prueba con otro rango de fechas.'
})

const expandedRows = ref({})

function isExpanded(row) {
  return !!expandedRows.value[row.id]
}

function toggleRow(row) {
  expandedRows.value = { ...expandedRows.value, [row.id]: !expandedRows.value[row.id] }
}

watch(
  () => props.rows,
  () => {
    expandedRows.value = {}
  },
)

function clearAll() {
  table.resetColumnFilters()
  table.setPageIndex(0)

  if (hasSearch.value) {
    emit('clear-search')
  }
}

function handleClearSearch() {
  emit('clear-search')
  nextTick(() => inputRef.value?.$el?.focus?.())
}

function sortIcon(column) {
  if (!column.getCanSort()) {
    return null
  }

  const state = column.getIsSorted()

  if (state === 'asc') {
    return ArrowUp
  }

  if (state === 'desc') {
    return ArrowDown
  }

  return ArrowUpDown
}
</script>

<template>
  <TooltipProvider :delay-duration="200">
    <div
      class="flex min-h-0 w-full min-w-0 flex-1 flex-col gap-4 lg:h-[calc(100dvh-8rem)] lg:flex-none lg:overflow-hidden"
    >
      <!-- Error message -->
      <div v-if="error" class="flex flex-1 flex-col items-center justify-center text-center">
        <div class="bg-destructive/10 text-destructive mb-3 rounded-full p-3">
          <CircleAlert />
        </div>
        <h3 class="text-sm font-semibold">{{ error }}</h3>
        <p class="text-muted-foreground mt-1 mb-2 max-w-sm text-xs">Inténtalo nuevamente</p>
        <Button variant="outline" size="sm" :disabled="isLoading" @click="emit('retry')">
          <Loader2 v-if="isLoading" class="animate-spin" />
          <span class="lg:text-xs">Reintentar</span>
        </Button>
      </div>
      <template v-else>
        <!-- Toolbar -->
        <div class="flex shrink-0 flex-wrap items-center justify-between gap-2.5 lg:flex-nowrap">
          <slot name="toolbar-start" />
          <!-- Search -->
          <div class="relative w-full lg:w-auto lg:min-w-0 lg:flex-1">
            <Search class="text-muted-foreground absolute top-2 left-2.5 h-4 w-4" />
            <Input
              ref="inputRef"
              :model-value="search"
              placeholder="Buscar por nota o usuario..."
              class="h-8 pr-8 pl-8 text-[13px]! text-ellipsis lg:text-xs!"
              @update:model-value="emit('search-input', $event)"
            />
            <Button
              v-if="search"
              variant="ghost"
              size="icon"
              class="absolute top-1 right-1 h-6 w-6 rounded-full"
              aria-label="Limpiar búsqueda"
              @click="handleClearSearch"
            >
              <X class="h-3.5 w-3.5" />
            </Button>
          </div>
          <!-- Date range -->
          <DateRangeFilter
            :model-value="dateRange"
            :presets="cashPresets"
            @update:model-value="emit('date-range-change', $event)"
          />
          <!-- Refresh button -->
          <Tooltip>
            <TooltipTrigger as-child>
              <Button
                variant="outline"
                size="sm"
                class="shrink-0 p-2!"
                :disabled="isLoading"
                aria-label="Actualizar cierres"
                @click="emit('refresh')"
              >
                <RefreshCw class="h-4 w-4" :class="{ 'animate-spin': isLoading }" />
              </Button>
            </TooltipTrigger>
            <TooltipContent><p>Actualizar cierres</p></TooltipContent>
          </Tooltip>
          <!-- Filters -->
          <TableFacetedFilters
            :table="table"
            :filterable-columns="filterableColumns"
            :facets="serverFacetGroups"
          />
          <!-- Sorting button (mobile view) -->
          <TableSortDropdown v-if="!isDesktop" :table="table" :options="sortOptions" />
        </div>
        <!-- Desktop view -->
        <div
          v-if="isDesktop"
          class="flex min-h-0 min-w-0 flex-1 flex-col overflow-hidden rounded-md border"
        >
          <div class="relative isolate flex-1 overflow-auto">
            <!-- Table -->
            <Table class="border-separate border-spacing-0">
              <TableHeader class="sticky top-0 z-10">
                <TableRow v-for="headerGroup in table.getHeaderGroups()" :key="headerGroup.id">
                  <TableHead
                    v-for="header in headerGroup.headers"
                    :key="header.id"
                    :class="[
                      header.column.getCanSort() ? 'cursor-pointer select-none' : '',
                      header.column.columnDef.meta?.cellClass || '',
                      'bg-background/95 border-b backdrop-blur',
                    ]"
                    @click="header.column.getToggleSortingHandler()?.($event)"
                  >
                    <div
                      class="flex items-center gap-1"
                      :class="header.column.columnDef.meta?.headerClass || 'justify-start'"
                    >
                      <FlexRender v-if="!header.isPlaceholder" :header="header" />
                      <component
                        :is="sortIcon(header.column)"
                        v-if="sortIcon(header.column)"
                        class="h-3.5 w-3.5"
                      />
                    </div>
                  </TableHead>
                  <TableHead class="bg-background/95 w-8 border-b px-2 backdrop-blur" />
                </TableRow>
              </TableHeader>
              <TableBody>
                <template v-if="isLoading">
                  <TableRow v-for="row in pageSize" :key="`sk-${row}`">
                    <TableCell
                      v-for="col in cashClosingsColumns"
                      :key="col.id || col.accessorKey"
                      :class="[col.meta?.cellClass || '', 'border-b']"
                    >
                      <Skeleton :class="col.meta?.skeletonClass || 'h-4 w-16'" />
                    </TableCell>
                    <TableCell class="w-8 border-b px-2">
                      <Skeleton class="h-4 w-4" />
                    </TableCell>
                  </TableRow>
                </template>
                <template v-else-if="table.getRowModel().rows?.length">
                  <template v-for="row in table.getRowModel().rows" :key="row.id">
                    <TableRow>
                      <TableCell
                        v-for="cell in row.getAllCells()"
                        :key="cell.id"
                        :class="[cell.column.columnDef.meta?.cellClass || '', 'border-b']"
                      >
                        <FlexRender :cell="cell" />
                      </TableCell>
                      <!-- Expand button -->
                      <TableCell class="w-8 border-b px-2">
                        <Button
                          variant="ghost"
                          size="icon"
                          class="h-6 w-6"
                          :aria-expanded="isExpanded(row)"
                          :aria-label="isExpanded(row) ? 'Ocultar detalle' : 'Ver detalle'"
                          @click="toggleRow(row)"
                        >
                          <ChevronRight
                            class="h-4 w-4 transition-transform"
                            :class="{ 'rotate-90': isExpanded(row) }"
                          />
                        </Button>
                      </TableCell>
                    </TableRow>
                    <!-- Closing details -->
                    <TableRow v-if="isExpanded(row)" class="hover:bg-transparent">
                      <TableCell
                        :colspan="row.getAllCells().length + 1"
                        class="bg-muted/30 border-b px-4 py-3"
                      >
                        <CashClosingBreakdown :closing="row.original" layout="grid" />
                      </TableCell>
                    </TableRow>
                  </template>
                </template>
              </TableBody>
            </Table>
            <!-- Empty state -->
            <div
              v-if="!isLoading && !table.getRowModel().rows?.length"
              class="absolute inset-x-0 top-10 bottom-0 flex flex-col items-center justify-center px-6 text-center"
            >
              <div class="bg-muted text-muted-foreground mb-2 rounded-full p-3">
                <SearchX v-if="hasQuery" class="h-9 w-9" />
                <History v-else class="h-8 w-8" />
              </div>
              <h3 class="text-xs font-semibold">{{ emptyTitle }}</h3>
              <p class="text-muted-foreground max-w-xs text-xs">{{ emptyDescription }}</p>
              <Button
                v-if="hasQuery"
                variant="outline"
                size="sm"
                class="mt-3 text-xs"
                @click="clearAll"
              >
                {{ hasSearch ? 'Limpiar búsqueda' : 'Limpiar filtros' }}
              </Button>
            </div>
          </div>
        </div>
        <!-- Mobile view -->
        <div v-else class="flex min-h-0 flex-1 flex-col gap-4">
          <!-- Skeleton -->
          <template v-if="isLoading">
            <Card v-for="c in pageSize" :key="`sk-m-${c}`" class="py-0">
              <CardContent class="flex flex-col gap-2 p-4">
                <Skeleton class="h-4 w-52" />
                <Skeleton class="h-4 w-56" />
                <Skeleton class="h-4 w-60" />
                <div class="flex justify-between">
                  <Skeleton class="h-4 w-24" />
                  <Skeleton class="h-4 w-24" />
                </div>
                <div class="flex justify-between">
                  <Skeleton class="h-4 w-24" />
                  <Skeleton class="h-4 w-24" />
                </div>
                <div class="flex justify-between">
                  <Skeleton class="h-4 w-24" />
                  <Skeleton class="h-4 w-10" />
                </div>
                <Skeleton class="h-4 w-72" />
                <div class="flex justify-between">
                  <Skeleton class="h-4 w-28" />
                  <Skeleton class="h-4 w-4" />
                </div>
              </CardContent>
            </Card>
          </template>
          <!-- Info -->
          <template v-else-if="table.getRowModel().rows?.length">
            <Card v-for="row in table.getRowModel().rows" :key="row.id" class="py-0">
              <CardContent class="flex flex-col gap-2 p-4 text-xs">
                <!-- Date -->
                <div class="flex min-w-0 items-center gap-2">
                  <span class="text-muted-foreground shrink-0">Fecha:</span>
                  <span>{{ formatDateTime(row.original.created_at) }}</span>
                </div>
                <!-- Period from -->
                <div class="flex min-w-0 items-center gap-2">
                  <span class="text-muted-foreground shrink-0">Período desde:</span>
                  <span :class="!row.original.period_start ? 'text-muted-foreground italic' : ''">
                    {{
                      row.original.period_start
                        ? formatDateTime(row.original.period_start)
                        : 'Inicio'
                    }}
                  </span>
                </div>
                <!-- In charge -->
                <div class="flex min-w-0 items-baseline gap-2">
                  <span class="text-muted-foreground shrink-0">Responsable:</span>
                  <Tooltip>
                    <TooltipTrigger as-child>
                      <button class="min-w-0 flex-1 truncate text-left">
                        {{ row.original.profile_name || 'Usuario inactivo' }}
                      </button>
                    </TooltipTrigger>
                    <TooltipContent>
                      <p>{{ row.original.profile_name || 'Usuario inactivo' }}</p>
                    </TooltipContent>
                  </Tooltip>
                </div>
                <!-- Expected cash -->
                <div class="flex min-w-0 items-center justify-between gap-2 font-medium">
                  <span>Esperado</span>
                  <span class="font-mono">{{ formatCashAmount(row.original.expected_cash) }}</span>
                </div>
                <!-- Counted cash -->
                <div class="flex min-w-0 items-center justify-between gap-2 font-medium">
                  <span>Contado</span>
                  <span class="font-mono">{{ formatCashAmount(row.original.counted_cash) }}</span>
                </div>
                <!-- Difference -->
                <div class="flex min-w-0 items-center justify-between gap-2 font-medium">
                  <span>Diferencia</span>
                  <span class="font-mono" :class="cashDifferenceClass(row.original.difference)">
                    {{ formatCashDifference(row.original.difference) }}
                  </span>
                </div>
                <!-- Note -->
                <div class="flex min-w-0 items-baseline gap-2">
                  <span class="text-muted-foreground shrink-0">Nota:</span>
                  <Tooltip v-if="row.original.note">
                    <TooltipTrigger as-child>
                      <button class="min-w-0 flex-1 truncate text-left">
                        {{ row.original.note }}
                      </button>
                    </TooltipTrigger>
                    <TooltipContent class="max-w-xs">
                      <p class="wrap-break-word whitespace-pre-wrap">
                        {{ row.original.note }}
                      </p>
                    </TooltipContent>
                  </Tooltip>
                  <span v-else class="text-muted-foreground italic">Sin nota</span>
                </div>
                <!-- Closing details -->
                <div class="border-border/60 mt-1 border-t pt-3">
                  <button
                    type="button"
                    class="text-muted-foreground hover:text-foreground flex w-full items-center justify-between gap-2 text-xs font-medium transition"
                    :aria-expanded="isExpanded(row)"
                    :aria-controls="`breakdown-${row.id}`"
                    @click="toggleRow(row)"
                  >
                    <span>Detalle del cierre</span>
                    <ChevronDown
                      class="h-4 w-4 transition-transform"
                      :class="{ 'rotate-180': isExpanded(row) }"
                    />
                  </button>
                  <CashClosingBreakdown
                    v-if="isExpanded(row)"
                    :id="`breakdown-${row.id}`"
                    :closing="row.original"
                    class="mt-3"
                  />
                </div>
              </CardContent>
            </Card>
          </template>
          <!-- Empty state -->
          <div
            v-if="!isLoading && !table.getRowModel().rows?.length"
            class="flex flex-1 flex-col items-center justify-center px-6 text-center"
          >
            <div class="bg-muted text-muted-foreground mb-2 rounded-full p-3">
              <SearchX v-if="hasQuery" class="w-i h-8" />
              <History v-else class="h-8 w-8" />
            </div>
            <h3 class="text-sm font-semibold">{{ emptyTitle }}</h3>
            <p class="text-muted-foreground max-w-xs text-xs">{{ emptyDescription }}</p>
            <Button
              v-if="hasQuery"
              variant="outline"
              size="sm"
              class="mt-3 text-xs"
              @click="clearAll"
            >
              {{ hasSearch ? 'Limpiar búsqueda' : 'Limpiar filtros' }}
            </Button>
          </div>
        </div>
        <!-- Pagination -->
        <div
          v-if="!isLoading && rows.length && pageCount > 1"
          class="flex shrink-0 items-center justify-between pb-4 lg:pb-0"
        >
          <p class="text-muted-foreground text-xs">
            Página {{ pageIndex + 1 }} de {{ Math.max(pageCount, 1) }}
          </p>
          <div class="flex items-center justify-center gap-2">
            <Button
              variant="outline"
              size="sm"
              :disabled="pageIndex <= 0"
              class="gap-0.5"
              @click="emit('pagination-change', { pageIndex: pageIndex - 1, pageSize })"
            >
              <ChevronLeft class="mt-0.5 h-4 w-4" />
              <span class="pr-1 text-xs">Anterior</span>
            </Button>
            <Button
              variant="outline"
              size="sm"
              :disabled="pageIndex >= pageCount - 1"
              class="gap-0.5"
              @click="emit('pagination-change', { pageIndex: pageIndex + 1, pageSize })"
            >
              <span class="ml-1 text-xs">Siguiente</span>
              <ChevronRight class="mt-0.5 h-4 w-4" />
            </Button>
          </div>
        </div>
      </template>
    </div>
  </TooltipProvider>
</template>
