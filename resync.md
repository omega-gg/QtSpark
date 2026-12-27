# Resyncing with Spark

Splat follows [Spark](https://github.com/sparkjsdev/spark) closely, so an upstream release becomes a
list of hunks to port. This file is the procedure. [implementation.md](implementation.md) explains
the code.

## Where things are

- `upstream/spark.pin`: the synced Spark tag and commit. Today it is `v2.5.0`
  (`f26e8452da4bdcda18996fed0e6dbbaeb2188eb1`).
- `upstream/files.txt`: every tracked upstream file and the port files it maps to.
- `upstream/generated/`: Spark's runtime generated accumulator GLSL (the dyno program), dumped by
  the reference harness. Spark builds that shader at runtime, so this is the only way to diff it.
- `tools/resync.sh`: the report of what changed upstream.
- `tools/bump.sh`: moves the pin and the markers to a new tag.
- In the code:
  - Every ported file opens with `// SPARK v2.5.0: <upstream path>`.
  - Every ported function has `// SPARK: <upstream name>`.
  - Changes inside verbatim shader bodies are tagged `// SPLAT:`.

## Procedure

The commands run from the project folder, with `v2.6.0` as the new release.

1. **Set up**, once per machine. Everything lands in `build/`, which git ignores:

   ```sh
   git clone --no-checkout https://github.com/sparkjsdev/spark build/spark
   (cd test/reference && npm install && npx playwright install chromium)
   ```

   Later, `git -C build/spark fetch --tags`. `npm view @sparkjsdev/spark version` gives the latest
   release. Optional, for the large benchmark scene: put a `large.spz` in `build/fixtures`.

2. **Keep the old build**, to tell a regression from an upstream change:

   ```sh
   sh build.sh release mingw && mkdir -p build/baseline && cp bin/* build/baseline
   ```

3. **Read the report**, then port the hunks file by file with the mapping below:

   ```sh
   sh tools/resync.sh build/spark v2.6.0           # stats per tracked file
   sh tools/resync.sh build/spark v2.6.0 --full    # full diffs
   ```

   For each changed tracked file it prints the port files to update. It also lists the files added,
   deleted or renamed under `src/` and `rust/`, and the modified ones that are not tracked. Decide
   for each whether it is in scope (see "Scope" in implementation.md). "What to skip" below names
   the changes that never need porting.

4. **Regenerate the reference** at the new tag (about 40 seconds), which also refreshes
   `upstream/generated/`:

   ```sh
   (cd test/reference && node reference.mjs --spark ../../build/spark --ref v2.6.0)
   sh tools/resync.sh --generated
   ```

   Any output under a file name means the dyno graph or `splatDefines.glsl` changed. Port the graph
   into `src/shaders/accumulate.frag`.

5. **Build, then test every backend** of the kit, a few seconds each:

   ```sh
   sh build.sh release mingw
   export PATH=/c/Qt/6.12.1/mingw_64/bin:/c/Qt/Tools/mingw1510_64/bin:$PATH
   export QT_FORCE_STDERR_LOGGING=1
   for b in d3d11 d3d12 vulkan gl; do
       bin/splattest --backend $b --reference build/reference/v2.6.0
   done
   ```

   `build/baseline/splattest` against the same reference shows what the port changed. A new format
   or decoding path needs a fixture in `test/reference/fixtures.mjs` and a scene in
   `test/scenes.json`: check that the files cover it, the downloaded ones are all SPZ version 2.

6. **Bump the pin and the markers**, before the benchmark, which reads its Spark version there:

   ```sh
   sh tools/bump.sh build/spark v2.6.0
   ```

   It updates `upstream/spark.pin`, `SPLAT_SPARK_VERSION` and every `vX.Y.Z` marker outside `doc/`.
   Then rebuild, and refresh "Skipped upstream changes" below by hand.

7. **Benchmark against the new Spark**, with nothing else on the GPU:

   ```sh
   SPARK_DIR=$PWD/build/spark sh tools/bench.sh quick --kit mingw --backends "d3d11 vulkan opengl"
   ```

   When the GPU throttles, milliseconds do not settle a close result. GPU cycles do, also against
   the old build:

   ```sh
   SPARK_DIR=$PWD/build/spark sh tools/cycles.sh large "spark d3d11 d3d11:build/baseline"
   ```

   Add a dated section to `doc/benchmark.md`. Its "Next levers" list what was already tried.

## Mapping

| Upstream | Port | Notes |
|---|---|---|
| `src/shaders/splatDefines.glsl` | `src/shaders/splatDefines.glsl` | verbatim, copy the new file under the header |
| `src/shaders/splatVertex.glsl` | `src/shaders/splat.vert` | same body, ext / cov / 2DGS branches cut |
| `src/shaders/splatFragment.glsl` | `src/shaders/splat.frag` | same body |
| `src/shaders/computeUvec4_Vec4.glsl` | `src/shaders/accumulate.frag` (`main`) | template |
| `src/PackedSplats.ts` `defineEvalPackedSH*` | `src/shaders/packedSH.glsl` | verbatim |
| `src/PackedSplats.ts` `fetchSplat` | `accumulate.frag` `fetchSplat` | |
| `src/dyno/splats.ts` | `accumulate.frag` `readPackedSplat`, `transformGsplat` | |
| `src/dyno/output.ts` | `accumulate.frag` `outputPackedSplat`, `outputSplatDepth` | |
| `src/SplatMesh.ts` `constructGenerator`, `update` | `accumulate.frag` `generator`, `WSplatRendererPrivate::updateMeshVersion` | |
| `src/SplatAccumulator.ts` | `src/WSplatAccumulator.cpp`, `accumulate.frag` `produceSplat` | |
| `src/SparkRenderer.ts` | `src/WSplatRenderer.cpp` (`updateInternal`, `driveSort`, `readbackDepth`, uniforms), `WSplatRenderOptions` | defaults in `WSplatRenderer.h` |
| `src/SplatGeometry.ts` | `quadVertices` / `quadIndices` in `WSplatRenderer.cpp` | |
| `src/controls.ts` | `src/WSplatControls.cpp` | constants at the top |
| three.js `examples/jsm/controls/OrbitControls.js` (0.180.0, Spark's `three` dependency) | `src/WSplatOrbitControls.cpp` | only when Spark bumps `three`; the editor's settings come from `examples/editor` |
| `src/defines.ts` | `src/Splat.h` | |
| `src/utils.ts` `getTextureSize` | `WPackedSplats::getTextureSize` | |
| `rust/spark-lib/src/splat_encode.rs` | `src/WPackedSplats.cpp` | encoders |
| `libm` crate (`rust/Cargo.lock`, 0.2.16) | `src/WSplatMath.cpp` | only if the version changes and the decoders drift |
| `rust/spark-rs/src/packed_splats.rs` | `src/WPackedSplats.cpp` | receiver |
| `rust/spark-lib/src/decoder.rs` | `src/WSplatReceiver.h`, `src/WSplatLoader.cpp` | |
| `rust/spark-lib/src/ply.rs` | `src/WSplatPly.cpp` | |
| `rust/spark-lib/src/spz.rs` | `src/WSplatSpz.cpp` | |
| `rust/spark-rs/src/sort.rs`, `lib.rs` `sort32_splats` | `src/WSplatSort.cpp` | |

## Rules of thumb

- **Keep verbatim files verbatim.** For `splatDefines.glsl` and `packedSH.glsl`, copy the new
  upstream text instead of editing by hand.
- **Shader bodies:** keep the upstream text and the `SPLAT:` tags. If upstream touches a cut branch
  (ext, cov, 2DGS), nothing needs porting.
- **New uniforms:** add them to `splatUniforms.glsl`, to `WSplatDrawUniforms` (same order, std140
  rules: a `vec3` takes 12 bytes and the next float packs after it), and to
  `WSplatRenderOptions` with the upstream default.
- **Math:** `WSplatMath` ports the Rust `libm` crate, not a Spark file. When `rust/Cargo.lock`
  bumps `libm` and the byte exact tests fail, diff the crate between the two versions.
- **Encoders and decoders** must stay byte exact: `splattest` compares `packed.bin` and `sh*.bin`
  word by word against Spark.
- **Receiver functions:** every `WPackedSplats` receiver function starts with `checkCanceled()`.
  A setter ported from `packed_splats.rs` or `decoder.rs` needs it too, or loads abort later.
- **New upstream features** (LoD, formats) are out of scope until decided. List them in "Skipped
  upstream changes" so they are not lost.

## What to skip

These come with every release and need no port:

- **Rust lints and bindings:** `as_chunks`, `div_ceil`, `.copied()`, tsify and wasm-bindgen types in
  `lib.rs`, `packed_splats.rs`, `ply.rs`. The byte exact tests confirm it.
- **Encoders** (`SpzEncoder`, `PlyEncoder`): the port only reads files.
- **TypeScript types**, dispose guards and worker plumbing in `SparkRenderer.ts`, `PackedSplats.ts`,
  `controls.ts`.
- **LoD, ExtSplats, CovSplats, SplatEdit, XR**, and the other formats (see "Scope").

## Skipped upstream changes

In scope files, but not ported. Decide again if they matter one day.

In the 2.5.0 resync:

- **`sortPrecision: 16`** (`output.ts`, `SparkRenderer.ts`, `worker.ts`): a half float metric and a
  one pass sort. Off by default, and close splats lose their order. It is the only change of the
  generated shader.
- **`trimAccumulators`**: a manual way to shrink the targets. Here they are freed with the scene.
