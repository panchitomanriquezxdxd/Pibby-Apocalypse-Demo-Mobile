package com.pibby.storage;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Environment;
import android.util.Log;

import java.io.File;

import org.libsdl.app.SDL;

/**
 * Called from Haxe (see AndroidStorage.hx) as soon as the game starts.
 *
 * 1. Creates the game folder (Android/media/<package>) so the game can read and write its files there.
 * 2. Asks for storage access only where it is needed:
 *    - Android 11+  : nothing. The game folder is Android/media/<package>, which the app can use without any permission.
 *                     ("All files access" is NOT requested: Android kills the app process every time it is granted.)
 *    - Android 6-10 : the normal storage permission dialog.
 */
public class StoragePermissions
{
	private static final String TAG = "StoragePermissions";

	public static void request()
	{
		try
		{
			Context context = SDL.getContext();
			if (context == null)
				return;

			createGameFolder(context);

			if (context instanceof Activity)
				askForPermissions((Activity) context);
		}
		catch (Throwable t)
		{
			Log.e(TAG, "Could not set up the storage", t);
		}
	}

	private static void createGameFolder(Context context)
	{
		try
		{
			File[] mediaDirs = context.getExternalMediaDirs();
			if (mediaDirs != null)
			{
				for (File dir : mediaDirs)
				{
					if (dir != null && !dir.exists())
						dir.mkdirs();
				}
			}
		}
		catch (Throwable t)
		{
			Log.e(TAG, "getExternalMediaDirs failed", t);
		}

		try
		{
			// the exact folder the Haxe code uses (see android_src/sys/FileSystem.hx)
			File dir = new File(Environment.getExternalStorageDirectory(), "Android/media/" + context.getPackageName());
			if (!dir.exists())
				dir.mkdirs();
		}
		catch (Throwable t)
		{
			Log.e(TAG, "Could not create the game folder", t);
		}
	}

	private static void askForPermissions(final Activity activity)
	{
		activity.runOnUiThread(new Runnable()
		{
			@Override
			public void run()
			{
				try
				{
					if (Build.VERSION.SDK_INT >= 30)
					{
						// nothing to ask: see the class comment
						return;
					}

					if (Build.VERSION.SDK_INT >= 23)
					{
						if (activity.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED
							|| activity.checkSelfPermission(Manifest.permission.READ_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED)
						{
							activity.requestPermissions(new String[] {
								Manifest.permission.READ_EXTERNAL_STORAGE,
								Manifest.permission.WRITE_EXTERNAL_STORAGE
							}, 1001);
						}
					}
				}
				catch (Throwable t)
				{
					Log.e(TAG, "Could not ask for the permissions", t);
				}
			}
		});
	}
}
