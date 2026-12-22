import {parse} from "range-parser";

export default {
  async fetch(request: Request, env: {FILMS: R2Bucket}): Promise<Response> {
    if (request.method !== "GET" && request.method !== "HEAD") {
      return new Response(null, {status: 405, headers: {Allow: "GET, HEAD"}});
    }

    const key = new URL(request.url).pathname.slice(1);
    const film = await env.FILMS.head(key);
    if (!film) return new Response(null, {status: 404});

    const headers = new Headers({
      "Accept-Ranges": "bytes",
      "Content-Length": String(film.size),
      "Content-Type": "video/mp4",
      "Cache-Control": "public, max-age=300",
      ETag: film.httpEtag,
    });
    const validators = request.headers.get("If-None-Match")?.split(",").map(tag => tag.trim().replace(/^W\//, ""));
    if (validators?.includes("*") || validators?.includes(film.httpEtag)) {
      headers.delete("Content-Length");
      return new Response(null, {status: 304, headers});
    }
    if (request.method === "HEAD") return new Response(null, {headers});

    const range = request.headers.get("Range");
    const ifRange = request.headers.get("If-Range");
    const selection = range && !range.includes(",") && (!ifRange || ifRange === film.httpEtag)
      ? parse(film.size, range)
      : null;
    if (selection?.type === "bytes" && selection.code === 2) {
      headers.set("Content-Length", "0");
      headers.set("Content-Range", `bytes */${film.size}`);
      return new Response(null, {status: 416, headers});
    }

    const bytes = selection?.type === "bytes" && selection.code === 0 ? selection.ranges[0] : undefined;
    const object = await env.FILMS.get(key, {
      onlyIf: {etagMatches: film.etag},
      range: bytes && {offset: bytes.start, length: bytes.end - bytes.start + 1},
    });
    if (!object || !("body" in object)) return new Response(null, {status: 503});
    if (!bytes) return new Response(object.body, {headers});

    headers.set("Content-Length", String(bytes.end - bytes.start + 1));
    headers.set("Content-Range", `bytes ${bytes.start}-${bytes.end}/${film.size}`);
    return new Response(object.body, {status: 206, headers});
  },
};
