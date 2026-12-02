# RepoPilot

Search the functions and classes of a Python repository by describing what they
do, or by typing a name. Paste a public GitHub URL, RepoPilot indexes it, and
you search.

- Live app: https://repo-pilot-sable.vercel.app
- API: https://aqueous-earth-43412-5f6428188142.herokuapp.com

![RepoPilot demo](docs/repopilot-demo.png)

## How it works

1. **Download.** The backend fetches the repository's zip from GitHub and
   extracts only the `.py` files, with limits on size and file count.
2. **Parse.** Python's `ast` module splits each file into chunks: functions,
   methods and classes, each with its name, line range, docstring and source.
3. **Store.** Repositories, files and chunks go into PostgreSQL. Indexing the
   same repository again replaces its data instead of duplicating it.
4. **Search.** Each repository gets an in-memory index. Chunks are ranked with
   BM25F, a version of BM25 that scores four fields separately: name, path,
   docstring and body. Identifiers are split into words (`HTTPBasicAuth` becomes
   http, basic, auth), an exact name match comes first, and test files come
   after other code.

Built with FastAPI, SQLAlchemy, PostgreSQL, and React with TypeScript (Vite).
The page also offers example searches for each repository, highlights matched
words, and links each result to its exact lines on GitHub.

## Search quality

The ranking is measured, not assumed. On pinned versions of open-source
libraries, using the first sentence of a function's docstring as the query
(with the docstring removed from the index):

| mean reciprocal rank | before | now |
|---|---|---|
| psf/requests (124 queries) | 0.529 | 0.622 |
| pallets/flask (178 queries) | 0.420 | 0.548 |

Both gains are statistically significant. Lookups by exact name were already
perfect and still are. The method, every result, an idea that did not help, and
where ranking still fails are in
[`docs/search-evaluation.md`](docs/search-evaluation.md).

## Run it

You need Docker.

```bash
docker compose up --build
```

Open http://localhost:5173 (API docs at http://localhost:8000/docs). The
database starts empty, so in a second terminal index a few example libraries:

```bash
docker compose exec backend python -m app.cli seed
```

On Heroku, run the same command once from the repository root:

```bash
heroku run --app <your-app-name> "cd backend && python -m app.cli seed"
```

To index a local repository instead:
`docker compose exec backend python -m app.cli index /workspace`.

Settings are environment variables; see `.env.example`. Set `CORS_ORIGINS` to
the address of a frontend deployed elsewhere.

## API

| method | path | purpose |
|---|---|---|
| GET | `/health` | liveness check |
| GET | `/repositories` | list indexed repositories |
| POST | `/repositories/index` | index `{"url": "https://github.com/owner/repo"}` |
| GET | `/repositories/{id}/search?q=...&limit=50` | ranked results |
| GET | `/repositories/{id}/suggestions` | example searches from the repository's docstrings |

## Tests

```bash
cd backend
python -m pytest     # TEST_DATABASE_URL must point at a database ending in _test
ruff check .
```

CI runs lint, the backend tests on PostgreSQL 16, and the frontend build.

## Limitations

- Python code in public GitHub repositories only.
- Indexing runs inside the request, so very large repositories are slow, and
  archives over 25 MB are refused.
- The search index lives in memory. A repository with around 100,000 chunks
  needs roughly 1.4 GB and 20 seconds to build.
- No authentication or rate limiting, and no database migrations.
- Ranking is based on words, so a query that shares none with the code finds
  nothing. Embedding-based search is not part of this version.

## License

[MIT](LICENSE)
