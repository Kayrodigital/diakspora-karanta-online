// Device-independent progression rules shared with a future native client.
export type Attempt = {
  step: 0 | 1;
  status: "not_started" | "in_progress" | "completed";
};
export function assess(step: Attempt["step"], answer: number) {
  return step === answer;
}
export function advanceAttempt(current: Attempt): Attempt {
  if (current.step === 1) return { step: 0, status: "completed" };
  return {
    step: 1,
    status: current.status === "completed" ? "completed" : "in_progress",
  };
}
