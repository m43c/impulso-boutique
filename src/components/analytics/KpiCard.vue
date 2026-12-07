<script setup>
import { computed } from 'vue'
import { cn } from '@/lib/utils'
import { Card, CardContent } from '@/components/ui/card'
import { Skeleton } from '@/components/ui/skeleton'

const props = defineProps({
  label: { type: String, required: true },
  value: { type: [String, Number], default: null },
  hint: { type: String, default: '' },
  icon: { type: [Object, Function], default: null },
  isLoading: { type: Boolean, default: false },
  class: { type: [Boolean, null, String, Object, Array], default: null },
})

const hasValue = computed(
  () => props.value !== null && props.value !== undefined && props.value !== '',
)
</script>

<template>
  <Card :class="cn('gap-3 rounded-md p-0 shadow-sm', props.class)">
    <CardContent class="p-4" :aria-busy="props.isLoading">
      <div v-if="props.isLoading && !hasValue" class="flex items-start justify-between gap-3">
        <div class="min-w-0 flex-1 space-y-3">
          <Skeleton class="h-3.5 w-24" />
          <Skeleton class="h-7 w-32" />
          <Skeleton class="h-3 w-20" />
        </div>
        <Skeleton v-if="props.icon" class="h-9 w-9 shrink-0 rounded-md" />
      </div>
      <div v-else class="flex items-start justify-between gap-3">
        <div class="min-w-0">
          <p class="text-muted-foreground text-xs">{{ props.label }}</p>
          <p class="mt-2 text-xl font-semibold tracking-tight">
            {{ hasValue ? props.value : '—' }}
          </p>
          <p v-if="props.hint" class="text-muted-foreground mt-1 text-[11px]">
            {{ props.hint }}
          </p>
        </div>
        <div
          v-if="props.icon"
          class="bg-primary/10 text-primary flex h-9 w-9 shrink-0 items-center justify-center rounded-md"
        >
          <component :is="props.icon" class="h-5 w-5" />
        </div>
      </div>
    </CardContent>
  </Card>
</template>
