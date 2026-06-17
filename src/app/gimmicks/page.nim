import std/asyncdispatch
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/gimmicks", projectId)

  if postParam(req, "_method") == "delete":
    let id = postParamInt(req, "id")
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.deleteById(Gimmick, id)
    return redirect(back)

  await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
    discard await db.insert(Gimmick(
      projectId: projectId,
      stageKey: postParam(req, "stage_key"),
      gimmickKey: postParam(req, "gimmick_key"),
      name: postParam(req, "name"),
      gimmickType: postParam(req, "gimmick_type", "switch"),
      configJson: postParam(req, "config_json", "{}"),
      triggerJson: postParam(req, "trigger_json", "{}"),
    ))
  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let gimmicks = await withDb proc(db: DbConnection): Future[seq[Gimmick]] {.async.} =
    await db.select(Gimmick).where(it.projectId == projectId).allModels()

  var tableRows: seq[Html] = @[]
  for g in gimmicks:
    tableRows.add buildRow(@[
      cellText(g.stageKey),
      cellText(g.gimmickKey),
      cellText(g.name),
      cellText(g.gimmickType),
      cellNode(deleteForm(pathWithProject("/gimmicks", projectId), g.id)),
    ])

  let table = dataTableFromRows(@[
    TableColumn(id: "stage", label: "ステージ"),
    TableColumn(id: "key", label: "ギミックキー"),
    TableColumn(id: "name", label: "名称"),
    TableColumn(id: "type", label: "種別"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], tableRows)

  let form = cardForm(
    "新規ギミック",
    pathWithProject("/gimmicks", projectId),
    @[
      fieldInput("stage_key", "ステージキー", placeholder = "forest_01"),
      fieldInput("gimmick_key", "ギミックキー", placeholder = "door_main"),
      fieldInput("name", "名称", placeholder = "メイン扉"),
      fieldSelect("gimmick_type", "種別", @[
        ("switch", "スイッチ"), ("door", "扉"), ("trap", "トラップ"), ("puzzle", "パズル")
      ], "switch"),
      fieldTextarea("config_json", "設定 JSON", value = "{}", rows = 4),
      fieldTextarea("trigger_json", "発動条件 JSON", value = "{}", rows = 3),
    ],
    submitLabel = "ギミックを追加"
  )

  return renderAdminPage("ギミック管理", "/gimmicks", projectId, joinHtml(@[
    el("div", form, @[("class", "page-section")]),
    el("div", table, @[("class", "page-section")]),
  ]))
