---
name: room
description: This skill should be used when implementing local persistence with Room on Android or Kotlin Multiplatform. Covers Room 3 (androidx.room3) and Room 2.x, entities, DAOs with suspend and Flow, @Upsert, database setup, schema export, auto and manual migrations, migrating from Room 2.x to Room 3, type converters, relations, FTS, Paging, and in-memory database tests. Use when the user asks to "configure Room database", "create DAO", "configure Room entities", "write a Room migration", "migrate to Room 3", "add a Room type converter", "model a Room relation", or "test a Room DAO".
---

# Room — Persistência Local (Android e KMP)

Boas práticas de Room para a camada de dados local. O Repository que consome os DAOs, a injeção com Hilt e o ViewModel ficam em `domains/android-architecture/SKILL.md`.

> Atualizado (dez/2026): **Room 3.0** (pacote `androidx.room3`, artefatos `androidx.room3:room3-runtime` + `ksp("androidx.room3:room3-compiler")`) é estável desde 01/07/2026. Kotlin e KSP apenas, sem SupportSQLite, DAOs `suspend` ou `Flow`. Room 2.x (`androidx.room`) está em modo de manutenção: só correções. Projetos novos começam no Room 3; existentes migram em duas fases — ver `references/migrations.md` e o [guia de migração](https://developer.android.com/training/data-storage/room/migration-2-to-3).

---

## Room 3 vs Room 2.x

| Tema | Room 3 (`androidx.room3`) | Room 2.8 (`androidx.room`) |
|---|---|---|
| Processador | Só KSP; gera só Kotlin (fontes Java ainda podem chamar o Room) | KSP preferido; KAPT ainda aceito |
| Acesso ao SQLite | `SQLiteDriver` (`androidx.sqlite`); sem SupportSQLite | Driver ou SupportSQLite (modo compatível sem `setDriver`) |
| DAOs | Só `suspend` ou tipos reativos (`Flow`); sem DAO bloqueante | Bloqueante ainda permitido |
| Migrações e callbacks | `suspend fun migrate(connection: SQLiteConnection)` | `migrate(connection: SQLiteConnection)` (2.8) ou `SupportSQLiteDatabase` |
| Type converters | `@ColumnTypeConverter` / `@ColumnTypeConverters` | `@TypeConverter` / `@TypeConverters` |
| LiveData, Paging, Rx, Guava | Exigem `@DaoReturnTypeConverters` + artefato próprio (`room3-paging`, `room3-livedata`...) | Suporte embutido |
| Transações | `withWriteTransaction` / `withReadTransaction` | `useWriterConnection { it.immediateTransaction { } }` (substitui `withTransaction`) |
| Plataformas | Android, iOS, JVM, JS e WasmJS | Android, iOS, JVM |

Passo a passo da **migração em duas fases** em `references/migrations.md`. Resumo: (1) no Room 2.8, passar para KSP, DAOs `suspend`, migrações/callbacks com `SQLiteConnection`, `useWriterConnection` e `InvalidationTracker.createFlow`; só então chamar `setDriver`; (2) trocar dependências e imports para `androidx.room3` e renomear os type converters. Código legado que ainda precisa de SupportSQLite pode usar `room3-sqlite-wrapper` (`getSupportWrapper()`) como ponte temporária.

---

## Entities, DAOs e Database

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

```kotlin
// Room 3 on Android: no setDriver needed; use BundledSQLiteDriver in KMP or tests
val db = Room.databaseBuilder<AppDatabase>(context, "app.db")
    .build()
```

- Uma única instância do banco por processo — no Android, `@Provides @Singleton` no módulo Hilt (ver `domains/android-architecture/references/di-hilt.md`)
- `@Upsert` insere ou atualiza — preferir a `@Insert(onConflict = REPLACE)`
- DAOs `suspend` e `Flow` já rodam fora da main thread (Room usa seu próprio contexto, ajustável com `setQueryCoroutineContext`); não envolver em `withContext(Dispatchers.IO)`
- `Flow` do DAO como fonte única de verdade: o Repository expõe o `Flow`, a rede só grava no banco; a UI coleta via `collectAsStateWithLifecycle`
- Entidades Room são mapeadas para modelos de domínio — não expor `@Entity` à UI

---

## Schemas e Migrações

- `exportSchema = true` + plugin Gradle do Room (`room3 { schemaDirectory("$projectDir/schemas") }`); **commitar** `schemas/` no controle de versão — é o histórico que permite testar e gerar migrações
- Preferir `@AutoMigration` quando o Room consegue inferir a mudança; `Migration` manual (com `SQLiteConnection`) só quando necessário
- Toda mudança de schema incrementa `version`; testar cada migração com `MigrationTestHelper`

Código de migrações, plugin de schemas, testes de migração e o passo a passo Room 2.x → 3 em **`references/migrations.md`**.

---

## Testes de DAO com Banco In-Memory

```kotlin
@RunWith(AndroidJUnit4::class)
class ProductDaoTest {
    private lateinit var db: AppDatabase
    private lateinit var dao: ProductDao

    @Before
    fun setup() {
        // BundledSQLiteDriver: same SQLite version on device, host (JVM) and iOS
        db = Room.inMemoryDatabaseBuilder<AppDatabase>(ApplicationProvider.getApplicationContext())
            .setDriver(BundledSQLiteDriver())
            .build()
        dao = db.productDao()
    }

    @After
    fun teardown() = db.close()

    @Test
    fun insertAndRetrieve() = runTest {
        val product = ProductEntity(id = 1, name = "Widget", price = 9.99)
        dao.upsertAll(listOf(product))
        val result = dao.findById(1)
        assertThat(result?.name).isEqualTo("Widget")
    }
}
```

---

## Referências Detalhadas

| Arquivo | Conteúdo |
|---|---|
| **`references/migrations.md`** | `@AutoMigration`, `Migration` manual, plugin de schemas, `MigrationTestHelper`, migração Room 2.x → 3 |
| **`references/queries.md`** | Type converters, `@Relation` e `Junction`, FTS, Paging com Room 3 |

---

## Também consultar

- `domains/android-architecture/SKILL.md` — Repository que consome os DAOs, Hilt e ViewModel
- `languages/gradle/SKILL.md` — dependências do Room, KSP e plugin Gradle de schemas
- `languages/kotlin/SKILL.md` — coroutines e Flow usados nos DAOs
- `domains/database/SKILL.md` — modelagem relacional e índices (princípios gerais de SQL)
