class_name DomainData
extends Resource
## Definición de un dominio: identidad, maldición y modificadores.

@export var id: Domains.Id = Domains.Id.NONE
@export var display_name: String = ""
@export var color_name: String = ""
@export var theme_color: Color = Color.WHITE
@export var curse_name: String = ""
@export var curse_theme: String = ""
@export var gameplay_mode: Domains.GameplayMode = Domains.GameplayMode.STEALTH_MELEE
@export var curse: CurseModifiers
@export_multiline var description: String = ""
