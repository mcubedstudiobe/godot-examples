class_name InputFrame
extends RefCounted
## One physics tick of input: the keyboard, the scripted run or the capture driver's levers all
## write one of these, and the hopper reads it.

var move := 0.0 ## -1 left, 0 none, 1 right
var jump_pressed := false ## the jump button went down this tick
var jump_held := false ## the jump button is down
var jump_released := false ## the jump button went up this tick
