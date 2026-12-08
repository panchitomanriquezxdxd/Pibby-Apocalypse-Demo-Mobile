package;

import flixel.FlxG;
import flixel.text.FlxText;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import openfl.events.Event;
import openfl.events.IOErrorEvent;
import openfl.net.FileReference;
#if sys
import sys.FileSystem;
import sys.io.File;
#end

/**
 * `FileReference.save` for the editors. On desktop it is exactly that (the "save as" dialog).
 * Mobile has no such dialog, so there the file is written to the `saves` folder of the game
 * (Android/media/<package>/saves) and the editor gets the same COMPLETE / IO_ERROR event it would have got from the dialog.
 */
class SaveFile
{
	public static function save(file:FileReference, data:String, fileName:String):Void
	{
		#if mobile
		var path:String = 'saves/' + fileName;
		try
		{
			if (!FileSystem.exists('saves'))
				FileSystem.createDirectory('saves');
			File.saveContent(path, data);
			message('Saved to ' + path);
			file.dispatchEvent(new Event(Event.COMPLETE));
		}
		catch (e:Dynamic)
		{
			trace('Could not save ' + path + ': ' + e);
			message('Could not save ' + fileName);
			file.dispatchEvent(new IOErrorEvent(IOErrorEvent.IO_ERROR));
		}
		#else
		file.save(data, fileName);
		#end
	}

	#if mobile
	/** A short message at the top of the screen, over every camera of the editor. */
	static function message(text:String):Void
	{
		if (FlxG.state == null)
			return;

		var label = new FlxText(0, 8, FlxG.width, text, 24);
		label.setFormat(Paths.font("vcr.ttf"), 24, FlxColor.WHITE, CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		label.scrollFactor.set();
		label.cameras = [FlxG.cameras.list[FlxG.cameras.list.length - 1]];
		FlxG.state.add(label);

		FlxTween.tween(label, {alpha: 0}, 0.6, {
			startDelay: 4,
			onComplete: function(_)
			{
				FlxG.state.remove(label, true);
				label.destroy();
			}
		});
	}
	#end
}
