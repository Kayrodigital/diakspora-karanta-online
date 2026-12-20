import { adminCall } from "./platform/admin";
import { Link, Navigate } from "@tanstack/react-router";
import { authClient } from "./platform/client";
import { teamCall } from "./platform/team";
import { familyAccess } from "./platform/access";
import { PrivateSpace } from "./Access";
import { useState, useEffect } from "react";

import { books, labels } from "./domain/lesson";

import { Row, Simple } from "./ui/Elements";
export function Other({ page }: { page: string }) {
  const [letter, set] = useState("");
  const [role, identify] = useState<
    "parent" | "learner" | "team" | "blocked" | null
  >();
  useEffect(() => {
    let live = true;
    if (page === "espace") {
      async function resolve() {
        const session = (await authClient.auth.getSession()).data.session;
        if (!session) return null;
        if ((await adminCall<{ admin: boolean }>("access")).admin)
          return "team" as const;
        const a = await familyAccess();
        if (a)
          return a.roles.includes("parent")
            ? ("parent" as const)
            : ("learner" as const);
        return (await teamCall().catch(() => null))
          ? ("team" as const)
          : ("blocked" as const);
      }
      resolve()
        .then((r) => {
          if (live) identify(r);
        })
        .catch(() => {
          if (live) identify("blocked");
        });
    }
    return () => {
      live = false;
    };
  }, [page]);
  if (page === "espace" && role === "blocked")
    return (
      <Simple title="Mon espace" img="I08">
        <p>Accès indisponible. Vérifiez votre compte.</p>
        <Link className="btn full" to="/v3/connexion">
          Se reconnecter
        </Link>
      </Simple>
    );
  if (page === "espace" && role === "team")
    return <Navigate to="/v3/equipe" replace />;
  if (page === "espace" && (role === "parent" || role === "learner"))
    return <PrivateSpace role={role} />;
  if (page === "espace" && role === undefined)
    return <p className="wrap">Chargement…</p>;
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
      <Simple title="Mon espace" img="I08">
        <Link className="btn full" to="/v3/connexion">
          Se connecter
        </Link>
        <p>
          Élèves, parents, professeurs, assistants et administrateurs utilisent
          la même connexion.
        </p>
        <Link className="row" to="/v3/apprendre">
          Explorer les cours gratuits
        </Link>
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
