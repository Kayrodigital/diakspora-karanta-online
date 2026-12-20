import type { SupabaseClient } from "@supabase/supabase-js";
import { authClient, catalogClient } from "./client";

export type Question = {
  id: string;
  prompt: string;
  kind: "vocabulaire" | "grammaire" | "comprehension" | "memorisation";
  hint: string;
  fragments: string[];
  options: { id: string; label: string }[];
};
export type Quiz = {
  id: string;
  title: string;
  description: string;
  questions: Question[];
};
export type Feedback = {
  question_id: string;
  is_correct: boolean;
  correct_option_ids: string[];
  explanation: string;
  source: string;
};
export type QuizResult = {
  score: number;
  attempt_id: string | null;
  saved: boolean;
  feedback: Feedback[];
};
export type ReviewCard = {
  question: Question;
  concept: string;
  streak: number;
  attempts: number;
  errors: number;
  due_at: string;
  due: boolean;
  session_id: string;
  session_title: string;
};
export type ReviewData = {
  cards: ReviewCard[];
  due: number;
  consolidated: number;
  errors: number;
  recent: {
    id: string;
    score: number;
    submitted_at: string;
    session_id: string;
    session_title: string;
  }[];
};
export type ReviewResult = Feedback & { due_at: string; streak: number };
async function rpc<T>(
  name: string,
  args: Record<string, unknown>,
  authenticated = false,
): Promise<T> {
  const client = (authenticated
    ? authClient
    : catalogClient) as unknown as SupabaseClient;
  const { data, error } = await client.rpc(name, args);
  if (error || data == null)
    throw new Error("Service de révision indisponible");
  return data as T;
}
export function quizzes(session: string) {
  return rpc<Quiz[]>("qa26_catalog", { p_session: session });
}
export function submitQuiz(
  quiz: Quiz,
  choices: Record<string, string>,
  profile: string | undefined,
  request: string,
) {
  return rpc<QuizResult>(
    "qa26_submit",
    {
      p_quiz: quiz.id,
      p_answers: quiz.questions.map((q) => ({
        question_id: q.id,
        selected_option_ids: [choices[q.id]],
      })),
      p_profile: profile ?? null,
      p_request: request,
    },
    !!profile,
  );
}
export function reviewList(profile: string) {
  return rpc<ReviewData>("qa26_review_list", { p_profile: profile }, true);
}
export function reviewAnswer(
  profile: string,
  question: string,
  option: string,
  request: string,
) {
  return rpc<ReviewResult>(
    "qa26_review_answer",
    {
      p_profile: profile,
      p_question: question,
      p_option: option,
      p_request: request,
    },
    true,
  );
}
