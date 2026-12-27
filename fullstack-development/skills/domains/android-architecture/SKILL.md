---
name: android-architecture
description: This skill should be used when implementing Android app architecture with Jetpack components. Covers ViewModel, StateFlow and UI state, Lifecycle, Navigation (Navigation 3 and Navigation Compose), dependency injection with Hilt, Repository pattern, and Room persistence. Use when the user asks to "implement ViewModel", "set up Hilt", "configure Room database", "add Navigation component", "implement repository pattern", "set up dependency injection Android", "create DAO", "configure Room entities", "implement clean architecture Android", "set up type-safe navigation", or "migrate to Navigation 3".
---

# Android Architecture — Jetpack e Clean Architecture

Boas práticas de arquitetura para apps Android com Jetpack, Hilt e Room.

---

## Camadas da Arquitetura

```
ui/
  screens/        ← Composables ou Fragments
  viewmodels/     ← ViewModels (Jetpack)
  components/     ← Composables reutilizáveis
domain/
  usecases/       ← Lógica de negócio (opcional em apps simples)
  models/         ← Entidades de domínio (data classes)
  repositories/   ← Interfaces de repositório
data/
  repositories/   ← Implementações de repositório
  remote/         ← API clients, DTOs, mappers
  local/          ← Room DAOs, entidades, database
  di/             ← Módulos Hilt
```

- UI nunca acessa `data` diretamente — sempre via ViewModel → UseCase (se houver) → Repository
- Entidades de domínio são POKOs (plain Kotlin objects); DTOs e Room entities são mapeados separadamente

---

## ViewModel

```kotlin
data class ProductListUiState(
    val products: UiState<List<Product>> = UiState.Loading,
    val userMessage: String? = null  // one-off message modeled as state
)

@HiltViewModel
class ProductListViewModel @Inject constructor(
    private val repository: ProductRepository
) : ViewModel() {

    private val userMessage = MutableStateFlow<String?>(null)

    // Lazy pipeline: runs only while the UI collects — no coroutine in init
    val uiState: StateFlow<ProductListUiState> = combine(
        repository.observeProducts(),
        userMessage
    ) { products, message ->
        ProductListUiState(
            products = if (products.isEmpty()) UiState.Empty else UiState.Success(products),
            userMessage = message
        )
    }.stateIn(viewModelScope, SharingStarted.WhileSubscribed(5_000), ProductListUiState())

    fun refresh() {
        viewModelScope.launch {
            repository.refresh().onFailure { userMessage.value = "Não foi possível atualizar" }
        }
    }

    // Called by the UI after showing the message (event consumed)
    fun userMessageShown() { userMessage.value = null }
}
```

- `viewModelScope` cancela automaticamente ao destruir o ViewModel
- Expor apenas `StateFlow` imutável à UI — `MutableStateFlow` permanece privado
- Produzir o estado com `stateIn(viewModelScope, WhileSubscribed(5_000), inicial)`; **não lançar coroutines no `init`** nem no construtor (o objeto pode ser lido antes de terminar de inicializar). Se `stateIn` não servir, usar uma função `initialize()` idempotente chamada pela UI
- **Eventos vindos do ViewModel viram estado** (navegação após validação, snackbar): campo no UI state + função que a UI chama ao consumir (`userMessageShown()`). Evitar `Channel`/`SharedFlow` para eventos one-shot: se a UI não estiver coletando, o evento se perde. Alinhado com `base/mobile-base/SKILL.md`, onde está o `UiState` (Loading, Empty, Success, Error)

---

## Coletando State no Compose / Fragment

```kotlin
// Compose
val uiState by viewModel.uiState.collectAsStateWithLifecycle()

uiState.userMessage?.let { message ->
    LaunchedEffect(message) {
        snackbarHostState.showSnackbar(message)
        viewModel.userMessageShown()
    }
}

// Fragment
viewLifecycleOwner.lifecycleScope.launch {
    repeatOnLifecycle(Lifecycle.State.STARTED) {
        viewModel.uiState.collect { state -> render(state) }
    }
}
```

> Sempre usar `repeatOnLifecycle(STARTED)` em Fragments — evita coleta em background (app em segundo plano ou tela desligada).

---

## Navigation

> Atualizado (dez/2026): **Navigation 3** (`androidx.navigation3`) é estável desde a 1.0 (nov/2025). Foi feita para Compose: o back stack é uma lista que o app controla. O Google sugere que quem usa Navigation Compose (Nav2) considere migrar; projetos Compose novos podem começar nela. Nav2 com rotas type-safe (2.8+) segue válida para Fragments/Views e para código existente — rotas por string estão depreciadas. Ver [Navigation 3](https://developer.android.com/guide/navigation/navigation-3) e o [guia de migração](https://developer.android.com/guide/navigation/navigation-3/migration-guide).

```kotlin
// Navigation 3 — keys are serializable data classes; the back stack is app state
@Serializable data object ProductList : NavKey
@Serializable data class ProductDetail(val productId: Int) : NavKey

@Composable
fun AppNavDisplay() {
    val backStack = rememberNavBackStack(ProductList)
    NavDisplay(
        backStack = backStack,
        onBack = { backStack.removeLastOrNull() },
        entryDecorators = listOf(
            rememberSaveableStateHolderNavEntryDecorator(),
            rememberViewModelStoreNavEntryDecorator()  // ViewModel scoped to the entry
        ),
        entryProvider = entryProvider {
            entry<ProductList> {
                ProductListScreen(onProductClick = { id -> backStack.add(ProductDetail(id)) })
            }
            entry<ProductDetail> { key -> ProductDetailScreen(productId = key.productId) }
        }
    )
}
```

```kotlin
// Navigation Compose (Nav2) — type-safe composable<T>()
@Serializable object ProductListRoute
@Serializable data class ProductDetailRoute(val productId: Int)

NavHost(navController, startDestination = ProductListRoute) {
    composable<ProductListRoute> {
        ProductListScreen(onProductClick = { id -> navController.navigate(ProductDetailRoute(id)) })
    }
    composable<ProductDetailRoute> { backStackEntry ->
        val route: ProductDetailRoute = backStackEntry.toRoute()
        ProductDetailScreen(productId = route.productId)
    }
}
```

- Adicionar o plugin `kotlin("plugin.serialization")` e `kotlinx-serialization` nas dependências (ver `languages/gradle/references/dependencies.md`)
- Nav3: artefatos `navigation3-runtime` + `navigation3-ui`; `lifecycle-viewmodel-navigation3` para ViewModel por entrada; argumentos chegam pela própria key (para ViewModel Hilt com argumento, ver assisted injection em `references/di-hilt.md`)
- Nav2: no ViewModel, ler a rota com `savedStateHandle.toRoute<ProductDetailRoute>()`; usar `NavHostController` passado de fora — não criá-lo dentro de composables filhos; deep links com `deepLinks = listOf(navDeepLink<Route>(basePath = "..."))`

---

## Hilt — Injeção de Dependência

```kotlin
// Módulo de rede
@Module
@InstallIn(SingletonComponent::class)
object NetworkModule {

    // Use kotlinx.serialization — integrates with type-safe navigation and KMP
    @Provides @Singleton
    fun provideRetrofit(): Retrofit = Retrofit.Builder()
        .baseUrl(BuildConfig.BASE_URL)
        .addConverterFactory(Json.asConverterFactory("application/json".toMediaType()))
        // .addConverterFactory(GsonConverterFactory.create())  // legacy — prefer kotlinx.serialization
        .build()

    @Provides @Singleton
    fun provideProductApi(retrofit: Retrofit): ProductApi = retrofit.create(ProductApi::class.java)
}

// Módulo de repositório
@Module
@InstallIn(SingletonComponent::class)
abstract class RepositoryModule {
    @Binds @Singleton
    abstract fun bindProductRepository(impl: ProductRepositoryImpl): ProductRepository
}
```

Para configuração avançada (ViewModelComponent, scoped bindings, @EntryPoint, testing), ver **`references/di-hilt.md`**.

---

## Repository Pattern

```kotlin
interface ProductRepository {
    fun observeProducts(): Flow<List<Product>>
    suspend fun refresh(): Result<Unit>
}

class ProductRepositoryImpl @Inject constructor(
    private val api: ProductApi,
    private val dao: ProductDao
) : ProductRepository {

    // Room is the single source of truth: the UI reads only from the local table
    override fun observeProducts(): Flow<List<Product>> =
        dao.observeAll().map { rows -> rows.map { it.toDomain() } }

    // Network sync writes to Room; observers are notified by the Flow above
    override suspend fun refresh(): Result<Unit> = try {
        dao.upsertAll(api.getProducts().map { it.toEntity() })
        Result.success(Unit)
    } catch (e: IOException) {
        Result.failure(e)
    } catch (e: HttpException) {
        Result.failure(e)
    }
}
```

- **Banco local como fonte única de verdade** (offline-first): leituras vêm do `Flow` do DAO; a rede só atualiza o banco. UI e domínio nunca falam com a camada de rede diretamente
- Converter falhas em `Result<T>` sem expor exceções raw à UI, mas **não usar `runCatching` em funções `suspend`**: ele captura `CancellationException` e quebra o cancelamento. Capturar tipos específicos (`IOException`, `HttpException`) ou relançar `CancellationException`
- Funções `suspend` de Room e Retrofit já são main-safe — não envolver em `withContext(Dispatchers.IO)`; quando precisar de dispatcher, injetá-lo (facilita testes)

---

## Room — Persistência Local

> Atualizado (dez/2026): **Room 3.0** (pacote `androidx.room3`, artefatos `androidx.room3:room3-*`) é estável desde 01/07/2026. Kotlin e KSP apenas, sem SupportSQLite, DAOs `suspend` ou `Flow`. Room 2.x (`androidx.room`) está em modo de manutenção. Projetos novos começam no Room 3; existentes migram em duas fases (modernizar no Room 2.8, depois trocar pacote) — ver `references/room.md` e o [guia de migração](https://developer.android.com/training/data-storage/room/migration-2-to-3).

```kotlin
// Room 3: import androidx.room3.*  (Room 2.x: androidx.room.*)
@Entity(tableName = "products")
data class ProductEntity(
    @PrimaryKey val id: Int,
    val name: String,
    val price: Double,
    val updatedAt: Long = System.currentTimeMillis()
)

@Dao
interface ProductDao {
    @Query("SELECT * FROM products ORDER BY name ASC")
    fun observeAll(): Flow<List<ProductEntity>>  // Flow para reatividade

    @Query("SELECT * FROM products WHERE id = :id")
    suspend fun findById(id: Int): ProductEntity?

    @Upsert
    suspend fun upsertAll(items: List<ProductEntity>)

    @Query("DELETE FROM products")
    suspend fun clear()
}

@Database(entities = [ProductEntity::class], version = 1, exportSchema = true)
abstract class AppDatabase : RoomDatabase() {
    abstract fun productDao(): ProductDao
}
```

- `@Upsert` insere ou atualiza — preferir a `@Insert(onConflict = REPLACE)`
- `exportSchema = true` + plugin Gradle do Room (`room3 { schemaDirectory("$projectDir/schemas") }`); **commitar** `schemas/` no controle de versão — é o histórico que permite testar e gerar migrações
- DAOs `suspend` e `Flow` já rodam fora da main thread (Room usa seu próprio contexto, ajustável com `setQueryCoroutineContext`); o `Flow` chega à UI via `collectAsStateWithLifecycle`

Para migrações (`@AutoMigration` e `Migration`), type converters, relações (`@Relation`) e testes com banco in-memory, ver **`references/room.md`**.

---

## SDK e Comportamento do Sistema

Os comportamentos do sistema são vinculados ao `targetSdk` declarado no `build.gradle.kts`. Cada nível de API adiciona requisitos; os de nível inferior permanecem válidos.

| Comportamento | Obrigatório a partir de | Detalhes |
|---|---|---|
| **Foreground service types** | **targetSdk 34 (Android 14)** | Declarar `android:foregroundServiceType` no manifest para cada serviço em foreground |
| **`RECEIVER_NOT_EXPORTED`** | **targetSdk 34 (Android 14)** | Todo receiver dinâmico deve passar `RECEIVER_EXPORTED` ou `RECEIVER_NOT_EXPORTED` em `registerReceiver()` |
| **Acesso parcial a mídia** | **API 34** | Permissão `READ_MEDIA_VISUAL_USER_SELECTED` para seleção granular de fotos/vídeos |
| **Edge-to-edge** | **targetSdk 35 (Android 15)** | Imposto no 15+; no targetSdk 36 o opt-out `windowOptOutEdgeToEdgeEnforcement` deixa de funcionar — ver snippet abaixo |
| **16KB page size** | **Android 15+ (NDK)** | Libs nativas (`.so`) compiladas com alinhamento de 16KB — verificar NDK/dependências |
| **Predictive back default** | **targetSdk 36 (Android 16)** | Animações do sistema ativas; `onBackPressed()` não é chamado e `KEYCODE_BACK` não é despachado — usar `OnBackPressedCallback`. No 14–15: opt-in via `android:enableOnBackInvokedCallback="true"` |
| **Telas grandes (sw ≥ 600dp)** | **targetSdk 36 (Android 16)** | Restrições de orientação, redimensionamento e proporção são ignoradas; o app ocupa a janela inteira. No targetSdk 37 o opt-out do 36 deixa de existir |
| **Áudio em background** | **targetSdk 37 (Android 17)** | Tocar áudio, pedir audio focus ou mudar volume em background exige foreground service |
| **Rede local** | **targetSdk 37 (Android 17)** | Permissão em runtime `ACCESS_LOCAL_NETWORK`, salvo uso de seletores de dispositivo do sistema |
| **Java 17+** | — | `sourceCompatibility = JavaVersion.VERSION_17` no Gradle (válido para qualquer targetSdk atual) |

> **Google Play:** desde 31/08/2026, apps novos e atualizações precisam de **targetSdk 36** (Wear OS e Automotive: 35; TV e XR: 34). Apps existentes abaixo do 35 deixam de aparecer para novos usuários em versões mais novas do Android. Ver [requisitos de target API](https://developer.android.com/google/play/requirements/target-sdk).
>
> **Android 14 (API 34):** as mudanças de maior impacto são o `foregroundServiceType` e o flag de `registerReceiver`. Para runtime permissions de mídia, usar `READ_MEDIA_IMAGES`/`READ_MEDIA_VIDEO` (API 33+) e oferecer `READ_MEDIA_VISUAL_USER_SELECTED` como fallback granular. Documentação oficial: [Android 16](https://developer.android.com/about/versions/16/behavior-changes-16), [Android 17](https://developer.android.com/about/versions/17/behavior-changes-17).

```kotlin
// Edge-to-edge: call in Activity.onCreate — automatic on Android 15+ with targetSdk 35+,
// and makes older versions behave the same way
WindowCompat.enableEdgeToEdge(window)
// In Compose — handle insets with Scaffold contentWindowInsets or Modifier.safeDrawingPadding()
```

---

## Referências Detalhadas

| Arquivo | Conteúdo |
|---|---|
| **`references/jetpack.md`** | Lifecycle observers, WorkManager com Hilt, DataStore, Paging 3, SavedStateHandle |
| **`references/room.md`** | Room 3 vs 2.x, migrations (auto e manual), type converters, @Relation, @Junction, FTS, testing in-memory |
| **`references/di-hilt.md`** | Setup KSP, `hiltViewModel()` no Compose, assisted injection, ViewModelComponent, @EntryPoint, qualifiers, testing with HiltRule |

---

## Também consultar

- `languages/kotlin/SKILL.md` — null safety, coroutines, sealed classes usadas na arquitetura
- `languages/gradle/SKILL.md` — configurar dependências Jetpack, Hilt e Room no Gradle
- `domains/jetpack-compose/SKILL.md` — UI layer que consome os ViewModels aqui documentados
