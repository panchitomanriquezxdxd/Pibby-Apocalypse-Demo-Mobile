package input;

#if mobile
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.group.FlxSpriteGroup;
import flixel.input.keyboard.FlxKey;
import flixel.input.touch.FlxTouch;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import flixel.util.FlxSpriteUtil;
import openfl.events.KeyboardEvent;

using StringTools;

/**
 * On-screen keys for the editors (mobile only).
 *
 * The editors read the keyboard directly (`FlxG.keys.justPressed.W`...), so instead of rewriting every check
 * these buttons send real `KeyboardEvent`s to the stage, the same ones a keyboard would send.
 * That way every editor works with one line: `addVirtualKeys(["W", "S"], ["ENTER"])` (see `MusicBeatState`).
 *
 * Key spec strings:
 * - `"W"`            a key, held while the finger is on the button
 * - `"ESC:ESCAPE"`   `label:KEY` when the label is not the key name
 * - `"*SHIFT"`       a latched key (modifier): tap once to hold it, tap again to release it
 *
 * Idea taken from the touch pads of the Psych Engine mobile ports, which add a button to every key an editor uses.
 */
class VirtualKeys extends FlxSpriteGroup
{
	/** The camera the keys are drawn on, a transparent one on top of everything the editor added before. */
	public var touchCamera:FlxCamera;

	var keys:Array<VirtualKey> = [];
	var toggle:VirtualKey;
	var shown:Bool = true;
	var backPending:Bool = false;

	public static function create(left:Array<String>, right:Array<String>):VirtualKeys
	{
		var group = new VirtualKeys();
		group.build(left, right);
		return group;
	}

	function new()
	{
		super();
		scrollFactor.set();
	}

	function build(left:Array<String>, right:Array<String>):Void
	{
		touchCamera = new FlxCamera(0, 0, FlxG.width, FlxG.height);
		touchCamera.bgColor = FlxColor.TRANSPARENT;
		FlxG.cameras.add(touchCamera, false);

		var size:Int = Std.int(FlxG.height * 0.105);
		var gap:Int = Std.int(size * 0.1);

		layout(left, size, gap, false);
		layout(right, size, gap, true);

		// hides / shows all the others, in the bottom middle
		toggle = new VirtualKey("HIDE", null, false, Std.int(size * 1.1), Std.int(size * 0.5));
		toggle.setPosition(FlxG.width / 2 - toggle.width / 2, FlxG.height - toggle.height - gap);
		toggle.onTap = function()
		{
			shown = !shown;
			toggle.setLabel(shown ? "HIDE" : "KEYS");
			for (k in keys)
			{
				k.visible = shown;
				if (!shown)
					k.releaseNow();
			}
		};
		add(toggle);

		for (member in members)
			member.cameras = [touchCamera];
	}

	function layout(specs:Array<String>, size:Int, gap:Int, alignRight:Bool):Void
	{
		if (specs == null || specs.length == 0)
			return;

		// 3 columns, 4 when the cluster has more than 9 keys, so it never gets too tall
		var columns:Int = specs.length > 9 ? 4 : 3;
		var rows:Int = Math.ceil(specs.length / columns);
		var usedColumns:Int = Std.int(Math.min(specs.length, columns));
		var blockWidth:Int = usedColumns * size + (usedColumns - 1) * gap;
		var startX:Float = alignRight ? FlxG.width - blockWidth - gap : gap;
		var startY:Float = FlxG.height - rows * size - (rows - 1) * gap - gap;

		for (i in 0...specs.length)
		{
			var spec:String = specs[i];
			var latched:Bool = spec.startsWith("*");
			if (latched)
				spec = spec.substr(1);

			var label:String = spec;
			var keyName:String = spec;
			var colon:Int = spec.indexOf(":");
			if (colon > 0)
			{
				label = spec.substr(0, colon);
				keyName = spec.substr(colon + 1);
			}

			var key:FlxKey = FlxKey.fromString(keyName);
			if (key == FlxKey.NONE)
			{
				trace('VirtualKeys: unknown key "$keyName"');
				continue;
			}

			var button = new VirtualKey(label, key, latched, size, size);
			// the last row is filled from the left, as a normal grid
			button.setPosition(startX + (i % columns) * (size + gap), startY + Std.int(i / columns) * (size + gap));
			keys.push(button);
			add(button);
		}
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);

		// an editor can add a camera after this one: the keys must always be drawn on top of everything
		var cameraList = FlxG.cameras.list;
		if (touchCamera != null && cameraList.length > 0 && cameraList[cameraList.length - 1] != touchCamera && cameraList.contains(touchCamera))
		{
			FlxG.cameras.remove(touchCamera, false);
			FlxG.cameras.add(touchCamera, false);
		}

		var touches:Array<FlxTouch> = FlxG.touches.list;
		toggle.handle(touches);
		for (k in keys)
			k.handle(touches);

		#if android
		// the Android back button is ESCAPE for the editors (sent over two frames, or the editor would miss the press)
		if (backPending)
		{
			send(FlxKey.ESCAPE, false);
			backPending = false;
		}
		else if (FlxG.android.justReleased.BACK)
		{
			send(FlxKey.ESCAPE, true);
			backPending = true;
		}
		#end
	}

	override function destroy():Void
	{
		// a key can not stay "pressed" in the next screen
		for (k in keys)
			k.releaseNow();

		if (touchCamera != null && FlxG.cameras.list.contains(touchCamera))
			FlxG.cameras.remove(touchCamera, true);
		touchCamera = null;

		super.destroy();
	}

	/** Sends a key press / release to the whole game, like a real keyboard would. */
	public static function send(key:FlxKey, down:Bool):Void
	{
		var code:Int = key;
		var event = new KeyboardEvent(down ? KeyboardEvent.KEY_DOWN : KeyboardEvent.KEY_UP, true, false, 0, code, 0, false, false, false);
		FlxG.stage.dispatchEvent(event);
	}
}

/** One button of `VirtualKeys`. A `null` key makes it a plain button that only calls `onTap`. */
class VirtualKey extends FlxSpriteGroup
{
	public var key:Null<FlxKey>;
	public var latched:Bool;
	public var held(default, null):Bool = false;
	public var onTap:Void->Void;

	var bg:FlxSprite;
	var label:FlxText;
	var fingerId:Int = -1;

	public function new(text:String, key:Null<FlxKey>, latched:Bool, width:Int, height:Int)
	{
		super();
		this.key = key;
		this.latched = latched;
		scrollFactor.set();

		bg = new FlxSprite().makeGraphic(width, height, FlxColor.TRANSPARENT, true);
		FlxSpriteUtil.drawRoundRect(bg, 1, 1, width - 2, height - 2, 18, 18, 0xFF1B1B2A, {thickness: 3, color: 0xFFFFFFFF});
		bg.scrollFactor.set();
		add(bg);

		label = new FlxText(0, 0, width, text, Std.int(Math.max(14, height * 0.3)));
		label.setFormat(Paths.font("vcr.ttf"), Std.int(Math.max(14, height * 0.3)), FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		label.scrollFactor.set();
		add(label);

		refresh();
	}

	public function setLabel(text:String):Void
	{
		label.text = text;
		refresh();
	}

	/** Keeps the label centered and the look in sync with the pressed state. */
	function refresh():Void
	{
		// (label.height is only updated when the text is drawn, so the font size is used to center it)
		label.x = bg.x;
		label.y = bg.y + (bg.height - label.size) / 2 - 2;
		bg.alpha = held ? 0.85 : 0.4;
		label.alpha = held ? 1 : 0.8;
	}

	override function set_x(value:Float):Float
	{
		var result = super.set_x(value);
		if (label != null)
			refresh();
		return result;
	}

	override function set_y(value:Float):Float
	{
		var result = super.set_y(value);
		if (label != null)
			refresh();
		return result;
	}

	public function handle(touches:Array<FlxTouch>):Void
	{
		if (!visible)
			return;

		if (fingerId == -1)
		{
			for (touch in touches)
			{
				if (touch.justPressed && hit(touch))
				{
					fingerId = touch.touchPointID;
					press();
					return;
				}
			}
			return;
		}

		// a latched key only reacts to the tap; the others stay down while the finger that pressed them is down
		var stillDown:Bool = false;
		for (touch in touches)
			if (touch.touchPointID == fingerId && touch.pressed && !touch.justReleased)
				stillDown = true;

		if (!stillDown)
		{
			fingerId = -1;
			if (!latched)
				releaseNow();
		}
	}

	function hit(touch:FlxTouch):Bool
	{
		var point = touch.getScreenPosition((cameras != null && cameras.length > 0) ? cameras[0] : null);
		var inside:Bool = point.x >= bg.x && point.x <= bg.x + bg.width && point.y >= bg.y && point.y <= bg.y + bg.height;
		point.put();
		return inside;
	}

	function press():Void
	{
		if (onTap != null)
		{
			onTap();
			return;
		}

		if (latched)
		{
			if (held)
				releaseNow();
			else
			{
				held = true;
				VirtualKeys.send(key, true);
			}
		}
		else
		{
			held = true;
			VirtualKeys.send(key, true);
		}
		refresh();
	}

	/** Lets go of the key (if it is down) right now. */
	public function releaseNow():Void
	{
		if (held && key != null)
			VirtualKeys.send(key, false);
		held = false;
		fingerId = -1;
		refresh();
	}
}
#end
