package input;

import flixel.FlxG;

/**
 * Detects taps and swipes from the first active touch (the mouse is used as a fallback), once per frame.
 * `Swipe` and `TapInput` only read the results of this class.
 *
 * It is disabled while a song is being played (without a pause menu open), so the fingers
 * resting on the note hitboxes are never interpreted as menu navigation.
 */
class Gesture
{
	/** Max distance (in game pixels) a finger can travel for the press to still count as a tap. */
	public static var tapDeadZone:Float = 24;

	/** Distance (in game pixels) the finger must travel to fire a swipe. A touch fires at most ONE swipe, however far it drags
	 * (same as FunkinCrew's SwipeUtil): secret sequences like the Freeplay one count swipes, so a long drag must not count as many. */
	public static var swipeStep:Float = 60;

	/** `"left"`, `"down"`, `"up"`, `"right"` when a swipe event was fired this frame, otherwise `""`. */
	public static var swipeDir(default, null):String = "";

	/** Direction of the swipe event of the previous frame (used for "just released"). */
	public static var prevSwipeDir(default, null):String = "";

	/** `true` only during the frame in which a short press was released. */
	public static var tapped(default, null):Bool = false;

	static var inited:Bool = false;
	static var tracking:Bool = false;
	static var moved:Bool = false;
	static var swiped:Bool = false;
	static var startX:Float = 0;
	static var startY:Float = 0;

	/** Safe to call more than once. */
	public static function init():Void
	{
		if (inited)
			return;
		inited = true;
		// preUpdate runs after flixel has updated the touch / mouse managers, but before the state update
		FlxG.signals.preUpdate.add(update);
	}

	static function isEnabled():Bool
	{
		var state = FlxG.state;
		if (state == null)
			return false;

		if (Std.isOfType(state, PlayState) && state.subState == null)
		{
			var play:PlayState = cast state;
			// in the middle of a song the screen belongs to the hitboxes
			if (play.startedCountdown && !play.inCutscene)
				return false;
		}
		return true;
	}

	static function update():Void
	{
		prevSwipeDir = swipeDir;
		swipeDir = "";
		tapped = false;

		if (!isEnabled())
		{
			tracking = false;
			return;
		}

		var down:Bool = false;
		var justDown:Bool = false;
		var justUp:Bool = false;
		var x:Float = 0;
		var y:Float = 0;
		var found:Bool = false;

		#if FLX_TOUCH
		for (touch in FlxG.touches.list)
		{
			if (touch.pressed || touch.justPressed || touch.justReleased)
			{
				down = touch.pressed;
				justDown = touch.justPressed;
				justUp = touch.justReleased;
				x = touch.screenX;
				y = touch.screenY;
				found = true;
				break;
			}
		}
		#end

		#if FLX_MOUSE
		if (!found)
		{
			down = FlxG.mouse.pressed;
			justDown = FlxG.mouse.justPressed;
			justUp = FlxG.mouse.justReleased;
			x = FlxG.mouse.screenX;
			y = FlxG.mouse.screenY;
			found = down || justDown || justUp;
		}
		#end

		if (!found)
		{
			tracking = false;
			return;
		}

		if (justDown)
		{
			tracking = true;
			moved = false;
			swiped = false;
			startX = x;
			startY = y;
		}

		if (tracking && (down || justUp))
		{
			var dx:Float = x - startX;
			var dy:Float = y - startY;

			if (!swiped && (Math.abs(dx) >= swipeStep || Math.abs(dy) >= swipeStep))
			{
				// the axis with more travel wins
				if (Math.abs(dx) > Math.abs(dy))
					swipeDir = dx > 0 ? "right" : "left";
				else
					swipeDir = dy > 0 ? "down" : "up";

				moved = true;
				swiped = true; // nothing else fires until the finger is lifted
			}
			else if (Math.abs(dx) > tapDeadZone || Math.abs(dy) > tapDeadZone)
				moved = true;
		}

		if (justUp)
		{
			if (tracking && !moved)
				tapped = true;
			tracking = false;
		}
	}
}
