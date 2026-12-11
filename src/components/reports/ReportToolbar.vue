<script setup>
import { Download, Loader2 } from '@lucide/vue'
import { Button } from '@/components/ui/button'
import DateRangeFilter from '@/components/common/DateRangeFilter.vue'
import { REPORT_DATE_PRESETS } from '@/utils/reports'

const props = defineProps({
  isExporting: { type: Boolean, default: false },
  exportDisabled: { type: Boolean, default: false },
  presets: { type: Array, default: () => REPORT_DATE_PRESETS },
})

const emit = defineEmits(['export'])

const dateRange = defineModel('dateRange', {
  type: Object,
  required: true,
})
</script>

<template>
  <div class="flex flex-wrap items-center gap-2">
    <DateRangeFilter v-model="dateRange" :presets="props.presets" />
    <slot />
    <Button
      variant="outline"
      size="sm"
      class="ml-auto h-8 shrink-0 text-xs"
      :disabled="props.isExporting || props.exportDisabled"
      @click="emit('export')"
    >
      <Loader2 v-if="props.isExporting" class="h-3.5 w-3.5 animate-spin" />
      <Download v-else class="h-3.5 w-3.5" />
      Exportar CSV
    </Button>
  </div>
</template>
