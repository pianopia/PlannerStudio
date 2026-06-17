import std/asyncdispatch
import crown/core
import tiara/components
import nimtra
import ../lib/[db, req, ui, models]

type DashboardStats* = object
  flags*: int
  items*: int
  drops*: int
  parameters*: int
  stages*: int
  gimmicks*: int
  audioAssets*: int
  dialogues*: int
  mapEntities*: int
  conceptArt*: int

proc loadStats(db: DbConnection, projectId: int): Future[DashboardStats] {.async.} =
  result.flags = (await db.select(GameFlag).where(it.projectId == projectId).allModels()).len
  result.items = (await db.select(Item).where(it.projectId == projectId).allModels()).len
  result.drops = (await db.select(ItemDrop).where(it.projectId == projectId).allModels()).len
  result.parameters = (await db.select(GameParameter).where(it.projectId == projectId).allModels()).len
  result.stages = (await db.select(Stage).where(it.projectId == projectId).allModels()).len
  result.gimmicks = (await db.select(Gimmick).where(it.projectId == projectId).allModels()).len
  result.audioAssets = (await db.select(AudioAsset).where(it.projectId == projectId).allModels()).len
  result.dialogues = (await db.select(Dialogue).where(it.projectId == projectId).allModels()).len
  result.mapEntities = (await db.select(MapEntity).where(it.projectId == projectId).allModels()).len
  result.conceptArt = (await db.select(ConceptArt).where(it.projectId == projectId).allModels()).len

proc statCard(title, count, href: string): Html =
  el("a", joinHtml(@[
    el("h3", textNode(title), @[]),
    el("p", textNode(count), @[]),
  ]), @[("href", href), ("class", "stat-card")])

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let stats = await withDb proc(db: DbConnection): Future[DashboardStats] {.async.} =
    await loadStats(db, projectId)

  let grid = el("div", joinHtml(@[
    statCard("フラグ", $stats.flags, pathWithProject("/flags", projectId)),
    statCard("アイテム", $stats.items, pathWithProject("/items", projectId)),
    statCard("ドロップ", $stats.drops, pathWithProject("/drops", projectId)),
    statCard("パラメータ", $stats.parameters, pathWithProject("/parameters", projectId)),
    statCard("ステージ", $stats.stages, pathWithProject("/stages", projectId)),
    statCard("ギミック", $stats.gimmicks, pathWithProject("/gimmicks", projectId)),
    statCard("音源", $stats.audioAssets, pathWithProject("/audio", projectId)),
    statCard("会話", $stats.dialogues, pathWithProject("/dialogues", projectId)),
    statCard("マップ配置", $stats.mapEntities, pathWithProject("/maps", projectId)),
    statCard("コンセプトアート", $stats.conceptArt, pathWithProject("/concept-art", projectId)),
  ]), @[("class", "dashboard-grid")])

  let intro = joinHtml(@[
    el("p", textNode("RPG の企画・データ設計を一元管理し、Unity 向け CSV として出力できます。"), @[]),
    el("p", textNode("左のナビゲーション、または下のカードから各モジュールを開いてください。"), @[]),
  ])

  let main = joinHtml(@[
    el("div", intro, @[("class", "page-section")]),
    grid,
  ])

  return renderAdminPage("ダッシュボード", "/", projectId, main)
