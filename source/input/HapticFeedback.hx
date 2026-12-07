package input;

/**
 * Short vibration on mobile (lime's `Haptic`, which on Android needs the VIBRATE permission declared in Project.xml).
 * Does nothing on other targets and never throws: a phone without a vibration motor must not break the game.
 */
class HapticFeedback
{
	/** @param duration in milliseconds */
	public static function vibrate(duration:Int = 30):Void
	{
		#if mobile
		try
			lime.ui.Haptic.vibrate(0, duration)
		catch (e:Dynamic) {}
		#end
	}
}
