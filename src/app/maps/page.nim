import std/asyncdispatch
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/maps", projectId)

  if postParam(req, "_method") == "delete":
    let id = postParamInt(req, "id")
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.deleteById(MapEntity, id)
    return redirect(back)

  await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
    discard await db.insert(MapEntity(
      projectId: projectId,
      stageKey: postParam(req, "stage_key"),
      entityType: postParam(req, "entity_type"),
      entityKey: postParam(req, "entity_key"),
      posX: postParam(req, "pos_x", "0"),
      posY: postParam(req, "pos_y", "0"),
      posZ: postParam(req, "pos_z", "0"),
      rotation: postParam(req, "rotation", "0"),
      metadataJson: postParam(req, "metadata_json", "{}"),
    ))
  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let entities = await withDb proc(db: DbConnection): Future[seq[MapEntity]] {.async.} =
    await db.select(MapEntity).where(it.projectId == projectId).allModels()

  var tableRows: seq[Html] = @[]
  for m in entities:
    tableRows.add buildRow(@[
      cellText(m.stageKey),
      cellText(m.entityType),
      cellText(m.entityKey),
      cellText("(" & m.posX & ", " & m.posY & ", " & m.posZ & ")"),
      cellText(m.rotation),
      cellNode(deleteForm(pathWithProject("/maps", projectId), m.id)),
    ])

  let table = dataTableFromRows(@[
    TableColumn(id: "stage", label: "ステージ"),
    TableColumn(id: "type", label: "種別"),
    TableColumn(id: "key", label: "キー"),
    TableColumn(id: "pos", label: "座標"),
    TableColumn(id: "rot", label: "回転"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], tableRows)

  let form = cardForm(
    "新規マップ配置",
    pathWithProject("/maps", projectId),
    @[
      fieldInput("stage_key", "ステージキー"),
      fieldSelect("entity_type", "種別", @[
        ("npc", "NPC"), ("item", "アイテム"), ("event", "イベント"),
        ("gimmick", "ギミック"), ("spawn", "スポーン"), ("trigger", "トリガー")
      ], "npc"),
      fieldInput("entity_key", "エンティティキー"),
      fieldInput("pos_x", "X", value = "0"),
      fieldInput("pos_y", "Y", value = "0"),
      fieldInput("pos_z", "Z", value = "0"),
      fieldInput("rotation", "回転", value = "0"),
      fieldTextarea("metadata_json", "メタデータ JSON", value = "{}", rows = 3),
    ],
    submitLabel = "配置を登録"
  )

  return renderAdminPage("マップ配置", "/maps", projectId, joinHtml(@[
    el("div", form, @[("class", "page-section")]),
    el("div", table, @[("class", "page-section")]),
  ]))
