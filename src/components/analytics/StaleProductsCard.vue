<script setup>
import { computed, ref } from 'vue'
import { CheckCircle2, PackageX } from '@lucide/vue'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import { Tooltip, TooltipContent, TooltipProvider, TooltipTrigger } from '@/components/ui/tooltip'
import InventorySuggestionsDialog from '@/components/analytics/InventorySuggestionsModal.vue'
import { formatCount, formatDaysSinceLastSale } from '@/utils/analytics'

const props = defineProps({
  products: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  error: { type: String, default: null },
})

const MAX_ROWS = 5

const isDialogOpen = ref(false)
const visibleProducts = computed(() => props.products.slice(0, MAX_ROWS))
const remaining = computed(() => props.products.length - MAX_ROWS)
</script>

<template>
  <Card
    class="w-full max-w-md gap-3 rounded-md border-amber-500/20 p-0 shadow-sm lg:max-w-none lg:min-w-0 lg:flex-1"
  >
    <CardHeader class="gap-0 px-4 pt-4">
      <CardTitle class="flex items-start justify-between">
        <div class="flex gap-1.5 text-amber-500">
          <PackageX class="h-4 w-4" />
          <span class="text-xs">Sin movimiento</span>
        </div>
        <Badge
          v-if="props.products.length > 0"
          variant="outline"
          class="h-5 min-w-5 rounded-full border-amber-500/30 px-1.5 text-[11px] text-amber-500"
        >
          {{ props.products.length }}
        </Badge>
      </CardTitle>
    </CardHeader>
    <CardContent class="space-y-2 px-4 pb-4">
      <div v-if="props.isLoading && props.products.length === 0" class="space-y-3">
        <div v-for="i in MAX_ROWS" :key="i" class="flex items-center justify-between">
          <Skeleton class="h-4 w-3/4" />
          <Skeleton class="ml-2 h-5 w-16 rounded-full" />
        </div>
      </div>
      <p v-else-if="props.error" class="text-destructive text-xs">{{ props.error }}</p>
      <template v-else-if="props.products.length > 0">
        <TooltipProvider :delay-duration="200">
          <div
            v-for="product in visibleProducts"
            :key="product.product_id"
            class="flex items-center justify-between text-sm"
          >
            <Tooltip>
              <TooltipTrigger as-child>
                <button
                  type="button"
                  class="min-w-0 cursor-default truncate pr-4 text-left text-xs"
                >
                  {{ product.product_name }}
                </button>
              </TooltipTrigger>
              <TooltipContent>
                <p>{{ product.product_name }}</p>
                <p class="opacity-70">
                  {{ formatCount(product.stock) }} u. en stock · mín.
                  {{ product.min_stock }}
                </p>
              </TooltipContent>
            </Tooltip>
            <Badge
              variant="outline"
              class="shrink-0 border-amber-500/30 bg-amber-500/10 text-[11px] text-amber-400"
            >
              {{ formatDaysSinceLastSale(product.days_since_last_sale) }}
            </Badge>
          </div>
        </TooltipProvider>
        <p v-if="remaining > 0" class="text-muted-foreground text-center text-xs">
          Y {{ remaining }} {{ remaining === 1 ? 'producto' : 'productos' }} más...
        </p>
        <Button variant="secondary" size="sm" class="w-full" @click="isDialogOpen = true">
          <span class="text-[13px] lg:text-xs">Sugerir promoción</span>
        </Button>
      </template>
      <div v-else class="flex items-start gap-1.5">
        <CheckCircle2 class="h-4 w-4 shrink-0" />
        <p class="text-xs font-medium">Todos los productos tuvieron ventas</p>
      </div>
    </CardContent>
    <InventorySuggestionsDialog
      v-model:open="isDialogOpen"
      kind="stale"
      :items="props.products"
      :is-loading="props.isLoading"
      :error="props.error"
    />
  </Card>
</template>
