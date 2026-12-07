<script setup>
import { computed } from 'vue'
import { ChartLine, Loader2 } from '@lucide/vue'
import { VisArea, VisAxis, VisXYContainer } from '@unovis/vue'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import {
  ChartContainer,
  ChartCrosshair,
  ChartTooltip,
  ChartTooltipContent,
  componentToString,
} from '@/components/ui/chart'
import RangeToggle from './RangeToggle.vue'
import {
  DASHBOARD_RANGE_OPTIONS,
  buildSalesByDaySeries,
  formatCompactCurrency,
} from '@/utils/analytics'

const props = defineProps({
  data: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  error: { type: String, default: null },
  days: { type: Number, default: 7 },
  rangeOptions: { type: Array, default: () => DASHBOARD_RANGE_OPTIONS },
})

const emit = defineEmits(['update:days'])

const chartConfig = {
  amount: { label: 'Ventas (Bs.)', color: 'var(--chart-1)' },
}

const chartData = computed(() => buildSalesByDaySeries(props.data))
const total = computed(() => chartData.value.reduce((sum, item) => sum + item.amount, 0))
const hasChartData = computed(() => chartData.value.length > 0 && total.value > 0)

const x = (datum) => datum.index
const y = (datum) => datum.amount

function formatX(tick) {
  return chartData.value[Math.round(Number(tick))]?.label ?? ''
}

const xTickValues = computed(() =>
  chartData.value.length <= 10 ? chartData.value.map((item) => item.index) : undefined,
)

function formatY(tick) {
  return formatCompactCurrency(tick)
}

const tooltipTemplate = componentToString(chartConfig, ChartTooltipContent, {
  labelFormatter: (value) => chartData.value[Math.round(Number(value))]?.label ?? '',
})
</script>

<template>
  <Card class="min-w-0 gap-3 rounded-md p-0 shadow-sm">
    <CardHeader class="flex flex-row flex-wrap items-center justify-between gap-2 px-4 pt-4">
      <div class="min-w-0">
        <CardTitle class="flex items-center gap-1.5 text-xs">
          <ChartLine class="h-4 w-4" />
          Ventas por día
        </CardTitle>
        <p class="text-muted-foreground text-[11px] mt-1.5">Últimos {{ props.days }} días</p>
      </div>
      <div class="flex items-center gap-2">
        <Loader2 v-if="props.isLoading" class="text-muted-foreground h-3.5 w-3.5 animate-spin" />
        <RangeToggle
          :model-value="props.days"
          :options="props.rangeOptions"
          @update:model-value="emit('update:days', $event)"
        />
      </div>
    </CardHeader>
    <CardContent class="px-4 pb-4">
      <div v-if="props.isLoading && !hasChartData" class="h-60 space-y-4 pt-2">
        <Skeleton class="h-50 w-full rounded-md" />
        <div class="flex justify-between">
          <Skeleton v-for="i in 6" :key="i" class="h-3 w-10" />
        </div>
      </div>
      <div
        v-else-if="props.error"
        class="flex h-60 flex-col items-center justify-center rounded-md border border-dashed px-6 text-center"
      >
        <p class="text-destructive text-xs font-medium">{{ props.error }}</p>
        <p class="text-muted-foreground mt-1 text-[11px]">Usa Actualizar para reintentar</p>
      </div>
      <div
        v-else-if="!hasChartData"
        class="flex h-60 flex-col items-center justify-center rounded-md border border-dashed px-6 text-center"
      >
        <p class="text-sm font-medium">Sin ventas en el período</p>
        <p class="text-muted-foreground mt-1 text-[11px]">Prueba con otro rango de fechas</p>
      </div>
      <ChartContainer v-else :config="chartConfig" class="h-60 w-full">
        <VisXYContainer
          :data="chartData"
          :margin="{ top: 8, right: 8, bottom: 8, left: 8 }"
          :y-domain="[0, undefined]"
        >
          <VisArea
            :x="x"
            :y="y"
            color="var(--chart-1)"
            :opacity="0.25"
            line
            line-color="var(--chart-1)"
          />
          <VisAxis
            type="x"
            :tick-values="xTickValues"
            :tick-format="formatX"
            :grid-line="false"
            :tick-line="false"
          />
          <VisAxis type="y" :tick-format="formatY" :grid-line="true" :tick-line="false" />
          <ChartCrosshair :template="tooltipTemplate" :color="['var(--chart-1)']" />
          <ChartTooltip />
        </VisXYContainer>
      </ChartContainer>
    </CardContent>
  </Card>
</template>
