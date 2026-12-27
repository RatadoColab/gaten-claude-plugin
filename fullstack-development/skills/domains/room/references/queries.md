# Room — Converters, Relações, FTS e Paging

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
