package input;

import flixel.input.IFlxInput;

/**
 * A short tap anywhere on the screen, exposed as an `IFlxInput`. It is bound to `ACCEPT`.
 * The action fires when the finger is released, so starting a swipe never triggers it.
 */
class TapInput implements IFlxInput
{
	public var justReleased(get, never):Bool;
	public var released(get, never):Bool;
	public var pressed(get, never):Bool;
	public var justPressed(get, never):Bool;

	public function new() {}

	inline function get_justPressed():Bool
		return Gesture.tapped;

	inline function get_pressed():Bool
		return Gesture.tapped;

	inline function get_released():Bool
		return !Gesture.tapped;

	inline function get_justReleased():Bool
		return false;
}
