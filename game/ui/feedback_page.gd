extends "res://game/ui/menu_dialog.gd"
## FEEDBACK & LOGS, opened from the title screen: where the two logs are, a button to open each folder and the
## warning to read them before sending. The game sends nothing anywhere; the tester chooses what to hand over.

const WIDTH := 760.0
const ENGINE_LOG_DIR := "user://logs"
const OPEN_FAILED := "That folder could not be opened. Type the path above into the file manager's address bar."

var play_logs_button: Button
var engine_log_button: Button
var back_button: Button
var status: Label
## Tests replace this: the real call opens a file manager window.
var open_folder := func(path: String) -> Error: return OS.shell_open(path)

func _init() -> void:
	super("help us test", "Feedback & Logs", WIDTH)
	add_line("Something unfair, unreadable or broken? Tell the person who gave you this build what happened, where and roughly when.")
	_add_folder("PLAY LOGS  ·  one file per arena run", PlaytestLogger.log_dir)
	_add_folder("ENGINE LOG  ·  errors and crashes", ENGINE_LOG_DIR)
	add_line("Before you send anything, open the files and check them. Paths inside them can contain your Windows account name.", BODY_SIZE, AshUiTheme.EMBER)
	add_line("The game uploads nothing.", 15, AshUiTheme.MUTED)
	status = add_line("", 15, AshUiTheme.CRIMSON)
	status.hide()
	play_logs_button = add_choice("OPEN PLAY LOGS", &"scroll", _open.bind(PlaytestLogger.log_dir))
	engine_log_button = add_choice("OPEN ENGINE LOG", &"book", _open.bind(ENGINE_LOG_DIR))
	back_button = add_choice("BACK", &"back", func() -> void: cancelled.emit())

func _add_folder(heading: String, folder: String) -> void:
	add_line(heading, 14, AshUiTheme.MUTED)
	add_line(display_path(ProjectSettings.globalize_path(folder), OS.get_environment("APPDATA"), OS.get_environment("HOME"), folder), 15)

## The folder as it can be shown on screen (and in a screenshot): the account name stays behind %APPDATA% or ~.
## Anything that sits under neither keeps its user:// form.
static func display_path(absolute: String, appdata: String, home: String, fallback: String) -> String:
	var path := absolute.replace("\\", "/")
	var roaming := appdata.replace("\\", "/").trim_suffix("/")
	if not roaming.is_empty() and path.begins_with(roaming + "/"):
		return ("%APPDATA%" + path.substr(roaming.length())).replace("/", "\\")
	var base := home.replace("\\", "/").trim_suffix("/")
	if not base.is_empty() and path.begins_with(base + "/"):
		return "~" + path.substr(base.length())
	return fallback

func open() -> void:
	status.hide()
	super()

func _open(folder: String) -> void:
	# A tester may look before the first fight has made the folder.
	DirAccess.make_dir_recursive_absolute(folder)
	var error: Error = open_folder.call(ProjectSettings.globalize_path(folder))
	status.text = OPEN_FAILED
	status.visible = error != OK
