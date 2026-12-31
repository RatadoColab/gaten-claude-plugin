# Jetpack Components — Referência

## Lifecycle Observers

```kotlin
class AnalyticsObserver(private val analytics: Analytics) : DefaultLifecycleObserver {
    override fun onResume(owner: LifecycleOwner) = analytics.trackScreenView()
    override fun onPause(owner: LifecycleOwner) = analytics.trackScreenExit()
}

// Registro em Fragment
lifecycle.addObserver(AnalyticsObserver(analytics))
```

---

## SavedStateHandle

Preserva estado de ViewModel em morte de processo:

```kotlin
@HiltViewModel
class DetailViewModel @Inject constructor(
    savedStateHandle: SavedStateHandle,
    private val repository: ProductRepository
) : ViewModel() {

    // Route args (Navigation Compose 2.8+, type-safe) — Nav3 passes the key instead (see di-hilt.md)
    private val productId: Int = savedStateHandle.toRoute<ProductDetailRoute>().productId

    // Persistido automaticamente
    val searchQuery = savedStateHandle.getStateFlow("query", "")

    fun updateQuery(q: String) { savedStateHandle["query"] = q }
}
```

---

## DataStore (substituto do SharedPreferences)

```kotlin
// Arquivo: di/DataStoreModule.kt — uma única instância por arquivo no processo
val Context.dataStore: DataStore<Preferences> by preferencesDataStore(name = "settings")

@Module @InstallIn(SingletonComponent::class)
object DataStoreModule {
    @Provides @Singleton
    fun provideDataStore(@ApplicationContext ctx: Context) = ctx.dataStore
}

// Repositório de preferências
class SettingsRepository @Inject constructor(private val dataStore: DataStore<Preferences>) {
    private val THEME_KEY = stringPreferencesKey("theme")

    val themeFlow: Flow<String> = dataStore.data
        .catch { e -> if (e is IOException) emit(emptyPreferences()) else throw e }
        .map { it[THEME_KEY] ?: "system" }

    suspend fun setTheme(theme: String) {
        dataStore.edit { it[THEME_KEY] = theme }
    }
}
```

---

## WorkManager

Para tarefas em background que devem sobreviver a morte do processo. Com Hilt, usar `@HiltWorker` (artefato `androidx.hilt:hilt-work` + `ksp("androidx.hilt:hilt-compiler")`):

```kotlin
// Worker — Context and WorkerParameters are @Assisted; only @Singleton or unscoped bindings
@HiltWorker
class SyncWorker @AssistedInject constructor(
    @Assisted ctx: Context,
    @Assisted params: WorkerParameters,
    private val syncRepository: SyncRepository
) : CoroutineWorker(ctx, params) {
    override suspend fun doWork(): Result = try {
        syncRepository.sync()  // main-safe suspend function — no withContext needed
        Result.success()
    } catch (e: IOException) {
        Result.retry()
    }
}

// Application — provide HiltWorkerFactory and remove the default WorkManager initializer from the manifest
@HiltAndroidApp
class App : Application(), Configuration.Provider {
    @Inject lateinit var workerFactory: HiltWorkerFactory

    override val workManagerConfiguration: Configuration
        get() = Configuration.Builder().setWorkerFactory(workerFactory).build()
}

// Enfileirar
val workRequest = PeriodicWorkRequestBuilder<SyncWorker>(1, TimeUnit.HOURS)
    .setConstraints(Constraints(requiredNetworkType = NetworkType.CONNECTED))
    .build()

WorkManager.getInstance(context).enqueueUniquePeriodicWork(
    "sync",
    ExistingPeriodicWorkPolicy.KEEP,
    workRequest
)
```

---

## Paging 3

```kotlin
// PagingSource
class ProductPagingSource(private val api: ProductApi) : PagingSource<Int, Product>() {
    override suspend fun load(params: LoadParams<Int>): LoadResult<Int, Product> {
        val page = params.key ?: 1
        return try {
            val response = api.getProducts(page = page, size = params.loadSize)
            LoadResult.Page(
                data = response.items,
                prevKey = if (page == 1) null else page - 1,
                nextKey = if (response.items.isEmpty()) null else page + 1
            )
        } catch (e: IOException) {
            LoadResult.Error(e)
        } catch (e: HttpException) {
            LoadResult.Error(e)
        }  // runCatching would also swallow CancellationException
    }

    override fun getRefreshKey(state: PagingState<Int, Product>) =
        state.anchorPosition?.let { state.closestPageToPosition(it)?.prevKey?.plus(1) }
}

// ViewModel
val products: Flow<PagingData<Product>> = Pager(PagingConfig(pageSize = 20)) {
    ProductPagingSource(api)
}.flow.cachedIn(viewModelScope)

// Composable — stable keys via itemKey; null means the item is still loading
val items = products.collectAsLazyPagingItems()
LazyColumn {
    items(count = items.itemCount, key = items.itemKey { it.id }) { index ->
        val product = items[index]
        if (product != null) ProductCard(product) else ProductPlaceholder()
    }
}
```

> Com Room como fonte (`PagingSource` vindo do DAO), o Room 3 exige registrar `PagingSourceDaoReturnTypeConverter` (artefato `androidx.room3:room3-paging`) — ver `domains/room/references/queries.md`.
