package funkin.data;

import openfl.utils.Assets;
import haxe.Json;
import funkin.data.Song;
import funkin.scripting.ModchartSprite;
import funkin.states.stages.*;
import backend.BaseStage;

typedef StageFile = {
	var directory:String;
	var defaultZoom:Float;
	@:optional var isPixelStage:Null<Bool>;
	var stageUI:String;

	var boyfriend:Array<Dynamic>;
	var girlfriend:Array<Dynamic>;
	var opponent:Array<Dynamic>;
	var hide_girlfriend:Bool;

	var camera_boyfriend:Array<Float>;
	var camera_opponent:Array<Float>;
	var camera_girlfriend:Array<Float>;
	var camera_speed:Null<Float>;

	@:optional var countdownAssets:Array<String>;
	@:optional var ratingSkin:Dynamic;
	@:optional var preload:Dynamic;
	@:optional var objects:Array<Dynamic>;
	@:optional var _editorMeta:Dynamic;
}

enum abstract LoadFilters(Int) from Int from UInt to Int to UInt
{
	var LOW_QUALITY:Int = (1 << 0);
	var HIGH_QUALITY:Int = (1 << 1);

	var STORY_MODE:Int = (1 << 2);
	var FREEPLAY:Int = (1 << 3);
}

class StageData {
	public static function dummy():StageFile
	{
		return {
			directory: "",
			defaultZoom: 0.9,
			stageUI: "normal",

			boyfriend: [770, 100],
			girlfriend: [400, 130],
			opponent: [100, 100],
			hide_girlfriend: false,

			camera_boyfriend: [0, 0],
			camera_opponent: [0, 0],
			camera_girlfriend: [0, 0],
			camera_speed: 1,

			_editorMeta: {
				gf: "gf",
				dad: "dad",
				boyfriend: "bf"
			}
		};
	}

	public static var forceNextDirectory:String = null;
	public static function loadDirectory(SONG:SwagSong) {
		var stage:String = '';
		if(SONG.stage != null)
			stage = SONG.stage;
		else if(Song.loadedSongName != null)
			stage = vanillaSongStage(Paths.sanitize(Song.loadedSongName));
		else
			stage = 'stage';

		var stageFile:StageFile = getStageFile(stage);
		forceNextDirectory = (stageFile != null) ? stageFile.directory : ''; //preventing crashes
	}

	public static function getStageFile(stage:String):StageFile {
		try
		{
			var path:String = Paths.getPath('stages/' + stage + '.json', null, true);
			#if MODS_ALLOWED
			if(FileSystem.exists(path))
				return cast tjson.TJSON.parse(File.getContent(path));
			#else
			if(Assets.exists(path))
				return cast tjson.TJSON.parse(Assets.getText(path));
			#end
		}
		return dummy();
	}

	public static function vanillaSongStage(songName):String
	{
		switch (songName)
		{
			case 'spookeez' | 'south' | 'monster':
				return 'spooky';
			case 'pico' | 'blammed' | 'philly' | 'philly-nice':
				return 'philly';
			case 'milf' | 'satin-panties' | 'high':
				return 'limo';
			case 'cocoa' | 'eggnog':
				return 'mall';
			case 'winter-horrorland':
				return 'mallEvil';
			case 'senpai' | 'roses':
				return 'school';
			case 'thorns':
				return 'schoolEvil';
			case 'ugh' | 'guns' | 'stress':
				return 'tank';
		}
		return 'stage';
	}

	public static var reservedNames:Array<String> = ['gf', 'gfGroup', 'dad', 'dadGroup', 'boyfriend', 'boyfriendGroup']; //blocks these names from being used on stage editor's name input text
	public static var addedObjects:Map<String, FlxSprite> = [];

	public static function addObjectsToState(objectList:Array<Dynamic>, gf:FlxSprite, dad:FlxSprite, boyfriend:FlxSprite, ?group:Dynamic = null, ?ignoreFilters:Bool = false)
	{
		for (num => data in objectList)
		{
			if (addedObjects.exists(data)) continue;

			switch(data.type)
			{
				case 'gf', 'gfGroup':
					if(gf != null)
					{
						gf.ID = num; 
						if (group != null) group.add(gf);
						addedObjects.set('gf', gf);
					}
				case 'dad', 'dadGroup':
					if(dad != null)
					{
						dad.ID = num;
						if (group != null) group.add(dad);
						addedObjects.set('dad', dad);
					}
				case 'boyfriend', 'boyfriendGroup':
					if(boyfriend != null)
					{
						boyfriend.ID = num;
						if (group != null) group.add(boyfriend);
						addedObjects.set('boyfriend', boyfriend);
					}

				case 'square', 'sprite', 'animatedSprite':
					if(!ignoreFilters && !validateVisibility(data.filters)) continue;

					var spr:ModchartSprite = new ModchartSprite(data.x, data.y);
					spr.ID = num;
					if(data.type != 'square')
					{
						if(data.type == 'sprite')
							spr.loadGraphic(Paths.image(data.image));
						else
							spr.frames = Paths.getAtlasFrames(data.image);
						
						if(data.type == 'animatedSprite' && data.animations != null)
						{
							var anims:Array<funkin.data.CharacterData.AnimationInfo> = cast data.animations;
							for (key => anim in anims)
							{
								if(anim.indices == null || anim.indices.length < 1)
									spr.animation.addByPrefix(anim.anim, anim.name, anim.fps, anim.loop);
								else
									spr.animation.addByIndices(anim.anim, anim.name, anim.indices, '', anim.fps, anim.loop);
	
								if(anim.offsets != null)
									spr.addOffset(anim.anim, anim.offsets[0], anim.offsets[1]);
	
								if(spr.animation.curAnim == null || data.firstAnimation == anim.anim)
									spr.playAnim(anim.anim, true);
							}
						}
						for (varName in ['antialiasing', 'flipX', 'flipY'])
						{
							var dat:Dynamic = Reflect.getProperty(data, varName);
							if(dat != null) Reflect.setProperty(spr, varName, dat);
						}
						if(!ClientPrefs.data.antialiasing) spr.antialiasing = false;
					}
					else
					{
						spr.makeGraphic(1, 1, FlxColor.WHITE);
						spr.antialiasing = false;
					}

					if(data.scale != null && (data.scale[0] != 1.0 || data.scale[1] != 1.0))
					{
						spr.scale.set(data.scale[0], data.scale[1]);
						spr.updateHitbox();
					}
					spr.scrollFactor.set(data.scroll[0], data.scroll[1]);
					spr.color = CoolUtil.colorFromString(data.color);
					
					for (varName in ['alpha', 'angle'])
					{
						var dat:Dynamic = Reflect.getProperty(data, varName);
						if(dat != null) Reflect.setProperty(spr, varName, dat);
					}

					if (group != null) group.add(spr);
					addedObjects.set(data.name, spr);

				default:
					var err = '[Stage .JSON file] Unknown sprite type detected: ${data.type}';
					trace(err);
					FlxG.log.error(err);
			}
		}
		return addedObjects;
	}

	public static function removeObjectsFromState(objectList:Array<Dynamic>, gf:FlxSprite, dad:FlxSprite, boyfriend:FlxSprite, ?group:Dynamic = null, ?ignoreFilters:Bool = false)
		{
			var removedObjects:Map<String, FlxSprite> = [];
			for (num => data in objectList)
			{
				if (removedObjects.exists(data)) continue;
	
				switch(data.type)
				{
					case 'gf', 'gfGroup':
						if (gf != null)
						{
							gf.ID = num;
							if (group != null) group.remove(gf);
							removedObjects.set('gf', gf);
						}
					case 'dad', 'dadGroup':
						if (dad != null)
						{
							dad.ID = num;
							if (group != null) group.remove(dad);
							removedObjects.set('dad', dad);
						}
					case 'boyfriend', 'boyfriendGroup':
						if (boyfriend != null)
						{
							boyfriend.ID = num;
							if (group != null) group.remove(boyfriend);
							removedObjects.set('boyfriend', boyfriend);
						}

					 case 'square', 'sprite', 'animatedSprite':
						if (!ignoreFilters && !validateVisibility(data.filters)) continue;

						// Check if sprite already exists before trying to remove it
						// trace("REMOVING SPRITE " + data.name);
						var spriteToRemove:FlxSprite = addedObjects.get(data.name);
					
						if (spriteToRemove != null)
						{
							
							if (group != null) group.remove(spriteToRemove);  // Directly removing the sprite from the group
							removedObjects.set(data.name, spriteToRemove);
						}
	
					default:
						var err = '[Stage .JSON file] Unknown sprite type detected: ${data.type}';
						trace(err);
						FlxG.log.error(err);
				}
			}

			addedObjects.clear();
			return removedObjects;
		}

	public static function validateVisibility(filters:LoadFilters)
	{
		if((filters & STORY_MODE) == STORY_MODE)
			if(!PlayState.isStoryMode) return false;
		else if((filters & FREEPLAY) == FREEPLAY)
			if(PlayState.isStoryMode) return false;

		return ((ClientPrefs.data.lowQuality && (filters & LOW_QUALITY) == LOW_QUALITY) ||
			(!ClientPrefs.data.lowQuality && (filters & HIGH_QUALITY) == HIGH_QUALITY));
	}

	// just to debloat the PlayState function

	static final stageMap:Map<String, Void->BaseStage> = [
		"stage" => () -> new StageWeek1(), 						//Week 1
		"spooky" => () -> new Spooky(), 						//Week 2
		"philly" => () -> new Philly(), 						//Week 3
		"limo" => () -> new Limo(), 							//Week 4
		"mall" => () -> new Mall(), 							//Week 5
		"mallevil" => () -> new MallEvil(), 					//Week 5 Evil
		"school" => () -> new School(), 						//Week 6 
		"schoolevil" => () -> new SchoolEvil(), 				//Week 6 Evil
		"tank" => () -> new Tank(), 							//Week 7
		"phillystreets" => () -> new PhillyStreets(), 			//Weekend 1
		"phillyblazin" => () -> new PhillyBlazin(), 			//Weekend 1 Blazin
		"sserafim" => () -> new Sserafim(), 					//LE SSERAFIM Collaboration

		"stageerect" => () -> new StageErect(), 				//Week 1 - Alt
		"spookyerect" => () -> new SpookyErect(), 				//Week 2 - Alt
		"phillyerect" => () -> new PhillyErect(), 				//Week 3 - Alt
		"limoerect" => () -> new LimoErect(), 					//Week 4 - Alt
		"mallerect" => () -> new MallErect(), 					//Week 5 - Alt
		"schoolerect" => () -> new SchoolErect(), 				//Week 6 - Alt
		"schoolevilerect" => () -> new SchoolEvilErect(), 		//Week 6 - Evil Alt
		"tankerect" => () -> new TankErect(), 					//Week 7 - Alt
		"phillystreetserect" => () -> new PhillyStreetsErect() 	//Weekend 1 - Alt
	];

	public static function returnStage(stage:String) {
		if (!StringTools.startsWith(Paths.getPath('stages/' + stage + '.json', null, true), "mods/")) {
			final stageFromMap = stageMap.get(stage.toLowerCase());
			if (stageFromMap != null) return stageFromMap();
		}

		return null;
	}
}
