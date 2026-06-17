import std/strutils
import crown/core

proc currentProjectId*(req: Request): int =
  let fromQuery = queryParam(req, "project_id")
  if fromQuery.len > 0:
    try:
      let parsed = parseInt(fromQuery)
      return if parsed > 0: parsed else: 1
    except ValueError:
      return 1
  1

proc projectQuery*(projectId: int): string =
  if projectId <= 1:
    ""
  else:
    "?project_id=" & $projectId

proc postParam*(req: Request, key: string, default = ""): string =
  req.postParams.getOrDefault(key, default)

proc postParamInt*(req: Request, key: string, default = 0): int =
  let raw = req.postParams.getOrDefault(key, "")
  if raw.len == 0:
    return default
  try:
    parseInt(raw)
  except ValueError:
    default

proc pathWithProject*(path: string, projectId: int): string =
  path & projectQuery(projectId)
