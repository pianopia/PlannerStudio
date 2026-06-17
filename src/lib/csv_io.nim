import std/[strutils, sequtils, tables, parsecsv, streams, options, httpcore, asyncdispatch]
import nimtra
import basolato/core/response as bres
import crown/core as crownPkg
import ./models

const Utf8Bom* = "\xEF\xBB\xBF"

proc csvEscape*(value: string): string =
  if value.anyIt(it in {'"', ',', '\n', '\r'}):
    "\"" & value.replace("\"", "\"\"") & "\""
  else:
    value

proc csvLine*(fields: openArray[string]): string =
  fields.mapIt(csvEscape(it)).join(",")

proc csvFromRows*(headers: seq[string], rows: seq[seq[string]]): string =
  result = Utf8Bom & csvLine(headers) & "\n"
  for row in rows:
    result &= csvLine(row) & "\n"

proc parseCsvText*(content: string): (seq[string], seq[seq[string]]) =
  var parser: CsvParser
  let body =
    if content.startsWith(Utf8Bom):
      content[Utf8Bom.len .. ^1]
    else:
      content
  parser.open(newStringStream(body), filename = "import.csv")
  var headers: seq[string] = @[]
  var rows: seq[seq[string]] = @[]
  if parser.readRow():
    headers = parser.row
  while parser.readRow():
    rows.add parser.row
  parser.close()
  result = (headers, rows)

type
  CsvFile* = object
    filename*: string
    content*: string

  ImportResult* = object
    entityType*: string
    inserted*: int
    updated*: int
    skipped*: int

proc rowGet(row: Table[string, string], key: string, default = ""): string =
  if row.hasKey(key):
    row[key]
  else:
    default

proc tableFromHeaders(headers: seq[string], values: seq[string]): Table[string, string] =
  result = initTable[string, string]()
  for i, h in headers:
    if i < values.len:
      result[h] = values[i]
    else:
      result[h] = ""

proc exportFlags*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(GameFlag).where(it.projectId == projectId).orderBy("flag_key").allModels()
  var data: seq[seq[string]] = @[]
  for f in rows:
    data.add @[
      $f.id, f.flagKey, f.name, f.description, f.flagType, f.defaultValue, f.notes
    ]
  result = CsvFile(
    filename: "Flags.csv",
    content: csvFromRows(
      @["id", "flag_key", "name", "description", "flag_type", "default_value", "notes"],
      data
    )
  )

proc exportItems*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(Item).where(it.projectId == projectId).orderBy("item_key").allModels()
  var data: seq[seq[string]] = @[]
  for item in rows:
    data.add @[
      $item.id, item.itemKey, item.name, item.description, item.itemType,
      item.effectsJson, item.iconPath
    ]
  result = CsvFile(
    filename: "Items.csv",
    content: csvFromRows(
      @["id", "item_key", "name", "description", "item_type", "effects_json", "icon_path"],
      data
    )
  )

proc exportDrops*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(ItemDrop).where(it.projectId == projectId).allModels()
  var data: seq[seq[string]] = @[]
  for d in rows:
    data.add @[
      $d.id, d.sourceKey, d.sourceType, d.itemKey, d.dropRate, d.minQty, d.maxQty, d.conditionsJson
    ]
  result = CsvFile(
    filename: "ItemDrops.csv",
    content: csvFromRows(
      @["id", "source_key", "source_type", "item_key", "drop_rate", "min_qty", "max_qty", "conditions_json"],
      data
    )
  )

proc exportParameters*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(GameParameter).where(it.projectId == projectId).orderBy("sort_order").allModels()
  var data: seq[seq[string]] = @[]
  for p in rows:
    data.add @[
      $p.id, p.paramKey, p.name, p.paramType, p.defaultValue, p.minValue, p.maxValue, p.category, $p.sortOrder
    ]
  result = CsvFile(
    filename: "Parameters.csv",
    content: csvFromRows(
      @["id", "param_key", "name", "param_type", "default_value", "min_value", "max_value", "category", "sort_order"],
      data
    )
  )

proc exportStages*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(Stage).where(it.projectId == projectId).orderBy("sort_order").allModels()
  var data: seq[seq[string]] = @[]
  for s in rows:
    data.add @[
      $s.id, s.stageKey, s.name, s.description, s.unlockConditionJson,
      $s.sortOrder, $s.difficulty, $s.recommendedLevel, s.mapId
    ]
  result = CsvFile(
    filename: "Stages.csv",
    content: csvFromRows(
      @["id", "stage_key", "name", "description", "unlock_condition_json", "sort_order", "difficulty", "recommended_level", "map_id"],
      data
    )
  )

proc exportGimmicks*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(Gimmick).where(it.projectId == projectId).allModels()
  var data: seq[seq[string]] = @[]
  for g in rows:
    data.add @[
      $g.id, g.stageKey, g.gimmickKey, g.name, g.gimmickType, g.configJson, g.triggerJson
    ]
  result = CsvFile(
    filename: "Gimmicks.csv",
    content: csvFromRows(
      @["id", "stage_key", "gimmick_key", "name", "gimmick_type", "config_json", "trigger_json"],
      data
    )
  )

proc exportAudioAssets*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(AudioAsset).where(it.projectId == projectId).allModels()
  var data: seq[seq[string]] = @[]
  for a in rows:
    data.add @[
      $a.id, a.audioKey, a.name, a.filePath, a.audioType, a.volumeDefault, $a.loopEnabled
    ]
  result = CsvFile(
    filename: "AudioAssets.csv",
    content: csvFromRows(
      @["id", "audio_key", "name", "file_path", "audio_type", "volume_default", "loop_enabled"],
      data
    )
  )

proc exportAudioPlacements*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(AudioPlacement).where(it.projectId == projectId).allModels()
  var data: seq[seq[string]] = @[]
  for p in rows:
    data.add @[$p.id, p.stageKey, p.audioKey, p.posX, p.posY, p.posZ, p.triggerJson]
  result = CsvFile(
    filename: "AudioPlacements.csv",
    content: csvFromRows(
      @["id", "stage_key", "audio_key", "pos_x", "pos_y", "pos_z", "trigger_json"],
      data
    )
  )

proc exportDialogues*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(Dialogue).where(it.projectId == projectId).orderBy("sort_order").allModels()
  var data: seq[seq[string]] = @[]
  for d in rows:
    data.add @[
      $d.id, d.npcId, d.dialogueKey, d.speaker, d.bodyText, $d.sortOrder, d.conditionJson
    ]
  result = CsvFile(
    filename: "Dialogues.csv",
    content: csvFromRows(
      @["id", "npc_id", "dialogue_key", "speaker", "body_text", "sort_order", "condition_json"],
      data
    )
  )

proc exportDialogueChoices*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(DialogueChoice).where(it.projectId == projectId).orderBy("sort_order").allModels()
  var data: seq[seq[string]] = @[]
  for c in rows:
    data.add @[
      $c.id, c.dialogueKey, c.choiceText, c.nextDialogueKey, c.flagChangesJson, $c.sortOrder
    ]
  result = CsvFile(
    filename: "DialogueChoices.csv",
    content: csvFromRows(
      @["id", "dialogue_key", "choice_text", "next_dialogue_key", "flag_changes_json", "sort_order"],
      data
    )
  )

proc exportMapEntities*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(MapEntity).where(it.projectId == projectId).allModels()
  var data: seq[seq[string]] = @[]
  for m in rows:
    data.add @[
      $m.id, m.stageKey, m.entityType, m.entityKey, m.posX, m.posY, m.posZ, m.rotation, m.metadataJson
    ]
  result = CsvFile(
    filename: "MapEntities.csv",
    content: csvFromRows(
      @["id", "stage_key", "entity_type", "entity_key", "pos_x", "pos_y", "pos_z", "rotation", "metadata_json"],
      data
    )
  )

proc exportConceptArt*(db: DbConnection, projectId: int): Future[CsvFile] {.async.} =
  let rows = await db.select(ConceptArt).where(it.projectId == projectId).allModels()
  var data: seq[seq[string]] = @[]
  for c in rows:
    data.add @[
      $c.id, c.title, c.filePath, c.thumbnailPath, c.description, c.tags, c.stageKey
    ]
  result = CsvFile(
    filename: "ConceptArt.csv",
    content: csvFromRows(
      @["id", "title", "file_path", "thumbnail_path", "description", "tags", "stage_key"],
      data
    )
  )

proc exportAll*(db: DbConnection, projectId: int): Future[seq[CsvFile]] {.async.} =
  result = @[
    await exportFlags(db, projectId),
    await exportItems(db, projectId),
    await exportDrops(db, projectId),
    await exportParameters(db, projectId),
    await exportStages(db, projectId),
    await exportGimmicks(db, projectId),
    await exportAudioAssets(db, projectId),
    await exportAudioPlacements(db, projectId),
    await exportDialogues(db, projectId),
    await exportDialogueChoices(db, projectId),
    await exportMapEntities(db, projectId),
    await exportConceptArt(db, projectId),
  ]

proc importFlags*(db: DbConnection, projectId: int, content: string): Future[ImportResult] {.async.} =
  let (headers, rows) = parseCsvText(content)
  var inserted = 0
  var updated = 0
  for values in rows:
    let row = tableFromHeaders(headers, values)
    let key = rowGet(row, "flag_key")
    if key.len == 0:
      continue
    let existing = await db.select(GameFlag).where(it.projectId == projectId and it.flagKey == key).firstModel()
    if existing.isSome:
      discard await db.deleteById(GameFlag, existing.get().id)
      inc updated
    discard await db.insert(GameFlag(
      projectId: projectId,
      flagKey: key,
      name: rowGet(row, "name", key),
      description: rowGet(row, "description"),
      flagType: rowGet(row, "flag_type", "bool"),
      defaultValue: rowGet(row, "default_value"),
      notes: rowGet(row, "notes"),
    ))
    inc inserted
  result = ImportResult(entityType: "flags", inserted: inserted, updated: updated)

proc importItems*(db: DbConnection, projectId: int, content: string): Future[ImportResult] {.async.} =
  let (headers, rows) = parseCsvText(content)
  var inserted = 0
  var updated = 0
  for values in rows:
    let row = tableFromHeaders(headers, values)
    let key = rowGet(row, "item_key")
    if key.len == 0:
      continue
    let existing = await db.select(Item).where(it.projectId == projectId and it.itemKey == key).firstModel()
    if existing.isSome:
      discard await db.deleteById(Item, existing.get().id)
      inc updated
    discard await db.insert(Item(
      projectId: projectId,
      itemKey: key,
      name: rowGet(row, "name", key),
      description: rowGet(row, "description"),
      itemType: rowGet(row, "item_type", "consumable"),
      effectsJson: rowGet(row, "effects_json", "{}"),
      iconPath: rowGet(row, "icon_path"),
    ))
    inc inserted
  result = ImportResult(entityType: "items", inserted: inserted, updated: updated)

proc importByEntityType*(
  db: DbConnection,
  projectId: int,
  entityType, content: string
): Future[ImportResult] {.async.} =
  case entityType
  of "flags":
    result = await importFlags(db, projectId, content)
  of "items":
    result = await importItems(db, projectId, content)
  else:
    result = ImportResult(entityType: entityType, skipped: 1)

proc downloadResponse*(filename, content: string): crownPkg.Response =
  var headers = newHttpHeaders()
  headers["Content-Type"] = "text/csv; charset=utf-8"
  headers["Content-Disposition"] = "attachment; filename=\"" & filename & "\""
  bres.Response.new(Http200, content, headers)

proc bundleCsvAsText*(files: seq[CsvFile]): string =
  ## Simple bundle: each file separated by a marker line (for single-file transfer).
  var parts: seq[string] = @[]
  for f in files:
    parts.add "===FILE:" & f.filename & "==="
    parts.add f.content
  parts.join("\n")
