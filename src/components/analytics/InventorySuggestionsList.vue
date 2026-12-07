<script setup>
import { Skeleton } from '@/components/ui/skeleton'
import { formatCount, formatCoverageDays, formatDaysSinceLastSale } from '@/utils/analytics'

const props = defineProps({
  kind: { type: String, default: 'stale' },
  items: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  error: { type: String, default: null },
})

function formatUnits(count) {
  const total = Number(count) || 0
  return `${formatCount(total)} ${total === 1 ? 'unidad' : 'unidades'}`
}
</script>

<template>
  <div v-if="props.isLoading && props.items.length === 0" class="space-y-4 py-2">
    <div v-for="i in 5" :key="i" class="flex items-center justify-between gap-4">
      <div class="space-y-2">
        <Skeleton class="h-3.5 w-40" />
        <Skeleton class="h-3 w-28" />
      </div>
      <Skeleton class="h-5 w-16 rounded-full" />
    </div>
  </div>
  <p v-else-if="props.error" class="text-destructive py-8 text-center text-xs">
    {{ props.error }}
  </p>
  <div v-else-if="props.items.length === 0" class="py-8 text-center">
    <p class="text-sm font-medium">
      {{
        props.kind === 'stale'
          ? 'Todos los productos tuvieron ventas'
          : 'Todo con cobertura suficiente'
      }}
    </p>
    <p class="text-muted-foreground mt-1 text-[11px]">No hay productos para mostrar</p>
  </div>
  <ul v-else class="divide-border/60 divide-y">
    <li
      v-for="item in props.items"
      :key="item.product_id"
      class="flex items-center justify-between gap-4 py-2.5"
    >
      <div class="min-w-0">
        <p class="truncate text-xs font-medium" :title="item.product_name">
          {{ item.product_name }}
        </p>
        <p class="text-muted-foreground mt-0.5 truncate text-[11px]">
          {{ item.category }} · {{ formatUnits(item.stock) }} en stock
        </p>
      </div>
      <div
        v-if="props.kind === 'stale'"
        class="text-muted-foreground shrink-0 text-right text-[11px]"
      >
        Última venta: {{ formatDaysSinceLastSale(item.days_since_last_sale) }}
      </div>
      <div v-else class="shrink-0 text-right">
        <p class="text-[11px] font-medium">Pedir {{ formatCount(item.suggested_qty) }}</p>
        <p class="text-muted-foreground text-[11px]">
          Cobertura {{ formatCoverageDays(item.coverage_days) }}
        </p>
      </div>
    </li>
  </ul>
</template>
