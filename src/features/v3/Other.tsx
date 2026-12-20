import {Link,Navigate} from "@tanstack/react-router"
import {authClient} from "./platform/client"
import {teamCall} from "./platform/team"
import { familyAccess } from "./platform/access";
import { PrivateSpace } from "./Access";
import { useState, useEffect } from "react";
import { clearCatalogue } from "./catalogue";
import { books, course, labels } from "./domain/lesson";
import { changePerson, person, profiles, saved } from "./platform/demo";
import { Notes, Row, Simple } from "./ui/Elements";
import { V3Link } from "./ui/Link";
export function Other({ page }: { page: string }) {
  const [letter, set] = useState(""),
    [selected, selectProfile] = useState(person);
  const [role, identify] = useState<"parent" | "learner" | "team" | null>();
  useEffect(() => {
    let live = true;
    if (page === "espace")
      familyAccess()
        .then(async (a) => {
          if(!a && (await authClient.auth.getSession()).data.session && await teamCall().catch(()=>null)){if(live)identify("team");return}
          if (live)
            identify(
              a ? (a.roles.includes("parent") ? "parent" : "learner") : null,
            );
        })
        .catch(() => {
          if (live) identify(null);
        });
    return () => {
      live = false;
    };
  }, [page]);
  if (page === "espace" && role === "team")return <Navigate to="/v3/equipe" replace/>;
  if (page === "espace" && role !== null && role!=="team")
    return role ? (
      <PrivateSpace role={role} />
    ) : (
      <p className="wrap">Chargement…</p>
    );
  if (page === "alphabet")
    return (
      <Simple title="Repérer le bâ’" img="I08">
        <div className="arabic" lang="ar">
          ب
        </div>
        <h2>Où est la même lettre ?</h2>
        <div className="choices">
          {["ت", "ب"].map((c) => (
            <button key={c} onClick={() => set(c)}>
              <span lang="ar">{c}</span>
            </button>
          ))}
        </div>
        <p role="status">
          {letter === "ب"
            ? "Bravo ! Un point en dessous."
            : letter
              ? "Cherchez un point sous la lettre."
              : "Observez la place des points."}
        </p>
        <Row title="Comprendre une phrase" to="decouverte" />
        <Row title="Retour au catalogue" to="apprendre" />
      </Simple>
    );
  if (page === "espace")
    return (
      <Simple title="Mon apprentissage" img="I08">
        <V3Link screen="connexion" className="btn full">
          Connexion QA
        </V3Link>
        <Link className="row" to="/v3/equipe">Espace professeur et assistant</Link>
        <div key={selected}>
          <small className="label">Profils de démonstration</small>
          <div className="switch">
            {profiles.map((name, i) => (
              <button
                key={i}
                aria-pressed={i === selected}
                onClick={() => {
                  changePerson(i);
                  clearCatalogue();
                  selectProfile(i);
                }}
              >
                {name}
              </button>
            ))}
          </div>
          <p className="localProfile">
            Les notes et les essais de {profiles[selected]} restent sur cet
            appareil. Ces profils fictifs sont accessibles à toute personne
            utilisant ce navigateur.
          </p>
          <Row title="Explorer les cours" to="apprendre" />
          {saved("lastQA") && (
            <Row
              title="Revoir la présentation QA"
              sub="Lecture repérée sur cet appareil"
              to={"lecture/" + saved("lastQA")}
            />
          )}
          <Row
            title={course.method}
            sub={
              saved("status") === "completed"
                ? "Terminée · En autonomie"
                : saved("status")
                  ? "Reprendre la séance"
                  : "Commencer"
            }
            to="seance"
          />
          {saved("bookmark") && <p>★ Séance ajoutée à vos favoris</p>}
          <Notes />
        </div>
      </Simple>
    );
  const book = Number(page.slice(-1));
  const [title, img, desc] =
    page === "classe"
      ? ["Lecture arabe", "I07", "Cours en groupe avec un professeur."]
      : page === "majliss"
        ? [
            "Majliss",
            "I05",
            "Retrouvez les assises de Kandialon et les enseignements des professeurs du village.",
          ]
        : page === "boutique"
          ? ["La librairie", "I13", books.join(" · ")]
          : page === "tajwid"
            ? ["Tajwid", "I10", "Améliorer ma récitation"]
            : [books[book], "I03", labels[book]];
  return (
    <Simple title={title} img={img}>
      <p>{desc}</p>
      <p>Ce parcours sera proposé dans une prochaine version de la maquette.</p>
      <Row title="Retour au catalogue" to="apprendre" />
      <Row title="Essayer la séance disponible" to="seance" />
    </Simple>
  );
}
