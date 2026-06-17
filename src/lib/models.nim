import nimtra/model

type
  Project* {.table: "projects".} = ref object
    id* {.primary, autoincrement.}: int
    name* {.maxLength: 200.}: string
    description*: string
    createdAt* {.default: "CURRENT_TIMESTAMP".}: string
    updatedAt* {.default: "CURRENT_TIMESTAMP".}: string

  GameFlag* {.table: "game_flags".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    flagKey* {.maxLength: 100.}: string
    name* {.maxLength: 200.}: string
    description*: string
    flagType* {.maxLength: 50, default: "bool".}: string
    defaultValue* {.maxLength: 500.}: string
    notes*: string

  Item* {.table: "items".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    itemKey* {.maxLength: 100.}: string
    name* {.maxLength: 200.}: string
    description*: string
    itemType* {.maxLength: 50, default: "consumable".}: string
    effectsJson* {.default: "{}".}: string
    iconPath* {.maxLength: 500.}: string

  ItemDrop* {.table: "item_drops".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    sourceKey* {.maxLength: 100.}: string
    sourceType* {.maxLength: 50, default: "enemy".}: string
    itemKey* {.maxLength: 100.}: string
    dropRate* {.default: "1.0".}: string
    minQty* {.default: "1".}: string
    maxQty* {.default: "1".}: string
    conditionsJson* {.default: "{}".}: string

  GameParameter* {.table: "game_parameters".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    paramKey* {.maxLength: 100.}: string
    name* {.maxLength: 200.}: string
    paramType* {.maxLength: 50, default: "int".}: string
    defaultValue* {.maxLength: 500.}: string
    minValue* {.maxLength: 100.}: string
    maxValue* {.maxLength: 100.}: string
    category* {.maxLength: 100.}: string
    sortOrder* {.default: "0".}: int

  Stage* {.table: "stages".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    stageKey* {.maxLength: 100.}: string
    name* {.maxLength: 200.}: string
    description*: string
    unlockConditionJson* {.default: "{}".}: string
    sortOrder* {.default: "0".}: int
    difficulty* {.default: "1".}: int
    recommendedLevel* {.default: "1".}: int
    mapId* {.maxLength: 100.}: string

  Gimmick* {.table: "gimmicks".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    stageKey* {.maxLength: 100.}: string
    gimmickKey* {.maxLength: 100.}: string
    name* {.maxLength: 200.}: string
    gimmickType* {.maxLength: 50, default: "switch".}: string
    configJson* {.default: "{}".}: string
    triggerJson* {.default: "{}".}: string

  AudioAsset* {.table: "audio_assets".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    audioKey* {.maxLength: 100.}: string
    name* {.maxLength: 200.}: string
    filePath* {.maxLength: 500.}: string
    audioType* {.maxLength: 50, default: "se".}: string
    volumeDefault* {.default: "1.0".}: string
    loopEnabled* {.default: "0".}: int

  AudioPlacement* {.table: "audio_placements".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    stageKey* {.maxLength: 100.}: string
    audioKey* {.maxLength: 100.}: string
    posX* {.default: "0".}: string
    posY* {.default: "0".}: string
    posZ* {.default: "0".}: string
    triggerJson* {.default: "{}".}: string

  Dialogue* {.table: "dialogues".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    npcId* {.maxLength: 100.}: string
    dialogueKey* {.maxLength: 100.}: string
    speaker* {.maxLength: 200.}: string
    bodyText*: string
    sortOrder* {.default: "0".}: int
    conditionJson* {.default: "{}".}: string

  DialogueChoice* {.table: "dialogue_choices".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    dialogueKey* {.maxLength: 100.}: string
    choiceText* {.maxLength: 500.}: string
    nextDialogueKey* {.maxLength: 100.}: string
    flagChangesJson* {.default: "{}".}: string
    sortOrder* {.default: "0".}: int

  MapEntity* {.table: "map_entities".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    stageKey* {.maxLength: 100.}: string
    entityType* {.maxLength: 50.}: string
    entityKey* {.maxLength: 100.}: string
    posX* {.default: "0".}: string
    posY* {.default: "0".}: string
    posZ* {.default: "0".}: string
    rotation* {.default: "0".}: string
    metadataJson* {.default: "{}".}: string

  ConceptArt* {.table: "concept_art".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    title* {.maxLength: 200.}: string
    filePath* {.maxLength: 500.}: string
    thumbnailPath* {.maxLength: 500.}: string
    description*: string
    tags* {.maxLength: 500.}: string
    stageKey* {.maxLength: 100.}: string

  ExportConfig* {.table: "export_configs".} = ref object
    id* {.primary, autoincrement.}: int
    projectId* {.index.}: int
    entityType* {.maxLength: 50.}: string
    csvFilename* {.maxLength: 200.}: string
    columnMappingJson*: string
    enabled* {.default: "1".}: int
