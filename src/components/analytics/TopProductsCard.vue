<script setup>
import { computed } from 'vue'
import { Loader2, TrendingUp } from '@lucide/vue'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import { formatCount } from '@/utils/analytics'
import { formatSaleAmount } from '@/utils/sales'

const props = defineProps({
  products: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  error: { type: String, default: null },
  rangeLabel: { type: String, default: '' },
})

const maxUnits = computed(() =>
  Math.max(0, ...props.products.map((product) => Number(product.units_sold ?? 0))),
)

function getBarWidth(product) {
  const units = Number(product.units_sold ?? 0)

  if (!maxUnits.value || units <= 0) {
    return 0
  }

  return Math.max(6, (units / maxUnits.value) * 100)
}

function hasAmount(product) {
  return product.sales_amount !== null && product.sales_amount !== undefined
}
</script>

<template>
  <Card class="gap-3 rounded-md p-0 shadow-sm">
    <CardHeader class="flex flex-row items-start justify-between gap-2 px-4 pt-4">
      <div class="min-w-0">
        <CardTitle class="flex items-center gap-1.5 text-xs">
          <TrendingUp class="h-4 w-4" />
          Top 5 más vendidos
        </CardTitle>
        <p class="text-muted-foreground text-[11px] mt-1.5">{{ props.rangeLabel }}</p>
      </div>
      <Loader2
        v-if="props.isLoading && props.products.length > 0"
        class="text-muted-foreground h-3.5 w-3.5 shrink-0 animate-spin"
      />
    </CardHeader>
    <CardContent class="px-4 pb-4">
      <div v-if="props.isLoading && props.products.length === 0" class="space-y-4">
        <div v-for="i in 5" :key="i" class="space-y-2">
          <div class="flex items-center justify-between gap-3">
            <Skeleton class="h-3.5 w-2/3" />
            <Skeleton class="h-3.5 w-14" />
          </div>
          <Skeleton class="h-1.5 w-full rounded-full" />
        </div>
      </div>
      <div
        v-else-if="props.error"
        class="flex min-h-45 flex-col items-center justify-center rounded-md border border-dashed px-6 text-center"
      >
        <p class="text-destructive text-xs font-medium">{{ props.error }}</p>
        <p class="text-muted-foreground mt-1 text-[11px]">Usa Actualizar para reintentar</p>
      </div>
      <div
        v-else-if="props.products.length === 0"
        class="flex min-h-45 flex-col items-center justify-center rounded-md border border-dashed px-6 text-center"
      >
        <p class="text-sm font-medium">Sin ventas en el período</p>
        <p class="text-muted-foreground mt-1 text-[11px]">Prueba con otro rango de fechas</p>
      </div>
      <div v-else class="space-y-3">
        <div
          v-for="(product, index) in props.products"
          :key="product.product_id"
          class="space-y-1.5"
        >
          <div class="flex items-start justify-between gap-3 text-xs">
            <div class="flex min-w-0 items-start gap-2">
              <span
                class="text-muted-foreground w-4 shrink-0 pt-0.5 text-right font-mono text-[11px]"
              >
                {{ index + 1 }}.
              </span>
              <span class="min-w-0 truncate font-medium" :title="product.product_name">
                {{ product.product_name }}
              </span>
            </div>
            <div class="flex shrink-0 items-center gap-2">
              <span class="text-muted-foreground">{{ formatCount(product.units_sold) }} u.</span>
              <span v-if="hasAmount(product)" class="font-medium">
                {{ formatSaleAmount(product.sales_amount) }}
              </span>
            </div>
          </div>
          <div class="bg-muted h-1.5 overflow-hidden rounded-full">
            <div
              class="h-full rounded-full"
              :style="{
                width: `${getBarWidth(product)}%`,
                backgroundColor: 'var(--chart-1)',
              }"
            />
          </div>
        </div>
      </div>
    </CardContent>
  </Card>
</template>
