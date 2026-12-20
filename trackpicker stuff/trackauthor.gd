extends Label

#Change whatever u want here
var maxfont: int = 50/2.8
var minfont: int = 10/2.8
var clip := false
#I doubt you would want to touch anything below this

var maxwidth := size.x

var setting: LabelSettings


func _ready() -> void:
	if label_settings:
		setting = label_settings.duplicate()
	else:
		setting = LabelSettings.new()

	label_settings = setting
	clip_text = clip

	resized.connect(changesize)

	changesize()


func changesize() -> void:
	if setting == null or size.x <= 0:
		return

	maxwidth = size.x

	var font: Font = setting.font

	if font == null:
		font = get_theme_font("font")

	var fontsize := maxfont

	while fontsize > minfont:
		var fontwidth := font.get_string_size(
			text, HORIZONTAL_ALIGNMENT_CENTER, -1, fontsize
		).x

		if fontwidth <= maxwidth:
			break

		fontsize -= 1

	setting.font_size = fontsize
