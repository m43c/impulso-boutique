<script setup>
import { cn } from '@/lib/utils'

const props = defineProps({
  modelValue: { type: Number, required: true },
  options: { type: Array, default: () => [] },
})

const emit = defineEmits(['update:modelValue'])
</script>

<template>
  <div
    class="border-border/60 inline-flex items-center gap-0 rounded-md border bg-transparent p-0.5"
  >
    <button
      v-for="option in props.options"
      :key="option.value"
      type="button"
      :aria-pressed="option.value === props.modelValue"
      :class="
        cn(
          'text-muted-foreground hover:text-foreground rounded px-2.5 py-1 text-[11px] font-medium transition',
          option.value === props.modelValue && 'bg-muted text-foreground',
        )
      "
      @click="emit('update:modelValue', option.value)"
    >
      {{ option.label }}
    </button>
  </div>
</template>
