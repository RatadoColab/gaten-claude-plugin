# Hilt — Referência Detalhada

> **Setup (KSP):** preferir KSP ao KAPT — o suporte KSP do Dagger/Hilt é estável a partir do **Dagger 2.60** (com KSP 2.3.9+), e Room 3 já não aceita KAPT. Adicionar `alias(libs.plugins.ksp)` e `ksp(libs.hilt.compiler)` no `build.gradle.kts`; extensões `androidx.hilt` (`hilt-work`, ViewModel no Compose) usam `ksp("androidx.hilt:hilt-compiler")`.
>
> **Versões (dez/2026):** o plugin Gradle do Hilt exige **AGP 9** desde o Dagger 2.59; o Dagger 2.60 removeu o suporte a multidex e subiu o `minSdk` do Hilt para **23**. `androidx.hilt` 1.4.0 exige Kotlin Gradle Plugin 2.2+.
>
> **Alternativas KMP:** para projetos Kotlin Multiplatform, Hilt é Android-only. Alternativas: [Metro](https://github.com/ZacSweers/metro), [kotlin-inject](https://github.com/evant/kotlin-inject). Hilt segue recomendado pelo Google para Android puro.

## Componentes e Escopo

| Componente | Escopo | Vinculado a |
|---|---|---|
| `SingletonComponent` | `@Singleton` | Aplicação inteira |
| `ActivityRetainedComponent` | `@ActivityRetainedScoped` | Activity, sobrevivendo a mudanças de configuração |
| `ViewModelComponent` | `@ViewModelScoped` | ViewModel específico |
| `ActivityComponent` | `@ActivityScoped` | Activity |
| `FragmentComponent` | `@FragmentScoped` | Fragment |
| `ServiceComponent` | `@ServiceScoped` | Service |

```kotlin
// Dependência escopada ao ViewModel
@ViewModelScoped
class CartRepository @Inject constructor(private val api: CartApi) {
    // one instance per ViewModel
}

@HiltViewModel
class CartViewModel @Inject constructor(private val repo: CartRepository) : ViewModel()
```

---

## ViewModel no Compose e assisted injection

`hiltViewModel()` saiu de `hilt-navigation-compose` e mora em **`androidx.hilt:hilt-lifecycle-viewmodel-compose`** (pacote `androidx.hilt.lifecycle.viewmodel.compose`), sem depender de Navigation:

```kotlin
import androidx.hilt.lifecycle.viewmodel.compose.hiltViewModel

@Composable
fun ProductListScreen(viewModel: ProductListViewModel = hiltViewModel()) { /* ... */ }
```

Para argumentos de tela (key do Navigation 3, por exemplo), usar assisted injection em vez de `SavedStateHandle`:

```kotlin
@HiltViewModel(assistedFactory = ProductDetailViewModel.Factory::class)
class ProductDetailViewModel @AssistedInject constructor(
    @Assisted private val productId: Int,
    private val repository: ProductRepository
) : ViewModel() {
    @AssistedFactory
    interface Factory { fun create(productId: Int): ProductDetailViewModel }
}

// Nav3 entry (with rememberViewModelStoreNavEntryDecorator in NavDisplay)
entry<ProductDetail> { key ->
    val vm = hiltViewModel<ProductDetailViewModel, ProductDetailViewModel.Factory>(
        creationCallback = { factory -> factory.create(key.productId) }
    )
    ProductDetailScreen(vm)
}
```

---

## @EntryPoint — Injetar onde Hilt não suporta diretamente

```kotlin
// ContentProvider, BroadcastReceiver sem suporte nativo, ou código legado
@EntryPoint
@InstallIn(SingletonComponent::class)
interface AnalyticsEntryPoint {
    fun analyticsService(): AnalyticsService
}

// Uso em qualquer contexto com ApplicationContext
val entryPoint = EntryPointAccessors.fromApplication(context, AnalyticsEntryPoint::class.java)
val analytics = entryPoint.analyticsService()
```

---

## Qualifiers — Múltiplas Implementações do Mesmo Tipo

```kotlin
@Qualifier
@Retention(AnnotationRetention.BINARY)
annotation class Authenticated

@Qualifier
@Retention(AnnotationRetention.BINARY)
annotation class Unauthenticated

@Module
@InstallIn(SingletonComponent::class)
object NetworkModule {

    @Provides @Singleton @Authenticated
    fun provideAuthenticatedRetrofit(authInterceptor: AuthInterceptor): Retrofit {
        // Interceptors belong to OkHttpClient, not to Retrofit.Builder
        val client = OkHttpClient.Builder().addInterceptor(authInterceptor).build()
        return Retrofit.Builder().client(client).baseUrl(BuildConfig.BASE_URL).build()
    }

    @Provides @Singleton @Unauthenticated
    fun providePublicRetrofit(): Retrofit =
        Retrofit.Builder().baseUrl(BuildConfig.BASE_URL).build()
}

// Injeção
class ApiRepository @Inject constructor(
    @Authenticated private val authRetrofit: Retrofit,
    @Unauthenticated private val publicRetrofit: Retrofit
)
```

---

## Testando com Hilt

```kotlin
@HiltAndroidTest
class ProductViewModelTest {

    @get:Rule
    val hiltRule = HiltAndroidRule(this)

    @Inject lateinit var repository: ProductRepository  // real or fake via @TestInstallIn

    @Before
    fun setup() = hiltRule.inject()

    @Test
    fun `products load correctly`() = runTest {
        val viewModel = ProductListViewModel(repository)
        // uiState uses WhileSubscribed: keep a collector active during the test
        backgroundScope.launch(UnconfinedTestDispatcher(testScheduler)) { viewModel.uiState.collect() }
        viewModel.refresh()
        advanceUntilIdle()
        assertThat(viewModel.uiState.value.products).isInstanceOf(UiState.Success::class.java)
    }
}

// Substituir módulo em testes — replace the module that binds the type being faked
@TestInstallIn(components = [SingletonComponent::class], replaces = [RepositoryModule::class])
@Module
object FakeNetworkModule {
    @Provides @Singleton
    fun provideFakeRepository(): ProductRepository = FakeProductRepository()
}
```

---

## @Binds vs @Provides

```kotlin
// @Binds — preferir para vincular interface à implementação (mais eficiente)
@Module @InstallIn(SingletonComponent::class)
abstract class RepositoryModule {
    @Binds @Singleton
    abstract fun bindProductRepo(impl: ProductRepositoryImpl): ProductRepository
}

// @Provides — para instâncias criadas externamente (Retrofit, Room, etc.)
@Module @InstallIn(SingletonComponent::class)
object DatabaseModule {
    @Provides @Singleton
    fun provideDatabase(@ApplicationContext ctx: Context): AppDatabase =
        Room.databaseBuilder<AppDatabase>(ctx, "app.db").build()  // see domains/room

    @Provides
    fun provideProductDao(db: AppDatabase): ProductDao = db.productDao()
}
```

> Módulos com `@Binds` devem ser `abstract class`; módulos só com `@Provides` devem ser `object`. Não misturar os dois no mesmo módulo — criar módulos (e arquivos) separados.
