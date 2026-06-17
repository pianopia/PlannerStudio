import std/[os, strutils, locks]
import std/asyncdispatch
import nimtra
import nimtra/driver/libsql_http
import ./models

var
  dbReadyLock: Lock
  dbReady = false

proc resolveDatabaseUrl*(): (string, string) =
  var url = getEnv("TURSO_DATABASE_URL").strip()
  if url.len == 0:
    url = getEnv("TURSO_URL").strip()
  if url.len == 0:
    url = getEnv("DATABASE_URL").strip()
  if url.len == 0:
    raise newException(
      ValueError,
      "TURSO_DATABASE_URL が未設定です。.env.example を参照して TursoDB を設定してください。"
    )

  var token = getEnv("TURSO_AUTH_TOKEN")
  if token.len == 0:
    token = getEnv("TURSO_TOKEN")
  result = (url, token)

proc initDatabasePool*() =
  let (url, token) = resolveDatabaseUrl()
  initLibSQLSyncThreadPool(poolSize = 4, url = url, authToken = token)

proc runStartupMigrations(db: DbConnection): Future[void] {.async.} =
  let migrations = @[
    migrationFromModel(Project, 2025061601, migrationName = "create_projects"),
    migrationFromModel(GameFlag, 2025061602, migrationName = "create_game_flags"),
    migrationFromModel(Item, 2025061603, migrationName = "create_items"),
    migrationFromModel(ItemDrop, 2025061604, migrationName = "create_item_drops"),
    migrationFromModel(GameParameter, 2025061605, migrationName = "create_game_parameters"),
    migrationFromModel(Stage, 2025061606, migrationName = "create_stages"),
    migrationFromModel(Gimmick, 2025061607, migrationName = "create_gimmicks"),
    migrationFromModel(AudioAsset, 2025061608, migrationName = "create_audio_assets"),
    migrationFromModel(AudioPlacement, 2025061609, migrationName = "create_audio_placements"),
    migrationFromModel(Dialogue, 2025061610, migrationName = "create_dialogues"),
    migrationFromModel(DialogueChoice, 2025061611, migrationName = "create_dialogue_choices"),
    migrationFromModel(MapEntity, 2025061612, migrationName = "create_map_entities"),
    migrationFromModel(ConceptArt, 2025061613, migrationName = "create_concept_art"),
    migrationFromModel(ExportConfig, 2025061614, migrationName = "create_export_configs"),
  ]
  await db.migrate(migrations)
  let projects = await db.select(Project).limit(1).allModels()
  if projects.len == 0:
    discard await db.insert(Project(name: "デフォルトプロジェクト", description: "初期プロジェクト"))

proc withDbVoid*(body: proc(db: DbConnection): Future[void] {.async.}): Future[void] {.async.} =
  let pool = threadLocalLibSQLSyncPool()
  let cx = borrowLibSQLSync(pool)
  try:
    await body(cx)
  finally:
    releaseLibSQLSync(pool, cx)

proc withDb*[T](body: proc(db: DbConnection): Future[T] {.async.}): Future[T] {.async.} =
  let pool = threadLocalLibSQLSyncPool()
  let cx = borrowLibSQLSync(pool)
  try:
    result = await body(cx)
  finally:
    releaseLibSQLSync(pool, cx)

proc ensureDatabaseReady*() {.async.} =
  acquire(dbReadyLock)
  let already = dbReady
  release(dbReadyLock)
  if already:
    return

  if not libSQLSyncThreadConfigReady:
    initDatabasePool()

  await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
    await runStartupMigrations(db)

  acquire(dbReadyLock)
  dbReady = true
  release(dbReadyLock)

initLock(dbReadyLock)
