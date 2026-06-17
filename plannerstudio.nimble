version       = "0.1.0"
author        = "Valit"
description   = "RPG planning and data design tool powered by Crown + Tiara + Nimtra"
license       = "MIT"
srcDir        = "src"
bin           = @["migrate"]

requires "nim >= 2.2.10"
requires "https://github.com/itsumura-h/nim-basolato#v0.15.0"
requires "https://github.com/nimmer-jp/crown >= 0.6.0"
requires "https://github.com/nimmer-jp/tiara >= 0.2.0"
requires "https://github.com/nimmer-jp/nimtra >= 0.2.0"

task migrate, "Run database migrations":
  exec "nim c -r -d:httpbeast -d:ssl --path:. src/migrate_main.nim"

task dev, "Start Crown dev server":
  exec "crown dev"

task build, "Build production binary":
  exec "crown build"
