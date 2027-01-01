# Fase 20 — relatório do `security-reviewer` (065bc2c, 2026-12-31)

Resumo fiel do relatório do agente, ainda sem triagem. 0 crítico, 0 alto, 3 médios, 5 baixos. Nenhuma correção da fase 18 regrediu.

| Id | Severidade | Achado | Onde | Confiança |
|---|---|---|---|---|
| S1 | média | pasta `small/` do projeto é carregada como modelo do `faster-whisper` (nome relativo); texto trocado. Execução de código só provável, com `ctranslate2` antes da 4.8.1 (CVE-2026-102566) | `engines.md:104` | carga reproduzida; execução não |
| S2 | média | `video-base` segue sem aviso com FFmpeg anterior à correção da CVE-2026-8461 (MagicYUV): 8.1.2, 7.1.5, 5.1.10, 8.0.3; ramo 6.1 não confirmado | `video-base/SKILL.md:39` | CVE por advisory; exploração provável |
| S3 | média | `Write` e `Edit` aprovados de antemão no `new-edit`, sem limite de pasta; nunca registrado como aceito | `new-edit.md:4` | configuração por leitura; efeito provável |
| S4 | baixa | duração falsa no cabeçalho faz `export.py` e a abertura gerarem vídeo enorme com `--fps`; a abertura termina com `OK` | `presets.md:353`, `drawtext.md:398`, `:495` | reproduzido |
| S5 | baixa | `check-evals.sh` roda `python3` sem `-I`; `case_ids` do `check-e2e.sh` também | `check-evals.sh:18` | reproduzido |
| S6 | baixa | README: `pip install` de `auto-editor` e `scenedetect` sem `cd ~` nem `-I`; RPM Fusion com `--nogpgcheck` | `video-production/README.md:50`, `:158`, `:159` | leitura |
| S7 | baixa | modelo de VAD sem endereço fixo nem SHA-256 | `models.md:13` | leitura |
| S8 | baixa | texto da transcrição com quebra de linha forja linhas `OK:` na saída do `retime.py` | `retime.md:97` | reproduzido |

Fontes citadas pelo agente: advisory da VulnCheck (CVE-2026-102566), rastreador do Debian e AhnLab (CVE-2026-8461), página de segurança do FFmpeg, USN-8716-2.

Não coberto: Windows, macOS, `whisperx`, GPU, outras versões do FFmpeg, reação do Claude a texto hostil; `gitleaks`, `semgrep`, `trivy`, `pip-audit` e `bandit` ausentes.
