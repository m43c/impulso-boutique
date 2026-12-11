<script setup>
import { computed, ref, watch } from 'vue'
import { ArrowDown, ArrowUp, ArrowUpDown, ChevronLeft, ChevronRight, Loader2 } from '@lucide/vue'
import { Button } from '@/components/ui/button'
import { Card } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import {
  Table,
  TableBody,
  TableCell,
  TableHead,
  TableHeader,
  TableRow,
} from '@/components/ui/table'
import { cn } from '@/lib/utils'

const props = defineProps({
  columns: { type: Array, required: true },
  rows: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  error: { type: String, default: null },
  initialSorting: { type: Object, default: null },
  pageSize: { type: Number, default: 10 },
  emptyTitle: { type: String, default: 'Sin datos' },
  emptyDescription: {
    type: String,
    default: 'No hay información para el período seleccionado.',
  },
  rowKey: { type: String, default: null },
})

const sortKey = ref(props.initialSorting?.key ?? null)
const sortDirection = ref(props.initialSorting?.direction ?? 'desc')
const pageIndex = ref(0)

watch(
  () => props.rows,
  () => {
    pageIndex.value = 0
  },
)

watch([sortKey, sortDirection], () => {
  pageIndex.value = 0
})

const sortedRows = computed(() => {
  const key = sortKey.value

  if (!key) {
    return props.rows
  }

  const column = props.columns.find((item) => item.key === key)
  const accessor = column?.sortValue ?? ((row) => row?.[key])
  const direction = sortDirection.value === 'asc' ? 1 : -1

  return [...props.rows].sort((first, second) => {
    const firstValue = accessor(first)
    const secondValue = accessor(second)

    if (firstValue === null || firstValue === undefined) {
      return 1
    }

    if (secondValue === null || secondValue === undefined) {
      return -1
    }

    if (typeof firstValue === 'number' && typeof secondValue === 'number') {
      return (firstValue - secondValue) * direction
    }

    return (
      String(firstValue).localeCompare(String(secondValue), 'es-BO', {
        numeric: true,
        sensitivity: 'base',
      }) * direction
    )
  })
})

const pageCount = computed(() => Math.max(1, Math.ceil(sortedRows.value.length / props.pageSize)))

const pagedRows = computed(() => {
  const start = pageIndex.value * props.pageSize

  return sortedRows.value.slice(start, start + props.pageSize)
})

watch(pageCount, (count) => {
  if (pageIndex.value > count - 1) {
    pageIndex.value = Math.max(count - 1, 0)
  }
})

function toggleSort(column) {
  if (column.sortable === false) {
    return
  }

  if (sortKey.value === column.key) {
    sortDirection.value = sortDirection.value === 'asc' ? 'desc' : 'asc'
    return
  }

  sortKey.value = column.key
  sortDirection.value = column.defaultDirection ?? 'asc'
}

function sortIcon(column) {
  if (column.sortable === false) {
    return null
  }

  if (sortKey.value !== column.key) {
    return ArrowUpDown
  }

  return sortDirection.value === 'asc' ? ArrowUp : ArrowDown
}

function displayValue(column, row) {
  const value = row?.[column.key]

  if (column.format) {
    return column.format(value, row)
  }

  return value === null || value === undefined || value === '' ? '—' : value
}

function rowKeyFor(row, index) {
  return props.rowKey ? row?.[props.rowKey] : index
}
</script>

<template>
  <Card class="gap-0 overflow-hidden rounded-md p-0 shadow-sm">
    <div
      v-if="props.error"
      class="flex min-h-40 flex-col items-center justify-center gap-1 px-6 text-center"
    >
      <p class="text-destructive text-xs font-medium">{{ props.error }}</p>
      <p class="text-muted-foreground text-[11px]">Ajusta los filtros o reintenta.</p>
      <slot name="error-action" />
    </div>
    <template v-else>
      <div
        v-if="props.isLoading && props.rows.length > 0"
        class="text-muted-foreground flex items-center gap-1.5 border-b px-3 py-1.5 text-[11px]"
      >
        <Loader2 class="h-3 w-3 animate-spin" />
        Actualizando…
      </div>
      <div class="overflow-x-auto">
        <Table class="text-xs">
          <TableHeader>
            <TableRow class="hover:bg-transparent">
              <TableHead
                v-for="column in props.columns"
                :key="column.key"
                :class="cn(column.align === 'right' ? 'text-right' : '', column.headerClass)"
              >
                <button
                  v-if="column.sortable !== false"
                  type="button"
                  class="text-muted-foreground hover:text-foreground items-center gap-1 text-xs transition-colors"
                  :class="column.align === 'right' ? 'flex w-full justify-end' : 'inline-flex'"
                  @click="toggleSort(column)"
                >
                  {{ column.header }}
                  <component :is="sortIcon(column)" v-if="sortIcon(column)" class="h-3 w-3" />
                </button>
                <template v-else>{{ column.header }}</template>
              </TableHead>
            </TableRow>
          </TableHeader>
          <TableBody>
            <template v-if="props.isLoading && props.rows.length === 0">
              <TableRow v-for="index in 5" :key="`skeleton-${index}`">
                <TableCell
                  v-for="column in props.columns"
                  :key="column.key"
                  :class="column.align === 'right' ? 'text-right' : ''"
                >
                  <Skeleton
                    class="h-3.5"
                    :class="column.align === 'right' ? 'ml-auto w-16' : 'w-24'"
                  />
                </TableCell>
              </TableRow>
            </template>
            <TableRow v-else-if="pagedRows.length === 0">
              <TableCell :colspan="props.columns.length" class="h-32 text-center">
                <p class="text-sm font-medium">{{ props.emptyTitle }}</p>
                <p class="text-muted-foreground mt-1 text-xs">{{ props.emptyDescription }}</p>
              </TableCell>
            </TableRow>
            <template v-else>
              <TableRow v-for="(row, index) in pagedRows" :key="rowKeyFor(row, index)">
                <TableCell
                  v-for="column in props.columns"
                  :key="column.key"
                  :class="
                    cn(column.align === 'right' ? 'text-right tabular-nums' : '', column.cellClass)
                  "
                >
                  <slot :name="`cell-${column.key}`" :row="row" :value="row?.[column.key]">
                    {{ displayValue(column, row) }}
                  </slot>
                </TableCell>
              </TableRow>
            </template>
          </TableBody>
        </Table>
      </div>
      <div
        v-if="pageCount > 1"
        class="flex flex-wrap items-center justify-between gap-2 border-t px-3 py-2"
      >
        <p class="text-muted-foreground text-[11px]">
          {{ props.rows.length }} {{ props.rows.length === 1 ? 'fila' : 'filas' }}
        </p>
        <div class="flex items-center gap-2">
          <Button
            variant="outline"
            size="icon"
            class="h-7 w-7"
            aria-label="Página anterior"
            :disabled="pageIndex === 0"
            @click="pageIndex -= 1"
          >
            <ChevronLeft class="h-3.5 w-3.5" />
          </Button>
          <span class="text-muted-foreground text-[11px]">
            Página {{ pageIndex + 1 }} de {{ pageCount }}
          </span>
          <Button
            variant="outline"
            size="icon"
            class="h-7 w-7"
            aria-label="Página siguiente"
            :disabled="pageIndex >= pageCount - 1"
            @click="pageIndex += 1"
          >
            <ChevronRight class="h-3.5 w-3.5" />
          </Button>
        </div>
      </div>
    </template>
  </Card>
</template>
