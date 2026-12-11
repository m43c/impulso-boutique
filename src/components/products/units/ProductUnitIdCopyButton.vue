<script setup>
import { ref, onUnmounted } from 'vue'
import { toast } from 'vue-sonner'
import { Check, Copy } from '@lucide/vue'
import { Button } from '@/components/ui/button'
import { Tooltip, TooltipContent, TooltipTrigger } from '@/components/ui/tooltip'

const props = defineProps({
  unitId: { type: String, required: true },
})

const copied = ref(false)
let resetTimeout = null

async function copyId() {
  try {
    await navigator.clipboard.writeText(props.unitId)
    copied.value = true
    toast.success('ID de unidad copiado')

    if (resetTimeout) {
      clearTimeout(resetTimeout)
    }

    resetTimeout = setTimeout(() => {
      copied.value = false
      resetTimeout = null
    }, 1500)
  } catch {
    toast.error('No se pudo copiar el ID')
  }
}

onUnmounted(() => {
  if (resetTimeout) {
    clearTimeout(resetTimeout)
    resetTimeout = null
  }
})
</script>

<template>
  <Tooltip :delay-duration="200">
    <TooltipTrigger as-child>
      <Button
        variant="ghost"
        size="icon-xs"
        aria-label="Copiar ID de unidad"
        class="-my-1 flex cursor-pointer items-center justify-center rounded-md text-xs transition-colors"
        @click="copyId"
      >
        <Check v-if="copied" class="h-3.5 w-3.5 text-emerald-500" />
        <Copy v-else class="h-3.5 w-3.5" />
      </Button>
    </TooltipTrigger>
    <TooltipContent>
      <p>{{ copied ? '¡Copiado!' : 'Copiar ID completo' }}</p>
    </TooltipContent>
  </Tooltip>
</template>
