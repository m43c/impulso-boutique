<script setup>
import { computed } from 'vue'
import {
  ArrowDownLeft,
  ArrowUpRight,
  Banknote,
  CircleAlert,
  Loader2,
  Lock,
  QrCode,
  RefreshCw,
  Wallet,
} from '@lucide/vue'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import { usePermissions } from '@/composables/usePermissions'
import { formatCashAmount } from '@/utils/cash'
import { formatDateTime } from '@/utils/date'

const props = defineProps({
  summary: { type: Object, default: null },
  isLoading: { type: Boolean, default: false },
  error: { type: String, default: null },
})

const emit = defineEmits(['refresh', 'deposit', 'withdraw', 'close'])

const { can } = usePermissions()

const periodLabel = computed(() => {
  const start = props.summary?.period_start

  return start ? `Período desde ${formatDateTime(start)}` : 'Período inicial · sin cierres previos'
})

const hasActivity = computed(() => !!props.summary?.has_activity)

const qrNet = computed(
  () => Number(props.summary?.qr_sales ?? 0) - Number(props.summary?.qr_refunds ?? 0),
)

const lastClosingLabel = computed(() => {
  const lastClosing = props.summary?.last_closing_at

  return lastClosing ? `Último cierre: ${formatDateTime(lastClosing)}` : 'Sin cierres registrados'
})
</script>

<template>
  <div class="flex min-h-0 flex-1 flex-col gap-4 overflow-y-auto pb-4 lg:pb-0">
    <!-- Menu bar -->
    <div class="flex flex-wrap items-start justify-between gap-3">
      <div class="min-w-0">
        <div class="flex items-start gap-2">
          <h2 class="text-[13px] font-semibold">Resumen de caja</h2>
          <Badge v-if="summary && !hasActivity" variant="outline" class="text-[10px]">
            Sin actividad
          </Badge>
        </div>
        <p class="text-muted-foreground mt-0.5 text-xs">{{ periodLabel }}</p>
      </div>
      <div class="flex flex-wrap items-center gap-2">
        <!-- Refresh button -->
        <Button
          variant="outline"
          size="sm"
          class="p-2!"
          :disabled="isLoading"
          aria-label="Actualizar resumen"
          @click="emit('refresh')"
        >
          <RefreshCw class="h-4 w-4" :class="{ 'animate-spin': isLoading }" />
        </Button>
        <!-- Deposit button -->
        <Button v-if="can('cash:deposit')" size="sm" @click="emit('deposit')">
          <ArrowDownLeft class="h-4 w-4" />
          <span class="text-xs">Ingreso</span>
        </Button>
        <!-- Withdrawal button -->
        <Button
          v-if="can('cash:withdraw')"
          variant="outline"
          size="sm"
          :disabled="!summary || isLoading"
          @click="emit('withdraw')"
        >
          <ArrowUpRight class="h-4 w-4" />
          <span class="text-xs">Retiro</span>
        </Button>
        <!-- Close cash button -->
        <Button
          v-if="can('cash:close')"
          variant="secondary"
          size="sm"
          :disabled="!summary || isLoading"
          @click="emit('close')"
        >
          <Lock class="h-4 w-4" />
          <span class="text-xs">Cerrar caja</span>
        </Button>
      </div>
    </div>
    <!-- Error message -->
    <div
      v-if="error"
      class="flex flex-1 flex-col items-center justify-center rounded-lg border px-6 text-center"
    >
      <div class="bg-destructive/10 text-destructive mb-3 rounded-full p-3">
        <CircleAlert />
      </div>
      <h3 class="text-sm font-semibold">{{ error }}</h3>
      <p class="text-muted-foreground mt-1 mb-2 max-w-sm text-xs">Inténtalo nuevamente</p>
      <Button variant="outline" size="sm" :disabled="isLoading" @click="emit('refresh')">
        <Loader2 v-if="isLoading" class="animate-spin" />
        <span class="lg:text-xs">Reintentar</span>
      </Button>
    </div>
    <!-- Skeleton -->
    <div
      v-else-if="isLoading && !summary"
      class="grid auto-rows-fr gap-5 lg:grid-cols-3"
      aria-busy="true"
      aria-label="Cargando resumen de caja"
    >
      <!-- Expected cash summary -->
      <Card class="p-0">
        <CardContent class="flex h-full flex-col justify-between gap-2 p-4">
          <div class="mb-1 flex items-center gap-2">
            <Skeleton class="h-4 w-4 rounded" />
            <Skeleton class="h-3.5 w-28" />
          </div>
          <Skeleton class="mb-auto h-9 w-44" />
          <Skeleton class="mt-2 h-3.5 w-52" />
          <div class="border-border/60 flex items-center justify-between border-t pt-3">
            <Skeleton class="h-3.5 w-16" />
            <Skeleton class="h-3.5 w-20" />
          </div>
        </CardContent>
      </Card>
      <!-- Period cash summary -->
      <Card class="p-0">
        <CardContent class="flex h-full flex-col justify-between gap-2 p-4">
          <div class="flex items-center gap-2">
            <Skeleton class="h-4 w-4 rounded" />
            <Skeleton class="h-3.5 w-36" />
          </div>
          <div class="mb-auto flex flex-col gap-1.5 pt-1">
            <div
              v-for="w in ['w-14', 'w-18', 'w-16', 'w-14']"
              :key="w"
              class="flex items-center justify-between gap-3"
            >
              <Skeleton class="h-3.5" :class="w" />
              <Skeleton class="h-3.5 w-16" />
            </div>
          </div>
          <Skeleton class="mt-2 h-3 w-full" />
          <div class="border-border/60 flex items-center justify-between border-t pt-2">
            <Skeleton class="h-3.5 w-16" />
            <Skeleton class="h-3.5 w-20" />
          </div>
        </CardContent>
      </Card>
      <!-- QR summary -->
      <Card class="p-0">
        <CardContent class="flex h-full flex-col justify-between gap-2 p-4">
          <div class="flex items-center gap-2">
            <Skeleton class="h-4 w-4 rounded" />
            <Skeleton class="h-3.5 w-28" />
          </div>
          <div class="lg:mt-2 mb-auto flex flex-col gap-1.5">
            <div
              v-for="w in ['w-24', 'w-28']"
              :key="w"
              class="flex items-center justify-between gap-3"
            >
              <Skeleton class="h-3.5" :class="w" />
              <Skeleton class="h-3.5 w-14" />
            </div>
          </div>
          <Skeleton class="lg:mt-2 h-3 w-full" />
          <div class="border-border/60 flex items-center justify-between border-t pt-2">
            <Skeleton class="h-3.5 w-14" />
            <Skeleton class="h-3.5 w-12" />
          </div>
        </CardContent>
      </Card>
    </div>
    <!-- Summary cards -->
    <div v-else-if="summary" class="grid auto-rows-fr gap-5 lg:grid-cols-3">
      <!-- Expected cash summary -->
      <Card class="p-0">
        <CardContent class="flex h-full flex-col justify-between gap-2 p-4">
          <div class="flex items-center gap-2 text-xs">
            <Wallet class="h-4 w-4" />
            <span class="font-medium">Efectivo esperado</span>
          </div>
          <p class="mb-auto text-3xl font-semibold tracking-tight">
            {{ formatCashAmount(summary.expected_cash) }}
          </p>
          <p class="text-muted-foreground mt-2 text-xs">{{ lastClosingLabel }}</p>
          <div class="border-border/60 flex items-center justify-between border-t pt-3 text-xs">
            <span class="font-medium">Apertura</span>
            <span class="font-mono">{{ formatCashAmount(summary.opening_cash) }}</span>
          </div>
        </CardContent>
      </Card>
      <!-- Period cash summary -->
      <Card class="p-0">
        <CardContent class="flex h-full flex-col justify-between gap-2 p-4">
          <div class="flex items-center gap-2 text-xs font-medium">
            <Banknote class="h-4 w-4" />
            <span>Efectivo del período</span>
          </div>
          <div class="mb-auto flex flex-col gap-1.5 pt-1">
            <div class="flex items-center justify-between gap-3 text-xs">
              <span class="text-muted-foreground">Ventas</span>
              <span class="font-mono text-emerald-500">
                + {{ formatCashAmount(summary.cash_sales) }}
              </span>
            </div>
            <div class="flex items-center justify-between gap-3 text-xs">
              <span class="text-muted-foreground">Reembolsos</span>
              <span class="font-mono text-rose-500">
                − {{ formatCashAmount(summary.cash_refunds) }}
              </span>
            </div>
            <div class="flex items-center justify-between gap-3 text-xs">
              <span class="text-muted-foreground">Ingresos</span>
              <span class="font-mono text-emerald-500">
                + {{ formatCashAmount(summary.cash_deposits) }}
              </span>
            </div>
            <div class="flex items-center justify-between gap-3 text-xs">
              <span class="text-muted-foreground">Retiros</span>
              <span class="font-mono text-rose-500">
                − {{ formatCashAmount(summary.cash_withdrawals) }}
              </span>
            </div>
          </div>
          <p v-if="!hasActivity" class="text-muted-foreground mt-2 text-[11px]">
            No hay ventas, devoluciones ni movimientos desde el último cierre.
          </p>
          <div
            class="border-border/60 flex items-center justify-between gap-3 border-t pt-2 text-xs font-semibold"
          >
            <span>Esperado</span>
            <span class="font-mono">{{ formatCashAmount(summary.expected_cash) }}</span>
          </div>
        </CardContent>
      </Card>
      <!-- QR summary -->
      <Card class="p-0">
        <CardContent class="flex h-full flex-col justify-between gap-2 p-4">
          <div class="flex items-center gap-2 text-xs font-medium">
            <QrCode class="h-4 w-4" />
            <span>QR · informativo</span>
          </div>
          <div class="mt-1 mb-auto flex flex-col gap-1.5">
            <div class="flex items-center justify-between gap-3 text-xs">
              <span class="text-muted-foreground">Ventas por QR</span>
              <span class="font-mono text-emerald-500">
                + {{ formatCashAmount(summary.qr_sales) }}
              </span>
            </div>
            <div class="flex items-center justify-between gap-3 text-xs">
              <span class="text-muted-foreground">Reembolsos por QR</span>
              <span class="font-mono text-rose-500">
                − {{ formatCashAmount(summary.qr_refunds) }}
              </span>
            </div>
          </div>
          <p class="text-muted-foreground mt-2 text-[11px]">
            Los movimientos por QR no afectan el efectivo esperado.
          </p>
          <div
            class="border-border/60 flex items-center justify-between gap-3 border-t pt-2 text-xs font-semibold"
          >
            <span>Neto QR</span>
            <span class="font-mono">{{ formatCashAmount(qrNet) }}</span>
          </div>
        </CardContent>
      </Card>
    </div>
    <!-- Error summary -->
    <div
      v-else
      class="flex flex-1 flex-col items-center justify-center rounded-lg border px-6 text-center"
    >
      <div class="bg-muted text-muted-foreground mb-3 rounded-full p-3">
        <Wallet />
      </div>
      <h3 class="text-sm font-semibold">No se pudo cargar el resumen</h3>
      <p class="text-muted-foreground mt-1 mb-2 max-w-sm text-xs">
        Actualiza para volver a consultar la caja.
      </p>
      <Button variant="outline" size="sm" :disabled="isLoading" @click="emit('refresh')">
        <RefreshCw class="h-4 w-4" :class="{ 'animate-spin': isLoading }" />
        <span class="lg:text-xs">Actualizar</span>
      </Button>
    </div>
  </div>
</template>
