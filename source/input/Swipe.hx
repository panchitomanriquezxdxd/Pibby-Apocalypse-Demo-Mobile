package input;

import flixel.input.IFlxInput;

/**
 * One swipe direction exposed as an `IFlxInput`, so it can be bound to a `Controls` action
 * (swipe left -> `ui_left` and so on). Each swipe event is a pulse that lasts one frame.
 */
class Swipe implements IFlxInput
{
	public var justReleased(get, never):Bool;
	public var released(get, never):Bool;
	public var pressed(get, never):Bool;
	public var justPressed(get, never):Bool;

	/** `"left"`, `"down"`, `"up"` or `"right"` */
	public var direction:String;

	public function new(direction:String)
	{
		this.direction = direction;
	}

	inline function get_justPressed():Bool
		return Gesture.swipeDir == direction;

	inline function get_pressed():Bool
		return Gesture.swipeDir == direction;

	inline function get_released():Bool
		return Gesture.swipeDir != direction;

	inline function get_justReleased():Bool
		return Gesture.prevSwipeDir == direction && Gesture.swipeDir != direction;
}
