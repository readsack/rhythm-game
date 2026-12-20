extends Label

#Change whatever u want here
var maxfont: int = 50
var minfont: int = 10
var clip := false
#I doubt you would want to touch anything below this

var maxwidth := size.x

var setting: LabelSettings


func _ready() -> void:
	setting = label_settings.duplicate()
	label_settings = setting
	
	clip_text = clip
	
	resized.connect(changesize)
	focus_entered.connect(changesize)
	focus_exited.connect(changesize)
	
	changesize()
	
func changesize() -> void:
	var font: Font = setting.font
	
	var fontsize := maxfont
	
	while fontsize > minfont:
		var fontwidth := font.get_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, -1, fontsize).x
		
		if fontwidth <= maxwidth:
			break
		
		fontsize -= 1
	
	setting.font_size = fontsize
