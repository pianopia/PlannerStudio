import std/asyncdispatch
import crown/core
import nimtra
import tiara/components
import ../../lib/[db, req, ui, models]

proc post*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let back = pathWithProject("/dialogues", projectId)
  let action = postParam(req, "form_type")

  if postParam(req, "_method") == "delete":
    let id = postParamInt(req, "id")
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      if action == "choice":
        discard await db.deleteById(DialogueChoice, id)
      else:
        discard await db.deleteById(Dialogue, id)
    return redirect(back)

  if action == "choice":
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.insert(DialogueChoice(
        projectId: projectId,
        dialogueKey: postParam(req, "dialogue_key"),
        choiceText: postParam(req, "choice_text"),
        nextDialogueKey: postParam(req, "next_dialogue_key"),
        flagChangesJson: postParam(req, "flag_changes_json", "{}"),
        sortOrder: postParamInt(req, "sort_order"),
      ))
  else:
    await withDbVoid proc(db: DbConnection): Future[void] {.async.} =
      discard await db.insert(Dialogue(
        projectId: projectId,
        npcId: postParam(req, "npc_id"),
        dialogueKey: postParam(req, "dialogue_key"),
        speaker: postParam(req, "speaker"),
        bodyText: postParam(req, "body_text"),
        sortOrder: postParamInt(req, "sort_order"),
        conditionJson: postParam(req, "condition_json", "{}"),
      ))
  return redirect(back)

proc page*(req: Request): Future[string] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let dialogues = await withDb proc(db: DbConnection): Future[seq[Dialogue]] {.async.} =
    await db.select(Dialogue).where(it.projectId == projectId).orderBy("sort_order").allModels()
  let choices = await withDb proc(db: DbConnection): Future[seq[DialogueChoice]] {.async.} =
    await db.select(DialogueChoice).where(it.projectId == projectId).orderBy("sort_order").allModels()

  var dialogueRows: seq[Html] = @[]
  for d in dialogues:
    dialogueRows.add buildRow(@[
      cellText(d.npcId),
      cellText(d.dialogueKey),
      cellText(d.speaker),
      cellText(d.bodyText),
      cellNode(deleteForm(pathWithProject("/dialogues", projectId), d.id)),
    ])

  var choiceRows: seq[Html] = @[]
  for c in choices:
    choiceRows.add buildRow(@[
      cellText(c.dialogueKey),
      cellText(c.choiceText),
      cellText(c.nextDialogueKey),
      cellText(c.flagChangesJson),
      cellNode(deleteForm(pathWithProject("/dialogues", projectId), c.id, extraHidden = @[("form_type", "choice")])),
    ])

  let dialogueTable = dataTableFromRows(@[
    TableColumn(id: "npc", label: "NPC ID"),
    TableColumn(id: "key", label: "会話キー"),
    TableColumn(id: "speaker", label: "話者"),
    TableColumn(id: "text", label: "本文"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], dialogueRows)

  let choiceTable = dataTableFromRows(@[
    TableColumn(id: "dialogue", label: "会話キー"),
    TableColumn(id: "text", label: "選択肢"),
    TableColumn(id: "next", label: "遷移先"),
    TableColumn(id: "flags", label: "フラグ変更"),
    TableColumn(id: "actions", label: "操作", align: "right"),
  ], choiceRows)

  let dialogueForm = cardForm(
    "会話追加",
    pathWithProject("/dialogues", projectId),
    @[
      Tiara.hidden("form_type", "dialogue"),
      fieldInput("npc_id", "NPC ID", placeholder = "npc_elder"),
      fieldInput("dialogue_key", "会話キー", placeholder = "elder_intro_01"),
      fieldInput("speaker", "話者名"),
      fieldTextarea("body_text", "会話テキスト", rows = 5),
      fieldInput("sort_order", "表示順", value = "0"),
      fieldTextarea("condition_json", "前提条件 JSON", value = "{}", rows = 3),
    ],
    submitLabel = "会話を追加"
  )

  let choiceForm = cardForm(
    "選択肢追加",
    pathWithProject("/dialogues", projectId),
    @[
      Tiara.hidden("form_type", "choice"),
      fieldInput("dialogue_key", "会話キー"),
      fieldInput("choice_text", "選択肢テキスト"),
      fieldInput("next_dialogue_key", "遷移先会話キー"),
      fieldTextarea("flag_changes_json", "フラグ変更 JSON", value = "{}", rows = 3),
      fieldInput("sort_order", "表示順", value = "0"),
    ],
    submitLabel = "選択肢を追加"
  )

  let main = joinHtml(@[
    el("h2", textNode("NPC 会話"), @[("class", "section-title")]),
    el("div", dialogueForm, @[("class", "page-section")]),
    el("div", dialogueTable, @[("class", "page-section")]),
    el("h2", textNode("選択肢"), @[("class", "section-title")]),
    el("div", choiceForm, @[("class", "page-section")]),
    el("div", choiceTable, @[("class", "page-section")]),
  ])

  return renderAdminPage("会話 / 選択肢", "/dialogues", projectId, main)
