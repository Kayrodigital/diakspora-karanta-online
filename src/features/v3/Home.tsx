import { nahou, akhdari, tajwid, bookScreen } from "./platform/books";
import { ArrowRight, BookOpen, ChevronRight, Play } from "lucide-react";
import { books, labels } from "./domain/lesson";
import { Row } from "./ui/Elements";
import { V3Link } from "./ui/Link";
export function Home() {
  return (
    <>
      <section className="hero">
        <picture>
          <source media="(max-width:767px)" srcSet="/v3/media/I02.webp" />
          <source media="(max-width:1199px)" srcSet="/v3/media/R01.webp" />
          <img src="/v3/media/I01.webp" alt="" />
        </picture>
        <div className="wrap">
          <small className="label">
            Diakspora Karanta　 /　 Apprendre ensemble
          </small>
          <h1>
            Le savoir
            <br />
            <em>qui nous relie.</em>
          </h1>
          <p>
            Étudiez l’arabe, le Coran et les sciences islamiques à votre rythme
            ou avec un professeur.
          </p>
          <div className="actions">
            <V3Link className="btn gold" screen="seance">
              <Play />
              Essayer une leçon
            </V3Link>
            <V3Link className="btn explore" screen="apprendre">
              <BookOpen />
              Explorer les cours
              <ArrowRight />
            </V3Link>
          </div>
        </div>
      </section>
      <section className="wrap intro">
        <h2>Par où commencer ?</h2>
        <div className="cards">
          {[
            ["I08", "Alphabet arabe", "Je découvre les lettres", "alphabet"],
            ["I09", "Compréhension", "Je lis déjà en arabe", "decouverte"],
            ["I05", "Majliss", "J’écoute les assises", "majliss"],
          ].map(([img, t, d, k]) => (
            <V3Link screen={k} key={k}>
              <img src={"/v3/media/" + img + ".webp"} alt="" />
              <div>
                <h3>{t}</h3>
                {d}
                <ChevronRight />
              </div>
            </V3Link>
          ))}
        </div>
        <div className="mobile">
          <Row
            glyph="ا ب"
            title="Je découvre les lettres"
            sub="Alphabet arabe"
            to="alphabet"
          />
          <Row
            glyph="ع"
            title="Je lis déjà, je veux comprendre"
            sub="Compréhension"
            to="decouverte"
          />
          <Row
            glyph="ت"
            title="Je veux améliorer ma récitation"
            sub="Tajwid"
            to={bookScreen(tajwid)}
          />
        </div>
        <div className="more">
          <div>
            <small className="label">Apprendre</small>
            <h2>Les cours à découvrir</h2>
            {books.map((t, i) => (
              <Row
                key={t}
                title={t}
                sub={labels[i] + (i < 2 ? " · Gratuit" : " · À venir")}
                to={i < 2 ? bookScreen([nahou, akhdari][i]) : "livre2"}
              />
            ))}
          </div>
          <div>
            <h2>Solo ou en classe ?</h2>
            <p>
              Avancez seul avec les cours enregistrés ou rejoignez un groupe et
              retrouvez votre professeur en direct.
            </p>
            <Row
              title="Les voix de nos villages"
              sub="Découvrir le Majliss"
              to="majliss"
            />
            <Row title="Mon apprentissage" to="espace" />
          </div>
        </div>
      </section>
    </>
  );
}
