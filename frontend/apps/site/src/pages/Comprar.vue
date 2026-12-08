<script setup lang="ts">
import { ref, computed, watch, onMounted } from "vue";
import { useRouter } from "vue-router";
import { ShieldCheck, ArrowLeft, ArrowRight } from "lucide-vue-next";
import { formatBRL, cleanTitle } from "@p5wellness/shared";
import { api, ApiError } from "@/lib/api";
import WellnessHeader from "@/components/WellnessHeader.vue";
import EmergencyContactForm from "@/components/EmergencyContactForm.vue";
import { useAuthStore } from "@/stores/auth";
import { useProductSlots, formatSlotDay, formatSlotSummary } from "@/composables/useProductSlots";
import { useEventSlug, eventPaths, usePublicEvent, useEventProducts } from "@/composables/usePublicEvent";

const router = useRouter();
const authStore = useAuthStore();
// /comprar = evento principal (slug vazio); /<slug>/comprar = só os produtos daquele evento.
const eventSlug = useEventSlug();
const paths = computed(() => eventPaths(eventSlug.value));
const { data: eventData, isError: eventMissing } = usePublicEvent(eventSlug);
onMounted(() => {
  if (authStore.token && !authStore.me) authStore.fetchMe();
});

// Contas criadas antes do contato de emergência ser obrigatório preenchem aqui, antes de
// gerar o Pix (o backend também recusa a compra sem ele). Quem ainda não entrou é levado
// ao login/cadastro — e o cadastro novo já exige o contato.
const needsEmergencyContact = computed(
  () => !!authStore.token && !!authStore.me && !(authStore.me.emergencyContactName && authStore.me.emergencyContactPhone),
);
const selectedId = ref<string | null>(null);
const submitting = ref(false);
const errorMessage = ref("");

// staleTime 0: o checkout sempre busca o preço atual ao abrir, como antes.
const { data, isLoading, isError: productsError } = useEventProducts(eventSlug, { staleTime: 0 });

const products = computed(() => data.value?.products ?? []);

watch(products, (newProducts) => {
  if (!selectedId.value && newProducts.length > 0) {
    const featured = newProducts.find((p) => p.featured) ?? newProducts[0];
    selectedId.value = featured.id;
  }
}, { immediate: true });

const selected = computed(() => products.value.find((p) => p.id === selectedId.value) ?? null);
// Produto com preço R$ 0 = evento gratuito: o backend confirma a inscrição na hora, sem Pix.
const isFree = computed(() => selected.value?.priceCents === 0);

const ACTIVITY_TIPS: Record<string, string> = {
  "p5-downwind-day": "Traga seu equipamento de kitesurf, lycra e protetor solar",
  "p5-downwind-day-presidio": "Concentração às 7h30 na P5 Kite House. Traga seu equipamento de kitesurf e protetor solar",
  "downwind-luau-p5-24out": "Concentração às 15h na P5 Kite House. Traga seu equipamento de kitesurf e protetor solar",
  "downwind-sertoes-icapui-28nov": "Abertura às 5h na P5 Kite House com café da manhã. Check-in 5h30 e embarque no ônibus às 6h15.",
  "downwind-natal-p5-12dez": "Abertura às 7h na P5 Kite House com café da manhã. A van sai para a Prainha às 8h30, no máximo. Traga seu equipamento de kitesurf e protetor solar",
};
function activityTip(slug: string): string | null {
  return ACTIVITY_TIPS[slug] ?? null;
}

const { chosenActivityId, selectedSlotKey, loadingSlots, slotsError, slots, selectedSlot, chooseActivity } = useProductSlots(selected);

function selectProduct(id: string) {
  selectedId.value = id;
  selectedSlotKey.value = null;
  chosenActivityId.value = null;
}

const needsSlot = computed(() => (selected.value?.activities.length ?? 0) > 0);
const needsActivityChoice = computed(() => selected.value?.chooseOneActivity ?? false);
const canCheckout = computed(
  () =>
    !!selected.value &&
    (!needsActivityChoice.value || !!chosenActivityId.value) &&
    (!needsSlot.value || !!selectedSlot.value) &&
    !needsEmergencyContact.value,
);

async function goToPayment() {
  if (!selected.value || !canCheckout.value) return;
  errorMessage.value = "";
  if (!localStorage.getItem("p5_student_token")) {
    router.push({ path: "/entrar", query: { redirect: paths.value.buy } });
    return;
  }
  submitting.value = true;
  try {
    const res = await api.post<{ orderId: string; pixCopyPaste: string; pixQrImage?: string; free?: boolean }>("/checkout", {
      productId: selected.value.id,
      sessionIds: selectedSlot.value?.sessionIds ?? {},
    });
    router.push({ path: `/comprar/${res.orderId}`, state: { pixCopyPaste: res.pixCopyPaste, pixQrImage: res.pixQrImage ?? "", free: !!res.free } });
  } catch (err) {
    const fallback = isFree.value ? "Não foi possível concluir a inscrição." : "Não foi possível iniciar o pagamento.";
    errorMessage.value = err instanceof ApiError ? err.message : fallback;
  } finally {
    submitting.value = false;
  }
}
</script>

<template>
  <div class="min-h-screen bg-paper">
    <WellnessHeader :event-slug="eventSlug" :event-name="eventData?.name" :hide-nav="!eventSlug && !products.length" :hide-buy-cta="!products.length" />

    <main class="mx-auto max-w-6xl px-6 py-10">
      <button class="inline-flex items-center gap-2 text-xs font-semibold text-ink-soft hover:text-ink" @click="router.push(paths.home)">
        <ArrowLeft :size="14" /> Voltar
      </button>

      <div class="mt-6 flex flex-col justify-between gap-4 md:flex-row md:items-end">
        <div>
          <p class="eyebrow mb-2">RESERVE SUA EXPERIÊNCIA</p>
          <h1 class="font-serif text-4xl font-bold leading-tight text-ink md:text-5xl">
            Escolha o seu<br />
            <em class="font-serif italic text-magenta">próximo encontro.</em>
          </h1>
        </div>
        <p class="max-w-xs text-xs text-ink-soft leading-relaxed">
          Defina uma experiência, escolha a turma e finalize em um ambiente de pagamento seguro.
        </p>
      </div>

      <div v-if="isLoading" class="mt-12 text-sm text-ink-soft">Carregando experiências…</div>

      <div v-else-if="eventSlug && (eventMissing || productsError)" class="mt-12 rounded-[var(--radius-card)] border border-line bg-white p-10 text-center">
        <h2 class="font-serif text-xl font-semibold text-ink">Evento não encontrado</h2>
        <p class="mt-2 text-ink-soft">Este endereço não corresponde a nenhum evento com inscrições abertas.</p>
      </div>

      <div v-else-if="!products.length" class="mt-12 rounded-[var(--radius-card)] border border-line bg-white p-10 text-center">
        <h2 class="font-serif text-xl font-semibold text-ink">{{ eventSlug ? "Agenda em preparação" : "Sem inscrições abertas no momento" }}</h2>
        <p v-if="eventSlug" class="mt-2 text-ink-soft">Os ingressos de {{ eventData?.name ?? "este evento" }} serão publicados aqui em breve.</p>
        <p v-else class="mt-2 text-ink-soft">As inscrições da edição anterior foram encerradas. Em breve divulgaremos as próximas datas do P5 DownWind Day.</p>
      </div>

      <div v-else class="mt-10 grid gap-10 md:grid-cols-[1.5fr_1fr] md:items-start">
        <div class="space-y-8">
          <!-- STEP 1: Escolha sua experiência -->
          <div>
            <div class="mb-6 flex items-center gap-3">
              <span class="flex h-7 w-7 items-center justify-center rounded-full bg-magenta text-xs font-bold text-white">1</span>
              <h2 class="font-serif text-xl font-bold text-ink">Escolha sua experiência</h2>
            </div>

            <div class="space-y-4">
              <div
                v-for="p in products"
                :key="p.id"
                :class="[
                  'relative flex cursor-pointer items-start justify-between rounded-[var(--radius-card)] border p-6 transition-all',
                  selectedId === p.id ? 'border-magenta/80 bg-white ring-2 ring-magenta/20 shadow-md' : 'border-line/80 bg-white/70 hover:border-ink/40',
                ]"
                @click="selectProduct(p.id)"
              >
                <div class="flex items-start gap-4">
                  <div :class="['mt-1 flex h-5 w-5 shrink-0 items-center justify-center rounded-full border transition-colors', selectedId === p.id ? 'border-magenta bg-magenta' : 'border-line']">
                    <div v-if="selectedId === p.id" class="h-2 w-2 rounded-full bg-white"></div>
                  </div>

                  <div>
                    <div class="flex flex-wrap items-center gap-2">
                      <h3 class="font-sans text-base font-bold text-ink">{{ cleanTitle(p.title) }}</h3>
                      <span v-if="p.featured" class="rounded-full bg-magenta/10 px-2.5 py-0.5 font-mono text-[9px] font-bold tracking-wider text-magenta uppercase">DESTAQUE</span>
                      <span v-if="p.priceCents === 0" class="rounded-full bg-[#e5f5e8] px-2.5 py-0.5 font-mono text-[9px] font-bold tracking-wider text-[#237438] uppercase">GRATUITO</span>
                    </div>
                    <div v-if="p.activities.length" class="mt-3 flex flex-wrap gap-2">
                      <span v-for="a in p.activities" :key="a.id" class="inline-flex items-center gap-1 rounded-md bg-warm/80 px-2.5 py-1 text-[10px] font-semibold text-ink-soft">✦ {{ a.title }}</span>
                    </div>
                    <div v-if="p.activities.some((a) => activityTip(a.slug))" class="mt-2 space-y-1">
                      <p v-for="a in p.activities.filter((a) => activityTip(a.slug))" :key="a.id + '-tip'" class="flex items-start gap-1.5 text-[11px] font-medium text-magenta">
                        <span aria-hidden="true">📌</span>
                        <span>{{ a.title }}: {{ activityTip(a.slug) }}</span>
                      </p>
                    </div>
                  </div>
                </div>

                <div class="ml-4 shrink-0 text-right">
                  <span class="font-sans text-lg font-bold text-ink">{{ formatBRL(p.priceCents) }}</span>
                </div>
              </div>
            </div>
          </div>

          <!-- STEP 2: Selecione sua data -->
          <div v-if="selectedId && needsSlot" class="border-t border-line/60 pt-4">
            <div class="mb-6 flex items-center gap-3">
              <span class="flex h-7 w-7 items-center justify-center rounded-full bg-magenta text-xs font-bold text-white">2</span>
              <h2 class="font-serif text-xl font-bold text-ink">
                {{ needsActivityChoice && !chosenActivityId ? "Escolha a atividade" : "Selecione sua data" }}
              </h2>
            </div>

            <!-- Sub-etapa: para produtos "Yoga ou HYROX", primeiro escolhe qual atividade -->
            <div v-if="needsActivityChoice" class="mb-6 flex flex-wrap gap-3">
              <button
                v-for="a in selected?.activities ?? []"
                :key="a.id"
                type="button"
                :class="[
                  'rounded-full border px-4 py-2 text-sm font-semibold transition-all',
                  chosenActivityId === a.id ? 'border-magenta bg-magenta text-white' : 'border-line/80 bg-white/70 text-ink hover:border-ink/40',
                ]"
                @click="chooseActivity(a.id)"
              >
                {{ a.title }}
              </button>
            </div>

            <p v-if="needsActivityChoice && !chosenActivityId" class="text-sm text-ink-soft">Escolha uma atividade para ver as datas disponíveis.</p>
            <template v-else>
            <p v-if="loadingSlots" class="text-sm text-ink-soft">Carregando turmas...</p>
            <p v-else-if="slotsError" class="text-sm font-medium text-red-600">Não foi possível carregar as datas. Tente novamente em instantes.</p>
            <p v-else-if="!slots.length" class="text-sm text-ink-soft">Nenhuma turma disponível no momento para essa experiência.</p>

            <div v-else class="space-y-3">
              <div
                v-for="s in slots"
                :key="s.key"
                :class="[
                  'flex cursor-pointer items-center justify-between rounded-xl border p-4 transition-all',
                  selectedSlotKey === s.key ? 'border-magenta bg-white shadow-sm ring-1 ring-magenta' : 'border-line/80 bg-white/70 hover:border-ink/40',
                ]"
                @click="selectedSlotKey = s.key"
              >
                <div class="flex items-center gap-3">
                  <div :class="['flex h-4 w-4 shrink-0 items-center justify-center rounded-full border', selectedSlotKey === s.key ? 'border-magenta bg-magenta' : 'border-line']">
                    <div v-if="selectedSlotKey === s.key" class="h-1.5 w-1.5 rounded-full bg-white"></div>
                  </div>
                  <div>
                    <p class="text-sm font-bold capitalize text-ink">{{ formatSlotDay(s.day) }} · {{ formatSlotSummary(s) }}</p>
                    <p class="text-xs text-ink-soft">{{ s.sessions.map((a) => a.activityTitle).join(" / ") }}</p>
                  </div>
                </div>
                <span v-if="s.unlimited" class="text-xs font-medium text-ink-soft">Vagas ilimitadas</span>
                <span v-else class="text-xs font-medium text-ink-soft">{{ s.minSpotsLeft }} vaga{{ s.minSpotsLeft === 1 ? "" : "s" }} disponíve{{ s.minSpotsLeft === 1 ? "l" : "is" }}</span>
              </div>
            </div>
            </template>
          </div>

          <!-- STEP 3: Contato de emergência — contas antigas preenchem antes de gerar o Pix -->
          <div v-if="needsEmergencyContact" class="border-t border-line/60 pt-4">
            <div class="mb-3 flex items-center gap-3">
              <span class="flex h-7 w-7 items-center justify-center rounded-full bg-magenta text-xs font-bold text-white">3</span>
              <h2 class="font-serif text-xl font-bold text-ink">Contato de emergência</h2>
            </div>
            <p class="mb-4 text-sm text-ink-soft">Obrigatório para participar: quem a equipe P5 deve avisar se algo acontecer durante o evento.</p>
            <EmergencyContactForm save-label="Salvar e continuar" />
          </div>
        </div>

        <!-- RESUMO -->
        <aside class="sticky top-24 rounded-[var(--radius-card)] bg-ink p-7 text-white shadow-xl">
          <p class="font-mono text-[10px] font-bold uppercase tracking-widest text-white/50">RESUMO</p>
          <h2 class="mt-1 font-serif text-2xl font-bold text-white">Sua experiência</h2>

          <div v-if="selected" class="mt-6 space-y-4">
            <div class="border-b border-white/10 pb-4">
              <p class="text-sm font-bold text-white">{{ cleanTitle(selected.title) }}</p>
              <div v-if="selected.title.toLowerCase().includes('sertões') || (selected.description ?? '').toLowerCase().includes('sertões')" class="mt-2 inline-flex items-center gap-1.5 rounded-md bg-white/10 px-2 py-1 text-[11px] font-semibold text-sky-300">
                <img src="/sertoes-kitesurf-verde.webp" alt="Sertões Kitesurf" class="h-3.5 w-auto rounded-xs shadow-2xs" />
                <span>Etapa Oficial Sertões Kitesurf 2026</span>
              </div>
              <p class="mt-1 text-xs text-white/70">{{ selected.description }}</p>
              <p v-if="selectedSlot" class="mt-2 text-xs font-semibold capitalize text-magenta">🗓 {{ formatSlotDay(selectedSlot.day) }} · {{ formatSlotSummary(selectedSlot) }}</p>
            </div>

            <div class="flex items-center justify-between pt-2">
              <span class="text-xs text-white/70">{{ isFree ? "Total · Evento gratuito" : "Total" }}</span>
              <span class="font-sans text-2xl font-bold text-white">{{ formatBRL(selected.priceCents) }}</span>
            </div>

            <button :disabled="submitting || !canCheckout" class="button-magenta mt-4 w-full justify-center py-3.5 text-sm" @click="goToPayment">
              <template v-if="isFree">{{ submitting ? "Confirmando inscrição..." : "Confirmar inscrição" }}</template>
              <template v-else>{{ submitting ? "Gerando cobrança..." : "Continuar para pagamento" }}</template>
              <ArrowRight :size="16" />
            </button>
            <p v-if="needsSlot && !selectedSlot" class="text-center text-[11px] text-white/50">Escolha uma data para continuar.</p>
            <p v-else-if="needsEmergencyContact" class="text-center text-[11px] text-white/50">Informe o contato de emergência para continuar.</p>

            <p class="flex items-start gap-2 pt-2 text-[11px] leading-relaxed text-white/60">
              <ShieldCheck :size="16" class="mt-0.5 shrink-0 text-magenta" />
              <template v-if="isFree">Evento gratuito: sua inscrição é confirmada na hora e o QR Code do ingresso chega por e-mail.</template>
              <template v-else>O pagamento é processado pelo Asaas. Sua vaga é confirmada conforme o status da cobrança.</template>
            </p>

            <p v-if="errorMessage" class="text-xs font-medium text-red-400">{{ errorMessage }}</p>
          </div>

          <div v-else class="mt-6 py-6 text-center">
            <p class="text-xs leading-relaxed text-white/60">Selecione uma experiência para ver o resumo da compra.</p>
          </div>
        </aside>
      </div>
    </main>
  </div>
</template>
