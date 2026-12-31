#!/usr/bin/env bash
# Tests the pipeline tools check-e2e.sh (2 of 3 rule, skipped case, missing iteration, numeric
# order of iterations, checks.txt read after the media are deleted), check-skill-evidence.sh,
# check-router-eval.sh (simulated results), check-root-readme.sh (scratch repository),
# check-triage.sh (simulated triage tables) and check-real-hook.sh (fake FFmpeg and altered hooks).
# Usage: bash .pipelines/video-production/tools/tests/test-tools.sh [e2e|evidence|router|root-readme|triage|real-hook ...]

source "$(cd "$(dirname "${BASH_SOURCE[0]}")/../../../.." && pwd)/video-production/tests/lib.sh"

tools="$REPO_ROOT/.pipelines/video-production/tools"
export VP_WORKSPACES="$T_TMP/ws" VP_EVALS_DIR="$T_TMP/evals"

# evals.json of skill "s" with cases a, b, c, d whose only check looks for edit/ok.txt
write_evals() {
  mkdir -p "$VP_EVALS_DIR/s"
  local c checks='[{"type":"file_exists","glob":"ok.txt"}]' list=""
  for c in a b c d e; do
    list="$list${list:+,}{\"id\":\"$c\",\"prompt\":\"p\",\"expected_output\":\"x\",\"files\":[],\"expectations\":[\"e\"],\"checks\":$checks}"
  done
  printf '{"skill_name":"s","evals":[%s]}\n' "$list" > "$VP_EVALS_DIR/s/evals.json"
}

# Creates the runs of a case: make_runs <iteration> <case> <result per run: ok|bad|skip ...>
make_runs() {
  local it="$1" cid="$2" k=0 r d
  shift 2
  for r in "$@"; do
    k=$((k + 1))
    d="$VP_WORKSPACES/s/iteration-$it/eval-$cid/with_skill/run-$k"
    rm -rf -- "${d:?}"
    mkdir -p "$d/inputs/edit" "$d/outputs"
    printf 'mídia de origem\n' > "$d/inputs/src.mp4"
    (cd "$d/inputs" && { sha256sum src.mp4 2>/dev/null || shasum -a 256 src.mp4; } > ../inputs.sha256)
    case "$r" in
      ok) : > "$d/inputs/edit/ok.txt" ;;
      skip) printf 'sem espeak-ng\n' > "$d/skipped.txt" ;;
    esac
  done
}

e2e() { bash "$tools/check-e2e.sh" "$@"; }

case_e2e() {
  write_evals
  make_runs 1 a ok ok ok
  make_runs 1 b ok ok bad
  make_runs 1 c ok bad bad
  make_runs 1 d ok ok skip
  assert "3 de 3 aprovadas sai 0" e2e s a
  assert "2 de 3 aprovadas sai 0" e2e s b
  assert "1 de 3 aprovadas sai 1" fails_with 1 e2e s c
  assert "caso pulado sai 1 mesmo com 2 aprovadas" fails_with 1 e2e s d
  assert "caso pulado aparece como pulado" contains "$(e2e s d)" "pulado"
  assert "checks.txt gravado em cada execução" test -s "$VP_WORKSPACES/s/iteration-1/eval-b/with_skill/run-3/checks.txt"
  assert "checks.txt tem as linhas PASS/FAIL e o código" grep -q '^FAIL file_exists' "$VP_WORKSPACES/s/iteration-1/eval-b/with_skill/run-3/checks.txt"
  # Media deleted after the phase (D12), JSON outputs kept: the kept checks.txt decides and stays as it was
  local b1="$VP_WORKSPACES/s/iteration-1/eval-b/with_skill/run-1" b2="$VP_WORKSPACES/s/iteration-1/eval-b/with_skill/run-2" kept
  rm -f -- "$b1/inputs/src.mp4" "$b1/inputs/edit/ok.txt" "$b2/inputs/src.mp4" "$b2/inputs/edit/ok.txt"
  : > "$b1/inputs/edit/edl.json"
  kept=$(cat "$b1/checks.txt")
  assert "sem as mídias de origem, lê o checks.txt e mantém 2 de 3" e2e s b
  assert "o checks.txt guardado não é reescrito" equals "$(cat "$b1/checks.txt")" "$kept"
  rm -rf -- "${b1:?}/inputs"
  assert "sem a pasta inputs/, também lê o checks.txt" e2e s b
  rm -f -- "$b2/checks.txt"
  assert "sem mídias nem checks.txt, a execução é conferida e reprova" fails_with 1 e2e s b
  assert "o checks.txt novo registra a falha" grep -q '^FAIL' "$b2/checks.txt"
  # A skill that moved its own source away: checks.txt is written with the source_unchanged failure
  make_runs 1 a ok ok ok
  python3 -c 'import json,sys; p=sys.argv[1]; d=json.load(open(p)); d["evals"][0]["checks"].append({"type":"source_unchanged"}); json.dump(d,open(p,"w"))' "$VP_EVALS_DIR/s/evals.json"
  mv "$VP_WORKSPACES/s/iteration-1/eval-a/with_skill/run-1/inputs/src.mp4" "$VP_WORKSPACES/s/iteration-1/eval-a/with_skill/run-1/inputs/edit/"
  e2e s a >/dev/null
  assert "origem movida pela skill gera FAIL source_unchanged no checks.txt" grep -q '^FAIL source_unchanged' "$VP_WORKSPACES/s/iteration-1/eval-a/with_skill/run-1/checks.txt"
  write_evals
  # Iteration choice: 10 comes after 9 (numeric order), and --iteration picks another one
  make_runs 9 a ok ok ok
  make_runs 10 a bad bad bad
  assert "iteração 10 é escolhida antes da 9" fails_with 1 e2e s a
  assert "a saída cita a iteration-10" contains "$(e2e s a)" "iteration-10"
  assert "--iteration 9 escolhe a 9" e2e s a --iteration 9
  assert "--iteration iteration-9 também" e2e s a --iteration iteration-9
  make_runs homolog a ok ok bad
  assert "--iteration homolog (nome)" e2e s a --iteration homolog
  assert "iteração ausente sai 2" fails_with 2 e2e s a --iteration 7
  assert "skill sem workspace sai 2" fails_with 2 bash -c "VP_WORKSPACES='$T_TMP/nada' bash '$tools/check-e2e.sh' s a"
  assert "caso fora do evals.json sai 2" fails_with 2 e2e s z
  make_runs 11 e ok ok
  assert "só 2 execuções sai 1" fails_with 1 e2e s e --iteration 11
  # --runs 2 (D78): exactly 2 runs, and both must be approved
  assert "--runs 2 com 2 de 2 aprovadas sai 0" e2e s e --iteration 11 --runs 2
  make_runs 14 e ok bad
  assert "--runs 2 com 1 de 2 aprovadas sai 1" fails_with 1 e2e s e --iteration 14 --runs 2
  make_runs 15 e ok ok ok
  assert "--runs 2 com 3 execuções sai 1" fails_with 1 e2e s e --iteration 15 --runs 2
  make_runs 16 e ok
  assert "--runs 2 com só 1 execução sai 1" fails_with 1 e2e s e --iteration 16 --runs 2
  assert "--runs 1 sai 2" fails_with 2 e2e s e --iteration 11 --runs 1
  make_runs 12 e ok bad bad bad ok
  assert "5 execuções (2 de 5 aprovadas) sai 1" fails_with 1 e2e s e --iteration 12
  assert "a saída pede exatamente 3 execuções" contains "$(e2e s e --iteration 12)" "exatamente 3"
  make_runs 13 e ok ok bad
  : > "$VP_WORKSPACES/s/iteration-13/eval-e/with_skill/run-4"
  assert "arquivo solto chamado run-4 não conta como execução" e2e s e --iteration 13
  assert "uso sem argumentos sai 2" fails_with 2 e2e
  assert "uso com --all e id sai 2" fails_with 2 e2e s a --all
  # --all: every case of every skill, on the newest iteration of each case
  rm -rf -- "${VP_WORKSPACES:?}/s"
  make_runs 1 a ok ok ok; make_runs 1 b ok ok bad; make_runs 1 c ok ok ok; make_runs 1 d ok ok ok; make_runs 1 e ok ok ok
  assert "--all com todos os casos aprovados sai 0" e2e --all
  assert "<skill> --all sai 0" e2e s --all
  make_runs 1 e bad bad ok
  assert "--all com um caso reprovado sai 1" fails_with 1 e2e --all
  mkdir -p "$VP_EVALS_DIR/quebrada"
  printf '{"evals": [}' > "$VP_EVALS_DIR/quebrada/evals.json"
  assert "--all com evals.json inválido sai 2" fails_with 2 e2e --all
  printf '{"skill_name":"quebrada","evals":[]}' > "$VP_EVALS_DIR/quebrada/evals.json"
  assert "--all com skill sem casos sai 2" fails_with 2 e2e --all
  rm -rf -- "${VP_EVALS_DIR:?}/quebrada"
}

# Writes a complete evidence set for skill "v": evals.json with N cases and a 2-iteration log
write_evidence() {
  local n="$1" k list="" d="$VP_EVALS_DIR/v"
  mkdir -p "$d"
  for k in $(seq 1 "$n"); do
    list="$list${list:+,}{\"id\":\"c$k\",\"prompt\":\"p$k\",\"expected_output\":\"x\",\"files\":[\"fixtures/F1.mp4\"],\"expectations\":[\"e\"],\"checks\":[{\"type\":\"duration\",\"min\":1,\"max\":2},{\"type\":\"source_unchanged\"}]}"
  done
  printf '{"skill_name":"v","evals":[%s]}\n' "$list" > "$d/evals.json"
  printf '# Log\n\n## Iteração 1 — 2026-12-22\n- Taxa com o plugin: 67%% (8/12)\n- Taxa sem o plugin: 8%% (1/12)\n- O que mudou: rascunho\n\n## Iteração 2 — 2026-12-22\n- Taxa com o plugin: 100%% (12/12)\n- Taxa sem o plugin: 8%% (1/12)\n- O que mudou: exemplo\n' > "$d/iteration-log.md"
}

ev() { bash "$tools/check-skill-evidence.sh" "$@"; }

case_evidence() {
  local j="$VP_EVALS_DIR/v/evals.json" l="$VP_EVALS_DIR/v/iteration-log.md"
  write_evidence 2
  assert "2 casos completos passam" ev v
  write_evidence 5
  assert "5 casos completos passam" ev v
  write_evidence 1
  assert "1 caso reprova" fails_with 1 ev v
  write_evidence 6
  assert "6 casos reprova" fails_with 1 ev v
  write_evidence 3
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); d["evals"][1]["checks"]=[]; json.dump(d,open(sys.argv[1],"w"))' "$j"
  assert "caso sem checks reprova" fails_with 1 ev v
  write_evidence 3
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); d["evals"][2]["checks"]=[{"type":"duration","min":1,"max":2}]; json.dump(d,open(sys.argv[1],"w"))' "$j"
  assert "caso com vídeo sem source_unchanged reprova" fails_with 1 ev v
  assert "a falha cita o caso sem source_unchanged" contains "$(ev v)" "c3 tem vídeo de entrada"
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); d["evals"][2]["files"]=["skills/v/files/words.json"]; json.dump(d,open(sys.argv[1],"w"))' "$j"
  assert "caso sem vídeo de entrada dispensa source_unchanged" ev v
  write_evidence 3
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); d["evals"][0]["expectations"]=[]; json.dump(d,open(sys.argv[1],"w"))' "$j"
  assert "caso sem expectations reprova" fails_with 1 ev v
  write_evidence 3
  printf '## Iteração 1 — 2026-12-22\n- Taxa com o plugin: 67%%\n- Taxa sem o plugin: 8%%\n' > "$l"
  assert "log com 1 iteração reprova" fails_with 1 ev v
  printf '## Iteração 1 — 2026-12-22\n- Taxa com o plugin: 67%%\n- Taxa sem o plugin: 8%%\n\n## Iteração 2 — 2026-12-22\n- Taxa com o plugin: 90%%\n' > "$l"
  assert "iteração sem taxa sem o plugin reprova" fails_with 1 ev v
  write_evidence 3
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); d["skill_name"]="outra"; json.dump(d,open(sys.argv[1],"w"))' "$j"
  assert "skill_name diferente reprova" fails_with 1 ev v
  printf '[]' > "$j"
  assert "evals.json que é lista sai 2" fails_with 2 ev v
  write_evidence 3
  python3 -c 'import json,sys; d=json.load(open(sys.argv[1])); d["evals"][0]["files"]=None; json.dump(d,open(sys.argv[1],"w"))' "$j"
  assert "files que não é lista reprova sem quebrar" fails_with 1 ev v
  assert "skill sem evals.json sai 2" fails_with 2 ev nada
  assert "uso sem argumento sai 2" fails_with 2 ev
}

# Writes a simulated eval result: router_result <positives that fire> <negatives that fire>
router_result() {
  python3 -I -c '
import json, sys
pos, neg, runs = int(sys.argv[1]), int(sys.argv[2]), int(sys.argv[3])
def case(name, grader, passed):
    return {"name": name, "arms": {"with": [{"error": None, "graders": [{"name": grader, "passed": passed}]}] * runs}}
cases = [case("router-s%d" % i, "criteria", i < pos) for i in range(9)]
cases += [case("router-neg-%d" % i, "not-fired", i >= neg) for i in range(3)]
json.dump({"cases": cases, "startedAt": "2026-01-01", "claudeVersion": "x", "partial": False}, sys.stdout)
' "$1" "$2" "${3:-3}" > "$T_TMP/result.json"
}

# Runs the tool under test
router() { bash "$tools/check-router-eval.sh" "$@"; }

# Target, stale description, missing data and short sample
case_router() {
  local sum="$T_TMP/summary.json"
  router_result 9 0
  assert "9 de 9 positivos e nenhum negativo saem 0" router --from "$T_TMP/result.json" "$sum"
  assert "o resumo gravado é relido com 0" router --read "$sum"
  router_result 8 0
  assert "8 de 9 positivos saem 0" router --from "$T_TMP/result.json" "$sum"
  router_result 7 0
  assert "7 de 9 positivos saem 1" fails_with 1 router --from "$T_TMP/result.json" "$sum"
  router_result 9 1
  assert "negativo disparado sai 1" fails_with 1 router --from "$T_TMP/result.json" "$sum"
  router_result 9 0 1
  assert "uma só execução por caso sai 2" fails_with 2 router --from "$T_TMP/result.json" "$sum"
  router_result 9 0
  router --from "$T_TMP/result.json" "$sum" >/dev/null
  sed 's/"description_sha256": "[0-9a-f]*"/"description_sha256": "0"/' "$sum" > "$T_TMP/stale.json"
  assert "resumo de outra description sai 2" fails_with 2 router --read "$T_TMP/stale.json"
  assert "resumo ausente sai 2" fails_with 2 router --read "$T_TMP/nao-existe.json"
  printf '{"cases":[]}\n' > "$sum"
  assert "resumo sem casos sai 2" fails_with 2 router --read "$sum"
}

# Repository whose README.md came from develop without the plugin and got the 3 additions
case_root_readme() {
  local r="$T_TMP/root-repo" t="$tools/check-root-readme.sh"
  g() { git -C "$r" -c user.name=t -c user.email=t@example.com -c core.hooksPath=/dev/null "$@"; }
  put() { printf '%s\n' "$@" > "$r/README.md"; }
  mkdir -p "$r"
  g init -q
  put '# r' '## Plugins disponíveis' '| [`a`](./a/) | 1.0 | x |' '## Estrutura do repositório' '├── a/' '└── README.md'
  g add README.md
  g commit -qm base
  assert "sem origin/develop sai 2" fails_with 2 bash "$t" "$r"
  g update-ref refs/remotes/origin/develop HEAD
  assert "sem os acréscimos sai 1" fails_with 1 bash "$t" "$r"
  put '# r' '## Plugins disponíveis' '| [`a`](./a/) | 1.0 | x |' \
    '| [`video-production`](./video-production/) | 0.1.0 | y |' '## Plugin: video-production' \
    '[README](./video-production/README.md)' '## Estrutura do repositório' '├── a/' '├── video-production/' '└── README.md'
  assert "com os 3 acréscimos sai 0" bash "$t" "$r"
  g commit -qam add
  assert "depois do commit continua 0" bash "$t" "$r"
  sed 's/^├── video-production.*$/texto/' "$r/README.md" > "$r/n" && mv "$r/n" "$r/README.md"
  assert "sem a pasta na árvore sai 1" fails_with 1 bash "$t" "$r"
  g checkout -q -- README.md
  sed 's/| 1.0 | x |/| 1.1 | x |/' "$r/README.md" > "$r/n" && mv "$r/n" "$r/README.md"
  assert "linha existente alterada sai 1" fails_with 1 bash "$t" "$r"
  g checkout -q -- README.md
  sed 's/^├── a.$/&\
├── b\//' "$r/README.md" > "$r/n" && mv "$r/n" "$r/README.md"
  assert "controle: a cópia tem uma pasta a mais" grep -qx '├── b/' "$r/README.md"
  assert "linha nova fora dos 3 lugares sai 1" fails_with 1 bash "$t" "$r"
}
# Alias with the hyphenated name used on the command line
case_root-readme() { case_root_readme; }

# Triage of a security review: an open high finding must fail
case_triage() {
  local t="$tools/check-triage.sh" f="$T_TMP/triage.md"
  triage() {
    printf '# T\n\n| Achado | Severidade | Classe | Tratamento | Teste |\n|---|---|---|---|---|\n' > "$f"
    printf '%s\n' "$@" >> "$f"
    bash "$t" "$f"
  }
  assert "alto com tratamento e teste sai 0" triage '| A1 | alto | A08 | corrigido | `test-x.sh a` |'
  assert "médio aceito sem teste sai 0" triage '| M1 | médio | A01 | decisão do usuário | - |'
  assert "alto sem tratamento sai 1" fails_with 1 triage '| A1 | alto | A08 | pendente | `test-x.sh a` |'
  assert "alto sem teste sai 1" fails_with 1 triage '| A1 | alto | A08 | corrigido | |'
  assert "crítico em aberto depois de linhas boas sai 1" fails_with 1 triage \
    '| M1 | médio | A01 | corrigido | `t` |' '| C1 | Crítico | A03 | - | - |'
  assert "pendente seguido de dois-pontos sai 1" fails_with 1 triage '| A1 | alto | A08 | pendente: decisão do usuário | pendente; fase 20 |'
  assert "crítico com o nome vazio sai 1" fails_with 1 triage '| - | crítico | A08 | pendente | - |'
  assert "severidade desconhecida sai 1" fails_with 1 triage '| A1 | altíssimo | A08 | corrigido | `t` |'
  assert "linha sem uma coluna sai 1" fails_with 1 triage '| A1 | alto | corrigido | `t` |'
  assert "barra escapada dentro da célula não muda as colunas" triage '| A1 | alto | A08 | `a \| b` | `t` |'
  assert "tabela vazia sai 2" fails_with 2 triage ''
  printf 'Nenhum achado.\n' > "$f"
  assert "revisão sem achados sai 0" bash "$t" "$f"
  printf 'texto\n' > "$f"
  assert "sem tabela sai 2" fails_with 2 bash "$t" "$f"
  assert "arquivo ausente sai 2" fails_with 2 bash "$t" "$T_TMP/nao-existe.md"
}

# Real hook with a fake FFmpeg, then hooks whose line is wrong in one point each
case_real_hook() {
  local t="$tools/check-real-hook.sh" d="$T_TMP/amostras" ff="$T_TMP/ff" alt="$T_TMP/alterado.sh" out
  mkdir -p "$d" "$T_TMP/vazia"
  head -c 300000 /dev/zero > "$d/Nome Privado.mp4"
  head -c 9000 /dev/zero > "$d/outro.MKV"
  bash "$VP_DIR/tests/fakes/make-fake-ffmpeg.sh" "$ff" 8.1 "whisper,subtitles" "libsvtav1" >/dev/null
  real_hook() { env PATH="$ff:$PATH" bash "$t" "$@"; }
  # Hook altered by a sed expression on its output
  altered() {
    printf '#!/usr/bin/env bash\nbash "%s" | sed "%s"\n%s\n' "$VP_DIR/hooks/session-start.sh" "$1" "${2:-}" > "$alt"
    env PATH="$ff:$PATH" VP_HOOK="$alt" bash "$t" "$d"
  }
  assert "linha certa sai 0" real_hook "$d"
  assert "cópias truncadas saem 0" real_hook --truncated "$d"
  out=$(real_hook "$d"; real_hook --truncated "$d")
  assert "conta os vídeos em qualquer caixa" contains "$out" "OK: 2 vídeo(s)"
  assert "não mostra nome de arquivo nem pasta" fails_with 1 grep -qE 'Privado|outro|amostras' <<< "$out"
  assert "hook alterado só no nome continua certo (controle)" altered 's/a/a/'
  assert "versão errada sai 1" fails_with 1 altered 's/ffmpeg 8.1/ffmpeg 8/'
  assert "filtro presente dado como ausente sai 1" fails_with 1 altered 's/zscale=sim/zscale=não/'
  assert "filtro ausente dado como presente sai 1" fails_with 1 altered 's/whisper=não/whisper=sim/'
  assert "filtro sem resposta sai 1" fails_with 1 altered 's/drawtext=sim/drawtext=?/'
  assert "encoder errado sai 1" fails_with 1 altered 's/libsvtav1=não/libsvtav1=sim/'
  assert "quantidade errada sai 1" fails_with 1 altered 's/: 2 v/: 3 v/'
  assert "linha cortada sai 1" fails_with 1 altered 's/; remotion=não//'
  assert "saída que não é JSON sai 1" fails_with 1 altered 's/^{//'
  assert "hook que passa de 5 s sai 1" fails_with 1 altered 's/a/a/' 'sleep 5.2'
  assert "arquivo criado na pasta sai 1" fails_with 1 altered 's/a/a/' "touch '$d/novo.txt'"
  assert "pasta sem vídeo sai 2" fails_with 2 real_hook "$T_TMP/vazia"
  assert "pasta ausente sai 2" fails_with 2 real_hook "$T_TMP/nao-existe"
  mkdir "$d/sub"
  assert "pasta com subpasta sai 2" fails_with 2 real_hook "$d"
}
case_real-hook() { case_real_hook; }

run_cases "e2e evidence router root-readme triage real-hook" "$@"
