<script setup>
import { computed, onBeforeUnmount, onMounted, ref } from 'vue'
import { Button } from '@/components/ui/button'
import {
  Dialog,
  DialogClose,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
} from '@/components/ui/dialog'
import {
  Drawer,
  DrawerClose,
  DrawerContent,
  DrawerDescription,
  DrawerFooter,
  DrawerHeader,
  DrawerTitle,
} from '@/components/ui/drawer'
import InventorySuggestionsList from '@/components/analytics/InventorySuggestionsList.vue'

const props = defineProps({
  open: { type: Boolean, default: false },
  kind: { type: String, default: 'stale' },
  items: { type: Array, default: () => [] },
  isLoading: { type: Boolean, default: false },
  error: { type: String, default: null },
})

const emit = defineEmits(['update:open'])

const openModel = computed({
  get: () => props.open,
  set: (value) => emit('update:open', value),
})

// Mobile: < 640px (mismo punto de quiebre `sm` que usa el Dialog)
const isMobile = ref(false)
let mediaQuery = null

function syncIsMobile(event) {
  isMobile.value = event.matches
}

onMounted(() => {
  mediaQuery = window.matchMedia('(max-width: 639px)')
  isMobile.value = mediaQuery.matches
  mediaQuery.addEventListener('change', syncIsMobile)
})

onBeforeUnmount(() => {
  mediaQuery?.removeEventListener('change', syncIsMobile)
})

const isStale = computed(() => props.kind === 'stale')
const title = computed(() => (isStale.value ? 'Productos sin movimiento' : 'Reposición sugerida'))
const description = computed(() =>
  isStale.value
    ? 'Sin ventas en los últimos 30 días. Incluye los productos nunca vendidos.'
    : 'Según las ventas de los últimos 30 días y un ciclo de compra de 7 días más 3 de colchón.',
)
</script>

<template>
  <!-- Mobile view -->
  <Drawer v-if="isMobile" v-model:open="openModel">
    <DrawerContent>
      <DrawerHeader class="gap-1 text-left">
        <DrawerTitle class="text-[13px]">{{ title }}</DrawerTitle>
        <DrawerDescription class="text-xs">{{ description }}</DrawerDescription>
      </DrawerHeader>
      <div class="max-h-[55vh] overflow-y-auto px-4 pb-2">
        <InventorySuggestionsList
          :kind="props.kind"
          :items="props.items"
          :is-loading="props.isLoading"
          :error="props.error"
        />
      </div>
      <DrawerFooter>
        <DrawerClose as-child>
          <Button type="button" variant="outline" size="sm">
            <span class="text-xs">Cerrar</span>
          </Button>
        </DrawerClose>
      </DrawerFooter>
    </DrawerContent>
  </Drawer>
  <!-- Desktop view -->
  <Dialog v-else v-model:open="openModel">
    <DialogContent class="gap-0 overflow-hidden p-0 sm:max-w-lg">
      <DialogHeader class="border-border/60 gap-1 px-6 pt-6">
        <DialogTitle class="text-[13px]">{{ title }}</DialogTitle>
        <DialogDescription class="pb-2.5 text-xs">{{ description }}</DialogDescription>
      </DialogHeader>
      <div class="max-h-[55vh] overflow-y-auto px-6 pb-4">
        <InventorySuggestionsList
          :kind="props.kind"
          :items="props.items"
          :is-loading="props.isLoading"
          :error="props.error"
        />
      </div>
      <div class="border-border/60 flex justify-end px-6 py-4">
        <DialogClose as-child>
          <Button type="button" variant="outline" size="sm">
            <span class="text-xs">Cerrar</span>
          </Button>
        </DialogClose>
      </div>
    </DialogContent>
  </Dialog>
</template>
