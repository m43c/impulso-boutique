<script setup>
const model = defineModel({ type: String, required: true })

defineProps({
  label: { type: String, default: '' },
})

const options = [
  { value: 'recent', label: 'Últimas 24 horas' },
  { value: 'history', label: 'Historial' },
]
</script>

<template>
  <div class="flex w-full items-center justify-between gap-2 lg:contents">
    <div class="border-border/60 inline-flex w-fit shrink-0 rounded-md border p-0.5">
      <button
        v-for="option in options"
        :key="option.value"
        type="button"
        class="rounded-sm px-3 py-1.5 text-xs font-medium transition"
        :aria-pressed="model === option.value"
        :class="
          model === option.value
            ? 'text-foreground dark:bg-muted bg-zinc-100'
            : 'text-muted-foreground hover:text-foreground'
        "
        @click="model = option.value"
      >
        {{ option.label }}
      </button>
    </div>
    <p v-if="label" class="text-muted-foreground text-[13px] lg:hidden">{{ label }}</p>
  </div>
</template>
