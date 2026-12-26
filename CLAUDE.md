# xl-ws notes for Claude

The module map, the API and how to run the tests are in `README.md`.

## Rules

- Dependencies MUST only go downward: xl-std, then xl-compress and xl-http. `src` MUST NOT import sockets, TLS or
  xl-fiber.
- `std/http`, `std/tls`, `std/cloud/s3` and `std/compress` MUST NOT be imported.
- `src/deflate.xl` MUST stay the only user of xl-compress.
- `src/io.xl` MUST stay the only caller of `ByteStream`.
- A limit, bounds check or validation MUST NOT be dropped for speed.
- A claim in `docs/security.md` or `docs/conformance.md` MUST name a test that proves it.
- Test helpers under `#if test` MUST have their `@test` functions inside the same block: a dependency is compiled
  without tests.

## Releases

release-please makes them from the Conventional Commits on `main`. Before a release the dependencies in `xlang.toml`
MUST name release tags, not commits.
