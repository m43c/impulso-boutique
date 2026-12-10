<script setup>
import { computed, ref } from 'vue'
import { Loader2, PackageCheck } from '@lucide/vue'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'
import { Tooltip, TooltipContent, TooltipProvider, TooltipTrigger } from '@/components/ui/tooltip'
import InventorySuggestionsModal from '@/components/analytics/InventorySuggestionsModal.vue'
import { formatCount, formatCoverageDays } from '@/utils/analytics'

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
  <Card class="gap-3 rounded-md p-0 shadow-sm">
    <CardHeader class="flex flex-row items-start justify-between gap-2 px-4 pt-4">
      <div class="min-w-0">
        <CardTitle class="flex items-center gap-1.5 text-xs">
          <PackageCheck class="h-4 w-4" />
          Reposición sugerida
        </CardTitle>
        <p class="text-muted-foreground mt-1.5 text-[11px]">
          Compras cada 7 días · +3 días de margen de seguridad
        </p>
      </div>
      <Loader2
        v-if="props.isLoading && props.products.length > 0"
        class="text-muted-foreground h-3.5 w-3.5 shrink-0 animate-spin"
      />
    </CardHeader>
    <CardContent class="px-4 pb-4">
      <div v-if="props.isLoading && props.products.length === 0" class="space-y-4">
        <div v-for="i in MAX_ROWS" :key="i" class="flex items-center justify-between gap-3">
          <Skeleton class="h-3.5 w-2/3" />
          <Skeleton class="h-5 w-16 rounded-full" />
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
        <p class="text-sm font-medium">Todo con cobertura suficiente</p>
        <p class="text-muted-foreground mt-1 text-[11px]">No hay productos por reponer ahora</p>
      </div>
      <div v-else class="space-y-2.5">
        <TooltipProvider :delay-duration="200">
          <div
            v-for="product in visibleProducts"
            :key="product.product_id"
            class="flex items-center justify-between gap-3 text-xs"
          >
            <Tooltip>
              <TooltipTrigger as-child>
                <button type="button" class="min-w-0 cursor-default truncate text-left font-medium">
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
            <div class="flex shrink-0 items-center gap-2">
              <span class="text-muted-foreground">
                Cobertura {{ formatCoverageDays(product.coverage_days) }}
              </span>
              <Badge
                variant="outline"
                class="border-amber-500/30 bg-amber-500/10 text-[11px] text-amber-400"
              >
                Pedir {{ formatCount(product.suggested_qty) }}
              </Badge>
            </div>
          </div>
        </TooltipProvider>
        <p v-if="remaining > 0" class="text-muted-foreground text-center text-xs">
          Y {{ remaining }} {{ remaining === 1 ? 'producto' : 'productos' }} más...
        </p>
        <Button variant="secondary" size="sm" class="w-full" @click="isDialogOpen = true">
          <span class="text-[13px] lg:text-xs">Ver todas</span>
        </Button>
      </div>
    </CardContent>
    <InventorySuggestionsModal
      v-model:open="isDialogOpen"
      kind="restock"
      :items="props.products"
      :is-loading="props.isLoading"
      :error="props.error"
    />
  </Card>
</template>
