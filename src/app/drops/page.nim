import std/asyncdispatch
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/drops", projectId)

  if postParam(req, "_method") == "delete":
    let id = postParamInt(req, "id")
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.deleteById(ItemDrop, id)
    return redirect(back)

  await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
    discard await db.insert(ItemDrop(
      projectId: projectId,
      sourceKey: postParam(req, "source_key"),
      sourceType: postParam(req, "source_type", "enemy"),
      itemKey: postParam(req, "item_key"),
      dropRate: postParam(req, "drop_rate", "1.0"),
      minQty: postParam(req, "min_qty", "1"),
      maxQty: postParam(req, "max_qty", "1"),
      conditionsJson: postParam(req, "conditions_json", "{}"),
    ))
  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let drops = await withDb proc(db: DbConnection): Future[seq[ItemDrop]] {.async.} =
    await db.select(ItemDrop).where(it.projectId == projectId).allModels()

  var tableRows: seq[Html] = @[]
  for d in drops:
    tableRows.add buildRow(@[
      cellText(d.sourceType),
      cellText(d.sourceKey),
      cellText(d.itemKey),
      cellText(d.dropRate),
      cellText(d.minQty & "〜" & d.maxQty),
      cellNode(deleteForm(pathWithProject("/drops", projectId), d.id)),
    ])

  let table = dataTableFromRows(@[
    TableColumn(id: "source_type", label: "ソース種別"),
    TableColumn(id: "source_key", label: "ソースキー"),
    TableColumn(id: "item_key", label: "アイテム"),
    TableColumn(id: "rate", label: "確率"),
    TableColumn(id: "qty", label: "個数"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], tableRows)

  let form = cardForm(
    "新規ドロップ",
    pathWithProject("/drops", projectId),
    @[
      fieldSelect("source_type", "ソース種別", @[("enemy", "敵"), ("chest", "宝箱"), ("event", "イベント")], "enemy"),
      fieldInput("source_key", "ソースキー", placeholder = "slime_001"),
      fieldInput("item_key", "アイテムキー", placeholder = "potion_hp_small"),
      fieldInput("drop_rate", "ドロップ率", value = "1.0"),
      fieldInput("min_qty", "最小個数", value = "1"),
      fieldInput("max_qty", "最大個数", value = "1"),
      fieldTextarea("conditions_json", "条件 JSON", value = "{}", rows = 3),
    ],
    submitLabel = "ドロップを追加"
  )

  return renderAdminPage("アイテムドロップ管理", "/drops", projectId, joinHtml(@[
    el("div", form, @[("class", "page-section")]),
    el("div", table, @[("class", "page-section")]),
  ]))
