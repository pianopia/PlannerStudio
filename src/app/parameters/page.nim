import std/asyncdispatch
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/parameters", projectId)

  if postParam(req, "_method") == "delete":
    let id = postParamInt(req, "id")
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.deleteById(GameParameter, id)
    return redirect(back)

  await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
    discard await db.insert(GameParameter(
      projectId: projectId,
      paramKey: postParam(req, "param_key"),
      name: postParam(req, "name"),
      paramType: postParam(req, "param_type", "int"),
      defaultValue: postParam(req, "default_value"),
      minValue: postParam(req, "min_value"),
      maxValue: postParam(req, "max_value"),
      category: postParam(req, "category"),
      sortOrder: postParamInt(req, "sort_order"),
    ))
  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let params = await withDb proc(db: DbConnection): Future[seq[GameParameter]] {.async.} =
    await db.select(GameParameter).where(it.projectId == projectId).orderBy("sort_order").allModels()

  var tableRows: seq[Html] = @[]
  for p in params:
    tableRows.add buildRow(@[
      cellText(p.paramKey),
      cellText(p.name),
      cellText(p.paramType),
      cellText(p.defaultValue),
      cellText(p.category),
      cellNode(deleteForm(pathWithProject("/parameters", projectId), p.id)),
    ])

  let table = dataTableFromRows(@[
    TableColumn(id: "key", label: "キー"),
    TableColumn(id: "name", label: "名称"),
    TableColumn(id: "type", label: "型"),
    TableColumn(id: "default", label: "デフォルト"),
    TableColumn(id: "category", label: "カテゴリ"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], tableRows)

  let form = cardForm(
    "新規パラメータ",
    pathWithProject("/parameters", projectId),
    @[
      fieldInput("param_key", "パラメータキー", placeholder = "hp_max"),
      fieldInput("name", "表示名", placeholder = "最大HP"),
      fieldSelect("param_type", "型", @[("int", "int"), ("float", "float"), ("string", "string"), ("bool", "bool")], "int"),
      fieldInput("default_value", "デフォルト値", placeholder = "100"),
      fieldInput("min_value", "最小値"),
      fieldInput("max_value", "最大値"),
      fieldInput("category", "カテゴリ", placeholder = "player"),
      fieldInput("sort_order", "表示順", value = "0"),
    ],
    submitLabel = "パラメータを追加"
  )

  return renderAdminPage("動的パラメータ", "/parameters", projectId, joinHtml(@[
    el("div", form, @[("class", "page-section")]),
    el("div", table, @[("class", "page-section")]),
  ]))
