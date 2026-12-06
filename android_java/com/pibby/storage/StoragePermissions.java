package com.pibby.storage;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.net.Uri;
import android.os.Build;
import android.os.Environment;
import android.provider.Settings;
import android.util.Log;

import java.io.File;

import org.libsdl.app.SDL;

/**
 * Called from Haxe (see AndroidStorage.hx) as soon as the game starts.
 *
 * 1. Creates the game folder (Android/media/<package>) so the game can read and write its files there.
 * 2. Asks for storage access:
 *    - Android 11+  : "All files access" settings screen (asked only once, the player can change it later in Settings).
 *    - Android 6-10 : the normal storage permission dialog.
 */
public class StoragePermissions
{
	private static final String TAG = "StoragePermissions";
	private static final String PREFS = "storage_permissions";
	private static final String KEY_ASKED_ALL_FILES = "asked_all_files";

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
						askForAllFilesAccess(activity);
					}
					else if (Build.VERSION.SDK_INT >= 23)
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

	private static void askForAllFilesAccess(Activity activity)
	{
		if (Environment.isExternalStorageManager())
			return;

		SharedPreferences prefs = activity.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
		if (prefs.getBoolean(KEY_ASKED_ALL_FILES, false))
			return; // only ask once so the settings screen doesn't open on every launch

		prefs.edit().putBoolean(KEY_ASKED_ALL_FILES, true).apply();

		try
		{
			Intent intent = new Intent(Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION, Uri.parse("package:" + activity.getPackageName()));
			activity.startActivity(intent);
		}
		catch (Throwable t)
		{
			// some devices don't have the per-app screen: open the general list instead
			activity.startActivity(new Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION));
		}
	}
}
