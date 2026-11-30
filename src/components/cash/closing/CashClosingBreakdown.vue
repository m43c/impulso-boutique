<script setup>
import { computed } from 'vue'
import { formatCashAmount } from '@/utils/cash'

const props = defineProps({
  closing: { type: Object, required: true },
  layout: {
    type: String,
    default: 'list',
    validator: (value) => ['list', 'grid'].includes(value),
  },
})

const groups = computed(() => [
  {
    key: 'cash',
    title: 'Efectivo del período',
    items: [
      { key: 'opening', label: 'Apertura', value: props.closing.opening_cash, sign: '', tone: '' },
      {
        key: 'sales',
        label: 'Ventas',
        value: props.closing.cash_sales,
        sign: '+ ',
        tone: 'text-emerald-500',
      },
      {
        key: 'refunds',
        label: 'Reembolsos',
        value: props.closing.cash_refunds,
        sign: '− ',
        tone: 'text-rose-500',
      },
      {
        key: 'deposits',
        label: 'Ingresos',
        value: props.closing.cash_deposits,
        sign: '+ ',
        tone: 'text-emerald-500',
      },
      {
        key: 'withdrawals',
        label: 'Retiros',
        value: props.closing.cash_withdrawals,
        sign: '− ',
        tone: 'text-rose-500',
      },
    ],
  },
  {
    key: 'qr',
    title: 'QR · informativo',
    items: [
      {
        key: 'qr-sales',
        label: 'Ventas QR',
        value: props.closing.qr_sales,
        sign: '+ ',
        tone: 'text-emerald-500',
      },
      {
        key: 'qr-refunds',
        label: 'Reembolsos QR',
        value: props.closing.qr_refunds,
        sign: '− ',
        tone: 'text-rose-500',
      },
    ],
  },
])

function gridStyle(group) {
  return { gridTemplateColumns: `repeat(${group.items.length}, minmax(0, auto))` }
}
</script>

<template>
  <div
    :class="
      layout === 'grid' ? 'flex flex-wrap items-start gap-x-12 gap-y-4' : 'flex flex-col gap-4'
    "
  >
    <section v-for="group in groups" :key="group.key" class="flex min-w-0 flex-col gap-2">
      <h4 class="text-xs font-medium">{{ group.title }}</h4>
      <dl
        :class="layout === 'grid' ? 'grid gap-x-8' : 'flex flex-col gap-2'"
        :style="layout === 'grid' ? gridStyle(group) : undefined"
      >
        <div
          v-for="item in group.items"
          :key="item.key"
          :class="
            layout === 'grid'
              ? 'flex min-w-0 flex-col gap-0.5'
              : 'flex min-w-0 items-center justify-between gap-2'
          "
        >
          <dt class="text-muted-foreground text-xs">{{ item.label }}</dt>
          <dd class="font-mono text-xs whitespace-nowrap" :class="item.tone">
            {{ item.sign }}{{ formatCashAmount(item.value) }}
          </dd>
        </div>
      </dl>
    </section>
  </div>
</template>
