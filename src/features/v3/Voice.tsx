import { useEffect, useRef, useState } from "react";
import { authClient } from "./platform/client";
import type { Act } from "./platform/classes";

export function Listen({ path, label }: { path: string; label: string }) {
  const [src, set] = useState(""),
    [busy, lock] = useState(false),
    [error, fail] = useState(false);
  return (
    <div>
      {src ? (
        <>
          <small>{label}</small>
          <audio
            aria-label={label}
            controls
            src={src}
            onError={() => {
              set("");
              fail(true);
            }}
          />
        </>
      ) : (
        <button
          className="row"
          disabled={busy}
          onClick={async () => {
            lock(true);
            fail(false);
            try {
              const r = await authClient.storage
                .from("homework")
                .createSignedUrl(path, 1800);
              if (r.error) throw r.error;
              set(r.data.signedUrl);
            } catch {
              fail(true);
            } finally {
              lock(false);
            }
          }}
        >
          {busy ? "Chargement…" : label}
        </button>
      )}
      {error && <p role="alert">Lecture indisponible. Rechargez la page.</p>}
    </div>
  );
}
const types: Record<string, string> = {
  "audio/webm": "webm",
  "audio/ogg": "ogg",
  "audio/mp4": "m4a",
  "audio/mpeg": "mp3",
  "audio/wav": "wav",
};
export function Voice({
  lesson,
  learner,
  attempt,
  act,
}: {
  lesson: string;
  learner: string;
  attempt?: string;
  act: Act;
}) {
  const [file, set] = useState<Blob>(),
    [src, preview] = useState(""),
    [error, fail] = useState(""),
    [busy, lock] = useState(false),
    [recording, mark] = useState(false);
  const ref = useRef<MediaRecorder | null>(null),
    alive = useRef(true),
    uploaded = useRef(""),
    timer = useRef<number | undefined>(undefined);
  useEffect(() => {
    alive.current = true;
    return () => {
      alive.current = false;
      clearTimeout(timer.current);
      const r = ref.current;
      if (r) {
        r.onstop = null;
        r.stream.getTracks().forEach((t) => t.stop());
      }
    };
  }, []);
  useEffect(() => {
    if (!file) {
      preview("");
      return;
    }
    const url = URL.createObjectURL(file);
    preview(url);
    return () => URL.revokeObjectURL(url);
  }, [file]);
  function choose(blob?: Blob) {
    uploaded.current = "";
    fail("");
    set(undefined);
    if (!blob) return;
    const type = blob.type
      .split(";")[0]
      .replace("audio/x-m4a", "audio/mp4")
      .replace("audio/x-wav", "audio/wav");
    if (!Object.hasOwn(types, type) || !blob.size || blob.size > 26214400) {
      fail("Choisissez un audio compatible de 25 Mo maximum.");
      return;
    }
    set(blob.slice(0, blob.size, type));
  }
  async function record() {
    if (recording) {
      ref.current?.stop();
      return;
    }
    let stream: MediaStream | undefined;
    lock(true);
    fail("");
    try {
      const mime = Object.keys(types).find((t) =>
        MediaRecorder.isTypeSupported(t),
      );
      if (!mime) throw Error();
      stream = await navigator.mediaDevices.getUserMedia({
        audio: true,
        video: false,
      });
      if (!alive.current) {
        stream.getTracks().forEach((t) => t.stop());
        return;
      }
      const rec = new MediaRecorder(stream, { mimeType: mime }),
        parts: Blob[] = [];
      ref.current = rec;
      rec.ondataavailable = (e) => parts.push(e.data);
      rec.onstop = () => {
        clearTimeout(timer.current);
        rec.stream.getTracks().forEach((t) => t.stop());
        if (alive.current) {
          mark(false);
          choose(new Blob(parts, { type: mime }));
        }
      };
      rec.start();
      mark(true);
      timer.current = window.setTimeout(() => {
        if (rec.state === "recording") rec.stop();
      }, 300000);
    } catch {
      stream?.getTracks().forEach((t) => t.stop());
      fail("Micro indisponible. Vous pouvez choisir un fichier audio.");
    } finally {
      lock(false);
    }
  }
  async function send() {
    if (!file || busy) return;
    lock(true);
    fail("");
    try {
      if (!uploaded.current) {
        const path = [
          "qa24",
          lesson,
          learner,
          attempt ? "reply" : "work",
          crypto.randomUUID() + "." + types[file.type],
        ].join("/");
        const r = await authClient.storage
          .from("homework")
          .upload(path, file, { contentType: file.type, upsert: false });
        if (r.error) throw r.error;
        uploaded.current = path;
      }
      if (
        await act(attempt ? "reply" : "send", {
          lesson,
          learner,
          attempt,
          path: uploaded.current,
        })
      )
        choose();
      else fail("Fichier transféré. Réessayez la confirmation.");
    } catch {
      fail("Envoi interrompu. Votre audio reste disponible sur cet écran.");
    } finally {
      lock(false);
    }
  }
  return (
    <div className="voice24">
      <b>{attempt ? "Correction vocale" : "Mon devoir audio"}</b>
      <button className="btn soft" disabled={busy} onClick={record}>
        {recording ? "Arrêter l’enregistrement" : "Enregistrer au micro"}
      </button>
      {!recording && (
        <>
          <label>
            Ou choisir un audio
            <input
              type="file"
              accept="audio/mpeg,audio/ogg,audio/webm,audio/mp4,audio/wav,.m4a"
              disabled={busy}
              onChange={(e) => {
                choose(e.target.files?.[0]);
                e.target.value = "";
              }}
            />
          </label>
          {file && (
            <>
              <audio controls src={src} aria-label="Réécouter avant envoi" />
              <button className="btn full" onClick={send} disabled={busy}>
                {busy
                  ? "Envoi…"
                  : attempt
                    ? "Envoyer la correction"
                    : "Envoyer mon devoir"}
              </button>
              <button onClick={() => choose()} disabled={busy}>
                Effacer cet essai
              </button>
            </>
          )}
        </>
      )}
      <small>Micro limité à 5 minutes · Fichier de 25 Mo maximum</small>
      {error && <p role="alert">{error}</p>}
    </div>
  );
}
