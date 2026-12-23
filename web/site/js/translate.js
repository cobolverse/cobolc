// The compiler, live: LLVM IR in, COBOL out, computed by COBOL on your machine.
import { highlight } from "./listing.js";
let modulePromise = null;
async function loadCompiler(status) {
  if (!modulePromise) {
    modulePromise = (async () => {
      status("Downloading the compiler (COBOL, by way of C, by way of WebAssembly)...");
      const r = await fetch("wasm/cobolc.wasm.gz");
      if (!r.ok) throw new Error(`wasm/cobolc.wasm.gz: HTTP ${r.status}`);
      const bytes = await new Response(r.body.pipeThrough(new DecompressionStream("gzip"))).arrayBuffer();
      status("Compiling the compiler...");
      return WebAssembly.compile(bytes);
    })();
  }
  return modulePromise;
}

export function initTranslate(site) {
  const sel = document.querySelector("#example"), ir = document.querySelector("#ir"), cview = document.querySelector("#example-c");
  const out = document.querySelector("#cob-out"), meta = document.querySelector("#cob-meta"), st = document.querySelector("#translate-status");
  const btn = document.querySelector("#translate");
  if (!sel || !site.data) return;
  const status = (s, err) => { st.textContent = s; st.className = "status" + (err ? " err" : ""); };
  const reset = document.querySelector("#ir-reset"), title = meta.textContent, prompt = out.textContent;
  // No COBOL came out, so none stays on the page: the last program's output
  // under an error would look like this program's.
  const fail = (s) => {
    out.textContent = prompt; out.classList.add("placeholder"); meta.textContent = title;
    status(s, true);
  };
  // Every module with code in it has a line that starts with "define". C doesn't.
  const looksLikeIR = (s) => /^\s*define\b/m.test(s);
  const ex = site.data.examples;
  for (const e of ex) { const o = document.createElement("option"); o.value = e.id; o.textContent = `${e.name}: ${e.desc}`; sel.appendChild(o); }
  const pick = async () => {
    const e = ex.find((x) => x.id === sel.value);
    const [c, ll] = await Promise.all([fetch(e.c).then((r) => r.text()), fetch(e.ll).then((r) => r.text())]);
    cview.textContent = c; ir.value = ll; reset.hidden = true;
  };
  sel.addEventListener("change", pick);
  reset.addEventListener("click", () => { status(""); pick(); });
  pick();
  btn.addEventListener("click", async () => {
    reset.hidden = true;
    if (!looksLikeIR(ir.value)) {
      fail("That doesn't look like LLVM IR. This box takes IR, not C. Pick a program above to see what it looks like, or make some from your own C: ");
      const cmd = document.createElement("code");
      cmd.textContent = "clang --target=wasm32 -O1 -S -emit-llvm prog.c";
      st.append(cmd);
      reset.hidden = false;
      return;
    }
    btn.disabled = true;
    try {
      const module = await loadCompiler(status);
      status("Translating. The translator is reading your IR one line at a time, as COBOL does.");
      const w = new Worker(new URL("./translate-worker.js", import.meta.url), { type: "module" });
      const res = await new Promise((ok) => { w.onmessage = (m) => ok(m.data); w.postMessage({ module, ll: ir.value }); });
      w.terminate();
      if (res.error || res.code !== 0 || !res.cob) {
        fail(`The translator stopped${res.code ? ` with status ${res.code}` : ""}. ${(res.log || res.error || "").trim().split("\n").slice(-3).join(" ")}`);
        return;
      }
      const lines = res.cob.split("\n").length - 1;
      out.classList.remove("placeholder");
      out.innerHTML = highlight(res.cob.replace(/\n$/, ""), "cob");
      out.scrollTop = 0;
      meta.textContent = `COBOL output: ${lines.toLocaleString()} lines, ${res.cob.length.toLocaleString()} bytes, in ${(res.ms / 1000).toFixed(2)} s`;
      status(`Done. ${ir.value.split("\n").length.toLocaleString()} lines of IR became ${lines.toLocaleString()} lines of COBOL.`);
    } catch (e) {
      fail(String(e.message || e));
    } finally {
      btn.disabled = false;
    }
  });
}
