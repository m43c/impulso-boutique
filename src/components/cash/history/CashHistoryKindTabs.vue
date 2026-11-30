<script setup>
const model = defineModel({ type: String, required: true })

const options = [
  { value: 'closings', label: 'Cierres' },
  { value: 'moves', label: 'Movimientos' },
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
    <p class="text-muted-foreground text-xs lg:hidden">Historial de caja</p>
  </div>
</template>
