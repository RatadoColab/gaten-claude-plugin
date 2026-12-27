# Room — Referência Detalhada

> Atualizado (dez/2026): **Room 3.0** é estável desde 01/07/2026 (pacote `androidx.room3`, artefatos `androidx.room3:room3-runtime` + `ksp("androidx.room3:room3-compiler")`). Room 2.x (`androidx.room`) está em modo de manutenção: só correções até o Room 3 dominar. Os exemplos abaixo usam Room 3; diferenças para o 2.x estão anotadas.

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

**Migração em duas fases** (guia oficial): (1) no Room 2.8, passar para KSP, DAOs `suspend`, migrações/callbacks com `SQLiteConnection`, `useWriterConnection` e `InvalidationTracker.createFlow`; só então chamar `setDriver`; (2) trocar dependências e imports para `androidx.room3` e renomear os type converters. Código legado que ainda precisa de SupportSQLite pode usar `room3-sqlite-wrapper` (`getSupportWrapper()`) como ponte temporária.

## Migrations

Preferir **`@AutoMigration`** para mudanças que o Room consegue inferir; usar `Migration` manual só quando necessário:

```kotlin
@Database(
    entities = [UserEntity::class, ProductEntity::class],
    version = 3,
    exportSchema = true,
    autoMigrations = [AutoMigration(from = 2, to = 3)]  // e.g. a new nullable column
)
abstract class AppDatabase : RoomDatabase() {
    abstract fun userDao(): UserDao
    abstract fun productDao(): ProductDao
}

// Manual migration (Room 3: suspend + executeSQL; Room 2.8: non-suspend + execSQL)
val MIGRATION_1_2 = object : Migration(1, 2) {
    override suspend fun migrate(connection: SQLiteConnection) {
        connection.executeSQL("ALTER TABLE users ADD COLUMN avatar_url TEXT")  // full query, no constants
    }
}

Room.databaseBuilder<AppDatabase>(context, "app.db")
    .addMigrations(MIGRATION_1_2)
    .build()
```

Schemas exportados via plugin Gradle do Room — os JSON em `schemas/` são o histórico do banco: **commitar** no controle de versão (necessários para `@AutoMigration` e para testar migrações):

```kotlin
plugins { id("androidx.room3") }   // Room 2.x: id("androidx.room") + room { ... }
room3 { schemaDirectory("$projectDir/schemas") }
```

Testar migrações com `MigrationTestHelper(instrumentation, databaseClass = AppDatabase::class, driver = AndroidSQLiteDriver(), file = ...)` (artefato `room3-testing`, em `androidTestImplementation`).

---

## TypeConverters

```kotlin
// Room 3 names — Room 2.x: @TypeConverter / @TypeConverters / addTypeConverter
class Converters {
    @ColumnTypeConverter
    fun fromTimestamp(value: Long?): Date? = value?.let { Date(it) }

    @ColumnTypeConverter
    fun dateToTimestamp(date: Date?): Long? = date?.time

    @ColumnTypeConverter
    fun fromStringList(value: String?): List<String>? =
        value?.let { Json.decodeFromString<List<String>>(it) }  // kotlinx.serialization.json.Json

    @ColumnTypeConverter
    fun toStringList(list: List<String>?): String? = list?.let { Json.encodeToString(it) }
}

// Registrar no banco
@Database(entities = [...], version = 1)
@ColumnTypeConverters(Converters::class)
abstract class AppDatabase : RoomDatabase()
```

---

## Relacionamentos

```kotlin
// One-to-Many
data class UserWithOrders(
    @Embedded val user: UserEntity,
    @Relation(parentColumn = "id", entityColumn = "user_id")
    val orders: List<OrderEntity>
)

@Transaction
@Query("SELECT * FROM users WHERE id = :userId")
suspend fun getUserWithOrders(userId: Int): UserWithOrders?

// Many-to-Many via Junction
@Entity(tableName = "product_tag", primaryKeys = ["product_id", "tag_id"])
data class ProductTagCrossRef(
    @ColumnInfo(name = "product_id") val productId: Int,  // column names must match primaryKeys and Junction
    @ColumnInfo(name = "tag_id", index = true) val tagId: Int
)

data class ProductWithTags(
    @Embedded val product: ProductEntity,
    @Relation(
        parentColumn = "id",
        entityColumn = "id",
        associateBy = Junction(ProductTagCrossRef::class, parentColumn = "product_id", entityColumn = "tag_id")
    )
    val tags: List<TagEntity>
)
```

---

## FTS (Full-Text Search)

Room 3 adiciona `@Fts5`; `@Fts4` segue disponível.

```kotlin
@Entity(tableName = "products_fts")
@Fts4(contentEntity = ProductEntity::class)
data class ProductFts(val name: String, val description: String)

@Dao
interface ProductDao {
    @Query("SELECT products.* FROM products JOIN products_fts ON products.rowid = products_fts.rowid WHERE products_fts MATCH :query")
    fun search(query: String): Flow<List<ProductEntity>>
}
```

---

## Paging com Room 3

```kotlin
@Dao
@DaoReturnTypeConverters(PagingSourceDaoReturnTypeConverter::class)  // androidx.room3:room3-paging
interface ProductPagingDao {
    @Query("SELECT * FROM products ORDER BY name ASC")
    fun pagingSource(): PagingSource<Int, ProductEntity>
}
```

---

## Testes com Banco In-Memory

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
