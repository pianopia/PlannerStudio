import std/asyncdispatch
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/audio", projectId)
  let action = postParam(req, "form_type")

  if postParam(req, "_method") == "delete":
    let id = postParamInt(req, "id")
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      if action == "placement":
        discard await db.deleteById(AudioPlacement, id)
      else:
        discard await db.deleteById(AudioAsset, id)
    return redirect(back)

  if action == "placement":
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.insert(AudioPlacement(
        projectId: projectId,
        stageKey: postParam(req, "stage_key"),
        audioKey: postParam(req, "audio_key"),
        posX: postParam(req, "pos_x", "0"),
        posY: postParam(req, "pos_y", "0"),
        posZ: postParam(req, "pos_z", "0"),
        triggerJson: postParam(req, "trigger_json", "{}"),
      ))
  else:
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.insert(AudioAsset(
        projectId: projectId,
        audioKey: postParam(req, "audio_key"),
        name: postParam(req, "name"),
        filePath: postParam(req, "file_path"),
        audioType: postParam(req, "audio_type", "se"),
        volumeDefault: postParam(req, "volume_default", "1.0"),
        loopEnabled: postParamInt(req, "loop_enabled"),
      ))
  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let assets = await withDb proc(db: DbConnection): Future[seq[AudioAsset]] {.async.} =
    await db.select(AudioAsset).where(it.projectId == projectId).allModels()
  let placements = await withDb proc(db: DbConnection): Future[seq[AudioPlacement]] {.async.} =
    await db.select(AudioPlacement).where(it.projectId == projectId).allModels()

  var assetRows: seq[Html] = @[]
  for a in assets:
    assetRows.add buildRow(@[
      cellText(a.audioKey),
      cellText(a.name),
      cellText(a.audioType),
      cellText(a.filePath),
      cellNode(deleteForm(pathWithProject("/audio", projectId), a.id)),
    ])

  var placementRows: seq[Html] = @[]
  for p in placements:
    placementRows.add buildRow(@[
      cellText(p.stageKey),
      cellText(p.audioKey),
      cellText("(" & p.posX & ", " & p.posY & ", " & p.posZ & ")"),
      cellNode(deleteForm(pathWithProject("/audio", projectId), p.id, extraHidden = @[("form_type", "placement")])),
    ])

  let assetTable = dataTableFromRows(@[
    TableColumn(id: "key", label: "キー"),
    TableColumn(id: "name", label: "名称"),
    TableColumn(id: "type", label: "種別"),
    TableColumn(id: "path", label: "ファイル"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], assetRows)

  let placementTable = dataTableFromRows(@[
    TableColumn(id: "stage", label: "ステージ"),
    TableColumn(id: "audio", label: "音源キー"),
    TableColumn(id: "pos", label: "座標"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], placementRows)

  let assetForm = cardForm(
    "音源登録",
    pathWithProject("/audio", projectId),
    @[
      Tiara.hidden("form_type", "asset"),
      fieldInput("audio_key", "音源キー", placeholder = "se_door_open"),
      fieldInput("name", "名称"),
      fieldSelect("audio_type", "種別", @[("bgm", "BGM"), ("se", "SE"), ("voice", "Voice")], "se"),
      fieldInput("file_path", "ファイルパス", placeholder = "Assets/Audio/se_door.wav"),
      fieldInput("volume_default", "音量", value = "1.0"),
      fieldInput("loop_enabled", "ループ (0/1)", value = "0"),
    ],
    submitLabel = "音源を登録"
  )

  let placementForm = cardForm(
    "音源配置",
    pathWithProject("/audio", projectId),
    @[
      Tiara.hidden("form_type", "placement"),
      fieldInput("stage_key", "ステージキー"),
      fieldInput("audio_key", "音源キー"),
      fieldInput("pos_x", "X", value = "0"),
      fieldInput("pos_y", "Y", value = "0"),
      fieldInput("pos_z", "Z", value = "0"),
      fieldTextarea("trigger_json", "トリガー JSON", value = "{}", rows = 3),
    ],
    submitLabel = "配置を登録"
  )

  let main = joinHtml(@[
    el("h2", textNode("音源データ"), @[("class", "section-title")]),
    el("div", assetForm, @[("class", "page-section")]),
    el("div", assetTable, @[("class", "page-section")]),
    el("h2", textNode("マップ上の配置"), @[("class", "section-title")]),
    el("div", placementForm, @[("class", "page-section")]),
    el("div", placementTable, @[("class", "page-section")]),
  ])

  return renderAdminPage("音源管理", "/audio", projectId, main)
