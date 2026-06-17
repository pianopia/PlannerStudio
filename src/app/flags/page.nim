import std/asyncdispatch
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/flags", projectId)

  if postParam(req, "_method") == "delete":
    let id = postParamInt(req, "id")
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.deleteById(GameFlag, id)
    return redirect(back)

  await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
    discard await db.insert(GameFlag(
      projectId: projectId,
      flagKey: postParam(req, "flag_key"),
      name: postParam(req, "name"),
      description: postParam(req, "description"),
      flagType: postParam(req, "flag_type", "bool"),
      defaultValue: postParam(req, "default_value"),
      notes: postParam(req, "notes"),
    ))
  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let flags = await withDb proc(db: DbConnection): Future[seq[GameFlag]] {.async.} =
    await db.select(GameFlag).where(it.projectId == projectId).orderBy("flag_key").allModels()

  var tableRows: seq[Html] = @[]
  for f in flags:
    tableRows.add buildRow(@[
      cellText(f.flagKey),
      cellText(f.name),
      cellText(f.flagType),
      cellText(f.defaultValue),
      cellNode(deleteForm(pathWithProject("/flags", projectId), f.id)),
    ])

  let table = dataTableFromRows(@[
    TableColumn(id: "key", label: "キー"),
    TableColumn(id: "name", label: "名称"),
    TableColumn(id: "type", label: "型"),
    TableColumn(id: "default", label: "デフォルト"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], tableRows)

  let form = cardForm(
    "新規フラグ",
    pathWithProject("/flags", projectId),
    @[
      fieldInput("flag_key", "フラグキー", placeholder = "quest_001_cleared"),
      fieldInput("name", "表示名", placeholder = "クエスト001クリア"),
      fieldSelect("flag_type", "型", @[("bool", "bool"), ("int", "int"), ("string", "string")], "bool"),
      fieldInput("default_value", "デフォルト値", placeholder = "false"),
      fieldTextarea("description", "説明"),
      fieldTextarea("notes", "メモ"),
    ],
    submitLabel = "フラグを追加"
  )

  let main = joinHtml(@[
    el("div", form, @[("class", "page-section")]),
    el("div", table, @[("class", "page-section")]),
  ])

  return renderAdminPage("フラグ管理", "/flags", projectId, main)
