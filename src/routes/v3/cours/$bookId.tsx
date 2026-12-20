import { createFileRoute } from "@tanstack/react-router";
import { CataloguePage } from "@/features/v3/catalogue";

export const Route = createFileRoute("/v3/cours/$bookId")({
  head: () => ({ meta: [{ title: "Livre · Karanta V3" }] }),
  component: function Page() {
    const params = Route.useParams();
    return <CataloguePage page={"cours/" + params.bookId} />;
  },
});
