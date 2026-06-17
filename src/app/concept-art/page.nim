import std/asyncdispatch
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/concept-art", projectId)

  if postParam(req, "_method") == "delete":
    let id = postParamInt(req, "id")
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.deleteById(ConceptArt, id)
    return redirect(back)

  await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
    discard await db.insert(ConceptArt(
      projectId: projectId,
      title: postParam(req, "title"),
      filePath: postParam(req, "file_path"),
      thumbnailPath: postParam(req, "thumbnail_path"),
      description: postParam(req, "description"),
      tags: postParam(req, "tags"),
      stageKey: postParam(req, "stage_key"),
    ))
  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let arts = await withDb proc(db: DbConnection): Future[seq[ConceptArt]] {.async.} =
    await db.select(ConceptArt).where(it.projectId == projectId).allModels()

  var tableRows: seq[Html] = @[]
  for c in arts:
    tableRows.add buildRow(@[
      cellText(c.title),
      cellText(c.filePath),
      cellText(c.stageKey),
      cellText(c.tags),
      cellNode(deleteForm(pathWithProject("/concept-art", projectId), c.id)),
    ])

  let table = dataTableFromRows(@[
    TableColumn(id: "title", label: "タイトル"),
    TableColumn(id: "path", label: "ファイル"),
    TableColumn(id: "stage", label: "関連ステージ"),
    TableColumn(id: "tags", label: "タグ"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], tableRows)

  let form = cardForm(
    "新規コンセプトアート",
    pathWithProject("/concept-art", projectId),
    @[
      fieldInput("title", "タイトル"),
      fieldInput("file_path", "ファイルパス", placeholder = "Assets/ConceptArt/hero.png"),
      fieldInput("thumbnail_path", "サムネイルパス"),
      fieldTextarea("description", "説明"),
      fieldInput("tags", "タグ (カンマ区切り)"),
      fieldInput("stage_key", "関連ステージキー (任意)"),
    ],
    submitLabel = "コンセプトアートを追加"
  )

  return renderAdminPage("コンセプトアート", "/concept-art", projectId, joinHtml(@[
    el("div", form, @[("class", "page-section")]),
    el("div", table, @[("class", "page-section")]),
  ]))
