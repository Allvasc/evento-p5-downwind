<script setup lang="ts">
import { ref, computed, watch } from "vue";
import { useRouter } from "vue-router";
import { useQuery } from "@tanstack/vue-query";
import {
  ArrowRight,
  Check,
  Compass,
  Ticket,
  Coffee,
  Gift,
  Bus,
  LifeBuoy,
  Wind,
  PartyPopper,
  Sparkles,
  Droplets,
  Camera,
  Sun,
  Wine,
  CupSoda,
  Music,
  TreePine,
} from "lucide-vue-next";
import { formatBRL, cleanTitle, isUnlimitedCapacity, type Product } from "@p5wellness/shared";
import { api } from "@/lib/api";
import WellnessHeader from "@/components/WellnessHeader.vue";
import HelpFab from "@/components/HelpFab.vue";
import WaveIcon from "@/components/WaveIcon.vue";

const router = useRouter();

function scrollToInclui() {
  document.querySelector("#inclui")?.scrollIntoView({ behavior: "smooth" });
}

// ── Produtos e Próxima data ──────────────────────────────────────────────────
interface NextSession {
  activityTitle: string;
  startsAt: string;
  capacity: number;
  booked: number;
}

const { data: productsData, isLoading: loadingProducts } = useQuery({
  queryKey: ["public-products"],
  queryFn: () => api.get<{ products: Product[] }>("/public/products"),
  staleTime: 60_000,
});

const products = computed(() => productsData.value?.products ?? []);
const hasActiveEvent = computed(() => products.value.length > 0);

const selectedProductIndex = ref(0);

watch(products, (list) => {
  if (list.length > 0) {
    const featuredIdx = list.findIndex((p) => p.featured);
    selectedProductIndex.value = featuredIdx !== -1 ? featuredIdx : 0;
  }
}, { immediate: true });

const activeProduct = computed(() => {
  if (!products.value.length) return null;
  return products.value[selectedProductIndex.value] ?? products.value[0];
});

const formattedPrice = computed(() => (activeProduct.value ? formatBRL(activeProduct.value.priceCents) : ""));

// Gratuidade liga/desliga pelo preço do produto no Admin: R$ 0 = evento gratuito.
const isFree = computed(() => activeProduct.value?.priceCents === 0);

const productTitle = computed(() => cleanTitle(activeProduct.value?.title ?? "P5 DownWind Day"));

const { data: nextSessionsData } = useQuery({
  queryKey: ["public-next-sessions"],
  queryFn: () => api.get<{ sessions: NextSession[] }>("/public/next-sessions"),
  staleTime: 60_000,
});

const nextSessions = computed(() => nextSessionsData.value?.sessions ?? []);

function formatEventDate(iso: string) {
  const label = new Date(iso).toLocaleDateString("pt-BR", { weekday: "long", day: "2-digit", month: "long" });
  return label.charAt(0).toUpperCase() + label.slice(1);
}

const nextDateLabel = computed(() => {
  const sessions = nextSessions.value;
  if (!sessions.length) return "Sábado, 12 de dezembro";
  return formatEventDate(sessions[0].startsAt);
});

// A capacidade vem da turma (20 vagas nesta edição); 20 é só o fallback.
const totalSpots = computed(() => nextSessions.value[0]?.capacity ?? 20);
const spotsLeft = computed(() => {
  const s = nextSessions.value[0];
  return s ? Math.max(s.capacity - s.booked, 0) : null;
});
const spotsLeftLabel = computed(() => {
  if (spotsLeft.value === null || spotsLeft.value >= totalSpots.value) return null;
  return spotsLeft.value === 1 ? "resta 1 vaga" : `restam ${spotsLeft.value} vagas`;
});
const unlimitedSpots = computed(() => !!nextSessions.value[0] && isUnlimitedCapacity(nextSessions.value[0].capacity));
// Texto das vagas da próxima turma — null até a turma carregar, para não exibir um número errado.
const spotsLabel = computed(() => {
  if (!nextSessions.value.length) return null;
  if (unlimitedSpots.value) return "Vagas ilimitadas";
  return `Apenas ${totalSpots.value} vagas` + (spotsLeftLabel.value ? ` · ${spotsLeftLabel.value}` : "");
});

const included = [
  { icon: Coffee, title: "Café da manhã na P5", detail: "A partir das 7h, antes da saída para a Prainha." },
  { icon: Bus, title: "Van até a Prainha", detail: "Saída da P5 Kite House às 8h30 até o ponto de largada, na Prainha." },
  { icon: Droplets, title: "Hidratação", detail: "Água para você navegar bem hidratado." },
  { icon: Gift, title: "Gorro de Papai Noel", detail: "Para navegar no clima do Natal." },
  { icon: LifeBuoy, title: "Apoio na água", detail: "Equipe P5 acompanhando você durante todo o percurso." },
  { icon: Wind, title: "Apoio dos kite boys", detail: "Os kite boys da P5 dando suporte a você no dia." },
  { icon: Camera, title: "Registro fotográfico", detail: "Fotos da sua experiência no mar." },
  { icon: Sun, title: "Day use na P5", detail: "Aproveite a estrutura da P5 Kite House depois do percurso." },
  { icon: Wine, title: "Brinde natalino", detail: "Brinde de Natal na chegada à P5." },
  { icon: CupSoda, title: "Cortesia na chegada", detail: "Uma caipirinha ou uma água de coco por participante." },
  { icon: PartyPopper, title: "Festa de confraternização", detail: "Música, celebração e boas energias para encerrar o dia." },
];

const itinerary = [
  { time: "1", title: "07h00 · Abertura da P5", detail: "Café da manhã e check-in dos participantes e dos equipamentos na P5 Kite House." },
  { time: "2", title: "08h30 · Saída da van", detail: "A van sai da P5 rumo ao ponto de largada, na Prainha (no máximo às 8h30)." },
  { time: "3", title: "Downwind Prainha → P5", detail: "Navegação com apoio na água, kite boys e registro fotográfico, de gorro de Papai Noel." },
  { time: "4", title: "Chegada e festa na P5", detail: "Brinde natalino, caipirinha ou água de coco de cortesia, day use e festa de confraternização." },
];

// ── Arte do Evento / Campanha ─────────────────────────────────────────────────
// Banner oficial com texto de campanha e botão de compra do ingresso (sem ampliar/tela cheia).
// Sem arte desta edição ainda: com src vazio, o card mostra só a campanha e o botão de compra.
const banner = {
  src: "",
  alt: "Arte do P5 DownWind Day de Natal: downwind da Prainha até a P5 Kite House",
  headline: "O Natal também tem vento.",
  text: "Downwind da Prainha até a P5, de gorro de Papai Noel, com apoio na água, kite boys e fotos. Na chegada, brinde natalino e festa de confraternização.",
};
</script>

<template>
  <div class="min-h-screen bg-paper">
    <WellnessHeader :hide-nav="!hasActiveEvent" :hide-buy-cta="!hasActiveEvent" />
    <HelpFab />

    <main v-if="loadingProducts" class="mx-auto max-w-6xl px-6 py-24 text-sm text-ink-soft">
      Carregando…
    </main>

    <main v-else-if="!hasActiveEvent" class="flex min-h-[calc(100vh-73px)] flex-col justify-between">
      <section class="relative overflow-hidden py-20 md:py-28">
        <div class="hero-orb hero-orb--blue"></div>
        <div class="hero-orb hero-orb--cream"></div>

        <div class="relative z-10 mx-auto max-w-3xl px-6 text-center">
          <p class="eyebrow mb-6 justify-center text-xs tracking-wider">
            <Compass :size="14" class="text-magenta" />
            <span>P5 KITE HOUSE · FORTALEZA</span>
          </p>

          <h1 class="font-serif text-4xl font-black leading-[1.08] text-ink md:text-6xl">
            Sem inscrições abertas <span class="text-magenta">no momento.</span>
          </h1>

          <p class="mx-auto mt-6 max-w-xl text-base leading-relaxed text-ink-soft md:text-lg">
            As inscrições da edição anterior foram encerradas. Em breve divulgaremos as próximas datas e experiências na P5 Kite House.
          </p>

          <div class="mt-10 flex flex-wrap items-center justify-center gap-4">
            <button class="button-magenta" @click="router.push('/entrar')">
              Acessar Portal do aluno <ArrowRight :size="18" />
            </button>
            <button
              class="rounded-full border border-line bg-white/80 px-5 py-3 text-sm font-semibold text-ink transition-colors hover:border-ink"
              @click="router.push('/voucher')"
            >
              Tenho um voucher
            </button>
          </div>
        </div>
      </section>

      <footer class="border-t border-line/80 bg-ink py-12 text-white">
        <div class="mx-auto flex max-w-6xl flex-col items-center justify-between gap-6 px-6 md:flex-row">
          <img src="/logo-downwind-dark.webp" alt="P5 DownWind Day" class="h-8 w-auto" />

          <p class="text-center text-xs text-white/60 md:text-left">
            P5 Kite House.<br />
            Vento a favor, mar em movimento.
          </p>

          <div class="flex items-center gap-6 text-xs font-medium text-white/80">
            <button class="hover:text-white" @click="router.push('/entrar')">Área do aluno</button>
            <button class="hover:text-white" @click="router.push('/acesso-admin')">Acesso equipe</button>
          </div>
        </div>

        <div class="mt-8 flex justify-center border-t border-white/10 px-6 pt-6">
          <a
            href="https://prolins.com.br"
            target="_blank"
            rel="noopener noreferrer"
            aria-label="Powered by Prolins Software House e Outsource"
            class="opacity-80 transition-opacity hover:opacity-100"
          >
            <img src="/prolins-selo.webp" alt="Powered by Prolins Software House e Outsource" width="56" height="56" class="h-14 w-14" />
          </a>
        </div>
      </footer>
    </main>

    <main v-else>
      <!-- HERO -->
      <section class="relative overflow-hidden pt-4 pb-16 md:py-20">
        <div class="hero-orb hero-orb--blue"></div>
        <div class="hero-orb hero-orb--cream"></div>

        <div class="relative z-10 mx-auto grid max-w-6xl gap-12 px-6 md:grid-cols-[1.1fr_0.9fr] md:items-center">
          <div>
            <p class="eyebrow mb-6 text-xs tracking-wider flex flex-wrap items-center gap-2">
              <Compass :size="14" class="text-magenta" />
              <span>P5 KITE HOUSE</span>
              <span class="text-ink-soft/40">·</span>
              <TreePine :size="14" class="text-magenta" />
              <span>DOWNWIND DAY DE NATAL</span>
            </p>

            <h1 class="font-serif text-5xl font-black leading-[1.05] text-ink md:text-6xl">
              O Natal também
              <span class="text-magenta">tem vento.</span>
            </h1>

            <p class="mt-6 max-w-md text-base leading-relaxed text-ink-soft md:text-lg">
              <strong class="font-semibold text-ink">{{ nextDateLabel }}</strong> · Downwind da Prainha até a P5 Kite House,
              com café da manhã às 7h, van até a Prainha, apoio na água, kite boys e registro fotográfico. Na chegada, brinde natalino e festa de confraternização na P5.
            </p>

            <div class="mt-8 flex flex-wrap items-center gap-5">
              <button class="button-magenta" @click="router.push('/comprar')">
                Garantir minha vaga<template v-if="activeProduct"> · {{ isFree ? "Gratuito" : formattedPrice }}</template>
                <ArrowRight :size="18" />
              </button>
              <button
                class="text-sm font-semibold text-ink underline underline-offset-4 transition-colors hover:text-magenta"
                @click="scrollToInclui"
              >
                Ver o que está incluído
              </button>
            </div>

            <div class="mt-8 flex flex-wrap gap-x-6 gap-y-2 text-xs font-medium text-ink-soft">
              <span class="inline-flex items-center gap-1.5"><Check :size="15" class="text-magenta" /> Café da manhã 7h · van sai 8h30</span>
              <span class="inline-flex items-center gap-1.5"><Check :size="15" class="text-magenta" /> Gorro de Papai Noel e brinde natalino</span>
              <span class="inline-flex items-center gap-1.5"><Check :size="15" class="text-magenta" /> Festa de confraternização na P5</span>
              <span v-if="spotsLabel" class="inline-flex items-center gap-1.5"><Check :size="15" class="text-magenta" /> {{ spotsLabel }}</span>
            </div>
          </div>

          <!-- STACKED PRODUCT CARDS CONTAINER -->
          <div class="relative mx-auto w-full max-w-md">
            <div class="relative rounded-[2rem] border border-line/80 bg-white p-6 shadow-2xl md:p-8">
              <div class="text-center">
                <div class="inline-flex items-center gap-2.5">
                  <img src="/logo-downwind.webp" :alt="productTitle" class="h-7 w-auto" />
                  <span class="rounded-full border border-magenta/30 bg-magenta/10 px-2.5 py-0.5 font-mono text-[9px] font-bold tracking-wider text-magenta uppercase">Natal</span>
                </div>
                <p class="mt-2 text-xs font-medium text-ink-soft">
                  {{ isFree ? "Inscrição gratuita" : "Com ou sem lycra" }}, tudo incluso.
                </p>
              </div>

              <!-- Stacked Product Cards -->
              <div class="mt-6 space-y-3">
                <div
                  v-for="(p, index) in products"
                  :key="p.id"
                  :class="[
                    'relative flex cursor-pointer items-center justify-between rounded-2xl border p-4 transition-all',
                    selectedProductIndex === index
                      ? 'border-magenta bg-white ring-2 ring-magenta/20 shadow-md'
                      : 'border-line/80 bg-warm/30 hover:border-ink/40 hover:bg-white',
                  ]"
                  @click="selectedProductIndex = index"
                >
                  <div class="pr-2">
                    <h3 class="font-serif text-sm font-bold text-ink">{{ cleanTitle(p.title) }}</h3>
                    <p class="mt-1 text-xs text-ink-soft">Prainha → P5 Kite House</p>
                  </div>

                  <div class="shrink-0 text-right">
                    <span v-if="p.priceCents === 0" class="block font-mono text-[9px] font-bold uppercase tracking-wider text-magenta">Gratuito</span>
                    <span class="font-sans text-base font-bold text-ink">{{ formatBRL(p.priceCents) }}</span>
                  </div>
                </div>
              </div>

              <!-- Route details footer inside card -->
              <div class="mt-6 flex items-center justify-between border-t border-line/60 pt-4 text-xs text-ink-soft">
                <div>
                  <p class="font-mono text-[9px] font-bold uppercase tracking-wider text-ink-soft">Largada</p>
                  <p class="font-serif font-bold text-ink">Prainha</p>
                </div>
                <div class="flex flex-col items-center">
                  <Wind :size="18" class="text-magenta shrink-0" />
                  <span class="font-mono text-[9px] text-ink-soft">downwind</span>
                </div>
                <div class="text-right">
                  <p class="font-mono text-[9px] font-bold uppercase tracking-wider text-ink-soft">Chegada · Festa</p>
                  <p class="font-serif font-bold text-ink">P5 Kite House</p>
                </div>
              </div>
            </div>

            <!-- Floating Top Badge -->
            <span class="absolute -top-3 -right-2 inline-flex items-center gap-1.5 rounded-full border border-magenta/20 bg-white px-3.5 py-1 text-[11px] font-semibold text-magenta shadow-sm">
              <Compass :size="12" /> {{ nextDateLabel }}<template v-if="spotsLabel"> · {{ unlimitedSpots ? "vagas ilimitadas" : `apenas ${totalSpots} vagas` }}</template>
            </span>

            <!-- Bottom Label -->
            <span class="absolute -bottom-3 left-6 rounded-full border border-line bg-white px-3.5 py-1 text-[11px] font-medium text-ink-soft shadow-sm">
              por P5 Kite House
            </span>
          </div>
        </div>
      </section>

      <!-- SECTION: O QUE ESTÁ INCLUSO -->
      <section id="inclui" class="border-t border-line/60 bg-warm/40 py-20">
        <div class="mx-auto max-w-6xl px-6">
          <p class="eyebrow mb-2">TUDO INCLUÍDO NO SEU INGRESSO</p>
          <div class="grid gap-6 md:grid-cols-[1.2fr_1fr] md:items-end">
            <h2 class="font-serif text-3xl font-bold leading-tight text-ink md:text-5xl">
              O que está<br />
              <span class="text-magenta">incluso.</span>
            </h2>
            <p class="text-base leading-relaxed text-ink-soft">
              Do café da manhã às 7h na P5 à festa de confraternização na chegada, passando pela van até a Prainha, pelo apoio na água, pelos kite boys e pelo registro fotográfico, tudo já está no seu ingresso.
            </p>
          </div>

          <div class="mt-12 grid gap-5 sm:grid-cols-2 lg:grid-cols-4">
            <div
              v-for="item in included"
              :key="item.title"
              class="flex flex-col gap-4 rounded-[var(--radius-card)] border border-line/80 bg-white p-6"
            >
              <span class="flex h-10 w-10 items-center justify-center rounded-full bg-magenta/10 text-magenta">
                <component :is="item.icon" :size="19" />
              </span>
              <div>
                <h3 class="font-sans text-sm font-bold text-ink">{{ item.title }}</h3>
                <p class="mt-1.5 text-xs leading-relaxed text-ink-soft">{{ item.detail }}</p>
              </div>
            </div>
          </div>
        </div>
      </section>

      <!-- SECTION: PERCURSO / COMO FUNCIONA -->
      <section id="percurso" class="py-20">
        <div class="mx-auto max-w-6xl px-6">
          <p class="eyebrow mb-2"><WaveIcon :size="14" /> PRAINHA → P5 KITE HOUSE</p>
          <h2 class="font-serif text-3xl font-bold text-ink md:text-5xl">
            Como funciona <span class="text-magenta">o seu dia.</span>
          </h2>

          <div class="mt-14 grid gap-x-8 gap-y-12 sm:grid-cols-2 md:grid-cols-4">
            <div v-for="(step, i) in itinerary" :key="step.title" class="relative">
              <div class="flex items-center gap-3">
                <span class="flex h-11 w-11 shrink-0 items-center justify-center rounded-full bg-ink font-mono text-sm font-bold text-white">
                  {{ step.time }}
                </span>
                <div v-if="i % 4 !== 3 && i < itinerary.length - 1" class="hidden h-px flex-1 bg-line md:block"></div>
              </div>
              <h3 class="mt-5 font-serif text-lg font-bold text-ink">{{ step.title }}</h3>
              <p class="mt-1.5 text-sm leading-relaxed text-ink-soft">{{ step.detail }}</p>
            </div>
          </div>

          <p class="mt-12 text-xs italic text-ink-soft">
            Chegue cedo: a van sai da P5 às 8h30, no máximo. O percurso depende do vento e do mar.
          </p>
        </div>
      </section>

      <!-- SECTION: FESTA DE CONFRATERNIZAÇÃO NA P5 -->
      <section id="festa" class="border-t border-line/60 bg-ink py-20 text-white">
        <div class="mx-auto max-w-6xl px-6">
          <p class="font-mono text-xs font-medium tracking-widest uppercase text-white/60">FESTA DE CONFRATERNIZAÇÃO NA P5</p>
          <h2 class="mt-2 font-serif text-3xl font-bold leading-tight md:text-4xl">
            Depois do mar, <span class="text-sky-300">festa de Natal.</span>
          </h2>
          <p class="mt-4 max-w-2xl text-sm leading-relaxed text-white/70">
            Depois de uma experiência incrível no mar, todos os participantes se reúnem para uma festa especial de Natal na P5 Kite House.
          </p>

          <div class="mt-12 grid gap-8 md:grid-cols-3">
            <div class="flex flex-col gap-3">
              <Music :size="26" class="text-sky-300" />
              <h3 class="font-serif text-lg font-bold">Música e celebração</h3>
              <p class="text-sm leading-relaxed text-white/70">
                Música, boas energias e muita confraternização para encerrar o dia em grande estilo.
              </p>
            </div>
            <div class="flex flex-col gap-3">
              <Wine :size="26" class="text-sky-300" />
              <h3 class="font-serif text-lg font-bold">Brinde de Natal</h3>
              <p class="text-sm leading-relaxed text-white/70">
                Brinde natalino na chegada e uma caipirinha ou água de coco de cortesia.
              </p>
            </div>
            <div class="flex flex-col gap-3">
              <Sun :size="26" class="text-sky-300" />
              <h3 class="font-serif text-lg font-bold">Day use na P5</h3>
              <p class="text-sm leading-relaxed text-white/70">
                Aproveite a estrutura da P5 Kite House com a galera do kite.
              </p>
            </div>
          </div>
        </div>
      </section>

      <!-- SECTION: ARTE OFICIAL DO EVENTO -->
      <section id="arte-evento" class="border-t border-line/60 bg-paper py-20">
        <div class="mx-auto max-w-6xl px-6">
          <div class="mb-10">
            <p class="eyebrow mb-2">
              <Sparkles :size="14" class="text-magenta" /> MATERIAL VISUAL OFICIAL
            </p>
            <h2 class="font-serif text-3xl font-bold text-ink md:text-5xl">
              <template v-if="banner.src">Arte oficial <span class="text-magenta">do evento.</span></template>
              <template v-else>P5 DownWind Day <span class="text-magenta">de Natal.</span></template>
            </h2>
            <p class="mt-3 max-w-2xl text-sm leading-relaxed text-ink-soft">
              Um dia para reunir a galera do kite, celebrar o Natal e aproveitar o melhor do mar: downwind da Prainha até a P5 Kite House e festa de confraternização na chegada.
            </p>
          </div>

          <!-- Card da Arte + Campanha -->
          <div class="overflow-hidden rounded-3xl border border-line/80 bg-white shadow-xl">
            <div v-if="banner.src" class="bg-warm/30">
              <img :src="banner.src" :alt="banner.alt" class="block h-auto w-full" />
            </div>

            <!-- Rodapé: texto de campanha + compra do ingresso -->
            <div
              :class="[
                'flex flex-col gap-5 bg-white p-6 md:flex-row md:items-center md:justify-between md:gap-8 md:p-8',
                banner.src ? 'border-t border-line/60' : '',
              ]"
            >
              <div class="max-w-2xl">
                <p class="font-mono text-[10px] font-bold uppercase tracking-wider text-magenta">
                  {{ nextDateLabel }}<template v-if="spotsLabel"> · {{ spotsLabel }}</template>
                </p>
                <h3 class="mt-1.5 font-serif text-xl font-bold leading-snug text-ink md:text-2xl">{{ banner.headline }}</h3>
                <p class="mt-2 text-sm leading-relaxed text-ink-soft">{{ banner.text }}</p>
              </div>

              <button class="button-magenta shrink-0 justify-center px-4! text-center text-sm sm:px-[1.6rem]! sm:whitespace-nowrap sm:text-base" @click="router.push('/comprar')">
                <Ticket :size="18" class="hidden shrink-0 sm:block" />
                <template v-if="isFree">Garantir inscrição gratuita</template>
                <template v-else>Comprar ingresso<template v-if="activeProduct"> · {{ formattedPrice }}</template></template>
              </button>
            </div>
          </div>
        </div>
      </section>

      <!-- SECTION: PREÇO / CTA -->
      <section id="preco" class="border-t border-line/60 py-20">
        <div class="mx-auto max-w-5xl px-6 text-center">
          <p class="eyebrow mb-2 justify-center">{{ isFree ? "EVENTO GRATUITO · R$ 0,00" : "INGRESSO" }}</p>
          <h2 class="font-serif text-3xl font-bold text-ink md:text-5xl">
            {{ isFree ? "Evento gratuito," : "Com ou sem lycra," }} <span class="text-magenta">tudo incluso.</span>
          </h2>
          <p class="mt-3 text-sm text-ink-soft">
            <template v-if="spotsLabel">{{ spotsLabel }}. </template>{{ nextDateLabel }} · Downwind Prainha → P5 Kite House e festa de Natal na P5.
            {{ isFree ? "Inscrição gratuita com confirmação instantânea." : "Pagamento seguro via Pix." }}
          </p>

          <div class="mt-10 max-w-2xl mx-auto flex flex-col gap-3 text-left">
            <div
              v-for="p in products"
              :key="p.id"
              :class="[
                'flex flex-col sm:flex-row items-start sm:items-center justify-between gap-4 rounded-2xl border p-5 transition-all shadow-sm',
                p.featured ? 'border-magenta/80 bg-white ring-2 ring-magenta/20' : 'border-line/80 bg-white/80 hover:border-ink/40',
              ]"
            >
              <div class="flex flex-wrap items-center gap-2.5">
                <h3 class="font-sans text-base font-bold text-ink">{{ cleanTitle(p.title) }}</h3>
                <span v-if="p.priceCents === 0" class="rounded-full bg-magenta/10 px-2.5 py-0.5 font-mono text-[9px] font-bold tracking-wider text-magenta uppercase">Gratuito</span>
              </div>

              <div class="flex w-full sm:w-auto items-center justify-between sm:justify-end gap-5">
                <span class="font-serif text-2xl font-black text-ink">{{ formatBRL(p.priceCents) }}</span>
                <button class="button-magenta px-5! py-2.5! text-xs font-bold shrink-0" @click="router.push('/comprar')">
                  Garantir <ArrowRight :size="14" />
                </button>
              </div>
            </div>
          </div>
        </div>
      </section>

      <!-- FOOTER -->
      <footer class="border-t border-line/80 bg-ink py-12 text-white">
        <div class="mx-auto flex max-w-6xl flex-col items-center justify-between gap-6 px-6 md:flex-row">
          <img src="/logo-downwind-dark.webp" alt="P5 DownWind Day" class="h-8 w-auto" />

          <p class="text-xs text-white/60 text-center md:text-left">
            P5 Kite House.<br />
            Vento a favor, mar em movimento.
          </p>

          <div class="flex items-center gap-6 text-xs font-medium text-white/80">
            <button class="hover:text-white" @click="router.push('/entrar')">Área do aluno</button>
            <button class="hover:text-white" @click="router.push('/acesso-admin')">Acesso equipe</button>
          </div>
        </div>

        <div class="mt-8 flex justify-center border-t border-white/10 px-6 pt-6">
          <a
            href="https://prolins.com.br"
            target="_blank"
            rel="noopener noreferrer"
            aria-label="Powered by Prolins Software House e Outsource"
            class="opacity-80 transition-opacity hover:opacity-100"
          >
            <img src="/prolins-selo.webp" alt="Powered by Prolins Software House e Outsource" width="56" height="56" class="h-14 w-14" />
          </a>
        </div>
      </footer>
    </main>
  </div>
</template>
