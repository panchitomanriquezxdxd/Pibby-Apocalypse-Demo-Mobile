package;

#if android
import lime.system.JNI;
#end

/**
 * Android only: creates the game folder (Android/media/<package>) and asks the player for storage access.
 * On every other platform `init()` does nothing.
 * The Java side is in android_java/com/pibby/storage/StoragePermissions.java
 */
class AndroidStorage
{
	public static function init():Void
	{
		#if android
		try
		{
			var request:Dynamic = JNI.createStaticMethod("com/pibby/storage/StoragePermissions", "request", "()V");
			if (request != null)
				request();
		}
		catch (e:Dynamic)
		{
			trace('Could not set up the Android storage: $e');
		}
		#end
	}
}
