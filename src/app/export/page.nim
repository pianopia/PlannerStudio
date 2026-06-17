import std/[asyncdispatch, strutils]
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, csv_io, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/export", projectId)
  let action = postParam(req, "action")

  if action == "import":
    let entityType = postParam(req, "entity_type")
    let csvContent = postParam(req, "csv_content")
    if csvContent.len > 0:
      discard await withDb proc(db: DbConnection): Future[ImportResult] {.async.} =
        await importByEntityType(db, projectId, entityType, csvContent)
    return redirect(back & "&imported=" & entityType)

  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let imported = queryParam(req, "imported")

  var notices: seq[Html] = @[]
  if imported.len > 0:
    notices.add alertSuccess("インポート完了: " & imported)

  let exportLinks = joinHtml(@[
    el("li", el("a", textNode("Flags.csv"), @[("href", pathWithProject("/export/download/flags", projectId))])),
    el("li", el("a", textNode("Items.csv"), @[("href", pathWithProject("/export/download/items", projectId))])),
    el("li", el("a", textNode("ItemDrops.csv"), @[("href", pathWithProject("/export/download/drops", projectId))])),
    el("li", el("a", textNode("Parameters.csv"), @[("href", pathWithProject("/export/download/parameters", projectId))])),
    el("li", el("a", textNode("Stages.csv"), @[("href", pathWithProject("/export/download/stages", projectId))])),
    el("li", el("a", textNode("Gimmicks.csv"), @[("href", pathWithProject("/export/download/gimmicks", projectId))])),
    el("li", el("a", textNode("AudioAssets.csv"), @[("href", pathWithProject("/export/download/audio-assets", projectId))])),
    el("li", el("a", textNode("AudioPlacements.csv"), @[("href", pathWithProject("/export/download/audio-placements", projectId))])),
    el("li", el("a", textNode("Dialogues.csv"), @[("href", pathWithProject("/export/download/dialogues", projectId))])),
    el("li", el("a", textNode("DialogueChoices.csv"), @[("href", pathWithProject("/export/download/dialogue-choices", projectId))])),
    el("li", el("a", textNode("MapEntities.csv"), @[("href", pathWithProject("/export/download/map-entities", projectId))])),
    el("li", el("a", textNode("ConceptArt.csv"), @[("href", pathWithProject("/export/download/concept-art", projectId))])),
    el("li", el("a", textNode("一括 (All.csv bundle)"), @[("href", pathWithProject("/export/download/all", projectId))])),
  ])

  let importForm = cardForm(
    "CSV インポート",
    pathWithProject("/export", projectId),
    @[
      Tiara.hidden("action", "import"),
      fieldSelect("entity_type", "インポート対象", @[
        ("flags", "フラグ"), ("items", "アイテム")
      ], "flags"),
      fieldTextarea("csv_content", "CSV 内容", rows = 10),
    ],
    submitLabel = "CSV をインポート"
  )

  let main = joinHtml(@[
    joinHtml(notices),
    el("section", joinHtml(@[
      el("h2", textNode("Unity 向け CSV エクスポート"), @[]),
      el("p", textNode("各データ種別を UTF-8 BOM 付き CSV でダウンロードできます。"), @[]),
      el("ul", exportLinks, @[("class", "export-links")]),
    ]), @[("class", "page-section")]),
    el("section", joinHtml(@[
      el("h2", textNode("CSV インポート"), @[]),
      el("p", textNode("CSV テキストを貼り付けて upsert インポートします（フラグ・アイテム対応）。"), @[]),
      importForm,
    ]), @[("class", "page-section")]),
  ])

  return renderAdminPage("Unity CSV 入出力", "/export", projectId, main)
