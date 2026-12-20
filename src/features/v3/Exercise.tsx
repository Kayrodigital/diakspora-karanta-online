import { useState } from "react";
import { study } from "./platform/study";
import { nahou, tajwid } from "./platform/books";
const terms = [
  ["المُكَلَّف", "La personne légalement responsable"],
  ["التَّوْبَة", "Le repentir"],
  ["النَّجَاسَة", "L’impureté"],
  ["الوُضُوء", "Les ablutions"],
  ["السُّنَن", "Les actes recommandés"],
  ["الفَضَائِل", "Les actes méritoires"],
  ["التَّيَمُّم", "La purification sèche"],
  ["الحَيْض", "Les menstruations"],
  ["النِّفَاس", "Les lochies"],
  ["الصَّلَاة", "La prière"],
  ["الفَرَائِض", "Les obligations"],
  ["القَضَاء", "Le rattrapage"],
  ["سُجُودُ السَّهْو", "Les prosternations de réparation"],
];
function prompt(book: string, n: number) {
  if (book === nahou)
    return {
      question: "Quel exemple forme une phrase complète ?",
      word: "",
      answer: "الْبُسْتَانُ جَمِيلٌ",
      options: ["الْبُسْتَانُ", "الْبُسْتَانُ جَمِيلٌ", "جَمِيلٌ"],
      why: "« Le jardin est beau » exprime une idée complète. Les deux mots isolés ne donnent pas ici la même information.",
    };
  if (book === tajwid)
    return {
      question:
        "Quel est l’objectif du tajwid présenté dans cette introduction ?",
      word: "",
      answer: "Préserver la récitation des erreurs",
      options: [
        "Accélérer la lecture",
        "Traduire chaque mot",
        "Préserver la récitation des erreurs",
      ],
      why: "Le travail porte notamment sur les caractéristiques et les droits des lettres.",
    };
  // Révisions lexicales du livre. Les séances sans titre précis révisent des termes antérieurs.
  const termsByLesson = [
    0, 1, 0, 0, 0, 2, 2, 3, 4, 3, 5, 3, 3, 3, 10, 10, 4, 5, 10, 2, 6, 6, 6, 4,
    5, 6, 7, 7, 8, 9, 9, 9, 9, 10, 4, 5, 9, 9, 9, 9, 11, 11, 12, 12, 12, 12, 12,
    12, 12, 12, 12, 0, 2, 4, 6, 8, 10,
  ];
  const index = termsByLesson[n - 1] ?? 0;
  const [word, answer] = terms[index];
  const options = [
    terms[(index + 3 + (n % 3)) % terms.length][1],
    terms[(index + 8) % terms.length][1],
  ];
  options.splice((n + 1) % 3, 0, answer);
  return {
    question: "Révision du livre · Quel sens correspond à ce terme ?",
    word,
    answer,
    options,
    why: word + " — " + answer + ".",
  };
}
export function Exercise({
  book,
  n,
  profile,
  id,
}: {
  book: string;
  n: number;
  profile?: string;
  id: string;
}) {
  const q = prompt(book, n);
  const [choice, choose] = useState(""),
    [error, fail] = useState(false),
    [busy, lock] = useState(false);
  async function answer(v: string) {
    if (choice || busy) return;
    choose(v);
    fail(false);
    if (!profile) return;
    lock(true);
    try {
      await study(profile, "exercise", id, {
        p_body: v === q.answer ? "yes" : "no",
      });
    } catch {
      fail(true);
    } finally {
      lock(false);
    }
  }
  return (
    <section className="studyBox">
      <small className="label">Entraînement · Autocorrection</small>
      <h3>{q.question}</h3>
      {q.word && (
        <p className="term" lang="ar" dir="rtl">
          {q.word}
        </p>
      )}
      {q.options.map((v) => (
        <button
          key={v}
          lang={book === nahou ? "ar" : "fr"}
          dir="auto"
          className="row"
          disabled={!!choice || busy}
          aria-pressed={choice === v}
          onClick={() => answer(v)}
        >
          {v}
        </button>
      ))}
      <div role="status">
        {choice && (
          <>
            <p>
              <strong>
                {choice === q.answer ? "Bonne réponse !" : "À revoir"}
              </strong>
              <br />
              {q.why}
            </p>
            {error && <p>Résultat non enregistré.</p>}
            <button
              className="btn soft"
              disabled={busy}
              onClick={() => choose("")}
            >
              Réessayer
            </button>
          </>
        )}
      </div>
    </section>
  );
}
