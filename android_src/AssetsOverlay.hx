package;

import haxe.io.Bytes;
import lime.utils.Assets as LimeAssets;

using StringTools;

/**
 * Android only (the `android_src` classpath is only added for Android targets).
 *
 * The game files (`assets/...`, and `mods/...` when the example mods are bundled) live inside the APK, where
 * `sys.FileSystem` and `sys.io.File` can not see them, because on Android they only look at the external storage folder.
 * This class lets those two classes also "see" the embedded files, so the code written for desktop
 * (`FileSystem.exists('assets/data/x.txt')`, `File.getContent(...)`, `FileSystem.readDirectory('assets/weeks')`...) keeps working.
 *
 * Files on the external storage always have priority over the embedded ones, so a mod can still override anything.
 */
@:access(lime.utils.Assets)
class AssetsOverlay
{
	static var built:Bool = false;

	/** normalized path (`assets/data/x.txt`) -> OpenFL asset id (`assets/data/x.txt` or `shared:assets/shared/x.txt`) */
	static var files:Map<String, String> = new Map();

	/** normalized directory path -> names of what is inside it */
	static var dirs:Map<String, Map<String, Bool>> = new Map();

	static function build():Void
	{
		if (built)
			return;
		built = true;

		for (libName => library in LimeAssets.libraries)
		{
			var ids:Array<String> = library.list(null);
			if (ids == null)
				continue;

			for (id in ids)
				addFile(id, (libName == "default" || libName == "") ? id : '$libName:$id');
		}
	}

	static function addFile(path:String, id:String):Void
	{
		if (files.exists(path))
			return; // the first library that has it wins, like in OpenFL

		files.set(path, id);

		// register the file in each of its parent directories
		var parts:Array<String> = path.split("/");
		var dir:String = "";
		for (i in 0...parts.length)
		{
			var children:Map<String, Bool> = dirs.get(dir);
			if (children == null)
			{
				children = new Map();
				dirs.set(dir, children);
			}
			children.set(parts[i], true);
			dir = (dir == "") ? parts[i] : dir + "/" + parts[i];
		}
	}

	/**
	 * Turns a path into the form used by the asset ids (`assets/data/x.txt`).
	 * Returns `null` for paths that can not be embedded (absolute paths outside of the app folder).
	 */
	static function normalize(path:String):Null<String>
	{
		if (path == null)
			return null;

		path = path.replace("\\", "/");

		// a path inside the external storage folder of the app is the same as the relative one
		var root:String = sys.FileSystem.fullPath("");
		if (root != "" && path.startsWith(root))
			path = path.substr(root.length);

		if (path.startsWith("/") || path.charCodeAt(1) == ":".code)
			return null; // absolute path somewhere else

		while (path.startsWith("./"))
			path = path.substr(2);
		while (path.endsWith("/"))
			path = path.substr(0, path.length - 1);

		return path;
	}

	/** Is there an embedded file or folder at this path? */
	public static function exists(path:String):Bool
	{
		build();
		var p:Null<String> = normalize(path);
		return p != null && (files.exists(p) || dirs.exists(p));
	}

	public static function isDirectory(path:String):Bool
	{
		build();
		var p:Null<String> = normalize(path);
		return p != null && dirs.exists(p) && !files.exists(p);
	}

	/** Names of what is inside an embedded folder, `null` if it isn't one. */
	public static function readDirectory(path:String):Null<Array<String>>
	{
		build();
		var p:Null<String> = normalize(path);
		if (p == null)
			return null;

		var children:Map<String, Bool> = dirs.get(p);
		if (children == null || files.exists(p))
			return null;

		return [for (name in children.keys()) name];
	}

	public static function getText(path:String):Null<String>
	{
		var id:Null<String> = idOf(path);
		return id == null ? null : LimeAssets.getText(id);
	}

	public static function getBytes(path:String):Null<Bytes>
	{
		var id:Null<String> = idOf(path);
		return id == null ? null : LimeAssets.getBytes(id);
	}

	static function idOf(path:String):Null<String>
	{
		build();
		var p:Null<String> = normalize(path);
		return p == null ? null : files.get(p);
	}
}
