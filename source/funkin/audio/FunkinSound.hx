package funkin.audio;

import flixel.sound.FlxSoundGroup;
import flixel.system.FlxAssets.FlxSoundAsset;

import openfl.media.Sound;

import flixel.util.FlxTimer;
import lime.app.Future;

/**
 * just a copy paste for now 
 */
@:access(flixel.system.frontEnds.SoundFrontEnd)
@:access(flixel.sound.FlxSound)
class FunkinSound
{
	@:inheritDoc(flixel.system.frontEnds.SoundFrontEnd.playMusic)
	public static function playMusic(embeddedMusic:FlxSoundAsset, volume = 1.0, looped = true, ?group:FlxSoundGroup):Void
	{
		FlxG.sound.music ??= new FlxSoundEx();
		FlxG.sound.playMusic(embeddedMusic, volume, looped, group);
	}
	
	@:inheritDoc(flixel.system.frontEnds.SoundFrontEnd.load)
	public static function load(?embeddedSound:FlxSoundAsset, volume = 1.0, looped = false, ?group:FlxSoundGroup, autoDestroy = false, autoPlay = false, ?url:String, ?onComplete:Void->Void,
			?onLoad:Void->Void):FlxSoundEx
	{
		if ((embeddedSound == null) && (url == null))
		{
			FlxG.log.warn("FlxG.sound.load() requires either\nan embedded sound or a URL to work.");
			return null;
		}
		final sound:FlxSoundEx = cast FlxG.sound.list.recycle(FlxSoundEx);
		if (embeddedSound != null)
		{
			sound.loadEmbedded(embeddedSound, looped, autoDestroy, onComplete);
			FlxG.sound.loadHelper(sound, volume, group, autoPlay);
			// Call OnlLoad() because the sound already loaded
			if (onLoad != null && sound._sound != null) onLoad();
		}
		else
		{
			var loadCallback = onLoad;
			if (autoPlay)
			{
				// Auto play the sound when it's done loading
				loadCallback = function() {
					sound.play();
					if (onLoad != null) onLoad();
				}
			}
			sound.loadStream(url, looped, autoDestroy, onComplete, loadCallback);
			FlxG.sound.loadHelper(sound, volume, group);
		}
		return sound;
	}
	
	@:inheritDoc(flixel.system.frontEnds.SoundFrontEnd.play)
	public static function play(embeddedSound:FlxSoundAsset, volume = 1.0, looped = false, ?group:FlxSoundGroup, autoDestroy = true, ?onComplete:Void->Void):FlxSoundEx
	{
		if ((embeddedSound is String))
		{
			embeddedSound = FlxG.sound.cache(embeddedSound);
		}
		final sound = FlxG.sound.list.recycle(FlxSoundEx).loadEmbedded(embeddedSound, looped, autoDestroy, onComplete);
		return cast FlxG.sound.loadHelper(sound, volume, group, true);
	}

  /**
   * Replaces the Flixel current music object with the given `FunkinSound` object.
   * @param newMusic The new music to be set as the current music.
   */
  public static function setMusic(newMusic:FlxSound):Void
  {
    FlxG.sound.music = newMusic;

    // Prevent repeat update() and onFocus() calls.
    FlxG.sound.list.remove(FlxG.sound.music);
  }

  static var previewPath:String = '';
  static var preview:FlxSoundEx;
  static var previewTimer:FlxTimer;
  static var previewId:Int = 0;

  // made this for freeplay but its kinda useful??
  public static function playPreview(path:String, volume = 0.7, delay = 0.3, ?onStart:Void->Void):Void
  {
    previewId++;
    previewTimer?.cancel();
    previewTimer = null;

    if (preview != null && path == previewPath) return;

    final id = previewId;
    previewTimer = new FlxTimer().start(delay, function(_) {
      new Future<Sound>(() -> Sound.fromFile(path), true).onComplete(function(snd) {
          if (id != previewId || snd == null) return;

          preview?.stop();
          preview = load(snd, volume, true, null, true, true);
          previewPath = path;
          if (onStart != null) onStart();
        }).onError(function(e) FlxG.log.warn('Song preview "$path" error: $e'));
    });
  }

  public static function stopPreview():Void
  {
    previewId++;
    previewTimer?.cancel();
    previewTimer = null;
    preview?.stop();
    preview = null;
    previewPath = '';
  }

  // i have this function in a lot of scripts and i don't want to change one by one lol
  public static function playOnce(key:String, volume:Float = 1.0, ?onComplete:Void->Void, ?onLoad:Void->Void, important:Bool = false, ?folder:String = "sounds") {
    var soundAsset = switch(folder) {
      case "music": Paths.music(key);
      case "inst": Paths.inst(key);
      default: Paths.sound(key);
    }

    FunkinSound.play(soundAsset, volume, false, null, true, onComplete);
  }
}