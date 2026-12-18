# ASH-WEB · owner test and private delivery

The experimental build is a single-player Godot game in a desktop browser. It is not a public deployment, multiplayer server, native Windows build or production release. A loopback address on the builder's machine cannot be opened from someone else's phone or laptop.

## Play the ZIP locally (no Godot required)

1. Extract **all** files into a fresh folder. Keep names/siblings intact, including `index.html`, `index.js`, `index.wasm`, `index.pck` and both audio worklet scripts. Do not double-click the HTML or open it with `file://`.
2. In the folder containing `index.html`, start a **loopback-only** static server. If Python 3 is installed:

   - Windows Terminal, CMD or PowerShell: `py -3 -m http.server 8080 --bind 127.0.0.1`
   - macOS/Linux: `python3 -m http.server 8080 --bind 127.0.0.1`

   No Python? The same files can be served by an existing trusted static server; Godot does not have to be installed on the playing computer. A different free local port is fine if the browser uses the same one.
3. Open `http://127.0.0.1:8080/` in desktop Chrome. Click the game area to focus it and unlock browser audio. Pick **TUTORIAL** for guided controls or **ENTER LAB** to choose the fighter/loadout. Defaults include WASD move, J attack, K heavy, F dodge; inspect **CONTROLS & SETTINGS** for the complete/current bindings.
4. Stop the local server with **Ctrl+C**. Saves/settings belong to this browser profile and origin; a different hostname/port or private window can show a fresh profile. No account or server save is implied.
5. If loading stops, check that JavaScript, WASM and PCK returned their actual binary contents (not an HTML login or SPA fallback), current browser supports WebGL 2 and hardware acceleration is available if testing performance. Retain the console and network log, exact build-manifest, browser/version, OS/GPU and a screenshot. The menu alone does not prove combat or parity.

## Rebuild the same source

Prerequisite: Git checkout, Python **3.11+**, standard (non-.NET) Godot **4.8-stable** plus matching official **4.8-stable export templates**. Record the binary's complete `--version` output and verify downloads against the official release digest before use. Keep templates/tools outside the source history.

   `python scripts/build_web.py --godot "/path/to/Godot-4.8-stable" --ref <FULL-CANDIDATE-SHA> --output build/web-owner`

Use a new output directory. On Windows `py -3` can replace `python` and the binary can be the installed console executable. The helper exports committed Git contents, not uncommitted files, so an editor import cannot modify the invoking checkout. It refuses an existing output and a mismatched Godot version, and includes a per-file SHA-256 manifest, engine version, exact source/tree and third-party notices. The same revision and commands identify the source; Godot may generate different packed scene bytes across clean imports, so **do not claim byte-for-byte rebuilds**. QA/review binds actual tested package digest, not a locally rebuilt substitute. The manifest intentionally does not hash itself; externally record/archive hash plus build-manifest hash and source SHA for the handoff.

## Static HTTP requirements (proposal only)

- Serve all sibling files under the same versioned path. Use `text/html` for HTML, a JavaScript MIME type for .js and worklets, `application/wasm` for .wasm, `application/octet-stream` for .pck, `image/png` for icons. No SPA rewrite, cookie/SSO redirect or readme fallback for resource requests. Serve the complete bytes; return a real 404 for nonexistent siblings.
- Test at the **nested** path proposed for the host, not only `/`. Confirm both main-page and browser-level subrequests and selected origin storage work. For HTTPS hosts do not introduce HTTP mixed content. Existing application credentials should never be embedded in the static binary or the demo JS.
- The baseline uses single-threaded WebAssembly; no mandatory COOP/COEP for this build. Do not reconfigure site-wide headers for it or enable a cross-origin-access workaround. Only consider a separate threaded variant if profiling supports it and the host can supply secure context + actual cross-origin isolation/SharedArrayBuffer for *all* relevant resources.
- If running transfer compression, serve plain URLs with accurate `Content-Encoding` only when actually encoded. Keep static MIME accurate and manage cache with `Vary: Accept-Encoding`; never double-encode .wasm/.pck. Compressed archive size is not actual browser transfer. Test that 200 rather than a stale service-worker response supplies the correct current package.
- To publish after owner approval, upload into **a fresh versioned directory**, smoke that exact path, then switch one pointer/link. Roll back the link to the old directory. Never overwrite a live `index.html` in place alongside stale same-name WASM/PCK. Do not enable a PWA/service worker or public listing by default.
- Preserve Godot and project third-party notices. Do not bundle project Git metadata, local `user://` files, test/debug logs or credentials.

| Proposed host | How it would fit | Conditions before any public action |
|---|---|---|
| Existing Portal / Playroom | Add a link or route to an isolated versioned static path. No Playroom API, identity or database dependency. | Check its existing public/private access model; separately test the real nested route/MIME and browser focus if embedding. No changes to that repo, services or live config in this work. |
| Static VPS | Separate HTTPS origin/path for the same frozen folder. Enable gzip/Brotli only if configured/tested under that host. | No paid instances, SSH changes or DNS work unless separately requested. Verify large-object/body/caching limits and rollback path before enabling. |
| GitHub Pages | Candidate for the single-thread folder only; separately authorized deployment artifact instead of committing binaries. | Initial W1 pack alone was 107,009,732 bytes, above GitHub's ordinary Git 100 MiB file limit. Do **not** commit it to a branch; Pages artifact/site/bandwidth limits still apply. Verify project-subpath output, visibility and actual host serving headers; not a default promotion path. |

Sources: [Godot 4.8 Web export](https://docs.godotengine.org/en/4.8/tutorials/export/exporting_for_web.html), [GitHub large-file limits](https://docs.github.com/en/repositories/working-with-files/managing-large-files/about-large-files-on-github), [Pages limits](https://docs.github.com/en/pages/getting-started-with-github-pages/github-pages-limits).

## Before marking ready

Verify exact candidate/artifact on a fresh machine/profile; collect menu, gameplay, combat/enemy and HUD captures. Attach label and limitations to performance, Windows/physical GPU, independent QA and reviewer verdict. A Linux Windows cross-export checks package structure, **not** Windows launch, physical input, native performance or visual parity. No merge/public deploy is requested.
