import std/asyncdispatch
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/items", projectId)

  if postParam(req, "_method") == "delete":
    let id = postParamInt(req, "id")
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.deleteById(Item, id)
    return redirect(back)

  await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
    discard await db.insert(Item(
      projectId: projectId,
      itemKey: postParam(req, "item_key"),
      name: postParam(req, "name"),
      description: postParam(req, "description"),
      itemType: postParam(req, "item_type", "consumable"),
      effectsJson: postParam(req, "effects_json", "{}"),
      iconPath: postParam(req, "icon_path"),
    ))
  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let items = await withDb proc(db: DbConnection): Future[seq[Item]] {.async.} =
    await db.select(Item).where(it.projectId == projectId).orderBy("item_key").allModels()

  var tableRows: seq[Html] = @[]
  for item in items:
    tableRows.add buildRow(@[
      cellText(item.itemKey),
      cellText(item.name),
      cellText(item.itemType),
      cellText(item.effectsJson),
      cellNode(deleteForm(pathWithProject("/items", projectId), item.id)),
    ])

  let table = dataTableFromRows(@[
    TableColumn(id: "key", label: "キー"),
    TableColumn(id: "name", label: "名称"),
    TableColumn(id: "type", label: "種別"),
    TableColumn(id: "effects", label: "効果値 JSON"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], tableRows)

  let form = cardForm(
    "新規アイテム",
    pathWithProject("/items", projectId),
    @[
      fieldInput("item_key", "アイテムキー", placeholder = "potion_hp_small"),
      fieldInput("name", "名称", placeholder = "小HPポーション"),
      fieldSelect("item_type", "種別", @[
        ("consumable", "消耗品"), ("equipment", "装備"), ("key", "キーアイテム"), ("material", "素材")
      ], "consumable"),
      fieldTextarea("description", "説明テキスト"),
      fieldTextarea("effects_json", "効果値 JSON", value = "{}", rows = 4),
      fieldInput("icon_path", "アイコンパス", placeholder = "Assets/Items/potion.png"),
    ]
  )

  return renderAdminPage("アイテム管理", "/items", projectId, joinHtml(@[
    el("div", form, @[("class", "page-section")]),
    el("div", table, @[("class", "page-section")]),
  ]))
