import std/asyncdispatch
import crown/core
import nimtra
import ../../../../lib/[db, req, csv_io, models]

proc page*(req: Request): Future[Response] {.async.} =
  await ensureDatabaseReady()
  let projectId = currentProjectId(req)
  let entity = req.param("entity", string)

  let file = await withDb proc(db: DbConnection): Future[CsvFile] {.async.} =
    case entity
    of "flags":
      await exportFlags(db, projectId)
    of "items":
      await exportItems(db, projectId)
    of "drops":
      await exportDrops(db, projectId)
    of "parameters":
      await exportParameters(db, projectId)
    of "stages":
      await exportStages(db, projectId)
    of "gimmicks":
      await exportGimmicks(db, projectId)
    of "audio-assets":
      await exportAudioAssets(db, projectId)
    of "audio-placements":
      await exportAudioPlacements(db, projectId)
    of "dialogues":
      await exportDialogues(db, projectId)
    of "dialogue-choices":
      await exportDialogueChoices(db, projectId)
    of "map-entities":
      await exportMapEntities(db, projectId)
    of "concept-art":
      await exportConceptArt(db, projectId)
    of "all":
      let files = await exportAll(db, projectId)
      CsvFile(filename: "PlannerStudio_All.csv", content: bundleCsvAsText(files))
    else:
      CsvFile(filename: "unknown.csv", content: "error,unknown_entity")

  return downloadResponse(file.filename, file.content)
