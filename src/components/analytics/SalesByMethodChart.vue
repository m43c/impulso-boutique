<script setup>
import { computed } from 'vue'
import { ChartPie, Loader2 } from '@lucide/vue'
import { VisDonut, VisSingleContainer } from '@unovis/vue'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import { ChartContainer } from '@/components/ui/chart'
import { buildSalesByMethodSeries, formatCompactCurrency, formatPercent } from '@/utils/analytics'
import { formatSaleAmount } from '@/utils/sales'

const props = defineProps({
  data: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  error: { type: String, default: null },
  rangeLabel: { type: String, default: '' },
})

const METHOD_COLORS = { cash: '#8b5cf6', qr: '#d946ef' }
const FALLBACK_COLORS = ['#8b5cf6', '#d946ef', '#ec4899', '#f59e0b']

const chartData = computed(() =>
  buildSalesByMethodSeries(props.data).map((item, index) => ({
    ...item,
    color: METHOD_COLORS[item.method] ?? FALLBACK_COLORS[index % FALLBACK_COLORS.length],
  })),
)
const total = computed(() => chartData.value.reduce((sum, item) => sum + item.amount, 0))
const hasChartData = computed(() => chartData.value.length > 0 && total.value > 0)

const chartConfig = computed(() =>
  Object.fromEntries(
    chartData.value.map((item) => [item.method, { label: item.label, color: item.color }]),
  ),
)

const centralLabel = computed(() => formatCompactCurrency(total.value))
const value = (datum) => datum.amount
const color = (datum) => datum.color
</script>

<template>
  <Card class="min-w-0 gap-3 rounded-md p-0 shadow-sm">
    <CardHeader class="flex flex-row items-center justify-between gap-2 px-4 pt-4">
      <div class="min-w-0">
        <CardTitle class="flex items-center gap-1.5 text-xs">
          <ChartPie class="h-4 w-4" />
          Por método de pago
        </CardTitle>
        <p class="text-muted-foreground mt-1.5 text-[11px]">{{ props.rangeLabel }}</p>
      </div>
      <Loader2 v-if="props.isLoading" class="text-muted-foreground h-3.5 w-3.5 animate-spin" />
    </CardHeader>
    <CardContent class="px-4 pb-4">
      <div v-if="props.isLoading && !hasChartData" class="space-y-3 pt-2">
        <Skeleton class="mx-auto h-50 w-50 rounded-full" />
        <Skeleton class="h-3.5 w-full" />
        <Skeleton class="h-3.5 w-3/4" />
      </div>
      <div
        v-else-if="props.error"
        class="flex h-65 flex-col items-center justify-center rounded-md border border-dashed px-6 text-center"
      >
        <p class="text-destructive text-xs font-medium">{{ props.error }}</p>
        <p class="text-muted-foreground mt-1 text-[11px]">Usa Actualizar para reintentar</p>
      </div>
      <div
        v-else-if="!hasChartData"
        class="flex h-65 flex-col items-center justify-center rounded-md border border-dashed px-6 text-center"
      >
        <p class="text-sm font-medium">Sin ventas en el período</p>
        <p class="text-muted-foreground mt-1 text-[11px]">Prueba con otro rango de fechas</p>
      </div>
      <template v-else>
        <ChartContainer :config="chartConfig" class="mx-auto h-50 w-full max-w-60">
          <VisSingleContainer :data="chartData">
            <VisDonut
              :value="value"
              :color="color"
              :arc-width="36"
              :corner-radius="4"
              :pad-angle="0.02"
              :central-label="centralLabel"
              central-sub-label="Ventas"
            />
          </VisSingleContainer>
        </ChartContainer>
        <div class="mt-3 space-y-2">
          <div
            v-for="item in chartData"
            :key="item.method"
            class="flex items-center justify-between gap-3 text-xs"
          >
            <div class="flex min-w-0 items-center gap-2">
              <span
                class="h-2.5 w-2.5 shrink-0 rounded-full"
                :style="{ backgroundColor: item.color }"
              />
              <span class="truncate">{{ item.label }}</span>
            </div>
            <div class="flex shrink-0 items-center gap-2">
              <span class="text-muted-foreground">{{ formatPercent(item.percent) }}</span>
              <span class="font-medium">{{ formatSaleAmount(item.amount) }}</span>
            </div>
          </div>
        </div>
      </template>
    </CardContent>
  </Card>
</template>
