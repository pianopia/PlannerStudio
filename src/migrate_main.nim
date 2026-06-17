import std/asyncdispatch
import lib/db

proc main() {.async.} =
  initDatabasePool()
  await ensureDatabaseReady()
  echo "Migrations applied successfully."

when isMainModule:
  waitFor main()
