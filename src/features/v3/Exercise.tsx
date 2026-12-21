import { live } from "./platform/releaseGuard";
import { useEffect, useRef, useState } from "react";
import {
  quizzes,
  submitQuiz,
  reviewList,
  reviewAnswer,
  type Question,
  type Quiz,
  type Feedback,
  type QuizResult,
  type ReviewData,
  type ReviewCard,
  type ReviewResult,
} from "./platform/practice";
import "./practice.css";

const categories = {
  vocabulaire: "Vocabulaire",
  grammaire: "Grammaire",
  comprehension: "Compréhension",
  memorisation: "Mémorisation",
};
const arabic = /[\u0600-\u06ff]/;
function Wording({ text }: { text: string }) {
  // Une phrase française peut inclure des mots arabes : ne pas inverser tout son sens.
  const chunks = text.split(/([\u0600-\u06ff]+(?:\s+[\u0600-\u06ff]+)*)/g);
  return (
    <>
      {chunks.map((chunk, i) =>
        arabic.test(chunk) ? (
          <bdi key={i} lang="ar" dir="rtl" className="practiceArabic">
            {chunk}
          </bdi>
        ) : (
          chunk
        ),
      )}
    </>
  );
}
function QuestionView({
  question,
  value,
  choose,
  disabled = false,
}: {
  question: Question;
  value?: string;
  choose: (value: string) => void;
  disabled?: boolean;
}) {
  const [hint, showHint] = useState(false);
  const [step, setStep] = useState(0);
  return (
    <div className="practiceQuestion">
      <small className="label">{categories[question.kind]}</small>
      <h3>
        <Wording text={question.prompt} />
      </h3>
      {question.fragments.length > 0 && (
        <div className="practiceMemory">
          <p>Répète chaque étape à voix basse, puis cache le modèle.</p>
          {step > 0 && (
            <p
              className="practiceArabic practiceModel"
              dir="rtl"
              lang="ar"
              aria-live="polite"
            >
              {question.fragments.slice(0, step).join(" ")}
            </p>
          )}
          <div className="practiceActions">
            {step < question.fragments.length && (
              <button
                className="btn soft"
                type="button"
                onClick={() => setStep(step + 1)}
              >
                {step === 0 ? "Voir le premier mot" : "Ajouter le mot suivant"}
              </button>
            )}
            {step > 0 && (
              <button
                className="btn soft"
                type="button"
                onClick={() => setStep(0)}
              >
                Cacher le modèle
              </button>
            )}
          </div>
        </div>
      )}
      <button
        className="practiceHint"
        type="button"
        aria-expanded={hint}
        onClick={() => showHint(!hint)}
      >
        {hint ? "Masquer l’indice" : "Un indice ?"}
      </button>
      {hint && (
        <p className="practiceHintText">
          <Wording text={question.hint} />
        </p>
      )}
      <fieldset className="practiceOptions" disabled={disabled}>
        <legend className="practiceSrOnly">Choisir une réponse</legend>
        {question.options.map((option) => (
          <label className="practiceOption" key={option.id}>
            <input
              type="radio"
              name={"answer-" + question.id}
              checked={value === option.id}
              onChange={() => choose(option.id)}
            />
            <span>
              <Wording text={option.label} />
            </span>
          </label>
        ))}
      </fieldset>
    </div>
  );
}
function Correction({
  question,
  feedback,
}: {
  question: Question;
  feedback: Feedback;
}) {
  return (
    <div
      className={
        "practiceCorrection " + (feedback.is_correct ? "right" : "retry")
      }
    >
      <strong>{feedback.is_correct ? "✓ Bonne réponse" : "À revoir"}</strong>
      {!feedback.is_correct && (
        <p>
          Réponse attendue :{" "}
          <strong>
            <Wording
              text={question.options
                .filter((o) => feedback.correct_option_ids.includes(o.id))
                .map((o) => o.label)
                .join(" · ")}
            />
          </strong>
        </p>
      )}
      <p>
        <Wording text={feedback.explanation} />
      </p>
      <small>{feedback.source}</small>
    </div>
  );
}
function QuizPanel({ quiz, profile }: { quiz: Quiz; profile?: string }) {
  const [index, setIndex] = useState(0);
  const [answers, setAnswers] = useState<Record<string, string>>({});
  const [result, setResult] = useState<QuizResult>();
  const [busy, setBusy] = useState(false),
    [error, setError] = useState(false);
  const request = useRef<string | undefined>(undefined);
  const submitting = useRef(false);
  const question = quiz.questions[index];
  const count = Object.keys(answers).length;
  async function submit() {
    if (submitting.current || count !== quiz.questions.length) return;
    submitting.current = true;
    setBusy(true);
    setError(false);
    try {
      request.current ??= crypto.randomUUID();
      setResult(await submitQuiz(quiz, answers, profile, request.current));
    } catch {
      setError(true);
    } finally {
      submitting.current = false;
      setBusy(false);
    }
  }
  function reset() {
    request.current = undefined;
    setIndex(0);
    setAnswers({});
    setResult(undefined);
    setError(false);
  }
  if (!question) return null;
  return (
    <div className="practiceQuiz">
      <h3>{quiz.title}</h3>
      {result ? (
        <div className="practiceResults">
          <div role="status" className="practiceScore">
            <strong>{Math.round(result.score)} %</strong>
            <span>
              {result.feedback.filter((f) => f.is_correct).length} /{" "}
              {quiz.questions.length} réponses correctes
            </span>
          </div>
          <p>
            {result.saved
              ? "Résultat enregistré. Les notions à revoir sont disponibles dans ton espace."
              : "Résultat non enregistré. Connecte-toi pour retrouver tes acquis."}
          </p>
          {quiz.questions.map((q) => {
            const f = result.feedback.find((x) => x.question_id === q.id);
            return (
              f && (
                <div key={q.id}>
                  <h4>
                    <Wording text={q.prompt} />
                  </h4>
                  <Correction question={q} feedback={f} />
                </div>
              )
            );
          })}
          <div className="practiceActions">
            <button type="button" className="btn gold" onClick={reset}>
              Recommencer
            </button>
            {result.saved && (
              <a className="btn soft" href="/v3/espace">
                Mes révisions
              </a>
            )}
          </div>
        </div>
      ) : (
        <>
          <div className="practiceProgress">
            <span>
              Question {index + 1} sur {quiz.questions.length}
            </span>
            <span>
              {count} répondu{count > 1 ? "es" : "e"}
            </span>
          </div>
          <progress
            value={count}
            max={quiz.questions.length}
            aria-label="Progression du quiz"
          />
          <QuestionView
            key={question.id}
            question={question}
            value={answers[question.id]}
            disabled={busy || error}
            choose={(value) =>
              setAnswers((prev) => ({ ...prev, [question.id]: value }))
            }
          />
          <div className="practiceActions">
            {index > 0 && (
              <button
                type="button"
                className="btn soft"
                disabled={busy || error}
                onClick={() => setIndex(index - 1)}
              >
                Précédente
              </button>
            )}
            {index < quiz.questions.length - 1 ? (
              <button
                type="button"
                className="btn gold"
                disabled={!answers[question.id] || busy}
                onClick={() => setIndex(index + 1)}
              >
                Suivante
              </button>
            ) : (
              <button
                type="button"
                className="btn gold"
                disabled={count !== quiz.questions.length || busy}
                onClick={submit}
              >
                {busy
                  ? "Correction…"
                  : error
                    ? "Réessayer l’envoi"
                    : "Corriger le quiz"}
              </button>
            )}
          </div>
          {error && (
            <p role="alert">
              La correction n’a pas pu être confirmée. Réessaie sans modifier
              tes réponses.
            </p>
          )}
        </>
      )}
    </div>
  );
}
export function Exercise({ profile, id }: { profile?: string; id: string }) {
  const [data, setData] = useState<Quiz[]>();
  const [error, setError] = useState(false);
  const [retry, setRetry] = useState(0);
  useEffect(() => {
    let live = true;
    quizzes(id)
      .then((rows) => {
        if (live) setData(rows);
      })
      .catch(() => {
        if (live) setError(true);
      });
    return () => {
      live = false;
    };
  }, [id, retry]);
  if (data?.length === 0) return null;
  return (
    <section className="studyBox practice">
      <small className="label">Entraînement · Autocorrection</small>
      <h2>Exercices de la séance</h2>
      <p className="practiceNote">
        Pour t’entraîner, sans modifier la validation de la séance.{live ? "" : " Contenus de recette à relire."}
      </p>
      {error ? (
        <div role="alert">
          <p>Exercices momentanément indisponibles.</p>
          <button
            className="btn soft"
            onClick={() => {
              setError(false);
              setRetry((n) => n + 1);
            }}
          >
            Réessayer
          </button>
        </div>
      ) : !data ? (
        <p role="status">Chargement des exercices…</p>
      ) : (
        data.map((quiz) => (
          <QuizPanel key={quiz.id} quiz={quiz} profile={profile} />
        ))
      )}
    </section>
  );
}
function ReviewQuestion({
  card,
  profile,
  next,
}: {
  card: ReviewCard;
  profile: string;
  next: () => void;
}) {
  const [choice, choose] = useState<string>();
  const [result, setResult] = useState<ReviewResult>();
  const [busy, setBusy] = useState(false),
    [error, setError] = useState(false);
  const request = useRef<string | undefined>(undefined),
    pending = useRef(false);
  async function submit() {
    if (!choice || pending.current) return;
    pending.current = true;
    setBusy(true);
    setError(false);
    try {
      request.current ??= crypto.randomUUID();
      setResult(
        await reviewAnswer(profile, card.question.id, choice, request.current),
      );
    } catch {
      setError(true);
    } finally {
      pending.current = false;
      setBusy(false);
    }
  }
  return (
    <div className="practiceQuiz">
      <p className="practiceNote">
        {card.session_title} · {card.errors} erreur
        {card.errors === 1 ? "" : "s"} sur cette notion
      </p>
      <QuestionView
        question={card.question}
        value={choice}
        choose={choose}
        disabled={busy || error || !!result}
      />
      {result ? (
        <>
          <Correction question={card.question} feedback={result} />
          <p role="status">
            Prochaine révision :{" "}
            {new Date(result.due_at).toLocaleString("fr-FR", {
              dateStyle: "medium",
              timeStyle: "short",
            })}
          </p>
          <button type="button" className="btn gold" onClick={next}>
            Continuer
          </button>
        </>
      ) : (
        <button
          type="button"
          className="btn gold"
          disabled={!choice || busy}
          onClick={submit}
        >
          {busy ? "Correction…" : error ? "Réessayer l’envoi" : "Vérifier"}
        </button>
      )}
      {error && (
        <p role="alert">Réponse non confirmée. Réessaie sans la modifier.</p>
      )}
    </div>
  );
}
export function ReviewHub({ profile }: { profile: string }) {
  const [data, setData] = useState<ReviewData>(),
    [error, setError] = useState(false);
  const [refresh, update] = useState(0),
    [all, setAll] = useState(false);
  const [seen, setSeen] = useState<string[]>([]);
  useEffect(() => {
    let live = true;
    reviewList(profile)
      .then((d) => {
        if (live) {
          setData(d);
          setError(false);
        }
      })
      .catch(() => {
        if (live) setError(true);
      });
    return () => {
      live = false;
    };
  }, [profile, refresh]);
  const cards = (data?.cards ?? []).filter((card) => all || card.due),
    card = cards.find((c) => !seen.includes(c.concept));
  // Aucun exercice V3 n’est publié pendant la bêta : la rubrique reste masquée tant qu’elle n’a rien à montrer.
  if (live && !data?.cards.length && !data?.recent.length) return null;
  return (
    <section className="studyBox practice" id="revisions">
      <h3>Révision et mémorisation</h3>
      {error ? (
        <div role="alert">
          <p>Révisions indisponibles.</p>
          <button
            className="btn soft"
            onClick={() => {
              setError(false);
              update((n) => n + 1);
            }}
          >
            Réessayer
          </button>
        </div>
      ) : !data ? (
        <p role="status">Chargement des acquis…</p>
      ) : (
        <>
          <div className="practiceStats">
            <div>
              <strong>{data.due}</strong>
              <span>À réviser</span>
            </div>
            <div>
              <strong>{data.consolidated}</strong>
              <span>Consolidées</span>
            </div>
            <div>
              <strong>{data.errors}</strong>
              <span>Erreurs cumulées</span>
            </div>
          </div>
          <p className="practiceNote">
            Les bonnes réponses espacées consolident une notion. Une erreur
            rapproche la prochaine révision.
          </p>
          {data.cards.length === 0 ? (
            <p>{live ? "Aucune révision pour le moment." : "Termine un premier quiz pour créer tes cartes de révision."}</p>
          ) : (
            <>
              <div className="practiceActions">
                <button
                  type="button"
                  className={"btn " + (!all ? "gold" : "soft")}
                  aria-pressed={!all}
                  onClick={() => {
                    setAll(false);
                    setSeen([]);
                  }}
                >
                  À revoir maintenant
                </button>
                <button
                  type="button"
                  className={"btn " + (all ? "gold" : "soft")}
                  aria-pressed={all}
                  onClick={() => {
                    setAll(true);
                    setSeen([]);
                  }}
                >
                  Tout revoir
                </button>
              </div>
              {card ? (
                <ReviewQuestion
                  key={card.concept}
                  card={card}
                  profile={profile}
                  next={() => {
                    setSeen((s) => [...s, card.concept]);
                    update((n) => n + 1);
                  }}
                />
              ) : (
                <p role="status">
                  {seen.length
                    ? "Bravo, cette série est terminée."
                    : "Aucune révision pour le moment."}
                </p>
              )}
              <details className="practiceDetails">
                <summary>Mes notions et prochaines révisions</summary>
                {data.cards.map((c) => (
                  <div className="practiceRecord" key={c.concept}>
                    <strong>
                      <Wording text={c.question.prompt} />
                    </strong>
                    <span>
                      {c.streak >= 3
                        ? "Consolidée"
                        : c.errors
                          ? "À renforcer"
                          : "En acquisition"}{" "}
                      · {c.attempts} réponse{c.attempts === 1 ? "" : "s"} ·{" "}
                      {new Date(c.due_at).toLocaleDateString("fr-FR")}
                    </span>
                  </div>
                ))}
              </details>
            </>
          )}
          {data.recent.length > 0 && (
            <details className="practiceDetails">
              <summary>Derniers quiz</summary>
              {data.recent.map((r) => (
                <div className="practiceRecord" key={r.id}>
                  <strong>{r.session_title}</strong>
                  <span>
                    {Math.round(r.score)} % ·{" "}
                    {new Date(r.submitted_at).toLocaleDateString("fr-FR")}
                  </span>
                </div>
              ))}
            </details>
          )}
        </>
      )}
    </section>
  );
}
