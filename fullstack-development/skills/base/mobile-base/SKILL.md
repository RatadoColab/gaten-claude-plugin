---
name: mobile-base
description: This skill should be used when developing mobile applications for Android (Kotlin/Jetpack Compose) or Flutter (Dart). Covers fundamental architecture principles (MVVM/MVI, clean architecture layers), state management, lifecycle awareness, error handling, and documentation standards. Load as base for all mobile development tasks before loading domain or language-specific skills.
---

# Mobile Base — Fundamentos de Desenvolvimento Mobile

## Visão Geral

Princípios de arquitetura e boas práticas gerais aplicáveis ao desenvolvimento mobile, independente de stack (Android nativo ou Flutter).

## Arquitetura Recomendada

### Camadas (Clean Architecture simplificada)

| Camada | Responsabilidade | Exemplos |
|---|---|---|
| **UI / Presentation** | Estado visual, interação do usuário | Composables, Widgets, ViewModels, BLoC/Cubit |
| **Domain** (opcional) | Regras de negócio puras, independente de plataforma | UseCases, entidades, interfaces de repositório |
| **Data** | Acesso a dados externos (API, banco local, prefs) | Repositories, DAOs, DataSources/Services, API clients |

> Os guias oficiais (Android e Flutter) tratam **UI** e **Data** como obrigatórias e **Domain** como opcional: criar UseCases só quando há lógica complexa, combinação de vários repositórios ou reuso entre ViewModels. Sem domain, o ViewModel chama o Repository direto.

- **Fluxo:** UI → ViewModel/BLoC → (UseCase) → Repository → DataSource; estado desce, eventos sobem (unidirectional data flow)
- **Dependência:** camadas externas dependem das internas; domain nunca importa data ou UI
- **Testabilidade:** domain e data testáveis sem framework de UI

### Padrão por Stack

| Stack | Padrão de apresentação | Gerência de estado |
|---|---|---|
| Android nativo | MVVM | ViewModel + StateFlow |
| Flutter | MVVM (guia oficial) ou BLoC | Riverpod (default) / BLoC+Cubit; Provider só em legado |

## Gerenciamento de Estado

- Estado **imutável** — nunca mutar a instância; emitir novo objeto
- **Single source of truth:** ViewModel/BLoC como dono do estado; UI apenas observa e despacha eventos
- **Eventos vindos do ViewModel viram estado:** navegação após validação, snackbar e similares são campos do UI state (ex.: `userMessage: String?`); a UI exibe e avisa o ViewModel para limpar (`userMessageShown()`). Evitar `Channel`/`SharedFlow` para eventos one-off: se a UI não estiver coletando, o evento se perde
- Ações iniciadas pelo usuário que só mexem na UI (ex.: botão "Ajuda" que navega) ficam na própria UI, via callback

## Tratamento de Estados Obrigatórios

Toda tela deve tratar explicitamente os quatro estados:

| Estado | Representação sugerida |
|---|---|
| **Loading** | Skeleton, shimmer ou spinner central |
| **Erro** | Mensagem descritiva + botão de retry quando aplicável |
| **Vazio** | Ilustração + call-to-action (nunca tela em branco) |
| **Sucesso** | Conteúdo renderizado |

Modelar com sealed class em Kotlin (`data object` para casos sem dados, Kotlin 1.9+) ou `sealed class` em Dart 3, com `switch` exaustivo:

```kotlin
sealed interface UiState<out T> {
    data object Loading : UiState<Nothing>
    data object Empty : UiState<Nothing>
    data class Success<T>(val data: T) : UiState<T>
    data class Error(val message: String) : UiState<Nothing>
}
```

```dart
sealed class UiState<T> {}
class Loading<T> extends UiState<T> {}
class Empty<T> extends UiState<T> {}
class Success<T> extends UiState<T> { Success(this.data); final T data; }
class Failure<T> extends UiState<T> { Failure(this.message); final String message; }
```

## Ciclo de Vida

**Android:**
- Compose: coletar Flows com `collectAsStateWithLifecycle()` (pausa a coleta em background); não iniciar/parar coleta manualmente por evento de ciclo de vida
- Views/Fragments: `repeatOnLifecycle(Lifecycle.State.STARTED)` com `viewLifecycleOwner` (não `this`)
- Lançar trabalho do ViewModel em `viewModelScope`: é cancelado automaticamente em `onCleared()`

**Flutter:**
- Chamar `dispose()` para cancelar `StreamSubscription`, `AnimationController` e `TextEditingController`
- Depois de um `await`, checar antes de usar o contexto: `mounted` para o `context` do próprio `State` (inclusive antes de `setState()`), `context.mounted` para um `BuildContext` recebido como argumento. O lint `use_build_context_synchronously` aponta os casos

**Regra geral:** não vazar referências a contextos/atividades; toda operação I/O em coroutine ou async.

## Documentação

- **Kotlin:** KDoc (`/** */`) em classes, funções públicas e propriedades não-óbvias
- **Dart:** DartDoc (`///`) em classes, métodos e propriedades públicos
- Comentários de implementação em inglês com `//` por linha (sem blocos `/* */`)
- Docstring descreve o contrato (o quê retorna, pré-condições), não a implementação

## Princípios Gerais

- **SOLID e DRY:** classes coesas, responsabilidade única, sem duplicação de lógica
- **Nomes descritivos:** sem abreviações; PascalCase para tipos, camelCase para funções e variáveis
- **Funções puras em helpers:** sem side effects; facilita teste unitário
- **UI thread livre:** toda I/O em coroutine (Android) ou async/await (Dart); UI sempre responsiva

## Referências por Domínio e Linguagem

| Contexto | Skill a carregar |
|---|---|
| Telas Android com Compose | `domains/jetpack-compose/SKILL.md` |
| ViewModel, Hilt, Navigation Android | `domains/android-architecture/SKILL.md` |
| Persistência local Android (Room) | `domains/room/SKILL.md` |
| Linguagem Kotlin (idioms, coroutines, sealed classes) | `languages/kotlin/SKILL.md` |
| Build Android (Gradle, flavors, signing) | `languages/gradle/SKILL.md` |
| App Flutter (widgets, navegação, estado) | `domains/flutter/SKILL.md` |
| Linguagem Dart (null safety, async, streams) | `languages/dart/SKILL.md` |
