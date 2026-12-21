import {
  useEffect,
  useRef,
  useState,
  type ReactNode,
  type RefObject,
} from "react";
import {
  ArrowDown,
  ArrowRight,
  BookOpen,
  Check,
  ChevronDown,
  Headphones,
  Menu,
  Play,
  Users,
  X,
} from "lucide-react";
import { live } from "../platform/releaseGuard";
import "./landing.css";
const releaseLinks = (import.meta as ImportMeta & { env?: Record<string, string> }).env ?? {};
function liveLink(id: string | undefined, route: "cours" | "lecture" = "cours") {
  return id && /^[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}$/.test(id)
    ? "/v3/" + route + "/" + id : "/v3/apprendre";
}

const asset = (name: string) => "/v3/media/" + name + ".webp";
const join = "/v3/connexion?invitation=1";
const catalog = "/v3/apprendre";
const steps = [
  {
    image: "I02",
    title: "Un savoir qui se transmet.",
    text: "Dans les villages du Sénégal et de Guinée, la parole du maître, les livres et la tablette de bois ont accompagné des générations d’élèves.",
    label: "Les racines",
  },
  {
    image: "I07",
    title: "La distance n’est plus un obstacle.",
    text: "Retrouvez des cours structurés, regardez une vidéo à votre rythme et revenez à la leçon qui vous intéresse, où que vous soyez.",
    label: "Le lien",
  },
  {
    image: "I10",
    title: "Apprendre, pratiquer, progresser.",
    text: "Prenez des notes, posez vos questions et révisez régulièrement. Les parcours relient le savoir transmis à votre quotidien.",
    label: "La continuité",
  },
];
const courses = [
  {
    title: "Grammaire arabe",
    arabic: "النَّحْوُ",
    book: "Nahou Al-Wadih",
    image: "I03",
    count: 5,
    description:
      "Comprendre la construction des phrases et les règles de la langue arabe.",
    url: live ? liveLink(releaseLinks.VITE_KARANTA_NAHOU_ID) : "/v3/cours/152dae1f-3f6b-41af-a2e7-6ff10e120e01",
  },
  {
    title: "Tajwid",
    arabic: "التَّجْوِيدُ",
    book: "Hidayat al-Mustafid",
    image: "I10",
    count: 5,
    description:
      "Apprendre les règles de récitation du Coran, étape par étape.",
    url: live ? liveLink(releaseLinks.VITE_KARANTA_TAJWID_ID) : "/v3/cours/aff45b88-0d49-4573-a7c5-ce550d0efe2e",
  },
  {
    title: "Jurisprudence malikite",
    arabic: "الْفِقْهُ",
    book: "Mukhtasar Al-Akhdari",
    image: "I01",
    count: 57,
    description: "Découvrir les enseignements d’Al-Akhdari en langue diakanké.",
    url: live ? liveLink(releaseLinks.VITE_KARANTA_AKHDARI_ID) : "/v3/cours/cbfcd804-4499-4def-9496-7485e3fae821",
  },
  {
    title: "Tafsir du Coran",
    arabic: "التَّفْسِيرُ",
    book: "El Hadj Dalo Sylla Karamba Diaby",
    image: "I05",
    count: 135,
    description: "Retrouvez les enseignements d’exégèse du Coran, dans leur ordre d’origine.",
    url: live ? liveLink(releaseLinks.VITE_KARANTA_TAFSIR_ID) : "/v3/cours/4972b20c-794b-447a-a61a-322d3741a220",
  },
];
const paths = [
  {
    name: "À mon rythme",
    icon: BookOpen,
    image: "I03",
    title: "Votre programme, votre rythme.",
    text: "Retrouvez vos séances, reprenez vos vidéos et organisez vos révisions selon votre emploi du temps.",
    items: [
      "Vidéos et notes personnelles",
      "Progression et révisions",
      "Accessible depuis votre téléphone",
    ],
    url: catalog,
    action: "Explorer les cours",
  },
  {
    name: "En classe",
    icon: Users,
    image: "I07",
    title: "Apprendre avec un professeur.",
    text: "Suivez un parcours collectif et bénéficiez de corrections et de conseils de vos enseignants, selon les classes ouvertes.",
    items: [
      "Cours planifiés et replays",
      "Devoirs audio et corrections",
      "Suivi de l’apprentissage",
    ],
    url: join,
    action: "Accéder à Karanta",
  },
  {
    name: "En famille",
    icon: Users,
    image: "I08",
    title: "Accompagner ses enfants.",
    text: "L’espace parent réunit les parcours et les progrès pour soutenir l’apprentissage des enfants. L’ouverture aux familles se fera progressivement.",
    items: [
      "Suivi par profil",
      "Progression et devoirs",
      "Accompagnement parental",
    ],
    url: join,
    action: "Accéder à Karanta",
  },
  {
    name: "En écoute",
    icon: Headphones,
    image: "I05",
    title: "Retrouver la parole des maîtres.",
    text: "Majliss accueillera des enseignements audio par village et par professeur.",
    items: [
      "Catalogue des enseignements",
      "Lecteur audio continu",
      "Favoris et historique",
    ],
    url: "/v3/majliss",
    action: "Découvrir Majliss",
  },
];
const faq = [
  [
    "Puis-je apprendre sans connaître l’arabe ?",
    "Oui, les parcours sont pensés pour différents niveaux. Commencez par les cours qui correspondent à vos acquis. Les formations disponibles évolueront progressivement.",
  ],
  [
    "Les cours sont-ils gratuits ?",
    "Les vidéos du catalogue sont proposées gratuitement. Les éventuelles offres payantes seront présentées ultérieurement.",
  ],
  [
    "Comment accéder à Karanta ?",
    "Explorez les cours gratuits sans inscription. Pour créer un compte de suivi, utilisez une invitation reçue de l’équipe Karanta. Les premières inscriptions sont réservées aux adultes.",
  ],
  [
    "Puis-je utiliser Karanta sur mon téléphone ?",
    "Oui, Karanta est une application web adaptée aux smartphones, tablettes et ordinateurs. La connexion Internet est nécessaire pour regarder les vidéos.",
  ],
  [
    "Qui prépare les cours ?",
    "Retrouvez les enseignements de l’Imam Ba et le Tafsir d’El Hadj Dalo Sylla Karamba Diaby. Les enseignants et assistants disposent d’un espace de préparation et de validation des contenus.",
  ],
  [
    "Puis-je suivre mes enfants ?",
    "L’espace parental permet de suivre les parcours associés à son compte. Son ouverture aux familles est prévue progressivement.",
  ],
];

function Cta({
  href = join,
  children = "Rejoindre Karanta",
  light = false,
}: {
  href?: string;
  children?: ReactNode;
  light?: boolean;
}) {
  return (
    <a className={"kl-cta" + (light ? " kl-cta-light" : "")} href={href}>
      {children}
      <ArrowRight size={19} aria-hidden="true" />
    </a>
  );
}

/** Decorative introduction: no requests on reduced motion / constrained networks;
 * stop decoding when the hero leaves the viewport or the tab is hidden. */
function HeroFilm({
  paused,
  hero,
}: {
  paused: boolean;
  hero: RefObject<HTMLElement | null>;
}) {
  const [source, setSource] = useState<string | null>(null);
  const [playing, setPlaying] = useState(false);
  const failed = useRef(new Set<string>());
  const selectedSource = useRef<string | null>(null);
  useEffect(() => {
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)");
    const portrait = window.matchMedia("(max-width: 760px)");
    const connection = (
      navigator as Navigator & {
        connection?: EventTarget & {
          saveData?: boolean;
          effectiveType?: string;
        };
      }
    ).connection;
    let visible = false;
    let timer: ReturnType<typeof setTimeout>;
    function choose(next: string | null) {
      if (selectedSource.current === next) return;
      selectedSource.current = next;
      setPlaying(false);
      setSource(next);
    }
    function update() {
      clearTimeout(timer);
      const constrained =
        connection?.saveData ||
        /^(slow-2g|2g|3g)$/.test(connection?.effectiveType || "");
      if (
        paused ||
        reduced.matches ||
        constrained ||
        !visible ||
        document.hidden
      ) {
        choose(null);
        return;
      }
      const next =
        "/v3/media/karanta-film-" +
        (portrait.matches ? "mobile" : "desktop") +
        ".mp4";
      if (failed.current.has(next)) {
        choose(null);
        return;
      }
      timer = setTimeout(() => choose(next), 300);
    }
    const observer = new IntersectionObserver(
      (entries) => {
        visible = !!entries[0]?.isIntersecting;
        update();
      },
      { threshold: 0.12 },
    );
    if (hero.current) observer.observe(hero.current);
    const events = [reduced, portrait, connection].filter(
      Boolean,
    ) as EventTarget[];
    events.forEach((target) => target.addEventListener("change", update));
    document.addEventListener("visibilitychange", update);
    return () => {
      clearTimeout(timer);
      observer.disconnect();
      events.forEach((target) => target.removeEventListener("change", update));
      document.removeEventListener("visibilitychange", update);
    };
  }, [paused, hero]);
  if (!source || paused) return null;
  return (
    <video
      key={source}
      className={"kl-hero-film" + (playing ? " kl-film-playing" : "")}
      src={source}
      autoPlay
      muted
      loop
      playsInline
      preload="none"
      aria-hidden="true"
      tabIndex={-1}
      disablePictureInPicture
      onPlaying={() => setPlaying(true)}
      onError={() => {
        failed.current.add(source);
        selectedSource.current = null;
        setPlaying(false);
        setSource(null);
      }}
    />
  );
}

export function Landing() {
  const [menu, setMenu] = useState(false);
  const [active, setActive] = useState(0);
  const [path, setPath] = useState(0);
  const [video, setVideo] = useState(false);
  const [paused, setPaused] = useState(false);
  const root = useRef<HTMLDivElement>(null);
  const stage = useRef<HTMLElement>(null);
  const hero = useRef<HTMLElement>(null);
  const videoButton = useRef<HTMLButtonElement>(null);
  useEffect(() => {
    if (!root.current) return;
    const element = root.current;
    const reduced = window.matchMedia("(prefers-reduced-motion: reduce)");
    let frame = 0;
    const update = () => {
      frame = 0;
      const available = Math.max(
        1,
        document.documentElement.scrollHeight - window.innerHeight,
      );
      element.style.setProperty(
        "--kl-progress",
        String(window.scrollY / available),
      );
      if (!paused && !reduced.matches && hero.current) {
        const h = hero.current.getBoundingClientRect();
        element.style.setProperty(
          "--kl-hero-shift",
          Math.min(125, Math.max(0, -h.top * 0.18)) + "px",
        );
      } else element.style.setProperty("--kl-hero-shift", "0px");
      if (stage.current) {
        const blocks = Array.from(
          stage.current.querySelectorAll<HTMLElement>("[data-step]"),
        );
        let selected = 0;
        blocks.forEach((block, i) => {
          if (block.getBoundingClientRect().top < window.innerHeight * 0.56)
            selected = i;
        });
        setActive(selected);
      }
    };
    const schedule = () => {
      if (!frame) frame = requestAnimationFrame(update);
    };
    schedule();
    window.addEventListener("scroll", schedule, { passive: true });
    window.addEventListener("resize", schedule);
    reduced.addEventListener("change", schedule);
    return () => {
      window.removeEventListener("scroll", schedule);
      window.removeEventListener("resize", schedule);
      reduced.removeEventListener("change", schedule);
      cancelAnimationFrame(frame);
    };
  }, [paused]);
  useEffect(() => {
    if (!menu) return;
    function close(e: KeyboardEvent) {
      if (e.key === "Escape") setMenu(false);
    }
    window.addEventListener("keydown", close);
    return () => window.removeEventListener("keydown", close);
  }, [menu]);
  const selected = paths[path];

  return (
    <div ref={root} className={"kl" + (paused ? " kl-paused" : "")} lang="fr">
      <a className="kl-skip" href="#kl-main">
        Aller au contenu
      </a>
      <header className="kl-nav">
        <div className="kl-progress" aria-hidden="true" />
        <div className="kl-nav-inner">
          <a className="kl-brand" href="#debut" aria-label="Karanta, accueil">
            <img
              src={asset("logo")}
              alt="Diakspora Karanta"
              width="160"
              height="54"
            />
          </a>
          <button
            type="button"
            className="kl-menu-toggle"
            aria-label={menu ? "Fermer le menu" : "Ouvrir le menu"}
            aria-expanded={menu}
            aria-controls="kl-navigation"
            onClick={() => setMenu(!menu)}
          >
            {menu ? <X /> : <Menu />}
          </button>
          <nav
            id="kl-navigation"
            aria-label="Navigation principale"
            className={menu ? "kl-nav-links open" : "kl-nav-links"}
          >
            <a href="#histoire" onClick={() => setMenu(false)}>
              Notre projet
            </a>
            <a href="#formations" onClick={() => setMenu(false)}>
              Les cours
            </a>
            <a href="#parcours" onClick={() => setMenu(false)}>
              Les parcours
            </a>
            <a href="/v3/connexion" onClick={() => setMenu(false)}>
              Connexion
            </a>
            <Cta>J’ai une invitation</Cta>
          </nav>
        </div>
      </header>
      <main id="kl-main">
        <section
          ref={hero}
          className="kl-hero"
          id="debut"
          aria-labelledby="kl-title"
        >
          <picture className="kl-hero-picture">
            <source media="(max-width: 650px)" srcSet={asset("I02")} />
            <img
              src={asset("I01")}
              fetchPriority="high"
              alt="Illustration d’un enseignant et de ses élèves réunis sous un arbre, dans un village ouest-africain."
              width="1344"
              height="576"
            />
          </picture>
          <HeroFilm paused={paused} hero={hero} />
          <div className="kl-hero-shade" />
          <div className="kl-wrap kl-hero-content">
            <span className="kl-kicker kl-kicker-gold">
              <span /> Académie en ligne · Arabe & sciences islamiques
            </span>
            <h1 id="kl-title">
              Le savoir
              <br />
              se transmet.
              <br />
              <em>Sans frontières.</em>
            </h1>
            <p>
              Du cercle de savoir de nos villages à votre quotidien. Apprenez
              l’arabe et les sciences islamiques, où que vous soyez.
            </p>
            <div className="kl-actions">
              <Cta />
              <a className="kl-outline" href="#video">
                <Play size={18} fill="currentColor" aria-hidden="true" /> Voir
                un cours
              </a>
            </div>
            <small>Des vidéos gratuites à découvrir · Accès sur invitation</small>
          </div>
          <div className="kl-hero-bottom kl-wrap">
            <a href="#histoire" className="kl-scroll-link">
              <ArrowDown size={18} /> Découvrir Karanta
            </a>
            <button
              type="button"
              className="kl-motion"
              onClick={() => setPaused(!paused)}
              aria-pressed={paused}
            >
              {paused ? "Activer les effets" : "Réduire les effets"}
            </button>
          </div>
        </section>

        <div className="kl-stats" aria-label="Le catalogue Karanta">
          <div className="kl-wrap kl-stat-grid">
            <div>
              <strong>202</strong>
              <span>vidéos gratuites</span>
            </div>
            <div>
              <strong>4</strong>
              <span>formations vidéo</span>
            </div>
            <div>
              <strong>100%</strong>
              <span>en ligne</span>
            </div>
            <a href={catalog}>
              Découvrir le catalogue <ArrowRight size={18} />
            </a>
          </div>
        </div>

        <section className="kl-story kl-wrap" id="histoire" ref={stage}>
          <div className="kl-story-visual" aria-hidden="true">
            {steps.map((s, i) => (
              <img
                src={asset(s.image)}
                alt=""
                key={s.image}
                loading="lazy"
                className={active === i ? "active" : ""}
              />
            ))}
            <div className="kl-story-caption">
              <span>{steps[active].label}</span>
              <div className="kl-story-dots">
                {steps.map((s, i) => (
                  <i key={s.label} className={active === i ? "active" : ""} />
                ))}
              </div>
            </div>
          </div>
          <div className="kl-story-copy">
            {steps.map((s, i) => (
              <article data-step={i} key={s.label} className="kl-story-step">
                <img
                  className="kl-mobile-story"
                  src={asset(s.image)}
                  alt=""
                  loading="lazy"
                />
                <p className="kl-kicker">
                  <span /> {s.label}
                </p>
                <h2>{s.title}</h2>
                <p>{s.text}</p>
                {i === 2 && (
                  <a className="kl-textlink" href="#formations">
                    Découvrir les enseignements <ArrowRight size={18} />
                  </a>
                )}
              </article>
            ))}
          </div>
        </section>

        <section className="kl-course-section" id="formations">
          <div className="kl-wrap">
            <div className="kl-section-head">
              <div>
                <p className="kl-kicker">
                  <span /> Le catalogue
                </p>
                <h2>Un savoir à portée de main.</h2>
                <p>
                  Trois formations pour commencer, et des disciplines qui
                  s’enrichiront avec le temps.
                </p>
              </div>
              <a className="kl-textlink" href={catalog}>
                Tous les cours <ArrowRight size={18} />
              </a>
            </div>
            <div className="kl-courses">
              {courses.map((c) => (
                <a className="kl-course" href={c.url} key={c.title}>
                  <div className="kl-course-image">
                    <img src={asset(c.image)} alt="" loading="lazy" />
                    <span>{c.count} vidéos · Gratuit</span>
                  </div>
                  <div className="kl-course-body">
                    <p lang="ar" dir="rtl" className="kl-arabic">
                      {c.arabic}
                    </p>
                    <h3>{c.title}</h3>
                    <span className="kl-book">{c.book}</span>
                    <p>{c.description}</p>
                    <div className="kl-course-link">
                      Découvrir <ArrowRight size={19} />
                    </div>
                  </div>
                </a>
              ))}
            </div>
          </div>
        </section>

        <section className="kl-film" id="video">
          <div className="kl-wrap kl-film-grid">
            <div>
              <p className="kl-kicker kl-kicker-gold">
                <span /> Un vrai cours, dès maintenant
              </p>
              <h2>
                Rencontrez
                <br />
                l’Imam Ba.
              </h2>
              <p>
                Découvrez une séance de Nahou Al-Wadih et faites-vous une idée
                de l’enseignement avant même de créer votre compte.
              </p>
              <a className="kl-textlink kl-gold-link" href={catalog}>
                Voir toutes les vidéos <ArrowRight size={18} />
              </a>
            </div>
            <div className="kl-video">
              {video ? (
                <div className="kl-video-frame">
                  <iframe
                    title="Imam Ba — Nahou Al-Wadih, leçon 1"
                    src="https://www.youtube-nocookie.com/embed/xmiV_m-s3YI?autoplay=1&rel=0"
                    allow="accelerometer; autoplay; encrypted-media; gyroscope; picture-in-picture; web-share"
                    allowFullScreen
                    referrerPolicy="strict-origin-when-cross-origin"
                  />
                  <button
                    className="kl-video-close"
                    onClick={() => {
                      setVideo(false);
                      requestAnimationFrame(() => videoButton.current?.focus());
                    }}
                    aria-label="Fermer la vidéo"
                  >
                    <X />
                  </button>
                </div>
              ) : (
                <button
                  ref={videoButton}
                  className="kl-video-poster"
                  onClick={() => setVideo(true)}
                  aria-label="Lire la leçon de grammaire arabe de l’Imam Ba"
                >
                  <img src={asset("I03")} alt="" loading="lazy" />
                  <span className="kl-video-play">
                    <Play fill="currentColor" size={29} />
                  </span>
                  <span className="kl-video-title">
                    Nahou Al-Wadih <small>Leçon 1 · La phrase complète</small>
                  </span>
                </button>
              )}
              <div className="kl-video-note">
                <span>
                  La vidéo YouTube se charge uniquement à votre demande.
                </span>
                <a
                  href="https://youtu.be/xmiV_m-s3YI"
                  target="_blank"
                  rel="noopener noreferrer"
                >
                  Ouvrir sur YouTube ↗
                </a>
              </div>
            </div>
          </div>
        </section>

        <section className="kl-wrap kl-paths" id="parcours">
          <div className="kl-section-head">
            <div>
              <p className="kl-kicker">
                <span /> Votre façon d’apprendre
              </p>
              <h2>À chacun son chemin.</h2>
              <p>Un même savoir, des parcours adaptés à votre quotidien.</p>
            </div>
          </div>
          <div className="kl-tabs" aria-label="Choisir un parcours">
            {paths.map((p, i) => (
              <button
                key={p.name}
                type="button"
                aria-pressed={path === i}
                onClick={() => setPath(i)}
              >
                <p.icon size={20} aria-hidden="true" />
                {p.name}
              </button>
            ))}
          </div>
          <div className="kl-path-panel" key={path}>
            <div className="kl-path-image">
              <img
                key={selected.image}
                src={asset(selected.image)}
                alt=""
                loading="lazy"
              />
            </div>
            <div className="kl-path-copy">
              <h3>{selected.title}</h3>
              <p>{selected.text}</p>
              <ul>
                {selected.items.map((i) => (
                  <li key={i}>
                    <Check aria-hidden="true" size={19} />
                    {i}
                  </li>
                ))}
              </ul>
              <Cta href={selected.url}>{selected.action}</Cta>
            </div>
          </div>
        </section>

        <section className="kl-product">
          <div className="kl-wrap kl-product-grid">
            <div className="kl-product-content">
              <p className="kl-kicker">
                <span /> L’expérience Karanta
              </p>
              <h2>Moins de distractions. Plus d’apprentissage.</h2>
              <p>
                Une interface pensée pour vous laisser vous concentrer sur
                l’essentiel : lire, écouter, comprendre et mémoriser.
              </p>
              <div className="kl-product-list">
                <div>
                  <BookOpen size={23} />
                  <span>
                    <strong>Un parcours structuré</strong>Des leçons ordonnées,
                    pour ne jamais perdre le fil.
                  </span>
                </div>
                <div>
                  <Headphones size={23} />
                  <span>
                    <strong>Écouter et revoir</strong>Retrouvez les contenus et
                    votre position de lecture.
                  </span>
                </div>
                <div>
                  <Check size={23} />
                  <span>
                    <strong>Voir vos progrès</strong>Des notes et un suivi
                    personnel dans votre espace.
                  </span>
                </div>
              </div>
              <a
                className="kl-textlink"
                href={live ? liveLink(releaseLinks.VITE_KARANTA_FIRST_SESSION_ID, "lecture") : "/v3/lecture/29ef7720-b920-4e7e-a3ad-61bee1112768"}
              >
                Essayer un vrai cours <ArrowRight size={18} />
              </a>
            </div>
            <div className="kl-device-scene">
              <div className="kl-device-bg" />
              <figure>
                <div className="kl-phone">
                  <img
                    src="/v3/media/landing-session.png"
                    alt="Aperçu de l’espace de lecture et de prise de notes."
                    width="213"
                    height="440"
                    loading="lazy"
                  />
                </div>
                <figcaption>
                  Aperçu de la maquette V3 · Exemple de séance
                </figcaption>
              </figure>
            </div>
          </div>
        </section>

        <section className="kl-majliss">
          <div className="kl-majliss-art">
            <img
              src={asset("I05")}
              loading="lazy"
              alt="Illustration d’un cercle de transmission orale au village."
            />
          </div>
          <div className="kl-wrap kl-majliss-inner">
            <p className="kl-kicker kl-kicker-gold">
              <span /> Majliss
            </p>
            <h2>
              Les voix du savoir.
              <br />
              Où que vous soyez.
            </h2>
            <p>
              Retrouvez prochainement les enseignements audio, organisés par village et
              professeur.
            </p>
            <Cta href="/v3/majliss" light>
              Découvrir Majliss
            </Cta>
          </div>
        </section>
        <section className="kl-wrap kl-faq" id="questions">
          <div>
            <p className="kl-kicker">
              <span /> Avant de commencer
            </p>
            <h2>Vos questions.</h2>
          </div>
          <div>
            {faq.map(([q, a]) => (
              <details key={q}>
                <summary>
                  {q}
                  <ChevronDown size={21} aria-hidden="true" />
                </summary>
                <p>{a}</p>
              </details>
            ))}
          </div>
        </section>
        <section className="kl-final">
          <div className="kl-wrap kl-final-content">
            <span lang="ar" dir="rtl" className="kl-final-ar">
              طَلَبُ العِلْمِ
            </span>
            <h2>
              Le premier pas
              <br />
              commence ici.
            </h2>
            <p>
              Redécouvrez le plaisir d’apprendre, renouez avec vos racines et
              avancez à votre rythme.
            </p>
            <div className="kl-actions">
              <Cta />
              <a className="kl-outline" href={catalog}>
                Explorer gratuitement <ArrowRight size={19} />
              </a>
            </div>
            <small>La création d’un compte nécessite une invitation.</small>
          </div>
        </section>
      </main>
      <footer className="kl-footer">
        <div className="kl-wrap">
          <div className="kl-footer-top">
            <a href="#debut" aria-label="Karanta, retour en haut">
              <img
                src={asset("logo")}
                alt="Diakspora Karanta"
                width="170"
                height="57"
              />
            </a>
            <p>Une initiative de Diakspora pour la transmission du savoir.</p>
            <nav aria-label="Liens de pied de page">
              <a href="#formations">Cours</a>
              <a href="/v3/majliss">Majliss</a>
              <a href="/v3/connexion">Mon espace</a>
              <a href="#questions">Questions fréquentes</a>
            </nav>
          </div>
          <div className="kl-footer-bottom">
            <span>© Diakspora Karanta</span>
            <span>Une initiative de transmission du savoir</span>
          </div>
        </div>
      </footer>
    </div>
  );
}
