import std/asyncdispatch
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/stages", projectId)

  if postParam(req, "_method") == "delete":
    let id = postParamInt(req, "id")
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.deleteById(Stage, id)
    return redirect(back)

  await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
    discard await db.insert(Stage(
      projectId: projectId,
      stageKey: postParam(req, "stage_key"),
      name: postParam(req, "name"),
      description: postParam(req, "description"),
      unlockConditionJson: postParam(req, "unlock_condition_json", "{}"),
      sortOrder: postParamInt(req, "sort_order"),
      difficulty: postParamInt(req, "difficulty", 1),
      recommendedLevel: postParamInt(req, "recommended_level", 1),
      mapId: postParam(req, "map_id"),
    ))
  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let stages = await withDb proc(db: DbConnection): Future[seq[Stage]] {.async.} =
    await db.select(Stage).where(it.projectId == projectId).orderBy("sort_order").allModels()

  var tableRows: seq[Html] = @[]
  for s in stages:
    tableRows.add buildRow(@[
      cellText(s.stageKey),
      cellText(s.name),
      cellText($s.sortOrder),
      cellText(s.unlockConditionJson),
      cellText($s.recommendedLevel),
      cellNode(deleteForm(pathWithProject("/stages", projectId), s.id)),
    ])

  let table = dataTableFromRows(@[
    TableColumn(id: "key", label: "キー"),
    TableColumn(id: "name", label: "名称"),
    TableColumn(id: "order", label: "順序"),
    TableColumn(id: "unlock", label: "解放条件 JSON"),
    TableColumn(id: "level", label: "推奨Lv"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], tableRows)

  let form = cardForm(
    "新規ステージ",
    pathWithProject("/stages", projectId),
    @[
      fieldInput("stage_key", "ステージキー", placeholder = "forest_01"),
      fieldInput("name", "名称", placeholder = "森の入口"),
      fieldTextarea("description", "説明"),
      fieldTextarea("unlock_condition_json", "解放条件 JSON", value = "{}", rows = 4),
      fieldInput("sort_order", "表示順", value = "0"),
      fieldInput("difficulty", "難易度", value = "1"),
      fieldInput("recommended_level", "推奨レベル", value = "1"),
      fieldInput("map_id", "マップ ID"),
    ],
    submitLabel = "ステージを追加"
  )

  return renderAdminPage("ステージ / レベルデザイン", "/stages", projectId, joinHtml(@[
    el("div", form, @[("class", "page-section")]),
    el("div", table, @[("class", "page-section")]),
  ]))
