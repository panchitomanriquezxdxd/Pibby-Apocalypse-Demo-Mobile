package input;

import Controls;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.ui.FlxButton;
import flixel.util.FlxColor;

/**
 * A touch zone that works like a keyboard key: it is bound to one `Controls` control
 * (`note_left`, `note_down`, ... `accept`), so everything that reads `controls.NOTE_LEFT_P` and similar works with it.
 *
 * Adapted from the `Hitbox` of TheLeerName/FNF-PsychEngine-android.
 */
class Hitbox extends FlxTypedButton<FlxSprite>
{
	/** The 4 full-height zones used while playing (left, down, up, right). */
	public static function createNoteGroup():FlxTypedSpriteGroup<Hitbox>
	{
		var group = new FlxTypedSpriteGroup<Hitbox>();
		var zones:Array<Dynamic> = [
			[0xffc24b99, 'note_left'],
			[0xff00ffff, 'note_down'],
			[0xff12fa05, 'note_up'],
			[0xfff9393f, 'note_right']
		];
		var width:Float = FlxG.width / zones.length;
		for (i in 0...zones.length)
			group.add(new Hitbox(width * i, 0, width, FlxG.height, zones[i][0], zones[i][1]));
		return group;
	}

	public var alphaPressed:Float = 0.4;
	public var alphaReleased:Float = 0.2;

	/** Name of the bound control (lowercase, e.g. `note_left`), `null` if none. */
	public var name:String;

	var bound:Array<BoundInput> = [];

	/** `status` of the button at the start of the previous update */
	var prevStatus:Int = -1;

	/**
	 * Leave `controlName` as `null` to not bind the hitbox to any control (if you want to read it yourself).
	 */
	public function new(x:Float, y:Float, width:Float, height:Float, color:FlxColor, ?controlName:String)
	{
		super(x, y);
		makeGraphic(Math.floor(width), Math.floor(height), color);
		scrollFactor.set();

		if (controlName == null)
			return;

		name = controlName;
		var control:Control = null;
		try
		{
			control = Control.createByName(controlName.toUpperCase());
		}
		catch (e:Dynamic)
		{
			trace('Hitbox: unknown control "$controlName"');
		}

		if (control != null)
			bound = PlayerSettings.player1.controls.bindInput(control, this);
	}

	override function destroy()
	{
		if (bound.length > 0 && PlayerSettings.player1 != null)
			PlayerSettings.player1.controls.unbindInput(bound);
		bound = [];
		super.destroy();
	}

	override function update(elapsed:Float)
	{
		// a hidden hitbox must never keep a control pressed
		if (!visible)
			input.release();

		// justReleased must only last one frame
		if (prevStatus == FlxButton.HIGHLIGHT && status == FlxButton.HIGHLIGHT && released && justReleased)
			input.release();

		alpha = pressed ? alphaPressed : alphaReleased;

		var statusBefore:Int = status;
		super.update(elapsed);
		prevStatus = statusBefore;
	}
}
