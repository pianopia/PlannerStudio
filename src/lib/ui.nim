import std/[strutils, sequtils]
import tiara/components
import tiara/themes/admin
import ./req

const NavLinks* = @[
  ("ダッシュボード", "/"),
  ("フラグ", "/flags"),
  ("アイテム", "/items"),
  ("ドロップ", "/drops"),
  ("パラメータ", "/parameters"),
  ("ステージ", "/stages"),
  ("ギミック", "/gimmicks"),
  ("音源", "/audio"),
  ("会話", "/dialogues"),
  ("マップ配置", "/maps"),
  ("コンセプトアート", "/concept-art"),
  ("CSV 入出力", "/export"),
]

proc navLinksFor*(projectId: int): seq[(string, string)] =
  result = @[]
  for (label, href) in NavLinks:
    result.add (label, href & projectQuery(projectId))

proc renderAdminPage*(
  title: string,
  activeHref: string,
  projectId: int,
  main: Html,
  subtitle = "RPG Planning Studio"
): string =
  let shell = $Tiara.adminLayout(
    brand = "PlannerStudio",
    subtitle = subtitle,
    links = navLinksFor(projectId),
    activeHref = activeHref & projectQuery(projectId),
    main = joinHtml(@[
      Tiara.pageHeading(title),
      main,
    ])
  )
  "<div class=\"plannerstudio-root\">" & shell & "</div>"

proc alertSuccess*(message: string): Html =
  Tiara.alertBanner(message, tone = "success")

proc alertError*(message: string): Html =
  Tiara.alertBanner(message, tone = "danger")

proc deleteForm*(action: string, id: int, label = "削除", extraHidden: seq[(string, string)] = @[]): Html =
  var fields: seq[Html] = @[
    Tiara.hidden("id", $id),
    Tiara.hidden("_method", "delete"),
  ]
  for (k, v) in extraHidden:
    fields.add Tiara.hidden(k, v)
  fields.add Tiara.button(label, buttonType = "submit", color = "danger", size = "small")
  Tiara.form(action, joinHtml(fields), inline = true)

proc fieldInput*(name, label, value = "", inputType = "text", placeholder = ""): Html =
  joinHtml(@[
    el("label", textNode(label), @[("class", "field-label"), ("for", name)]),
    Tiara.input(name, value = value, inputType = inputType, placeholder = placeholder),
  ])

proc fieldTextarea*(name, label, value = "", rows = 3): Html =
  joinHtml(@[
    el("label", textNode(label), @[("class", "field-label"), ("for", name)]),
    Tiara.textarea(name, value = value, rows = rows),
  ])

proc fieldSelect*(name, label: string, options: seq[(string, string)], selected = ""): Html =
  var opts: seq[Html] = @[]
  for (val, text) in options:
    let isSelected = val == selected
    opts.add el(
      "option",
      textNode(text),
      @[
        ("value", val),
      ] & (if isSelected: @[("selected", "selected")] else: @[])
    )
  joinHtml(@[
    el("label", textNode(label), @[("class", "field-label"), ("for", name)]),
    el("select", joinHtml(opts), @[("name", name), ("id", name), ("class", "input")]),
  ])

proc dataTableFromRows*(
  columns: seq[TableColumn],
  rows: seq[Html]
): Html =
  Tiara.dataTable(columns, rows)

proc buildRow*(cells: openArray[Html]): Html =
  tableRow(cells)

proc cellText*(value: string): Html =
  tableCell(value)

proc cellNode*(node: Html): Html =
  tableCellNode(node)

proc cardForm*(title, action: string, fields: openArray[Html], submitLabel = "保存"): Html =
  Tiara.card(
    title,
    Tiara.form(
      action,
      joinHtml(@[
        joinHtml(fields),
        Tiara.formActions(@[
          Tiara.button(submitLabel, buttonType = "submit", color = "primary"),
        ]),
      ])
    )
  )
