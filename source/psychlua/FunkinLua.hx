#if LUA_ALLOWED
package psychlua;

import backend.StageData;
import backend.WeekData;
import backend.Highscore;
import backend.Song;

import openfl.Lib;
import openfl.utils.Assets;
import openfl.display.BitmapData;
import flixel.FlxSprite;
import flixel.FlxObject;
import flixel.FlxState;
import flixel.math.FlxRect;

import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxTiledSprite;
#if (!flash && sys)
import flixel.addons.display.FlxRuntimeShader;
import openfl.filters.ShaderFilter;
#end

import cutscenes.DialogueBoxPsych;

import objects.StrumNote;
import objects.Note;
import objects.NoteSplash;
import objects.Character;
import objects.HealthIcon;
import objects.PsychVideoSprite;

import states.MainMenuState;
import states.StoryMenuState;
import states.FreeplayState;

import substates.PauseSubState;
import substates.GameOverSubstate;

import psychlua.LuaUtils;
#if HSCRIPT_ALLOWED
import psychlua.HScript;
#end
import psychlua.DebugLuaText;
import psychlua.ModchartSprite;
import psychlua.ModchartAnimateSprite;
import objects.FunkinSprite;
import extensions.flixel.FlxCameraEx;

import shaders.*; // prob moving the ColorSwap functions to the ShaderFunctions.hx file later

import flixel.input.keyboard.FlxKey;
import flixel.input.gamepad.FlxGamepadInputID;

import haxe.Json;

import funkin.vis.dsp.SpectralAnalyzer;
import funkin.vis.audioclip.frontends.LimeAudioClip;

import states.editors.ModpackMakerState;
import states.editors.ModpackMakerState.ModpackAssetRegistry;

class FunkinLua {
	public var lua:State = null;
	public var camTarget:FlxCamera;
	public var scriptName:String = '';
	public var scriptType:String = '';
	public var modFolder:String = null;
	public var closed:Bool = false;

	#if HSCRIPT_ALLOWED
	public var hscript:HScript = null;
	#end

	public var callbacks:Map<String, Dynamic> = new Map<String, Dynamic>();
	public static var customFunctions:Map<String, Dynamic> = new Map<String, Dynamic>();

	public function new(scriptName:String, ?scriptType:String = "") {
		lua = LuaL.newstate();
		LuaL.openlibs(lua);

		//trace('Lua version: ' + Lua.version());
		//trace("LuaJIT version: " + Lua.versionJIT());

		//LuaL.dostring(lua, CLENSE);

		this.scriptName = scriptName.trim();
		this.scriptType = scriptType.trim();

		var game:PlayState = PlayState.instance;
		if(game != null) game.luaArray.push(this);

		var myFolder:Array<String> = this.scriptName.split('/');
		#if MODS_ALLOWED
		if(myFolder[0] + '/' == Paths.mods() && (Mods.currentModDirectory == myFolder[1] || Mods.getGlobalMods().contains(myFolder[1]))) //is inside mods folder
			this.modFolder = myFolder[1];
		#end

		// Lua shit
		set('Function_StopLua', LuaUtils.Function_StopLua);
		set('Function_StopHScript', LuaUtils.Function_StopHScript);
		set('Function_StopAll', LuaUtils.Function_StopAll);
		set('Function_Stop', LuaUtils.Function_Stop);
		set('Function_Continue', LuaUtils.Function_Continue);
		// if (!PlayState.chartingMode) set('luaDebugMode', false);
		// else set('luaDebugMode', true);
		set('luaDebugMode', false);
		set('luaDeprecatedWarnings', true);
		set('version', MainMenuState.psychEngineVersion.trim());

		set('betadciuVersion', MainMenuState.betadciuEngineVersion.trim());
		set('psychVersion', MainMenuState.psychEngineVersion.trim());

		set('scriptType', this.scriptType);
		set('modFolder', this.modFolder);

		// Song/Week shit
		set('curBpm', Conductor.bpm);
		

		set('crochet', Conductor.crochet);
		set('stepCrochet', Conductor.stepCrochet);
		set('songLength', FlxG.sound.music.length);
	
	
		set('loadedSongName', Song.loadedSongName);
		set('loadedSongPath', Paths.formatToSongPath(Song.loadedSongName));
		set('chartPath', Song.chartPath);
		set('startedCountdown', false);
	

		set('isStoryMode', PlayState.isStoryMode);
		set('isBETADCIU', PlayState.isBETADCIU);
		set('isBonus', PlayState.isBonus);

		set('difficulty', PlayState.storyDifficulty);

		set('difficultyName', Difficulty.getString(false));
		set('difficultyPath', Difficulty.getFilePath());
		set('difficultyNameTranslation', Difficulty.getString(true));
		set('weekRaw', PlayState.storyWeek);
		set('week', WeekData.weeksList[PlayState.storyWeek]);
		set('seenCutscene', PlayState.seenCutscene);


		// Song stuff
		if (PlayState.SONG != null){
			set('bpm', PlayState.SONG.bpm); // kade scripts.
			set('scrollSpeed', PlayState.SONG.speed);
			set('songName', PlayState.SONG.song);
			set('songPath', Paths.formatToSongPath(PlayState.SONG.song));
			set('curStage', PlayState.SONG.stage);
			set('hasVocals', PlayState.SONG.needsVoices);
		}else{
			// Fallbacks in case SONG is null
			set('bpm', 100); // or your default
			set('scrollSpeed', 1.0);
			set('curStage', "stage");
			set('hasVocals', false);
			set('songName', (this.scriptType.toLowerCase() == "modpack" ? ModpackMakerState.selectedSongName : ""));
			set('songPath', (this.scriptType.toLowerCase() == "modpack" ? Paths.formatToSongPath(ModpackMakerState.selectedSongName) : ""));
		}

		// Screen stuff
		set('screenWidth', FlxG.width);
		set('screenHeight', FlxG.height);


		// PlayState-only variables
		if(game != null)
		@:privateAccess
		{
			if (PlayState.SONG != null){
				var curSection:SwagSection = PlayState.SONG.notes[game.curSection];

				set('curSection', game.curSection);
				set('mustHitSection', curSection != null ? (curSection.mustHitSection == true) : false);
				set('altAnim', curSection != null ? (curSection.altAnim == true) : false);
				set('gfSection', curSection != null ? (curSection.gfSection == true) : false);

				set('boyfriendName', game.boyfriend != null ? game.boyfriend.curCharacter : PlayState.SONG.player1);
				set('dadName', game.dad != null ? game.dad.curCharacter : PlayState.SONG.player2);
				set('gfName', game.gf != null ? game.gf.curCharacter : PlayState.SONG.gfVersion);
			}

			set("songPos", 0); // kade scrips part 2
			set('curBeat', game.curBeat);
			set('curStep', game.curStep);
			set('curDecBeat', game.curDecBeat);
			set('curDecStep', game.curDecStep);
	
			set('score', game.songScore);
			set('misses', game.songMisses);
			set('hits', game.songHits);
			set('combo', game.combo);
			set('deaths', PlayState.deathCounter);
	
			set('rating', game.ratingPercent);
			set('ratingName', game.ratingName);
			set('ratingFC', game.ratingFC);
			set('totalPlayed', game.totalPlayed);
			set('totalNotesHit', game.totalNotesHit);

			set('inGameOver', GameOverSubstate.instance != null);
			
			set('healthGainMult', game.healthGain);
			set('healthLossMult', game.healthLoss);
	
			#if FLX_PITCH
			set('playbackRate', game.playbackRate);
			#else
			set('playbackRate', 1);
			#end
	
			set('guitarHeroSustains', game.guitarHeroSustains);
			set('instakillOnMiss', game.instakillOnMiss);
			set('botPlay', game.cpuControlled);
			set('practice', game.practiceMode);
	
			for (i in 0...4) {
				set('defaultPlayerStrumX' + i, 0);
				set('defaultPlayerStrumY' + i, 0);
				set('defaultOpponentStrumX' + i, 0);
				set('defaultOpponentStrumY' + i, 0);
			}
	
			// Default character data
			set('defaultBoyfriendX', game.BF_X);
			set('defaultBoyfriendY', game.BF_Y);
			set('defaultOpponentX', game.DAD_X);
			set('defaultOpponentY', game.DAD_Y);
			set('defaultGirlfriendX', game.GF_X);
			set('defaultGirlfriendY', game.GF_Y);
		}

		// Other settings
		set('downscroll', ClientPrefs.data.downScroll);
		set('middlescroll', ClientPrefs.data.middleScroll);
		set('framerate', ClientPrefs.data.framerate);
		set('ghostTapping', ClientPrefs.data.ghostTapping);
		set('hideHud', ClientPrefs.data.hideHud);
		set('timeBarType', ClientPrefs.data.timeBarType);
		set('scoreZoom', ClientPrefs.data.scoreZoom);
		set('cameraZoomOnBeat', ClientPrefs.data.camZooms);
		set('flashingLights', ClientPrefs.data.flashing);
		set('noteOffset', ClientPrefs.data.noteOffset);
		set('healthBarAlpha', ClientPrefs.data.healthBarAlpha);
		set('noResetButton', ClientPrefs.data.noReset);
		set('lowQuality', ClientPrefs.data.lowQuality);
		set('shadersEnabled', ClientPrefs.data.shaders);
		set('scriptName', scriptName);
		set('currentModDirectory', Mods.currentModDirectory);

		// Noteskin/Splash
		set('noteSkin', ClientPrefs.data.noteSkin);
		set('noteSkinPostfix', Note.getNoteSkinPostfix());
		set('splashSkin', ClientPrefs.data.splashSkin);
		set('splashSkinPostfix', "");
		set('splashAlpha', ClientPrefs.data.splashAlpha);

		// build target (windows, linux, etc.)
		set('buildTarget', LuaUtils.getBuildTarget());

		//
		Lua_helper.add_callback(lua, "getRunningScripts", function() {
			var runningScripts:Array<String> = [];
			
			if (game != null){
				for (script in game.luaArray)
					runningScripts.push(script.scriptName);	
			}
			
			return runningScripts;
		});

		Lua_helper.add_callback(lua, "getRunningHScripts", function(){
			var runningScripts:Array<String> = [];

			if (game != null){
				for (script in game.hscriptArray)
					runningScripts.push(script.scriptName);
			}

			return runningScripts;
		});

		//stole from Wii Funkin' Matt V3
		Lua_helper.add_callback(lua, "initLuaAnalyzerAudio", function(tag:String, barCount:Int, maxDelta:Float = 0.01, peakHold:Int = 30, audio:String) {
			tag = tag.replace('.', '');

			var audioSource = FlxG.sound.music;

			if ((audio.toLowerCase() == "vocals" || audio.toLowerCase() == "vocal" || audio.toLowerCase() == "vocal-player") && PlayState.instance.vocals != null)
				audioSource = PlayState.instance.vocals;
			else if ((audio.toLowerCase() == "vocalsopp" || audio.toLowerCase() == "vocal-Opponent" || audio.toLowerCase() == "vocal-opponent") && PlayState.instance.opponentVocals != null)
				audioSource = PlayState.instance.opponentVocals;
			
			@:privateAccess
			var audioAnalyzer:SpectralAnalyzer = new SpectralAnalyzer(audioSource._channel.__audioSource, barCount, maxDelta, peakHold);

			#if desktop
			audioAnalyzer.fftN = 256;
			#end

			MusicBeatState.getVariables().set(tag, audioAnalyzer);
		});

		Lua_helper.add_callback(lua, "getLuaAnalyzerLevels", function(tag:String) {
			var analyzer:SpectralAnalyzer = PlayState.instance.getLuaObject(tag);
			var levels = analyzer.getLevels();

			return [for (i in levels) i.value];
		});

		addLocalCallback("setOnScripts", function(varName:String, arg:Dynamic, ?ignoreSelf:Bool = false, ?exclusions:Array<String> = null) {
			if (game != null){
				if(exclusions == null) exclusions = [];
				if(ignoreSelf && !exclusions.contains(scriptName)) exclusions.push(scriptName);
				game.setOnScripts(varName, arg, exclusions);
			}
		});
		addLocalCallback("setOnHScript", function(varName:String, arg:Dynamic, ?ignoreSelf:Bool = false, ?exclusions:Array<String> = null) {
			if (game != null){
				if(exclusions == null) exclusions = [];
				if(ignoreSelf && !exclusions.contains(scriptName)) exclusions.push(scriptName);
				game.setOnHScript(varName, arg, exclusions);
			}
		});
		addLocalCallback("setOnLuas", function(varName:String, arg:Dynamic, ?ignoreSelf:Bool = false, ?exclusions:Array<String> = null) {
			if (game != null){
				if(exclusions == null) exclusions = [];
				if(ignoreSelf && !exclusions.contains(scriptName)) exclusions.push(scriptName);
				game.setOnLuas(varName, arg, exclusions);
			}
		});

		addLocalCallback("callOnScripts", function(funcName:String, ?args:Array<Dynamic> = null, ?ignoreStops=false, ?ignoreSelf:Bool = true, ?excludeScripts:Array<String> = null, ?excludeValues:Array<Dynamic> = null) {
			if (game != null){
				if(excludeScripts == null) excludeScripts = [];
				if(ignoreSelf && !excludeScripts.contains(scriptName)) excludeScripts.push(scriptName);
				return game.callOnScripts(funcName, args, ignoreStops, excludeScripts, excludeValues);
			}

			return null;
		});
		addLocalCallback("callOnLuas", function(funcName:String, ?args:Array<Dynamic> = null, ?ignoreStops=false, ?ignoreSelf:Bool = true, ?excludeScripts:Array<String> = null, ?excludeValues:Array<Dynamic> = null) {
			if (game != null){
				if(excludeScripts == null) excludeScripts = [];
				if(ignoreSelf && !excludeScripts.contains(scriptName)) excludeScripts.push(scriptName);
				return game.callOnLuas(funcName, args, ignoreStops, excludeScripts, excludeValues);
			}

			return null;
		});
		addLocalCallback("callOnHScript", function(funcName:String, ?args:Array<Dynamic> = null, ?ignoreStops=false, ?ignoreSelf:Bool = true, ?excludeScripts:Array<String> = null, ?excludeValues:Array<Dynamic> = null) {
			if (game != null){
				if(excludeScripts == null) excludeScripts = [];
				if(ignoreSelf && !excludeScripts.contains(scriptName)) excludeScripts.push(scriptName);
				return game.callOnHScript(funcName, args, ignoreStops, excludeScripts, excludeValues);
			}
			return null;
		});

		Lua_helper.add_callback(lua, "callScript", function(luaFile:String, funcName:String, ?args:Array<Dynamic> = null) {
			if(args == null){
				args = [];
			}

			var luaPath:String = findScript(luaFile);
			if(luaPath != null)
				for (luaInstance in game.luaArray)
					if(luaInstance.scriptName == luaPath)
						return luaInstance.call(funcName, args);

			return null;
		});
		Lua_helper.add_callback(lua, "getGlobalFromScript", function(?luaFile:String, ?global:String){ // returns the global from a script
			if(luaFile==null){
				#if (linc_luajit >= "0.0.6")
				LuaL.error(lua, "bad argument #1 to 'getGlobalFromScript' (string expected, got nil)");
				#end
				return null;
			}
			if(global==null){
				#if (linc_luajit >= "0.0.6")
				LuaL.error(lua, "bad argument #2 to 'getGlobalFromScript' (string expected, got nil)");
				#end
				return null;
			}
			var cervix = luaFile + ".lua";
			if(luaFile.endsWith(".lua"))cervix=luaFile;
			var doPush = false;
			#if MODS_ALLOWED
			if(FileSystem.exists(Paths.mods(cervix)))
			{
				cervix = Paths.mods(cervix);
				doPush = true;
			}
			else if(FileSystem.exists(cervix))
			{
				doPush = true;
			}
			else {
				cervix = Paths.getSharedPath(cervix);
				if(FileSystem.exists(cervix)) {
					doPush = true;
				}
			}
			#else

			
			cervix = Paths.getSharedPath(cervix);
			if(Assets.exists(cervix)) {
				doPush = true;
			}
			#end
			if(doPush)
			{
				for (luaInstance in PlayState.instance.luaArray)
				{
					if(luaInstance.scriptName == cervix)
					{
						Lua.getglobal(luaInstance.lua, global);

						var ret = Convert.fromLua(luaInstance.lua, -1);
						Lua.pop(luaInstance.lua,1); // remove the global

						return ret;
					}

				}
			}
			return null;
		});
		Lua_helper.add_callback(lua, "setGlobalFromScript", function(luaFile:String, global:String, val:Dynamic){ // set a global from a script
			var cervix = luaFile + ".lua";
			if(luaFile.endsWith(".lua"))cervix=luaFile;
			var doPush = false;
			#if MODS_ALLOWED
			if(FileSystem.exists(Paths.mods(cervix)))
			{
				cervix = Paths.mods(cervix);
				doPush = true;
			}
			else if(FileSystem.exists(cervix))
			{
				doPush = true;
			}
			else {
				cervix = Paths.getSharedPath(cervix);
				if(FileSystem.exists(cervix)) {
					doPush = true;
				}
			}
			#else
			cervix = Paths.getSharedPath(cervix);
			if(Assets.exists(cervix)) {
				doPush = true;
			}
			#end
			if(doPush)
			{
				for (luaInstance in PlayState.instance.luaArray)
				{
					if(luaInstance.scriptName == cervix)
					{
						luaInstance.set(global, val);
					}

				}
			}
			return null;
		});
		Lua_helper.add_callback(lua, "isRunning", function(scriptFile:String) {
			var luaPath:String = findScript(scriptFile);
			if(luaPath != null)
			{
				for (luaInstance in game.luaArray)
					if(luaInstance.scriptName == luaPath)
						return true;
			}

			#if HSCRIPT_ALLOWED
			var hscriptPath:String = findScript(scriptFile, '.hx');
			if(hscriptPath != null)
			{
				for (hscriptInstance in game.hscriptArray)
					if(hscriptInstance.origin == hscriptPath)
						return true;
			}
			#end
			return false;
		});
		Lua_helper.add_callback(lua,"doFunction", doFunction);
		Lua_helper.add_callback(lua, "setVar", function(varName:String, value:Dynamic) {
			MusicBeatState.getVariables().set(varName, ReflectionFunctions.parseSingleInstance(value));
			return value;
		});
		Lua_helper.add_callback(lua, "changeStageData", function(id:String) {
            game.curStage = id;
            game.stageData = StageData.getStageFile(game.curStage); 
            game.setStageDetails(game.stageData);
        });
		Lua_helper.add_callback(lua, "getVar", function(varName:String) {
			return MusicBeatState.getVariables().get(varName);
		});

		Lua_helper.add_callback(lua, "addLuaScript", function(luaFile:String, ?ignoreAlreadyRunning:Bool = false, ?type:String = "") {
			var cervix = luaFile + ".lua";
			if(luaFile.endsWith(".lua"))cervix=luaFile;

			if (this.scriptType.toLowerCase() == "modpack"){
				ModpackAssetRegistry.instance.addAsset("", cervix);
				return;
			}

			var luaPath:String = findScript(luaFile);
			if (type == "modpack") type = ""; // just preventing some weird stuff

			if(luaPath != null)
			{
				if(!ignoreAlreadyRunning)
					for (luaInstance in game.luaArray)
						if(luaInstance.scriptName == luaPath)
						{
							luaTrace('addLuaScript: The script "' + luaPath + '" is already running!');
							return;
						}

				new FunkinLua(luaPath, type);
				if (type == "stage") {
					game.addedStages.push(cervix);
					// trace('pushing $cervix');
				}
				// if (type != "") trace('Script added as: $type');
				return;
			}
			luaTrace("addLuaScript: Script doesn't exist!", false, false, FlxColor.RED);
		});
		Lua_helper.add_callback(lua, "addHScript", function(scriptFile:String, ?ignoreAlreadyRunning:Bool = false, ?type:String = "") {
			#if HSCRIPT_ALLOWED
			if (this.scriptType.toLowerCase() == "modpack"){
				ModpackAssetRegistry.instance.addAsset("", scriptFile);
				return;
			}

			var scriptPath:String = findScript(scriptFile, '.hx');
			if(scriptPath != null)
			{
				if(!ignoreAlreadyRunning)
					for (script in game.hscriptArray)
						if(script.origin == scriptPath)
						{
							luaTrace('addHScript: The script "' + scriptPath + '" is already running!');
							return;
						}

				PlayState.instance.initHScript(scriptPath, type);

				if (type == "stage") {
					game.addedStagesHScript.push(scriptFile);
					// trace('pushing $scriptFile');
				}
				return;
			}
			luaTrace("addHScript: Script doesn't exist!", false, false, FlxColor.RED);
			#else
			luaTrace("addHScript: HScript is not supported on this platform!", false, false, FlxColor.RED);
			#end
		});
		Lua_helper.add_callback(lua, "removeLuaScript", function(luaFile:String) {
			var luaPath:String = findScript(luaFile);
			if(luaPath != null)
			{
				var foundAny:Bool = false;
				for (luaInstance in game.luaArray)
				{
					if(luaInstance.scriptName == luaPath)
					{
						trace('Closing lua script $luaPath');
						luaInstance.stop();
						foundAny = true;
					}
				}
				if(foundAny) return true;
			}

			luaTrace('removeLuaScript: Script $luaFile isn\'t running!', false, false, FlxColor.RED);
			return false;
		});
		Lua_helper.add_callback(lua, "removeHScript", function(scriptFile:String) {
			#if HSCRIPT_ALLOWED
			var scriptPath:String = findScript(scriptFile, '.hx');
			if(scriptPath != null)
			{
				var foundAny:Bool = false;
				for (script in game.hscriptArray)
				{
					if(script.origin == scriptPath)
					{
						trace('Closing hscript $scriptPath');
						script.destroy();
						foundAny = true;
					}
				}
				if(foundAny) return true;
			}

			luaTrace('removeHScript: Script $scriptFile isn\'t running!', false, false, FlxColor.RED);
			return false;
			#else
			luaTrace("removeHScript: HScript is not supported on this platform!", false, false, FlxColor.RED);
			#end
		});
		Lua_helper.add_callback(lua, "addStagetoCamera", function(?stageName:String = "", ?cameraName:String = "") {
			// beta not finalized yet
			switch (stageName.toLowerCase())
			{
				case 'stage' | 'spooky' | 'philly' | 'limo' | 'mall' | 'mallevil' | 'school' | 'schoolevil' | 'tank' | 'phillystreets' | 'phillyblazin':
					luaTrace("Base Game Stages can't be added to camera", false, false, FlxColor.RED);
					//return; 
			}
			
			game.startLuasNamed('stages/' + stageName + '.lua', "stageCamera");
			game.startHScriptsNamed('stages/' + stageName + '.hx', "stageCamera");

			var stageCameraVars:Map<String, FlxSprite> = MusicBeatState.getVariables().get("stageCameraVariables");

			if (stageCameraVars != null) {
				for (key in stageCameraVars.keys()) {
					var sprite:FlxSprite = stageCameraVars.get(key);

					if (sprite != null) {
						sprite.cameras = [LuaUtils.cameraFromString(cameraName)];
					}
				}
				stageCameraVars.clear();
			}
		});
		Lua_helper.add_callback(lua, "loadSong", function(?name:String = null, ?difficultyNum:Int = -1) {
			if(name == null || name.length < 1)
				name = Song.loadedSongName;
			if (difficultyNum == -1)
				difficultyNum = PlayState.storyDifficulty;

			var poop = Highscore.formatSong(name, difficultyNum);
			Song.loadFromJson(poop, name);
			PlayState.storyDifficulty = difficultyNum;
			FlxG.state.persistentUpdate = false;
			LoadingState.loadAndSwitchState(new PlayState());

			FlxG.sound.music.pause();
			FlxG.sound.music.volume = 0;
			if(game != null && game.vocals != null)
			{
				game.vocals.pause();
				game.vocals.volume = 0;
			}
			FlxG.camera.followLerp = 0;
		});

		Lua_helper.add_callback(lua, "loadGraphic", function(variable:String, image:String, ?gridX:Int = 0, ?gridY:Int = 0) {
			if (this.scriptType.toLowerCase() == "modpack" && image != null && image.length > 0){
				ModpackAssetRegistry.instance.addAsset("images", image);
				return;
			}
			
			var split:Array<String> = variable.split('.');
			var spr:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			var animated = gridX != 0 || gridY != 0;

			if(split.length > 1) {
				spr = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}

			if(spr != null && image != null && image.length > 0)
			{
				spr.loadGraphic(Paths.image(image), animated, gridX, gridY);
			}
		});
		Lua_helper.add_callback(lua, "loadFrames", function(variable:String, image:String, spriteType:String = 'auto') {
			var split:Array<String> = variable.split('.');
			var spr:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				spr = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}

			if(spr != null && image != null && image.length > 0)
			{
				LuaUtils.loadFrames(spr, image, spriteType);
			}
		});
		Lua_helper.add_callback(lua, "loadMultipleFrames", function(variable:String, images:Array<String>) {
			var split:Array<String> = variable.split('.');
			var spr:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				spr = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}

			if(spr != null && images != null && images.length > 0)
			{
				spr.frames = Paths.getMultiAtlas(images);
			}
		});
		Lua_helper.add_callback(lua, "animExists", function(tag:String, anim:String){
			var shit:Dynamic = LuaUtils.getObjectDirectly(tag);
			
			return shit.animation.getByName(anim) != null;
		});
		//shitass stuff for epic coders like me B)  *image of obama giving himself a medal*
		Lua_helper.add_callback(lua, "getObjectOrder", function(obj:String, ?group:String = null) {
			var killMe:Array<String> = obj.split('.');
			var leObj:FlxSprite = LuaUtils.getObjectDirectly(killMe[0]);
			if(killMe.length > 1) {
				leObj = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(killMe), killMe[killMe.length-1]);
			}
	
			if(leObj != null)
			{
				if(group != null)
				{
					var groupOrArray:Dynamic = Reflect.getProperty(LuaUtils.getTargetInstance(), group);
					if(groupOrArray != null)
					{
						switch(Type.typeof(groupOrArray))
						{
							case TClass(Array): //Is Array
								return groupOrArray.indexOf(leObj);
							default: //Is Group
								return Reflect.getProperty(groupOrArray, 'members').indexOf(leObj); //Has to use a Reflect here because of FlxTypedSpriteGroup
						}
					}
					else
					{
						luaTrace('getObjectOrder: Group $group doesn\'t exist!', false, false, FlxColor.RED);
						return -1;
					}
				}
				var groupOrArray:Dynamic = CustomSubstate.instance != null ? CustomSubstate.instance : LuaUtils.getTargetInstance();
				return groupOrArray.members.indexOf(leObj);
			}
			luaTrace('getObjectOrder: Object $obj doesn\'t exist!', false, false, FlxColor.RED);
			return -1;
		});
		Lua_helper.add_callback(lua, "setObjectOrder", function(obj:String, position:Int, ?group:String = null) {
			var leObj:FlxSprite = LuaUtils.getObjectDirectly(obj);
			if(leObj != null)
			{
				if(group != null)
				{
					var groupOrArray:Dynamic = Reflect.getProperty(LuaUtils.getTargetInstance(), group);
					if(groupOrArray != null)
					{
						switch(Type.typeof(groupOrArray))
						{
							case TClass(Array): //Is Array
								groupOrArray.remove(leObj);
								groupOrArray.insert(position, leObj);
							default: //Is Group
								groupOrArray.remove(leObj, true);
								groupOrArray.insert(position, leObj);
						}
					}
					else luaTrace('setObjectOrder: Group $group doesn\'t exist!', false, false, FlxColor.RED);
				}
				else
				{
					var groupOrArray:Dynamic = CustomSubstate.instance != null ? CustomSubstate.instance : LuaUtils.getTargetInstance();
					groupOrArray.remove(leObj, true);
					groupOrArray.insert(position, leObj);
				}
				return;
			}
			luaTrace('setObjectOrder: Object $obj doesn\'t exist!', false, false, FlxColor.RED);
		});

		Lua_helper.add_callback(lua, "mouseClicked", function(?button:String = 'left') {
			var click:Bool = FlxG.mouse.justPressed;
			switch(button.trim().toLowerCase())
			{
				case 'middle':
					click = FlxG.mouse.justPressedMiddle;
				case 'right':
					click = FlxG.mouse.justPressedRight;
			}
			return click;
		});
		Lua_helper.add_callback(lua, "mousePressed", function(?button:String = 'left') {
			var press:Bool = FlxG.mouse.pressed;
			switch(button.trim().toLowerCase())
			{
				case 'middle':
					press = FlxG.mouse.pressedMiddle;
				case 'right':
					press = FlxG.mouse.pressedRight;
			}
			return press;
		});
		Lua_helper.add_callback(lua, "mouseReleased", function(?button:String = 'left') {
			var released:Bool = FlxG.mouse.justReleased;
			switch(button.trim().toLowerCase())
			{
				case 'middle':
					released = FlxG.mouse.justReleasedMiddle;
				case 'right':
					released = FlxG.mouse.justReleasedRight;
			}
			return released;
		});

		Lua_helper.add_callback(lua, "runTimer", function(tag:String, time:Float = 1, loops:Int = 1) {
			LuaUtils.cancelTimer(tag);
			var variables = MusicBeatState.getVariables();
			
			var originalTag:String = tag;
			tag = LuaUtils.formatVariable('timer_$tag');
			variables.set(tag, new FlxTimer().start(time / (game != null ? game.playbackRate : 1), function(tmr:FlxTimer)
			{
				if(tmr.finished) variables.remove(tag);

				if (game != null){
					game.callOnLuas('onTimerCompleted', [originalTag, tmr.loops, tmr.loopsLeft]);
				}
				//trace('Timer Completed: ' + tag);
			}, loops));
			return tag;
		});
		Lua_helper.add_callback(lua, "cancelTimer", function(tag:String) LuaUtils.cancelTimer(tag));

		//stupid bietch ass functions
		Lua_helper.add_callback(lua, "addScore", function(value:Int = 0) {
			game.songScore += value;
			game.RecalculateRating();
		});
		Lua_helper.add_callback(lua, "addMisses", function(value:Int = 0) {
			game.songMisses += value;
			game.RecalculateRating();
		});
		Lua_helper.add_callback(lua, "addHits", function(value:Int = 0) {
			game.songHits += value;
			game.RecalculateRating();
		});
		Lua_helper.add_callback(lua, "setScore", function(value:Int = 0) {
			game.songScore = value;
			game.RecalculateRating();
		});
		Lua_helper.add_callback(lua, "setMisses", function(value:Int = 0) {
			game.songMisses = value;
			game.RecalculateRating();
		});
		Lua_helper.add_callback(lua, "setHits", function(value:Int = 0) {
			game.songHits = value;
			game.RecalculateRating();
		});
		Lua_helper.add_callback(lua, "setHealth", function(value:Float = 1) game.health = value);
		Lua_helper.add_callback(lua, "addHealth", function(value:Float = 0) game.health += value);
		Lua_helper.add_callback(lua, "getHealth", function() return game.health);

		//Identical functions
		Lua_helper.add_callback(lua, "FlxColor", function(color:String) return FlxColor.fromString(color));
		Lua_helper.add_callback(lua, "getColorFromName", function(color:String) return FlxColor.fromString(color));
		Lua_helper.add_callback(lua, "getColorFromString", function(color:String) return FlxColor.fromString(color));

		Lua_helper.add_callback(lua, "getColorFromHex", function(color:String) {
			// Legacy version included #, 0x, and 0xFF since Std.parseInt() was used instead.
			if (color.startsWith("0xFF")) {
				color = color.substr(4); // Remove "0xFF"
			}else{
				var regex = new EReg("^#|^0x", "");
				color = regex.replace(color, "");
			}
			
			return FlxColor.fromString('#$color');
		});

		// precaching
		Lua_helper.add_callback(lua, "addCharacterToList", function(name:String, type:String) {
			var charType:Int = 0;
			switch(type.toLowerCase()) {
				case 'dad': charType = 1;
				case 'gf' | 'girlfriend': charType = 2;
			}
			game.addCharacterToList(name, charType);
		});
		Lua_helper.add_callback(lua, "precacheImage", function(name:String, ?allowGPU:Bool = true) {
			if (this.scriptType.toLowerCase() == "modpack" && name != null && name.length > 0){
				ModpackAssetRegistry.instance.addAsset("images", name);
				return;
			}

			Paths.image(name, allowGPU);
		});
		Lua_helper.add_callback(lua, "precacheSound", function(name:String) {
			if (this.scriptType.toLowerCase() == "modpack" && name != null && name.length > 0){
				ModpackAssetRegistry.instance.addAsset("sounds", name);
				return;
			}

			Paths.sound(name);
		});
		Lua_helper.add_callback(lua, "precacheMusic", function(name:String) {
			Paths.music(name);
		});

		// others
		Lua_helper.add_callback(lua, "triggerEvent", function(name:String, ?value1:String = '', ?value2:String = '', ?value3:String = '') {
			if (this.scriptType.toLowerCase() == "modpack"){
				if (FileSystem.exists(Paths.modFolders('custom_events/$name.txt'))){
					ModpackAssetRegistry.instance.addAsset("", 'custom_events/$name.txt');
				}
				
				if (FileSystem.exists(Paths.modFolders('custom_events/$name.lua'))){
					ModpackAssetRegistry.instance.addAsset("", 'custom_events/$name.lua');
				}

				return true;
			}

			game.triggerEvent(name, value1, value2, value3, Conductor.songPosition);
			//trace('Triggered event: ' + name + ', ' + value1 + ', ' + value2, ', ' + value3);
			return true;
		});

		Lua_helper.add_callback(lua, "startCountdown", function() {
			game.startCountdown();
			return true;
		});
		Lua_helper.add_callback(lua, "endSong", function() {
			game.KillNotes();
			game.endSong();
			return true;
		});
		Lua_helper.add_callback(lua, "restartSong", function(?skipTransition:Bool = false) {
			game.persistentUpdate = false;
			FlxG.camera.followLerp = 0;
			PauseSubState.restartSong(skipTransition);
			return true;
		});
		Lua_helper.add_callback(lua, "exitSong", function(?skipTransition:Bool = false) {
			if(skipTransition)
			{
				FlxTransitionableState.skipNextTransIn = true;
				FlxTransitionableState.skipNextTransOut = true;
			}

			if(PlayState.isStoryMode)
				MusicBeatState.switchState(new StoryMenuState());
			else
				MusicBeatState.switchState(new FreeplayState());

			#if DISCORD_ALLOWED DiscordClient.resetClientID(); #end

			// FlxG.sound.playMusic(Paths.music('freakyMenu'));
			PlayState.changedDifficulty = false;
			PlayState.chartingMode = false;
			game.transitioning = true;
			FlxG.camera.followLerp = 0;
			Mods.loadTopMod();
			return true;
		});
		Lua_helper.add_callback(lua, "getSongPosition", function() {
			return Conductor.songPosition;
		});
		Lua_helper.add_callback(lua, "getCharacterImage", function(characterName:String, ?type:String="sprite") {
			var char = CoolUtil.getCharacterFile(characterName);
			var name:String = 'icons/' + char.healthicon;
			if(!Paths.fileExists('images/' + name + '.png', IMAGE)) name = 'icons/icon-' + char.healthicon; //Older versions of betadciu/psych engine's support
			if(!Paths.fileExists('images/' + name + '.png', IMAGE)) name = 'icons/icon-face'; //Prevents crash from missing icon

			switch(type.toLowerCase()) {
				case "sprite": return char.image;
				case "icon": return name;
				default:
					luaTrace('getCharacterImage: invalid type!', false, false, FlxColor.RED);
					return null;
			}
		});
		Lua_helper.add_callback(lua, "getCharacterX", function(type:String) {
			var char:Character = game.modchartCharacters.get(type);

			switch(type.toLowerCase()) {
				case 'dad' | 'opponent':
					return game.dad.x;
				case 'gf' | 'girlfriend':
					return game.gf.x;
				case 'boyfriend' | 'bf' | 'player':
					return game.boyfriend.x;
				default:
					return char.x;
			}
		});
		Lua_helper.add_callback(lua, "setCharacterX", function(type:String, value:Float) {
			var char:Character = game.modchartCharacters.get(type);

			switch(type.toLowerCase()) {
				case 'dad' | 'opponent':
					game.dad.x = value;
				case 'gf' | 'girlfriend':
					game.gf.x = value;
				case 'boyfriend' | 'bf' | 'player':
					game.boyfriend.x = value;
				default:
					char.x = value;
			}
		});
		Lua_helper.add_callback(lua, "getCharacterY", function(type:String) {
			var char:Character = game.modchartCharacters.get(type);

			switch(type.toLowerCase()) {
				case 'dad' | 'opponent':
					return game.dad.y;
				case 'gf' | 'girlfriend':
					return game.gf.y;
				case 'boyfriend' | 'bf' | 'player':
					return game.boyfriend.y;
				default:
					return char.y;
			}
		});
		Lua_helper.add_callback(lua, "setCharacterY", function(type:String, value:Float) {
			var char:Character = game.modchartCharacters.get(type);

			switch(type.toLowerCase()) {
				case 'dad' | 'opponent':
					game.dad.y = value;
				case 'gf' | 'girlfriend':
					game.gf.y = value;
				case 'boyfriend' | 'bf' | 'player':
					game.boyfriend.y = value;
				default:
					char.y = value;
			}
		});
		Lua_helper.add_callback(lua, "cameraSetTarget", function(target:String) {
			switch(target.trim().toLowerCase())
			{
				case 'gf', 'girlfriend':
					game.moveCameraToGirlfriend();
				case 'dad', 'opponent':
					game.moveCamera(true);
				case "boyfriend", 'bf', 'player':
					game.moveCamera(false);
				default:
					game.moveCameraToLuaCharacter(target);
			}
		});

		Lua_helper.add_callback(lua, "setCameraScroll", function(x:Float, y:Float) FlxG.camera.scroll.set(x - FlxG.width/2, y - FlxG.height/2));
		Lua_helper.add_callback(lua, "setCameraFollowPoint", function(x:Float, y:Float) game.camFollow.setPosition(x, y));
		Lua_helper.add_callback(lua, "addCameraScroll", function(?x:Float = 0, ?y:Float = 0) FlxG.camera.scroll.add(x, y));
		Lua_helper.add_callback(lua, "addCameraFollowPoint", function(?x:Float = 0, ?y:Float = 0) {
			game.camFollow.x += x;
			game.camFollow.y += y;
		});
		Lua_helper.add_callback(lua, "getCameraScrollX", () -> FlxG.camera.scroll.x + FlxG.width/2);
		Lua_helper.add_callback(lua, "getCameraScrollY", () -> FlxG.camera.scroll.y + FlxG.height/2);
		Lua_helper.add_callback(lua, "getCameraFollowX", () -> game.camFollow.x);
		Lua_helper.add_callback(lua, "getCameraFollowY", () -> game.camFollow.y);

		Lua_helper.add_callback(lua, "cameraShake", function(camera:String, intensity:Float, duration:Float) {
			if (game == null){
				duration = duration / game.playbackRate;	
			}
			LuaUtils.cameraFromString(camera).shake(intensity, duration);
		});

		Lua_helper.add_callback(lua, "cameraFlash", function(camera:String, color:String, duration:Float,forced:Bool) {
			if (game == null){
				duration = duration / game.playbackRate;	
			}

			LuaUtils.cameraFromString(camera).flash(CoolUtil.colorFromString(color), duration, null, forced);
		});
		Lua_helper.add_callback(lua, "cameraFade", function(camera:String, color:String, duration:Float, forced:Bool, ?fadeOut:Bool = false) {
			if (game == null){
				duration = duration / game.playbackRate;	
			}
			
			LuaUtils.cameraFromString(camera).fade(CoolUtil.colorFromString(color), duration, fadeOut, null, forced);
		});
		Lua_helper.add_callback(lua,"cameraSnap", function(camera:String, x:Float, y:Float) {
			game.isCameraOnForcedPos = true;
			
			var camPosition:FlxObject = new FlxObject(0, 0, 1, 1);
			camPosition.setPosition(x, y);
			LuaUtils.cameraFromString(camera).focusOn(camPosition.getPosition());
		});
		Lua_helper.add_callback(lua,"getMapLength", function(obj:String) {
			var killMe:Array<String> = obj.split('.');
			var shit:Map<String, Dynamic> = Reflect.getProperty(LuaUtils.getTargetInstance(), obj);

			if(killMe.length > 1)
			{
				shit = Reflect.getProperty(Type.resolveClass(killMe[0]), killMe[1]);

				if (shit == null)
					shit = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(killMe), killMe[killMe.length-1]);
			}
	
			var daArray:Array<String> = [];

			for (key in shit.keys())
				daArray.push(key);
			
			return daArray.length;
		});
		Lua_helper.add_callback(lua,"getMapKeys", function(obj:String, ?getValue:Bool = false) {
			var killMe:Array<String> = obj.split('.');
			var shit:Map<String, Dynamic> = Reflect.getProperty(LuaUtils.getTargetInstance(), obj);

			if(killMe.length > 1)
			{
				shit = Reflect.getProperty(Type.resolveClass(killMe[0]), killMe[1]);

				if (shit == null)
					shit = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(killMe), killMe[killMe.length-1]);
			}

			var daArray:Array<String> = [];

			for (key in shit.keys())
				daArray.push(key);

			if (getValue)
			{
				for (i in 0...daArray.length)
					daArray[i] = shit.get(daArray[i]);
			}
			
			return daArray;
		});
		Lua_helper.add_callback(lua,"getMapKey", function(obj:String, valName:String) {
			var killMe:Array<String> = obj.split('.');
			var shit:Map<String, Dynamic> = Reflect.getProperty(LuaUtils.getTargetInstance(), obj);

			if(killMe.length > 1)
			{
				shit = Reflect.getProperty(Type.resolveClass(killMe[0]), killMe[1]);

				if (shit == null)
					shit = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(killMe), killMe[killMe.length-1]);
			}

			return shit[valName];
		});
		Lua_helper.add_callback(lua,"setMapKey", function(obj:String, valName:String, val:Dynamic) {
			var killMe:Array<String> = obj.split('.');
			var shit:Map<String, Dynamic> = Reflect.getProperty(LuaUtils.getTargetInstance(), obj);

			if(killMe.length > 1)
			{
				shit = Reflect.getProperty(Type.resolveClass(killMe[0]), killMe[1]);

				if (shit == null)
					shit = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(killMe), killMe[killMe.length-1]);
			}

			shit[valName] = val;
		});
		Lua_helper.add_callback(lua, "setRatingPercent", function(value:Float) {
			game.ratingPercent = value;
			game.setOnScripts('rating', game.ratingPercent);
		});
		Lua_helper.add_callback(lua, "setRatingName", function(value:String) {
			game.ratingName = value;
			game.setOnScripts('ratingName', game.ratingName);
		});
		Lua_helper.add_callback(lua, "setRatingFC", function(value:String) {
			game.ratingFC = value;
			game.setOnScripts('ratingFC', game.ratingFC);
		});
		Lua_helper.add_callback(lua, "updateScoreText", function() game.updateScoreText());
		Lua_helper.add_callback(lua, "getMouseX", function(?camera:String = 'game') {
			var cam:FlxCamera = LuaUtils.cameraFromString(camera);
			return FlxG.mouse.getScreenPosition(cam).x;
		});
		Lua_helper.add_callback(lua, "getMouseY", function(?camera:String = 'game') {
			var cam:FlxCamera = LuaUtils.cameraFromString(camera);
			return FlxG.mouse.getScreenPosition(cam).y;
		});

		Lua_helper.add_callback(lua, "getMidpointX", function(variable:String) {
			var split:Array<String> = variable.split('.');
			var obj:FlxObject = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				obj = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}
			if(obj != null) return obj.getMidpoint().x;

			return 0;
		});
		Lua_helper.add_callback(lua, "getMidpointY", function(variable:String) {
			var split:Array<String> = variable.split('.');
			var obj:FlxObject = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				obj = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}
			if(obj != null) return obj.getMidpoint().y;

			return 0;
		});
		Lua_helper.add_callback(lua, "getGraphicMidpointX", function(variable:String) {
			var split:Array<String> = variable.split('.');
			var obj:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				obj = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}
			if(obj != null) return obj.getGraphicMidpoint().x;

			return 0;
		});
		Lua_helper.add_callback(lua, "getGraphicMidpointY", function(variable:String) {
			var split:Array<String> = variable.split('.');
			var obj:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				obj = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}
			if(obj != null) return obj.getGraphicMidpoint().y;

			return 0;
		});
		Lua_helper.add_callback(lua, "getScreenPositionX", function(variable:String, ?camera:String = 'game') {
			var split:Array<String> = variable.split('.');
			var obj:FlxObject = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				obj = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}
			if(obj != null) return obj.getScreenPosition(LuaUtils.cameraFromString(camera)).x;

			return 0;
		});
		Lua_helper.add_callback(lua, "getScreenPositionY", function(variable:String, ?camera:String = 'game') {
			var split:Array<String> = variable.split('.');
			var obj:FlxObject = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				obj = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}
			if(obj != null) return obj.getScreenPosition(LuaUtils.cameraFromString(camera)).y;

			return 0;
		});
		Lua_helper.add_callback(lua, "characterDance", function(character:String) {
			if (game != null){
				switch(character.toLowerCase()) {
					case 'dad': game.dad.dance();
					case 'gf' | 'girlfriend': if(game.gf != null) game.gf.dance();
					case 'bf' | 'boyfriend': game.boyfriend.dance();
					default: if(game.modchartCharacters.exists(character)) game.modchartCharacters.get(character).dance();
				}
			}
		});

		Lua_helper.add_callback(lua, "makeLuaSprite", function(tag:String, ?image:String = null, ?x:Float = 0, ?y:Float = 0) {
			if (this.scriptType.toLowerCase() == "modpack" && image != null && image.length > 0){
				ModpackAssetRegistry.instance.addAsset("images", image);
				return;
			}

			tag = tag.replace('.', '');
			LuaUtils.destroyObject(tag);
			// var leSprite:ModchartSprite = new ModchartSprite(x, y);
			var leSprite:FunkinSprite = new FunkinSprite(x, y, null);
			if(image != null && image.length > 0)
			{
				leSprite.loadGraphic(Paths.image(image));
			}

			var variables = MusicBeatState.getVariables();
			variables.set(tag, leSprite);

			switch(this.scriptType.toLowerCase()){
				case "stage":
					if (!variables.exists("stageVariables")){
						variables.set("stageVariables", new Map<String, FlxSprite>());
					}
		
					var stageVars = variables.get("stageVariables");
					stageVars.set(tag, leSprite);
				case "stagecamera":
					if (!variables.exists("stageCameraVariables")){
						variables.set("stageCameraVariables", new Map<String, FlxSprite>());
					}

					var stageVars = variables.get("stageCameraVariables");
					stageVars.set(tag, leSprite);
			}

			leSprite.antialiasing = ClientPrefs.data.antialiasing;
			leSprite.active = true;
		});
		Lua_helper.add_callback(lua, "makeAnimatedLuaSprite", function(tag:String, ?image:String = null, ?x:Float = 0, ?y:Float = 0, ?spriteType:String = 'auto') {
			if (this.scriptType.toLowerCase() == "modpack" && image != null && image.length > 0){
				ModpackAssetRegistry.instance.addAsset("images", image);
				return;
			}
			
			tag = tag.replace('.', '');
			LuaUtils.destroyObject(tag);
			// var leSprite:ModchartSprite = new ModchartSprite(x, y);
			var leSprite:FunkinSprite = new FunkinSprite(x, y, null);

			if(image != null && image.length > 0)
			{
				LuaUtils.loadFrames(leSprite, image, spriteType);
			}

			var variables = MusicBeatState.getVariables();
			variables.set(tag, leSprite);

			switch(this.scriptType.toLowerCase()){
				case "stage":
					if (!variables.exists("stageVariables")){
						variables.set("stageVariables", new Map<String, FlxSprite>());
					}
		
					var stageVars = variables.get("stageVariables");
					stageVars.set(tag, leSprite);
				case "stagecamera":
					if (!variables.exists("stageCameraVariables")){
						variables.set("stageCameraVariables", new Map<String, FlxSprite>());
					}

					var stageVars = variables.get("stageCameraVariables");
					stageVars.set(tag, leSprite);
			}

			leSprite.antialiasing = ClientPrefs.data.antialiasing;
		});
		Lua_helper.add_callback(lua, "makeLuaBackdrop", function(tag:String, ?image:String = null, ?spacingX:Float = 0, ?spacingY:Float = 0, ?axes:String = "XY") {
			if (this.scriptType.toLowerCase() == "modpack" && image != null && image.length > 0){
				ModpackAssetRegistry.instance.addAsset("images", image);
				return;
			}
			
			tag = tag.replace('.', '');
			LuaUtils.destroyObject(tag);
			var leSprite:FlxBackdrop = new FlxBackdrop("", FlxAxes.fromString(axes), Std.int(spacingX), Std.int(spacingY));
			if(image != null && image.length > 0)
			{
				leSprite.loadGraphic(Paths.image(image));
			}

			var variables = MusicBeatState.getVariables();
			variables.set(tag, leSprite);

			switch(this.scriptType.toLowerCase()){
				case "stage":
					if (!variables.exists("stageVariables")){
						variables.set("stageVariables", new Map<String, FlxSprite>());
					}
		
					var stageVars = variables.get("stageVariables");
					stageVars.set(tag, leSprite);
				case "stagecamera":
					if (!variables.exists("stageCameraVariables")){
						variables.set("stageCameraVariables", new Map<String, FlxSprite>());
					}

					var stageVars = variables.get("stageCameraVariables");
					stageVars.set(tag, leSprite);
			}

			leSprite.active = true;
		});
		// still doesn't work yet so yeah.
		Lua_helper.add_callback(lua, "makeLuaTiledSprite", function(tag:String, ?image:String = null, ?width:Float = 0, ?height:Float = 0, ?repeatX:Bool = true, ?repeatY:Bool = true) {
			if (scriptType.toLowerCase() == "modpack" && image != null && image.length > 0){
				ModpackAssetRegistry.instance.addAsset("images", image);
				return;
			}
			
			tag = tag.replace('.', '');
			LuaUtils.destroyObject(tag);

			var daImage:Dynamic = null;

			if(image != null && image.length > 0)
			{
				daImage = Paths.image(image);
			}

			var leSprite:FlxTiledSprite = new FlxTiledSprite(daImage, width, height, repeatX, repeatY);
			var variables = MusicBeatState.getVariables();
			variables.set(tag, leSprite);

			switch(scriptType.toLowerCase()){
				case "stage":
					if (!variables.exists("stageVariables")){
						variables.set("stageVariables", new Map<String, FlxSprite>());
					}
		
					var stageVars = variables.get("stageVariables");
					stageVars.set(tag, leSprite);
				case "stagecamera":
					if (!variables.exists("stageCameraVariables")){
						variables.set("stageCameraVariables", new Map<String, FlxSprite>());
					}

					var stageVars = variables.get("stageCameraVariables");
					stageVars.set(tag, leSprite);
			}

			leSprite.active = true;
		});
		Lua_helper.add_callback(lua, "makeAnimatedLuaBackdrop", function(tag:String, ?image:String = null, ?x:Float = 0, ?y:Float = 0, ?axes:String = "XY", ?spriteType:String = 'auto') {
			if (this.scriptType.toLowerCase() == "modpack" && image != null && image.length > 0){
				ModpackAssetRegistry.instance.addAsset("images", image);
				return;
			}
			
			tag = tag.replace('.', '');
			LuaUtils.destroyObject(tag);
			var leSprite:FlxBackdrop = new FlxBackdrop("", FlxAxes.fromString(axes), Std.int(x), Std.int(y));
			if(image != null && image.length > 0)
			{
				LuaUtils.loadFrames(leSprite, image, spriteType);
			}

			var variables = MusicBeatState.getVariables();
			variables.set(tag, leSprite);

			switch(this.scriptType.toLowerCase()){
				case "stage":
					if (!variables.exists("stageVariables")){
						variables.set("stageVariables", new Map<String, FlxSprite>());
					}
		
					var stageVars = variables.get("stageVariables");
					stageVars.set(tag, leSprite);
				case "stagecamera":
					if (!variables.exists("stageCameraVariables")){
						variables.set("stageCameraVariables", new Map<String, FlxSprite>());
					}

					var stageVars = variables.get("stageCameraVariables");
					stageVars.set(tag, leSprite);
			}

			leSprite.active = true;
		});
		Lua_helper.add_callback(lua, "makeVideoSprite", function(tag:String, videoFile:String, ?x:Float, ?y:Float, ?camera:String="camGame", ?shouldLoop:Bool=false, ?muted:Bool=true) {
			// I hate you FlxVideoSprite....
			#if VIDEOS_ALLOWED
			if (this.scriptType.toLowerCase() == "modpack"){
				ModpackAssetRegistry.instance.addAsset("videos", videoFile);
				return;
			}

			var variables = MusicBeatState.getVariables();
			tag = tag.replace('.', '');
			LuaUtils.destroyObject(tag);
			var leVSprite:PsychVideoSprite = null;
			if(FileSystem.exists(Paths.video(videoFile)) && videoFile != null && videoFile.length > 0) {

				leVSprite = new PsychVideoSprite();
				leVSprite.addCallback('onFormat',()->{
					leVSprite.setPosition(x,y);
					leVSprite.cameras = [LuaUtils.cameraFromString(camera)];
				});
				leVSprite.addCallback('onEnd',()->{
					if (variables.exists(tag)) {
						variables.get(tag).destroy();
						variables.remove(tag);
					}
						
					game.callOnLuas('onVideoFinished', [tag]);
				});
				var options:Array<String> = [];
				if (shouldLoop) options.push(PsychVideoSprite.looping);
				if (muted) options.push(PsychVideoSprite.muted);

				leVSprite.load(Paths.video(videoFile), options);
				leVSprite.antialiasing = true;
				leVSprite.play();

				variables.set(tag, leVSprite);
				
				switch(this.scriptType.toLowerCase()){
					case "stage":
						if (!variables.exists("stageVariables")){
							variables.set("stageVariables", new Map<String, FlxSprite>());
						}
			
						var stageVars = variables.get("stageVariables");
						stageVars.set(tag, leVSprite);
					case "stagecamera":
						if (!variables.exists("stageCameraVariables")){
							variables.set("stageCameraVariables", new Map<String, PsychVideoSprite>());
						}

						var stageVars = variables.get("stageCameraVariables");
						stageVars.set(tag, leVSprite);
				}
			} else {
				luaTrace('makeVideoSprite: The video file "' + videoFile + '" cannot be found!', FlxColor.RED);
				return;
			}
			leVSprite.active = true;
			#else
			luaTrace('Nuh Uh!!... - Platform not supported!');
			#end
		});
		Lua_helper.add_callback(lua, "makeLuaCamera", function(tag:String, ?x:Float = 0.0, ?y:Float = 0.0, ?resX:Int = 1280, ?resY:Int = 720, ?zoom:Float = 1.0) { // creates the camera
			if (this.scriptType.toLowerCase() == "modpack"){
				return;
			}

			tag = tag.replace('.', '');
			LuaUtils.destroyObject(tag);

			var leCamera:FlxCameraEx = new FlxCameraEx(x, y, resX, resY, zoom);
			leCamera.bgColor = 0x00000000; // transparent bg for the camera

			var variables = MusicBeatState.getVariables();
			variables.set(tag, leCamera);
		});
		Lua_helper.add_callback(lua, "setupCameraFollow", function(tag:String, ?x:Float=null, ?y:Float=null) { // creates the camera follow point
			tag = tag.replace('.', '');
			LuaUtils.destroyObject(tag);

			// sets to the og camPos if it's null
			if (x == null) x = game.girlfriendCameraOffset[0] + game.gf.getGraphicMidpoint().x + game.gf.cameraPosition[0];
			if (y == null) y = game.girlfriendCameraOffset[1] + game.gf.getGraphicMidpoint().y + game.gf.cameraPosition[1];

			var leFollowPoint:FlxObject = new FlxObject();
    		leFollowPoint.setPosition(x, y);

			var variables = MusicBeatState.getVariables();
			variables.set(tag, leFollowPoint);
		});
		Lua_helper.add_callback(lua, "setCameraFollow", function(tag:String, ?followPoint:String=null, ?speed:Float=0) { // sets the follow point to the camera
			var variables = MusicBeatState.getVariables();

			var leCamera:FlxCamera = LuaUtils.getObjectDirectly(tag);
			var daFollow:FlxObject = game.getLuaObject(followPoint);
			var daSpeed:Float = speed;

			if (leCamera == null) {
				luaTrace("setCameraFollow: Camera " + tag + " doesn't exist!", false, false, FlxColor.RED);
				return;
			}

			if (daFollow == null) daFollow = game.camFollow;
			if (daSpeed == 0) daSpeed = (game.cameraSpeed*0.04) * game.playbackRate;

			leCamera.follow(daFollow, FlxCameraFollowStyle.LOCKON, daSpeed);
		});
		Lua_helper.add_callback(lua, "addLuaCamera", function(tag:String, ?copyGame:Bool=false) { // add the camera
			var leCamera:FlxCamera = game.getLuaObject(tag);
			
			if (leCamera != null)
				FlxG.cameras.add(leCamera, copyGame)
			else
				luaTrace("addLuaCamera: Camera " + tag + " doesn't exist!", false, false, FlxColor.RED);
		});
		Lua_helper.add_callback(lua, "removeLuaCamera", function(tag:String, ?destroy:Bool=false) { // add the camera
			var leCamera:FlxCamera = game.getLuaObject(tag);
			
			if (leCamera != null)
				FlxG.cameras.remove(leCamera, destroy)
			else
				luaTrace("removeLuaCamera: Camera " + tag + " doesn't exist!", false, false, FlxColor.RED);
		});

		Lua_helper.add_callback(lua, "getCameraOrder", function(camName:String) {
			var cam = LuaUtils.cameraFromString(camName);
			if (cam != null) {
				@:privateAccess
				return FlxG.cameras.list.indexOf(cam);
			}
			return -1;
		});

		Lua_helper.add_callback(lua, "setCameraOrder", function(camName:String, position:Int) {
			@:privateAccess
			var defaultCameras:Array<FlxCamera> = FlxG.cameras.defaults;
			var copiedCameras:Array<FlxCamera> = defaultCameras.slice(0, defaultCameras.length); // Need to create a copy since we remove from FlxG.cameras

			var cam = LuaUtils.cameraFromString(camName);

			if (cam != null) {
				FlxG.cameras.remove(cam, false);

				if (position < 0) position = 0;
       		 	if (position > FlxG.cameras.list.length) position = FlxG.cameras.list.length;

				var isDefault = copiedCameras.indexOf(cam) != -1;
				FlxG.cameras.insert(cam, position, isDefault);
			}

			return;
		});

		Lua_helper.add_callback(lua, "reorderCameras", function(cameraNames:Array<String>) { 
			if (this.scriptType.toLowerCase() == "modpack"){
				return;
			}
		
			@:privateAccess
			var defaultCameras:Array<FlxCamera> = FlxG.cameras.defaults;
			var copiedCameras:Array<FlxCamera> = defaultCameras.slice(0, defaultCameras.length); // Need to create a copy since we remove from FlxG.cameras

			for (camName in cameraNames) {
				var leCamera:FlxCamera = LuaUtils.cameraFromString(camName);

				if (leCamera != null){
					FlxG.cameras.remove(leCamera, false);
				}	
			}

			for (camName in cameraNames) {
			
				var leCamera:FlxCamera = LuaUtils.cameraFromString(camName);
			
				if (leCamera != null){
					@:privateAccess
					var isDefault = copiedCameras.indexOf(leCamera) != -1;
					FlxG.cameras.add(leCamera, isDefault);
				}
			}
		});
		Lua_helper.add_callback(lua, "addClipRect", function(obj:String, x:Float, y:Float, width:Float, height:Float) { // no way this shit worked without changing anything
			var killMe:Array<String> = obj.split('.');
			var object:FlxSprite = LuaUtils.getObjectDirectly(killMe[0]);

			if(killMe.length > 1) {
				object = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(killMe), killMe[killMe.length-1]);
			}

			if(object != null) {
				var swagRect = (object.clipRect != null ? object.clipRect : new FlxRect());
				swagRect.x = x;
				swagRect.y = y;
				swagRect.width = width;
				swagRect.height = height;
				
				object.clipRect = swagRect;
				return true;
			}
			luaTrace("addClipRect: Object " + obj + " doesn't exist!", false, false, FlxColor.RED);
			return false;
		});
		Lua_helper.add_callback(lua, "makeGraphic", function(obj:String, width:Int = 256, height:Int = 256, color:String = 'FFFFFF') {
			if(game.getLuaObject(obj)!=null) {
				var spr:FlxSprite = game.getLuaObject(obj);
				spr.makeGraphic(width, height, CoolUtil.colorFromString(color));
				return;
			}

			var split:Array<String> = obj.split('.');
			var spr:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				spr = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}

			if(spr != null) {
				spr.makeGraphic(width, height, CoolUtil.colorFromString(color));
				return;
			}

			luaTrace('makeGraphic: Couldnt find object: ' + obj, false, false, FlxColor.RED);
		});
		Lua_helper.add_callback(lua, "addAnimationByPrefix", function(obj:String, name:String, prefix:String, framerate:Float = 24, loop:Bool = true) {
			var obj:FlxSprite = cast LuaUtils.getObjectDirectly(obj);
			if(obj != null && obj.animation != null)
			{
				obj.animation.addByPrefix(name, prefix, framerate, loop);
				if(obj.animation.curAnim == null)
				{
					var dyn:Dynamic = cast obj;
					if(dyn.playAnim != null) dyn.playAnim(name, true);
					else dyn.animation.play(name, true);
				}
				return true;
			}
			return false;
		});

		Lua_helper.add_callback(lua, "addAnimation", function(obj:String, name:String, frames:Any, framerate:Float = 24, loop:Bool = true) {
			return LuaUtils.addAnimByIndices(obj, name, null, frames, framerate, loop);
		});

		Lua_helper.add_callback(lua, "addAnimationByIndices", function(obj:String, name:String, prefix:String, indices:Any, framerate:Float = 24, loop:Bool = false) {
			return LuaUtils.addAnimByIndices(obj, name, prefix, indices, framerate, loop);
		});

		Lua_helper.add_callback(lua, "playAnim", function(obj:String, name:String, ?forced:Bool = false, ?reverse:Bool = false, ?startFrame:Int = 0)
		{
			var obj:Dynamic = LuaUtils.getObjectDirectly(obj);
			if (obj != null){
				if(obj.playAnim != null)
				{
					obj.playAnim(name, forced, reverse, startFrame);
					return true;
				}
				else
				{
					if(obj.anim != null) obj.anim.play(name, forced, reverse, startFrame); //FlxAnimate
					else obj.animation.play(name, forced, reverse, startFrame);
					return true;
				}
			}
			return false;
		});
		Lua_helper.add_callback(lua, "addOffset", function(obj:String, anim:String, x:Float, y:Float) {
			var obj:Dynamic = LuaUtils.getObjectDirectly(obj);
			if(obj != null && obj.addOffset != null)
			{
				obj.addOffset(anim, x, y);
				return true;
			}
			return false;
		});

		Lua_helper.add_callback(lua, "setScrollFactor", function(obj:String, scrollX:Float, scrollY:Float) {
			if(game.getLuaObject(obj) != null) {
				game.getLuaObject(obj).scrollFactor.set(scrollX, scrollY);
				return;
			}

			var object:FlxObject = Reflect.getProperty(LuaUtils.getTargetInstance(), obj);
			if(object != null) {
				object.scrollFactor.set(scrollX, scrollY);
			}
		});

		Lua_helper.add_callback(lua, "objectColorTransform", function(obj:String, color:String) {
			var spr:Dynamic = LuaUtils.getObjectDirectly(obj);

			if (spr != null) {
				spr.useColorTransform = true;

				// Use CoolUtil.colorFromString which already handles hex parsing and alpha
				var parsedColor:FlxColor = CoolUtil.colorFromString(color);

				// Extract RGBA components
				var r:Int = parsedColor.red;
				var g:Int = parsedColor.green;
				var b:Int = parsedColor.blue;
				var a:Int = parsedColor.alpha;

				spr.setColorTransform(0, 0, 0, 1, r, g, b, a);
			}
		});


		Lua_helper.add_callback(lua, "inBetweenColor", function(color:String, color2:String, diff:Float, ?remove0:Bool = false) {
			var color = FlxColor.interpolate(CoolUtil.colorFromString(color), CoolUtil.colorFromString(color2), diff);
			var daColor = color.toHexString();

			if (remove0)
				daColor = daColor.substring(2);

			return daColor;
		});
		Lua_helper.add_callback(lua, "addLuaSprite", function(tag:String, ?inFront:Bool = false) {
			var mySprite:FlxSprite = MusicBeatState.getVariables().get(tag);
			if(mySprite == null) return;

			var instance = LuaUtils.getTargetInstance();
			if(inFront)
				instance.add(mySprite);
			else
			{
				if(PlayState.instance == null || !PlayState.instance.isDead)
					instance.insert(instance.members.indexOf(LuaUtils.getLowestCharacterGroup()), mySprite);
				else
					GameOverSubstate.instance.insert(GameOverSubstate.instance.members.indexOf(GameOverSubstate.instance.boyfriend), mySprite);
			}
		});
		Lua_helper.add_callback(lua, "changeCharacter", function(tag:String, character:String) {
			//game.stagesFunc(function(stage:BaseStage) stage.characterChange(tag, character)); // putting this beacuse of the function lua
			//game.callOnScripts('onCharacterChange', [tag, character]);

			switch(tag.toLowerCase().trim()) {
				case 'gf' | 'girlfriend' | "2":
					changeCharacterAuto("gf", character);
				case 'dad' | "opponent" | "1":
					changeCharacterAuto("dad", character);
				case 'boyfriend' | 'bf' | 'player' | "0":
					changeCharacterAuto("boyfriend", character);	
				default: 
					var shit:Character = game.modchartCharacters.get(tag);
					if(shit != null) makeLuaCharacter(tag, character, shit.isPlayer);
					else luaTrace("changeCharacter: " + tag + " doesn't exist!", false, false, FlxColor.RED);
					
			}

			//game.stagesFunc(function(stage:BaseStage) stage.characterChangePost(tag, character)); // putting this beacuse of the characters shaders including the function lua
			//game.callOnScripts('onCharacterChangePost', [tag, character]);
		});
		Lua_helper.add_callback(lua, "makeLuaCharacter", function(tag:String, character:String, isPlayer:Bool = false) {
			// if(this.scriptType.toLowerCase() == "stage" || this.scriptType.toLowerCase() == "stagecamera") 
			// 	luaTrace("The makeLuaCharacter can't be added in script stages!", false, false, FlxColor.RED);
			// else
				makeLuaCharacter(tag, character, isPlayer);
		});
		Lua_helper.add_callback(lua, "flipCharacterAnim", function(character:String) {
			switch(character.toLowerCase()) {
				case 'dad':
					game.dad.flipAnims();
				case 'gf' | 'girlfriend':
					game.gf.flipAnims();
				default:
					if(game.modchartCharacters.exists(character)) {
						var spr:Character = game.modchartCharacters.get(character);
						spr.flipAnims();
						return;
					}
					game.boyfriend.flipAnims();
			}
		});
		Lua_helper.add_callback(lua, "changeStage", function(id:String) {
			game.callOnScripts('onStageChange', [id]);
			game.removeStage(); // Remove current stage
			game.curStage = id; // Set new stage name
			game.stageData = StageData.getStageFile(game.curStage); 
			game.addStage();
			game.setOnScripts('curStage', game.curStage);
			game.callOnScripts('onStageChangePost', [id]);
		});
		Lua_helper.add_callback(lua, "makeHealthIcon", function(tag:String, character:String, player:Bool = false) {
			if (this.scriptType.toLowerCase() == "modpack"){
				ModpackAssetRegistry.instance.addAsset("images", 'icons/icon-'+character);
				return;
			}

			makeIcon(tag, character, player);
		});
		Lua_helper.add_callback(lua, "changeIcon", function(tag:String, character:String){
			var killMe:Array<String> = tag.split('.');
			var object:HealthIcon = LuaUtils.getObjectDirectly(killMe[0]);
			if(killMe.length > 1) {
				object = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(killMe), killMe[killMe.length-1]);
			}

			if(object != null) {
				object.changeIcon(character);
				return;
			}
			luaTrace("changeIcon: Icon " + tag + " doesn't exist!", false, false, FlxColor.RED);
		});
		Lua_helper.add_callback(lua,"characterZoom", function(id:String, zoomAmount:Float) {
			if(game.modchartCharacters.exists(id)) {
				var spr:Character = game.modchartCharacters.get(id);
				spr.setZoom(zoomAmount);
			}
			else
				LuaUtils.getObjectDirectly(id).setZoom(zoomAmount);
		});
		Lua_helper.add_callback(lua, "setGraphicSize", function(obj:String, x:Float, y:Float = 0, updateHitbox:Bool = true) {
			if(game.getLuaObject(obj)!=null) {
				var shit:FlxSprite = game.getLuaObject(obj);
				shit.setGraphicSize(x, y);
				if(updateHitbox) shit.updateHitbox();
				return;
			}

			var split:Array<String> = obj.split('.');
			var poop:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				poop = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}

			if(poop != null) {
				poop.setGraphicSize(x, y);
				if(updateHitbox) poop.updateHitbox();
				return;
			}
			luaTrace('setGraphicSize: Couldnt find object: ' + obj, false, false, FlxColor.RED);
		});
		Lua_helper.add_callback(lua, "scaleObject", function(obj:String, x:Float, y:Float, updateHitbox:Bool = true) {
			if(game != null && game.getLuaObject(obj)!=null) {
				var shit:FlxSprite = game.getLuaObject(obj);
				shit.scale.set(x, y);
				if(updateHitbox) shit.updateHitbox();
				return;
			}

			var split:Array<String> = obj.split('.');
			var poop:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				poop = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}

			if(poop != null) {
				poop.scale.set(x, y);
				if(updateHitbox) poop.updateHitbox();
				return;
			}
			luaTrace('scaleObject: Couldnt find object: ' + obj, false, false, FlxColor.RED);
		});
		Lua_helper.add_callback(lua, "updateHitbox", function(obj:String) {
			if(game != null && game.getLuaObject(obj)!=null) {
				var shit:FlxSprite = game.getLuaObject(obj);
				shit.updateHitbox();
				return;
			}

			var split:Array<String> = obj.split('.');
			var poop:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				poop = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}

			if(poop != null) {
				poop.updateHitbox();
				return;
			}
			luaTrace('updateHitbox: Couldnt find object: ' + obj, false, false, FlxColor.RED);
		});

		Lua_helper.add_callback(lua, "removeLuaSprite", function(tag:String, destroy:Bool = true, ?group:String = null) {
			var obj:FlxSprite = LuaUtils.getObjectDirectly(tag);
			if(obj == null || obj.destroy == null)
				return;
			
			var groupObj:Dynamic = null;
			if(group == null) groupObj = LuaUtils.getTargetInstance();
			else groupObj = LuaUtils.getObjectDirectly(group);

			groupObj.remove(obj, true);
			if(destroy)
			{
				MusicBeatState.getVariables().remove(tag);
				
				if (!MusicBeatState.getVariables().exists("stageVariables")){
					MusicBeatState.getVariables().set("stageVariables", new Map<String, FlxSprite>());
				}
				var stageVars = MusicBeatState.getVariables().get("stageVariables");

				// these will be helpful to remove sprites from other make lua calls
				if(stageVars.exists(tag)) stageVars.remove(tag);
				if(game.modchartCharacters.exists(tag)) game.modchartCharacters.remove(tag);
				//

				obj.destroy();
			}
		});

		Lua_helper.add_callback(lua, "luaSpriteExists", function(tag:String) {
			var obj:FlxSprite = MusicBeatState.getVariables().get(tag);
			return (obj != null && (Std.isOfType(obj, FunkinSprite) || Std.isOfType(obj, FlxBackdrop) || Std.isOfType(obj, FlxTiledSprite)));
		});
		Lua_helper.add_callback(lua, "luaBackdropExists", function(tag:String) {
			var obj:FlxSprite = MusicBeatState.getVariables().get(tag);
			return (obj != null && (Std.isOfType(obj, FlxBackdrop)));
		});
		Lua_helper.add_callback(lua, "luaTiledSpriteExists", function(tag:String) {
			var obj:FlxSprite = MusicBeatState.getVariables().get(tag);
			return (obj != null && (Std.isOfType(obj, FlxTiledSprite)));
		});
		Lua_helper.add_callback(lua, "luaCharacterExists", function(tag:String) {
			return (game.modchartCharacters.exists(tag));
		});
		Lua_helper.add_callback(lua, "luaTextExists", function(tag:String) {
			var obj:FlxText = MusicBeatState.getVariables().get(tag);
			return (obj != null && Std.isOfType(obj, FlxText));
		});
		Lua_helper.add_callback(lua, "luaSoundExists", function(tag:String) {
			var obj:FlxSound = MusicBeatState.getVariables().get('sound_$tag');
			return (obj != null && Std.isOfType(obj, FlxSound));
		});

		Lua_helper.add_callback(lua, "setHealthBarColors", function(left:String, right:String) {
			var left_color:Null<FlxColor> = null;
			var right_color:Null<FlxColor> = null;
			if (left != null && left != '')
				left_color = CoolUtil.colorFromString(left);
			if (right != null && right != '')
				right_color = CoolUtil.colorFromString(right);
			game.healthBar.setColors(left_color, right_color);
		});

		Lua_helper.add_callback(lua, "setTimeBarColors", function(left:String, right:String) {
			var left_color:Null<FlxColor> = null;
			var right_color:Null<FlxColor> = null;
			if (left != null && left != '')
				left_color = CoolUtil.colorFromString(left);
			if (right != null && right != '')
				right_color = CoolUtil.colorFromString(right);
			game.timeBar.setColors(left_color, right_color);
		});
		Lua_helper.add_callback(lua, "setBarColors", function(bar:String, left:String, right:String) {
			var left_color:Null<FlxColor> = null;
			var right_color:Null<FlxColor> = null;
			if (left != null && left != '')
				left_color = CoolUtil.colorFromString(left);
			if (right != null && right != '')
				right_color = CoolUtil.colorFromString(right);

			var daObjBar = LuaUtils.getObjectDirectly(bar);

			daObjBar.setColors(left_color, right_color);
		});
		Lua_helper.add_callback(lua, "setGradientBarColor", function(bar:String = 'timeBar', 
			left:String, right:String, 
			chunkSize:Int = 1, rotation:Int = 180, 
			showBorder:Bool = false, border:String = '000000', 
			borderSize:Int = 1, 
			filEmptyLeft:String = '000000', filEmptyRight:String = '000000') {

			var left_color:Null<FlxColor> = null;
			var right_color:Null<FlxColor> = null;

			var empty_right_color:Null<FlxColor> = null;
			var empty_left_color:Null<FlxColor> = null;

			var border_color:Null<FlxColor> = null;
			if (left != null && left != '')
				left_color = CoolUtil.colorFromString(left);
			if (right != null && right != '')
				right_color = CoolUtil.colorFromString(right);

			if (filEmptyLeft != null && filEmptyLeft != '')
				empty_left_color = CoolUtil.colorFromString(filEmptyLeft);
			if (filEmptyRight != null && filEmptyRight != '')
				empty_right_color = CoolUtil.colorFromString(filEmptyRight);

			if (border != null && border != '')
				border_color = CoolUtil.colorFromString(border);

			var objBar = LuaUtils.getObjectDirectly(bar);

			objBar.createGradientBar([empty_right_color, empty_left_color], [right_color, left_color], chunkSize, rotation, showBorder, border_color, borderSize);
		});
		Lua_helper.add_callback(lua, "setObjectCamera", function(obj:String, camera:Dynamic = 'game') {
			if (game != null){
				var real:FlxSprite = game.getLuaObject(obj);
				var realCam:Dynamic = camera;

				if (Std.isOfType(realCam, String)){
					realCam = LuaUtils.cameraFromString(camera);
				}

				if(real != null && realCam != null) {
					real.cameras = [realCam];
					return true;
				}

				var split:Array<String> = obj.split('.');
				var object:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
				if(split.length > 1) {
					object = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
				}

				if(object != null && realCam != null) {
					object.cameras = [realCam];
					return true;
				}
			}
		
			luaTrace("setObjectCamera: Object " + obj + " doesn't exist!", false, false, FlxColor.RED);
			return false;
		});
		Lua_helper.add_callback(lua, "setBlendMode", function(obj:String, blend:String = '') {
			var real:FlxSprite = game.getLuaObject(obj);
			if(real != null) {
				real.blend = LuaUtils.blendModeFromString(blend);
				return true;
			}

			var split:Array<String> = obj.split('.');
			var spr:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				spr = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}

			if(spr != null) {
				spr.blend = LuaUtils.blendModeFromString(blend);
				return true;
			}
			luaTrace("setBlendMode: Object " + obj + " doesn't exist!", false, false, FlxColor.RED);
			return false;
		});
		Lua_helper.add_callback(lua, "screenCenter", function(obj:String, ?pos:String = 'xy') {
			var spr:FlxObject = game.getLuaObject(obj);

			if(spr==null){
				var split:Array<String> = obj.split('.');
				spr = LuaUtils.getObjectDirectly(split[0]);
				if(split.length > 1) {
					spr = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
				}
			}

			if(spr != null)
			{
				switch(pos.trim().toLowerCase())
				{
					case 'x':
						spr.screenCenter(X);
						return;
					case 'y':
						spr.screenCenter(Y);
						return;
					default:
						spr.screenCenter(XY);
						return;
				}
			}
			luaTrace("screenCenter: Object " + obj + " doesn't exist!", false, false, FlxColor.RED);
		});
		Lua_helper.add_callback(lua, "objectsOverlap", function(obj1:String, obj2:String) {
			var namesArray:Array<String> = [obj1, obj2];
			var objectsArray:Array<FlxSprite> = [];
			for (i in 0...namesArray.length)
			{
				var real:FlxSprite = game.getLuaObject(namesArray[i]);
				if(real != null)
					objectsArray.push(real);
				else
					objectsArray.push(Reflect.getProperty(LuaUtils.getTargetInstance(), namesArray[i]));
			}
			return (!objectsArray.contains(null) && FlxG.overlap(objectsArray[0], objectsArray[1]));
		});
		Lua_helper.add_callback(lua, "getPixelColor", function(obj:String, x:Int, y:Int) {
			var split:Array<String> = obj.split('.');
			var spr:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				spr = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}

			if(spr != null) return spr.pixels.getPixel32(x, y);
			return FlxColor.BLACK;
		});

		// Returns the actual object itself. I modified setObjectCamera to accept the actual camera object too.
		Lua_helper.add_callback(lua, "getObjectCamera", function(obj:String) {
			var real:FlxSprite = game.getLuaObject(obj);
			
			if(real != null) {
				return real.camera;
			}

			var split:Array<String> = obj.split('.');
			var object:FlxSprite = LuaUtils.getObjectDirectly(split[0]);
			if(split.length > 1) {
				object = LuaUtils.getVarInArray(LuaUtils.getPropertyLoop(split), split[split.length-1]);
			}

			if(object != null) {
				return object.camera;
			}
			luaTrace("getObjectCamera: Object " + obj + " doesn't exist!", false, false, FlxColor.RED);
			return game.camGame;
		});

		Lua_helper.add_callback(lua, "buildTarget", function() {
			return LuaUtils.getBuildTarget();
		});

		//change individual values
		Lua_helper.add_callback(lua,"changeHue", function(id:String, hue:Int) {
			var newShader:ColorSwap = new ColorSwap();
			var shit:Dynamic = LuaUtils.getObjectDirectly(id);
			shit.shader = newShader.shader;
			newShader.hue = hue / 360;
		});
		Lua_helper.add_callback(lua,"changeSaturation", function(id:String, sat:Int) {
			var newShader:ColorSwap = new ColorSwap();
			var shit:Dynamic = LuaUtils.getObjectDirectly(id);
			shit.shader = newShader.shader;
			newShader.saturation = sat / 100;
		});
		Lua_helper.add_callback(lua,"changeBrightness", function(id:String, bright:Int) {
			var newShader:ColorSwap = new ColorSwap();
			var shit:Dynamic = LuaUtils.getObjectDirectly(id);
			shit.shader = newShader.shader;
			newShader.brightness = bright / 100;
		});
		//change as a group. you should probably use this one
		Lua_helper.add_callback(lua,"changeHSB", function(id:String, hue:Int = 0, sat:Int = 0, bright:Int = 0) {
			var newShader:ColorSwap = new ColorSwap();
		
			var shit:Dynamic = LuaUtils.getObjectDirectly(id);
			shit.shader = newShader.shader;
			newShader.hue = hue / 360;
			newShader.saturation = sat / 100;
			newShader.brightness = bright / 100;
		});
		Lua_helper.add_callback(lua,"changeGroupHue", function(obj:String, hue:Int) {
			var shit:Dynamic = Reflect.getProperty(LuaUtils.getTargetInstance(), obj);

			shit.forEach(function(thing:Dynamic)
			{
				var newShader:ColorSwap = new ColorSwap();
				newShader.hue = hue / 360;
				thing.shader = newShader.shader;
			});
		});
		Lua_helper.add_callback(lua,"changeGroupMemberHue", function(obj:String, index:Int, hue:Int) {
			var shit:Dynamic = Reflect.getProperty(LuaUtils.getTargetInstance(), obj)[index];

			if(Std.isOfType(Reflect.getProperty(LuaUtils.getTargetInstance(), obj), FlxTypedGroup))
				shit = Reflect.getProperty(LuaUtils.getTargetInstance(), obj).members[index];

			var newShader:ColorSwap = new ColorSwap();
			newShader.hue = hue / 360;
			shit.shader = newShader.shader;
		});
		Lua_helper.add_callback(lua, "startDialogue", function(dialogueFile:String, ?music:String = null) {
			var path:String;
			var songPath:String = Paths.formatToSongPath(Song.loadedSongName);
			#if TRANSLATIONS_ALLOWED
			path = Paths.getPath('data/$songPath/${dialogueFile}_${ClientPrefs.data.language}.json', TEXT);
			#if MODS_ALLOWED
			if(!FileSystem.exists(path))
			#else
			if(!Assets.exists(path, TEXT))
			#end
			#end
				path = Paths.getPath('data/$songPath/$dialogueFile.json', TEXT);

			luaTrace('startDialogue: Trying to load dialogue: ' + path);

			#if MODS_ALLOWED
			if(FileSystem.exists(path))
			#else
			if(Assets.exists(path, TEXT))
			#end
			{
				var shit:DialogueFile = DialogueBoxPsych.parseDialogue(path);
				if(shit.dialogue.length > 0)
				{
					game.startDialogue(shit, music);
					luaTrace('startDialogue: Successfully loaded dialogue', false, false, FlxColor.GREEN);
					return true;
				}
				else luaTrace('startDialogue: Your dialogue file is badly formatted!', false, false, FlxColor.RED);
			}
			else
			{
				luaTrace('startDialogue: Dialogue file not found', false, false, FlxColor.RED);
				if(game.endingSong)
					game.endSong();
				else
					game.startCountdown();
			}
			return false;
		});
		Lua_helper.add_callback(lua, "startVideo", function(videoFile:String, ?canSkip:Bool = true, ?forMidSong:Bool = false, ?shouldLoop:Bool = false, ?playOnLoad:Bool = true) {
			#if VIDEOS_ALLOWED
			if(FileSystem.exists(Paths.video(videoFile)))
			{
				if (this.scriptType.toLowerCase() == "modpack"){
					ModpackAssetRegistry.instance.addAsset("videos", videoFile);
					return true;
				}

				if(game.videoCutscene != null)
				{
					game.remove(game.videoCutscene);
					game.videoCutscene.destroy();
				}
				game.videoCutscene = game.startVideo(videoFile, forMidSong, canSkip, shouldLoop, playOnLoad);
				return true;
			}
			else
			{
				luaTrace('startVideo: Video file not found: ' + videoFile, false, false, FlxColor.RED);
			}
			return false;

			#else
			PlayState.instance.inCutscene = true;
			new FlxTimer().start(0.1, function(tmr:FlxTimer)
			{
				PlayState.instance.inCutscene = false;
				if(game.endingSong)
					game.endSong();
				else
					game.startCountdown();
			});
			return true;
			#end
		});

		Lua_helper.add_callback(lua, "playMusic", function(sound:String, ?volume:Float = 1, ?loop:Bool = false) {
			FlxG.sound.playMusic(Paths.music(sound), volume, loop);
		});
		Lua_helper.add_callback(lua, "playSound", function(sound:String, ?volume:Float = 1, ?tag:String = null, ?loop:Bool = false) {
			if (this.scriptType.toLowerCase() == "modpack" && sound != null && sound.length > 0){
				ModpackAssetRegistry.instance.addAsset("sounds", sound);
				return null;
			}

			if(tag != null && tag.length > 0)
			{
				var originalTag:String = tag;
				tag = LuaUtils.formatVariable('sound_$tag');
				var variables = MusicBeatState.getVariables();
				var oldSnd = variables.get(tag);
				if(oldSnd != null)
				{
					oldSnd.stop();
					oldSnd.destroy();
				}

				variables.set(tag, FlxG.sound.play(Paths.sound(sound), volume, loop, null, true, function()
				{
					if(!loop) variables.remove(tag);
					if(game != null) game.callOnLuas('onSoundFinished', [originalTag]);
				}));
				return tag;
			}
			FlxG.sound.play(Paths.sound(sound), volume);
			return null;
		});
		Lua_helper.add_callback(lua, "stopSound", function(tag:String) {
			if(tag == null || tag.length < 1)
			{
				if(FlxG.sound.music != null)
					FlxG.sound.music.stop();
			}
			else
			{
				tag = LuaUtils.formatVariable('sound_$tag');
				var variables = MusicBeatState.getVariables();
				var snd:FlxSound = variables.get(tag);
				if(snd != null)
				{
					snd.stop();
					variables.remove(tag);
				}
			}
		});
		Lua_helper.add_callback(lua, "pauseSound", function(tag:String) {
			if(tag == null || tag.length < 1)
			{
				if(FlxG.sound.music != null)
					FlxG.sound.music.pause();
			}
			else
			{
				tag = LuaUtils.formatVariable('sound_$tag');
				var snd:FlxSound = MusicBeatState.getVariables().get(tag);
				if(snd != null) snd.pause();
			}
		});
		Lua_helper.add_callback(lua, "resumeSound", function(tag:String) {
			if(tag == null || tag.length < 1)
			{
				if(FlxG.sound.music != null)
					FlxG.sound.music.play();
			}
			else
			{
				tag = LuaUtils.formatVariable('sound_$tag');
				var snd:FlxSound = MusicBeatState.getVariables().get(tag);
				if(snd != null) snd.play();
			}
		});
		Lua_helper.add_callback(lua, "soundFadeIn", function(tag:String, duration:Float, fromValue:Float = 0, toValue:Float = 1) {
			if (game == null){
				duration = duration / game.playbackRate;	
			}

			if(tag == null || tag.length < 1)
			{
				if(FlxG.sound.music != null)
					FlxG.sound.music.fadeIn(duration, fromValue, toValue);
			}
			else
			{
				tag = LuaUtils.formatVariable('sound_$tag');
				var snd:FlxSound = MusicBeatState.getVariables().get(tag);
				if(snd != null)
					snd.fadeIn(duration, fromValue, toValue);
			}
		});
		Lua_helper.add_callback(lua, "soundFadeOut", function(tag:String, duration:Float, toValue:Float = 0) {
			if (game == null){
				duration = duration / game.playbackRate;	
			}
			
			if(tag == null || tag.length < 1)
			{
				if(FlxG.sound.music != null)
					FlxG.sound.music.fadeOut(duration, toValue);
			}
			else
			{
				tag = LuaUtils.formatVariable('sound_$tag');
				var snd:FlxSound = MusicBeatState.getVariables().get(tag);
				if(snd != null)
					snd.fadeOut(duration, toValue);
			}
		});
		Lua_helper.add_callback(lua, "soundFadeCancel", function(tag:String) {
			if(tag == null || tag.length < 1)
			{
				if(FlxG.sound.music != null && FlxG.sound.music.fadeTween != null)
					FlxG.sound.music.fadeTween.cancel();
			}
			else
			{
				tag = LuaUtils.formatVariable('sound_$tag');
				var snd:FlxSound = MusicBeatState.getVariables().get(tag);
				if(snd != null && snd.fadeTween != null)
					snd.fadeTween.cancel();
			}
		});
		Lua_helper.add_callback(lua, "getSoundVolume", function(tag:String) {
			if(tag == null || tag.length < 1)
			{
				if(FlxG.sound.music != null)
					return FlxG.sound.music.volume;
			}
			else
			{
				tag = LuaUtils.formatVariable('sound_$tag');
				var snd:FlxSound = MusicBeatState.getVariables().get(tag);
				if(snd != null) return snd.volume;
			}
			return 0;
		});
		Lua_helper.add_callback(lua, "setSoundVolume", function(tag:String, value:Float) {
			if(tag == null || tag.length < 1)
			{
				tag = LuaUtils.formatVariable('sound_$tag');
				if(FlxG.sound.music != null)
				{
					FlxG.sound.music.volume = value;
					return;
				}
			}
			else
			{
				tag = LuaUtils.formatVariable('sound_$tag');
				var snd:FlxSound = MusicBeatState.getVariables().get(tag);
				if(snd != null) snd.volume = value;
			}
		});
		Lua_helper.add_callback(lua, "getSoundTime", function(tag:String) {
			if(tag == null || tag.length < 1)
			{
				return FlxG.sound.music != null ? FlxG.sound.music.time : 0;
			}
			tag = LuaUtils.formatVariable('sound_$tag');
			var snd:FlxSound = MusicBeatState.getVariables().get(tag);
			return snd != null ? snd.time : 0;
		});
		Lua_helper.add_callback(lua, "setSoundTime", function(tag:String, value:Float) {
			if(tag == null || tag.length < 1)
			{
				if(FlxG.sound.music != null)
				{
					FlxG.sound.music.time = value;
					return;
				}
			}
			else
			{
				tag = LuaUtils.formatVariable('sound_$tag');
				var snd:FlxSound = MusicBeatState.getVariables().get(tag);
				if(snd != null) snd.time = value;
			}
		});
		Lua_helper.add_callback(lua, "getSoundPitch", function(tag:String) {
			#if FLX_PITCH
			tag = LuaUtils.formatVariable('sound_$tag');
			var snd:FlxSound = MusicBeatState.getVariables().get(tag);
			return snd != null ? snd.pitch : 1;
			#else
			luaTrace("getSoundPitch: Sound Pitch is not supported on this platform!", false, false, FlxColor.RED);
			return 1;
			#end
		});
		Lua_helper.add_callback(lua, "setSoundPitch", function(tag:String, value:Float, ?doPause:Bool = false) {
			#if FLX_PITCH
			tag = LuaUtils.formatVariable('sound_$tag');
			var snd:FlxSound = MusicBeatState.getVariables().get(tag);
			if(snd != null)
			{
				var wasResumed:Bool = snd.playing;
				if (doPause) snd.pause();
				snd.pitch = value;
				if (doPause && wasResumed) snd.play();
			}
			
			if(tag == null || tag.length < 1)
			{
				if(FlxG.sound.music != null)
				{
					var wasResumed:Bool = FlxG.sound.music.playing;
					if (doPause) FlxG.sound.music.pause();
					FlxG.sound.music.pitch = value;
					if (doPause && wasResumed) FlxG.sound.music.play();
					return;
				}
			}
			else
			{
				var snd:FlxSound = MusicBeatState.getVariables().get(tag);
				if(snd != null)
				{
					var wasResumed:Bool = snd.playing;
					if (doPause) snd.pause();
					snd.pitch = value;
					if (doPause && wasResumed) snd.play();
				}
			}
			#else
			luaTrace("setSoundPitch: Sound Pitch is not supported on this platform!", false, false, FlxColor.RED);
			#end
		});

		// mod settings
		addLocalCallback("getModSetting", function(saveTag:String, ?modName:String = null) {
			#if MODS_ALLOWED
			if(modName == null)
			{
				if(this.modFolder == null)
				{
					FunkinLua.luaTrace('getModSetting: Argument #2 is null and script is not inside a packed Mod folder!', false, false, FlxColor.RED);
					return null;
				}
				modName = this.modFolder;
			}
			return LuaUtils.getModSetting(saveTag, modName);
			#else
			luaTrace("getModSetting: Mods are disabled in this build!", false, false, FlxColor.RED);
			#end
		});
		//

		Lua_helper.add_callback(lua, "Paths", function(type:String, tag:String):Dynamic {
			switch(type.toLowerCase()) { // adding the others later... if i don't forget about it...
				case 'image': return Paths.image(Std.string(tag));
				case 'sound': return Paths.sound(Std.string(tag));
				case 'music': return Paths.music(Std.string(tag));
				case 'font': return Paths.font(Std.string(tag));
				default: 
					luaTrace('Paths: invalid type!', false, false, FlxColor.RED);
					return null;
			}
		});

		Lua_helper.add_callback(lua, "debugPrint", function(text:Dynamic = '', color:String = 'WHITE') PlayState.instance.addTextToDebug(text, CoolUtil.colorFromString(color)));

		addLocalCallback("close", function() {
			closed = true;
			trace('Closing script $scriptName');
			return closed;
		});

		#if DISCORD_ALLOWED DiscordClient.addLuaCallbacks(lua); #end
		#if ACHIEVEMENTS_ALLOWED Achievements.addLuaCallbacks(lua); #end
		#if TRANSLATIONS_ALLOWED Language.addLuaCallbacks(lua); #end
		HScript.implement(this);
		FlxAnimateFunctions.implement(this);
		ReflectionFunctions.implement(this);
		TextFunctions.implement(this);
		TweenFunctions.implement(this);
		ExtraFunctions.implement(this);
		CustomSubstate.implement(this);
		ShaderFunctions.implement(this);
		DeprecatedFunctions.implement(this);
		SpriteGroupFunctions.implement(this);

		for (name => func in customFunctions)
		{
			if(func != null)
				Lua_helper.add_callback(lua, name, func);
		}

		try{
			var isString:Bool = !FileSystem.exists(scriptName);
			var result:Dynamic = null;
			if(!isString)
				result = LuaL.dofile(lua, scriptName);
			else
				result = LuaL.dostring(lua, scriptName);

			var resultStr:String = Lua.tostring(lua, result);
			if(resultStr != null && result != 0) {
				trace(resultStr);
				#if windows
				lime.app.Application.current.window.alert(resultStr, 'Error on lua script!');
				#else
				luaTrace('$scriptName\n$resultStr', true, false, FlxColor.RED);
				#end
				lua = null;
				return;
			}
			if(isString) scriptName = 'unknown';
		} catch(e:Dynamic) {
			trace(e);
			return;
		}
		trace('Lua script loaded:' + scriptName);

		
		call('onCreate', []);

		if (scriptType != "modpack"){
			scriptType = ""; // Idk if this breaks anything but it fixes that one bug where anything added after switching stages gets incorrectly placed in stageVariables. EDIT: It broke something
		}
	}

	//main
	public var lastCalledFunction:String = '';
	public static var lastCalledScript:FunkinLua = null;
	public function call(func:String, args:Array<Dynamic>):Dynamic {
		if(closed) return LuaUtils.Function_Continue;

		lastCalledFunction = func;
		lastCalledScript = this;
		try {
			if(lua == null) return LuaUtils.Function_Continue;

			Lua.getglobal(lua, func);
			var type:Int = Lua.type(lua, -1);

			if (type != Lua.LUA_TFUNCTION) {
				if (type > Lua.LUA_TNIL)
					luaTrace("ERROR (" + func + "): attempt to call a " + LuaUtils.typeToString(type) + " value", false, false, FlxColor.RED);

				Lua.pop(lua, 1);
				return LuaUtils.Function_Continue;
			}

			for (arg in args) Convert.toLua(lua, arg);
			var status:Int = Lua.pcall(lua, args.length, 1, 0);

			// Checks if it's not successful, then show a error.
			if (status != Lua.LUA_OK) {
				var error:String = getErrorMessage(status);
				luaTrace("ERROR (" + func + "): " + error, false, false, FlxColor.RED);
				return LuaUtils.Function_Continue;
			}

			// If successful, pass and then return the result.
			var result:Dynamic = cast Convert.fromLua(lua, -1);
			if (result == null) result = LuaUtils.Function_Continue;

			Lua.pop(lua, 1);
			if(closed) stop();
			return result;
		}
		catch (e:Dynamic) {
			trace(e);
		}
		return LuaUtils.Function_Continue;
	}

	public function set(variable:String, data:Dynamic) {
		if(lua == null) {
			return;
		}

		Convert.toLua(lua, data);
		Lua.setglobal(lua, variable);
	}

	public function stop() {
		closed = true;

		if(lua == null) {
			return;
		}
		Lua.close(lua);
		lua = null;
		#if HSCRIPT_ALLOWED
		if(hscript != null)
		{
			hscript.destroy();
			hscript = null;
		}
		#end
	}

	function doFunction(id:String, ?val1:Dynamic, ?val2:Dynamic, ?val3:Dynamic, ?val4:Dynamic) {
		//this is dumb but idk how else to do it and i don't wanna make multiple functions for different playstate functions so yeah.
		switch (id)
		{
			case 'startCountdown': PlayState.instance.startCountdown();
			case 'resyncVocals': PlayState.instance.resyncVocals();	
			case 'doTimeTravel': PlayState.instance.doTimeTravel(val1, val2);		
			case 'uncacheImage': Paths.clearAssetFromMemory(val1, 'image');	
			case 'uncacheSound': Paths.clearAssetFromMemory(val1, 'sound');			
			case 'cacheImage': Paths.image(val1, ClientPrefs.data.cacheOnGPU);
		}
	}

	public static function luaTrace(text:String, ignoreCheck:Bool = false, deprecated:Bool = false, color:FlxColor = FlxColor.WHITE) {
		if(ignoreCheck || getBool('luaDebugMode')) {
			if(deprecated && !getBool('luaDeprecatedWarnings')) {
				return;
			}
			PlayState.instance.addTextToDebug(text, color);
		}
	}

		private function convert(v : Any, type : String) : Dynamic { // I didn't write this lol
		if( Std.isOfType(v, String) && type != null ) {
		var v : String = v;
		if( type.substr(0, 4) == 'array' ) {
			if( type.substr(4) == 'float' ) {
			var array : Array<String> = v.split(',');
			var array2 : Array<Float> = new Array();

			for( vars in array ) {
				array2.push(Std.parseFloat(vars));
			}

			return array2;
			} else if( type.substr(4) == 'int' ) {
			var array : Array<String> = v.split(',');
			var array2 : Array<Int> = new Array();

			for( vars in array ) {
				array2.push(Std.parseInt(vars));
			}

			return array2;
			} else {
			var array : Array<String> = v.split(',');
			return array;
			}
		} else if( type == 'float' ) {
			return Std.parseFloat(v);
		} else if( type == 'int' ) {
			return Std.parseInt(v);
		} else if( type == 'bool' ) {
			if( v == 'true' ) {
			return true;
			} else {
			return false;
			}
		} else {
			return v;
		}
		} else {
		return v;
		}
	}

	public function get(var_name : String, type : String) : Dynamic {
		if(lua == null) {
			return false;
		}

		var result : Any = null;

		// trace('getting variable ' + var_name + ' with a type of ' + type);

		Lua.getglobal(lua, var_name);
		result = Convert.fromLua(lua,-1);
		Lua.pop(lua,1);

		if( result == null ) {
		return null;
		} else {
		var result = convert(result, type);
		//trace(var_name + ' result: ' + result);
		return result;
		}
	}

	public static function getBool(variable:String) {
		if(lastCalledScript == null) return false;

		var lua:State = lastCalledScript.lua;
		if(lua == null) return false;

		var result:String = null;
		Lua.getglobal(lua, variable);
		result = Convert.fromLua(lua, -1);
		Lua.pop(lua, 1);

		if(result == null) {
			return false;
		}
		return (result == 'true');
	}

	function findScript(scriptFile:String, ext:String = '.lua')
	{
		if(!scriptFile.endsWith(ext)) scriptFile += ext;
		var path:String = Paths.getPath(scriptFile, TEXT);
		#if MODS_ALLOWED
		if(FileSystem.exists(path))
		#else
		if(Assets.exists(path, TEXT))
		#end
		{
			return path;
		}
		#if MODS_ALLOWED
		else if(FileSystem.exists(scriptFile))
		#else
		else if(Assets.exists(scriptFile, TEXT))
		#end
		{
			return scriptFile;
		}
		return null;
	}

	public function getErrorMessage(status:Int):String {
		var v:String = Lua.tostring(lua, -1);
		Lua.pop(lua, 1);

		if (v != null) v = v.trim();
		if (v == null || v == "") {
			switch(status) {
				case Lua.LUA_ERRRUN: return "Runtime Error";
				case Lua.LUA_ERRMEM: return "Memory Allocation Error";
				case Lua.LUA_ERRERR: return "Critical Error";
			}
			return "Unknown Error";
		}

		return v;
		return null;
	}

	public function addLocalCallback(name:String, myFunction:Dynamic)
	{
		callbacks.set(name, myFunction);
		Lua_helper.add_callback(lua, name, null); //just so that it gets called
	}

	#if (!flash && sys)
	public var runtimeShaders:Map<String, Array<String>> = new Map<String, Array<String>>();
	#end

	public function initLuaShader(name:String)
	{
		if(!ClientPrefs.data.shaders) return false;

		#if (!flash && sys)
		if(runtimeShaders.exists(name))
		{
			var shaderData:Array<String> = runtimeShaders.get(name);
			if(shaderData != null && (shaderData[0] != null || shaderData[1] != null))
			{
				luaTrace('Shader $name was already initialized!');
				return true;
			}
		}

		var foldersToCheck:Array<String> = [Paths.getSharedPath('shaders/')];
		#if MODS_ALLOWED
		foldersToCheck.push(Paths.mods('shaders/'));
		if(Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			foldersToCheck.insert(0, Paths.mods(Mods.currentModDirectory + '/shaders/'));

		for(mod in Mods.getGlobalMods())
			foldersToCheck.insert(0, Paths.mods(mod + '/shaders/'));
		#end

		for (folder in foldersToCheck)
		{
			if(FileSystem.exists(folder))
			{
				var frag:String = folder + name + '.frag';
				var vert:String = folder + name + '.vert';
				var found:Bool = false;
				if(FileSystem.exists(frag))
				{
					frag = File.getContent(frag);
					found = true;
				}
				else frag = null;

				if(FileSystem.exists(vert))
				{
					vert = File.getContent(vert);
					found = true;
				}
				else vert = null;

				if(found)
				{
					runtimeShaders.set(name, [frag, vert]);
					//trace('Found shader $name!');
					return true;
				}
			}
		}
		luaTrace('Missing shader $name .frag AND .vert files!', false, false, FlxColor.RED);
		#else
		luaTrace('This platform doesn\'t support Runtime Shaders!', false, false, FlxColor.RED);
		#end
		return false;
	}

	public static function makeIcon(tag:String, character:String, isPlayer:Bool) // making it as a standalone function so i can use on other states
	{
		tag = tag.replace('.', '');
		LuaUtils.destroyObject(tag);
		var leSprite:HealthIcon = new HealthIcon(character, isPlayer);

		var variables = MusicBeatState.getVariables();
		variables.set(tag, leSprite);

		var shit:HealthIcon = variables.get(tag);
		shit.cameras = [PlayState.instance.camHUD];
		LuaUtils.getTargetInstance().add(shit);
	}
	
	public static function makeLuaCharacter(tag:String, character:String, isPlayer:Bool = false) {
		tag = tag.replace('.', '');

		final modCharMap = PlayState.instance.modchartCharacters;
		
		var charObj:Character = modCharMap.get(tag);
		var pos:FlxPoint = FlxPoint.get(0, 0);
		var animationName:String = "no way anyone have an anim name this big";
		var animationFrame:Int = 0;	

		if (charObj != null) {
			var curAnim = charObj.animation.curAnim;

			if ((charObj.isAnimateAtlas && charObj.getAnimationName().startsWith('sing')) || (!charObj.isAnimateAtlas && curAnim.name.startsWith('sing'))) {
				animationName = Std.string(curAnim.name);
				animationFrame = Std.int(curAnim.curFrame);
			}
		}

		charObj?.kill();
		charObj?.destroy();

		var newChar:Character = new Character(0, 0, character, isPlayer);
		modCharMap.set(tag, newChar);
		LuaUtils.getTargetInstance().add(newChar);
		
		charObj = newChar;

		if (isPlayer) {
			pos.x = PlayState.instance.BF_X + charObj.playerPositionArray[0];
			pos.y = PlayState.instance.BF_Y + charObj.playerPositionArray[1];
		} else {
			pos.x = PlayState.instance.DAD_X + charObj.positionArray[0];
			pos.y = PlayState.instance.DAD_Y + charObj.positionArray[1];
		}

		charObj.setPosition(pos.x, pos.y);
		pos.put();

		if (charObj.animOffsets.exists(animationName)) charObj.playAnim(animationName, true, false, animationFrame);

		PlayState.instance.startCharacterScripts(charObj.curCharacter);
		PlayState.instance.setOnHScript(tag, charObj);

		if (PlayState.seenCutscene) {
			PlayState.instance.callLuaFile("characters/" + charObj.curCharacter + '.lua', 'onCreatePost');
			PlayState.instance.callHScriptFile("characters/" + charObj.curCharacter + '.hx', 'onCreatePost');
		}
	}

	// Combined them all into one function
	public static function changeCharacterAuto(target:String, id:String, ?dontDestroy:Bool = false) {
		var charObj:Character;
		var pos:FlxPoint = FlxPoint.get(0, 0);
		
		switch(target) {
			case "boyfriend" | "bf":
				target = "boyfriend";
				charObj = PlayState.instance.boyfriend;
			case "dad":
				charObj = PlayState.instance.dad;
			case "gf":
				charObj = PlayState.instance.gf;
			default:
				return;
		}

		var animationName:String = "no way anyone have an anim name this big";
		var animationFrame:Int = 0;
		
		try {
			if (charObj.isAnimateAtlas) {
				if (charObj.getAnimationName().startsWith("sing")) {
					animationName = Std.string(charObj.animation.curAnim.name);
					animationFrame = Std.int(charObj.animation.curAnim.curFrame);
				}
			} else {
				if (charObj.animation.curAnim.name.startsWith("sing")) {
					animationName = charObj.animation.curAnim.name;
					animationFrame = charObj.animation.curAnim.curFrame;
				}
			}
		} catch (e:Dynamic) {}

		PlayState.instance.stopCharacterScripts(charObj.curCharacter);

		charObj.kill();
		charObj.destroy();
		charObj = new Character(0, 0, id, (target == "boyfriend" ? true : false));

		switch(target) {
			case "boyfriend":
				PlayState.instance.boyfriend = charObj;
				pos.x = PlayState.instance.BF_X + charObj.playerPositionArray[0];
				pos.y = PlayState.instance.BF_Y + charObj.playerPositionArray[1];
				PlayState.instance.iconP1.changeIcon(charObj.healthIcon);
			case "dad":
				PlayState.instance.dad = charObj;
				pos.x = PlayState.instance.DAD_X + charObj.positionArray[0];
				pos.y = PlayState.instance.DAD_Y + charObj.positionArray[1];
				PlayState.instance.iconP2.changeIcon(charObj.healthIcon);
			case "gf":
				PlayState.instance.gf = charObj;
				pos.x = PlayState.instance.GF_X + charObj.positionArray[0];
				pos.y = PlayState.instance.GF_Y + charObj.positionArray[1];
				PlayState.instance.add(charObj);
		}

		PlayState.instance.add(charObj);
		charObj.setPosition(pos.x, pos.y);
		pos.put();

		if (target != "gf" || PlayState.instance.defaultBar) PlayState.instance.reloadHealthBarColors();
		if (charObj.animOffsets.exists(animationName)) charObj.playAnim(animationName, true, false, animationFrame);

		switch(target) {
			case "boyfriend": PlayState.instance.setOnScripts("boyfriendName", charObj.curCharacter);
			case "dad": PlayState.instance.setOnScripts("dadName", charObj.curCharacter);
			case "gf": PlayState.instance.setOnScripts("gfName", charObj.curCharacter);
		}

		PlayState.instance.setOnHScript(target, charObj);
		PlayState.instance.startCharacterScripts(charObj.curCharacter);
	}

	#if (!flash && MODS_ALLOWED && sys)
	public static function getShader(obj:String, ?swagShader:String):FlxRuntimeShader {// putting this too bcuz im lazy to fix all my scripts
		var shader:Dynamic = null;
		shader = ShaderFunctions.getShader(obj, swagShader);
		return shader;
	}
	#end

	public static function callOnCompleted(type:String = "tween", tag:String, ?loops:Int, ?loopsLeft:Int) {
		var variables = MusicBeatState.getVariables();
		switch (type.toLowerCase())
		{
			case 'timer':
				if (variables.get(tag) != null) variables.remove(tag);
				if(PlayState.instance != null) PlayState.instance.callOnLuas('onTimerCompleted', [tag]);
			default:
				var twn:FlxTween = variables.get(tag);
 				if(twn != null)
 				{
 					twn.cancel();
 					twn.destroy();
 					variables.remove(tag);
 				}
				if(PlayState.instance != null) PlayState.instance.callOnLuas('onTweenCompleted', [tag]);
		}
	}
}
#end
