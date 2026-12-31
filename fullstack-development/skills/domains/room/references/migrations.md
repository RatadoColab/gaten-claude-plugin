# Room — Migrações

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

## Migração Room 2.x → Room 3

Em duas fases, conforme o [guia oficial](https://developer.android.com/training/data-storage/room/migration-2-to-3):

1. No Room 2.8, passar para KSP, DAOs `suspend`, migrações/callbacks com `SQLiteConnection`, `useWriterConnection` e `InvalidationTracker.createFlow`; só então chamar `setDriver`.
2. Trocar dependências e imports para `androidx.room3` e renomear os type converters.

Código legado que ainda precisa de SupportSQLite pode usar `room3-sqlite-wrapper` (`getSupportWrapper()`) como ponte temporária.
