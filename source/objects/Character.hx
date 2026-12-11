package objects;

import backend.animation.PsychAnimationController;

import flixel.util.FlxSort;
import flixel.util.FlxDestroyUtil;

import openfl.utils.AssetType;
import openfl.utils.Assets;
import haxe.Json;

import backend.Song;
import states.stages.objects.TankmenBG;
import objects.Bopper;
import objects.data.CharacterData.CharacterParser;
import objects.data.CharacterData.AnimationInfo;
import objects.data.CharacterData.CharacterInfo;

import flixel.graphics.frames.FlxFrame.FlxFrameAngle;

class Character extends Bopper
{
	public static final DEFAULT_CHARACTER:String = 'bf';

	/**
	 * is the player character
	 * 
	 * changes some things like flipping them
	**/
	public var isPlayer:Bool = false;

	/**
	 * Character's json name
	**/
	public var curCharacter:String = DEFAULT_CHARACTER;

	public var holdTimer:Float = 0;

	public var animTimer:Float = 0;
	public var specialAnim:Bool = false;
	public var stunned:Bool = false;

	/**
	 * Multiplier of how long a character holds the sing pose
	**/
	public var singDuration:Float = 4;

	public var animSuffix:String = '';
	public var animSuffixExclusions = ['idle', 'danceLeft', 'danceRight', 'miss'];

	/**
	 * if true, character uses `danceLeft` and `danceRight` instead of `idle`
	**/
	public var danceIdle:Bool = false;

	public var skipDance:Bool = false; // prevents a character from "dancing"

	/**
	 * if an idle animation goes over a certain amount of frames, it wont play every couple of beats. set this to `true` to force the idle to play even if the animation isnt' complete
	**/
	public var forceDance:Bool = false;

	/**
	 * The characters health icon
	**/
	public var healthIcon:String = 'face';

	public var animations:Array<AnimationInfo> = [];

	/**
	 * Character offsets defined by the json
	**/
	public var positionArray:Array<Float> = [0, 0];
	public var playerPositionArray:Array<Float> = [0, 0];

	/**
	 * Camera offsets defined by the json
	**/
	public var cameraPosition:Array<Float> = [0, 0];
	public var playerCameraPosition:Array<Float> = [0, 0];

	// Used on Character Editor
	public var flippedAnims:Bool = false;
	public var editorIsPlayer:Null<Bool> = null;
	public var imageFile:String = '';
	public var jsonScale:Float = 1;

	public var noAntialiasing:Bool = false;
	public var originalFlipX:Bool = false;

	/**
	 * disables some functionality for use out of play
	 * 
	 * used in the Character editor
	 */
	public var debugMode:Bool = false;

	/**
	 * The Characters health bar colours stored as `[r,g,b]`
	**/
	public var healthColorArray:Array<Int> = [255, 0, 0];
	public var healthColour:Int = FlxColor.RED;
	public var iconColor:String = "FFFF0000";

	/**
	 * Map meant to be used in scripting to add variables directly to the character
	 * 
	 * Example: boyfried.extra.set("pastCharacter", "boyfriend")
	 */
	public var extra:Map<String, Dynamic> = new Map<String, Dynamic>();

	/**
	 * Character's json file but stored in a variable
	 **/
	public var jsonFile:CharacterInfo;

	public var isPsychPlayer:Null<Bool>;
	public var reverseFlipping:Null<Bool>;
	
	/**
	 *  Makes the character sing (if the character is on PlayState's modchartCharacters map)
	**/
	public var playSingAnim:Bool = false; 

	public var animationNotes:Array<Dynamic> = []; // might nuke this later

	/**
	 *	If enabled, the character's singing animation will stop at the last frame while holding a sustain note
	**/
	public var vSliceSustains = false;

	/**
	 *	Misses for characters that doesn't have miss in their sprites 
	**/
	public var hasMissAnimations:Bool = false;
	public var curColor:FlxColor = 0xFFFFFFFF;

	/**
	 * 	Vocals file suffix to be loaded in PlayState
	**/
	public var vocalsFile:String = '';

	/**
	 *  ugh...
	**/
	public var noteSkin:String = '';

	/**
	 *	Animation offsets
	 * 
	 * applied through `playAnim` if "allowFlipping == true" -- tho i haven't renamed the variable to allowFlipping yet
	 */
	public final animPlayerOffsets:Map<String, Array<Float>> = new Map<String, Array<Float>>(); // moving this out of the FunkinSprite because its only used here

	public function new(x:Float, y:Float, ?character:String = 'bf', ?isPlayer:Bool = false)
	{
		super(x, y);

		this.curCharacter = character;
		this.isPlayer = isPlayer;

		loadFile(CharacterParser.fetchInfo(curCharacter));
		
		switch(curCharacter)
		{
			case 'pico-speaker':
				skipDance = true;
				loadMappedAnims();
				playAnim("shoot1");
			case 'pico-blazin', 'darnell-blazin':
				skipDance = true;
		}
	}

	public function loadFile(json:CharacterInfo) {
		animOffsets.clear();
		animPlayerOffsets.clear();
		scale.set(1, 1);
		this.flippedAnims = false;

		this.jsonFile = json;

		this.isPsychPlayer = json.is_player_char ?? Reflect.field(json, "isPlayerChar") ?? false;
		this.jsonScale = (json.scale > 0 ? json.scale : 1);

		final playerPosition = json.player_position ?? Reflect.field(json, "playerposition") ?? null;

		// TODO: make the game actually use the player ones instead of overwriting the opponent ones
		this.positionArray = ((!debugMode && isPlayer && !isPsychPlayer && playerPosition != null) ? playerPosition : json.position);
		this.cameraPosition = (isPlayer && !isPsychPlayer && json.player_camera_position != null ? json.player_camera_position : json.camera_position);
		
		this.playerPositionArray = json.player_position ?? json.position;
		this.playerCameraPosition = json.player_camera_position ?? json.camera_position;

		this.reverseFlipping = json.reverseFlip ?? false;

		this.healthIcon = json.healthicon;
		this.vSliceSustains = json.vslice_sustains;
		this.singDuration = json.sing_duration;
		this.noAntialiasing = json.no_antialiasing;

		this.flipX = !!json.flip_x;
		this.originalFlipX = (json.flip_x == true);
		this.imageFile = json.image;

		this.antialiasing = !noAntialiasing && ClientPrefs.data.antialiasing;

		this.danceEveryNumBeats = json.dance_every ?? 2;

		this.scalableOffsets = json.scalableOffsets ?? false;

		this.editorIsPlayer = json._editor_isPlayer;

		loadAtlas(imageFile);

		if (jsonScale != 1) {
			scale.set(jsonScale, jsonScale);
			updateHitbox();
		}

		if (json.healthbar_colors != null && json.healthbar_colors.length > 2) {
			this.healthColorArray = json.healthbar_colors;
			this.healthColour = FlxColor.fromRGB(json.healthbar_colors[0], json.healthbar_colors[1], json.healthbar_colors[2]);
		} else {
			final colour:FlxColor = json.healthbar_colour;
			this.healthColour = colour;
			this.healthColorArray = [colour.red, colour.green, colour.blue];
			
		}

		this.iconColor = FlxColor.fromRGB(healthColorArray[0], healthColorArray[1], healthColorArray[2]).toHexString().substring(2);

		this.animations = json.animations;
		if (animations != null && animations.length > 0) {
			for (anim in animations) {
				final animAnim:String = '' + anim.anim;
				final animName:String = '' + anim.name;
				final animFps:Int = anim.fps;
				final animLoop:Bool = !!anim.loop; // Bruh
				final animIndices:Array<Int> = anim.indices ?? [];
				
				final flipX = anim.flipX ?? false;
				final flipY = anim.flipY ?? false;
				
				if (animIndices.length > 0) {
					addAnimByIndices(animAnim, animName, animIndices, animFps, animLoop, flipX, flipY);
				} else {
					addAnimByPrefix(animAnim, animName, animFps, animLoop, flipX, flipY);
				}
				
				if (anim.offsets != null && anim.offsets.length > 1) {
					addOffset(anim.anim, anim.offsets[0], anim.offsets[1]);
				}

				var ofs = anim.playerOffsets;

				if (ofs == null) {
					isPsychPlayer = true;
					ofs = anim.offsets;
				}
				
				addPlayerOffset(anim.anim, ofs[0], ofs[1]);
			}

			if (isPlayer) {
				flipX = !flipX;
				if (!isPsychPlayer && !reverseFlipping) flipAnims();
			} else {
				if (!isPsychPlayer && reverseFlipping) flipAnims();
			}
		} else {
			addAnimByPrefix('idle', 'BF idle dance', 24, false);
		}

		hasMissAnimations = Lambda.exists(animations, info -> info.anim.endsWith('miss'));
		dance(forceDance);
	}

	override function update(elapsed:Float) {
		if(debugMode || (animation.curAnim == null))
		{
			super.update(elapsed);
			return;
		}

		if (animTimer > 0 && !getAnimName().endsWith('-return')) {
			final rate:Float = (PlayState.instance != null ? PlayState.instance.playbackRate : 1.0);
			animTimer -= elapsed * rate;
			if (animTimer <= 0) {
				animTimer = 0;
				dance(forceDance);
			}
		}

		if (specialAnim && isAnimationFinished()) {
			specialAnim = false;
			dance(forceDance);
		}
		else if (getAnimationName().endsWith('miss') && isAnimationFinished() && holdTimer >= Conductor.stepCrochet * 0.002 * singDuration) {
			dance(forceDance);
			finishAnimation();
		}
		else if (getAnimationName().endsWith('-return') && isAnimationFinished())
		{
			dance(forceDance);
		}

		if (curCharacter == 'pico-speaker') { // aw come on, a switch with only one case is an if disguised
			if(animationNotes.length > 0 && Conductor.songPosition > animationNotes[0][0])
			{
				var noteData:Int = 1;
				if(animationNotes[0][1] > 2) noteData = 3;

				noteData += FlxG.random.int(0, 1);
				playAnim('shoot' + noteData, true);
				animationNotes.shift();
			}
			if(isAnimationFinished()) playAnim(getAnimationName(), false, false, animation.curAnim.frames.length - 3);
		}

		if (getAnimationName().startsWith('sing')) holdTimer += elapsed;
		else if(isPlayer) holdTimer = 0;

		if (!isPlayer && holdTimer >= Conductor.stepCrochet * (0.0011 #if FLX_PITCH / (FlxG.sound.music != null ? FlxG.sound.music.pitch : 1) #end) * singDuration)
		{
			dance(forceDance);
			holdTimer = 0;
		}

		if(isAnimationFinished() && hasAnimation(getAnimationName() + '-loop')) playAnim(getAnimationName() + '-loop');

		super.update(elapsed);
	}

	inline public function isAnimationNull():Bool
	{
		return (animation.curAnim == null);
	}

	public function isAnimationFinished():Bool
	{
		if(isAnimationNull()) return false;
		return animation.curAnim.finished;
	}

	public function finishAnimation():Void
	{
		if(isAnimationNull()) return;

		animation.curAnim.finish();
	}

	public function hasAnimation(id:String):Bool
	{
		if (animation.exists(id))
			return true;

		if (isAnimate)
			return addAnimationIfMissing(id);

		return false;
	}

	public function listAnimations():Array<String>
	{
		var frameLabels:Array<String> = getFrameLabelList();
		var animationList:Array<String> = this.animation?.getNameList() ?? [];

		return frameLabels.concat(animationList);
	}

	public function getFrameLabelList():Array<String>
	{
		if (!this.isAnimate)
		{
			trace('WARNING: getFrameLabelList() only works texture atlases!');
			return [];
		}

		var foundLabels:Array<String> = [];
		var mainTimeline:Null<animate.internal.Timeline> = this.library.timeline;

		//trace('Checking for frame labels in the animate atlas...');

		for (layer in mainTimeline.layers)
		{
			@:nullSafety(Off)
			for (frame in layer.frames)
			{
					if (frame.name.rtrim() != '')
					{
						foundLabels.push(frame.name);
					}
			}
		}

		//trace(foundLabels.length > 0 ? 'Found frame labels: ' + foundLabels.join(', ') : 'No frame labels found.');

		return foundLabels;
	}

	function addAnimationIfMissing(id:String):Bool
	{
		@:privateAccess
		var symbols:Array<String> = [for (key in this.library.dictionary.keys()) key];
		var frameLabels:Array<String> = listAnimations();

		if (frameLabels.contains(id))
		{
			// Animation exists as a frame label but wasn't added, so we add it
			anim.addByFrameLabel(id, id, this.library.frameRate, false);
			return true;
		}
		else if (symbols.contains(id))
		{
			// Animation exists as a symbol but wasn't added, so we add it
			anim.addBySymbol(id, id, this.library.frameRate, false);
			return true;
		}

		return false;
	}

	public var animPaused(get, set):Bool;
	private function get_animPaused():Bool
	{
		if(isAnimationNull()) return false;
		return animation.curAnim.paused;
	}
	private function set_animPaused(value:Bool):Bool
	{
		if(isAnimationNull()) return value;
		animation.curAnim.paused = value;

		return value;
	}

	/**
	 * Plays the characters idle animation.
	 * First checks if a transition to idle (-return) animation exists,
	 * then plays the idle animation.
	 */
	override public function dance(forced:Bool=false)
	{
		if (debugMode || specialAnim || skipDance) return; 

		if (hasAnimation(getAnimationName() + '-return')) 
			playAnim(getAnimationName() + '-return', true);
		else 
			super.dance(forced);

		if (color != curColor && !hasMissAnimations)
			color = curColor;
	}

	public var useFallbackMiss:Bool = false;

	override public function playAnim(animToPlay:String, isForced:Bool = false, isReversed:Bool = false, frame:Int = 0):Void
	{
		if (!canPlayAnimations) return;

		specialAnim = false;
		animToPlay += animSuffix;

		var missShit:Bool = false;

		if (animToPlay.endsWith('miss') && !hasAnimation(animToPlay)) {
			animToPlay = animToPlay.substr(0, animToPlay.length - 4);
			missShit = true;
		}

		super.playAnim(animToPlay, isForced, isReversed, frame);

		final playedAnim = correctAnimationName(animToPlay);
		if (isPlayer && !isPsychPlayer) {
			var playerOff = animPlayerOffsets.get(playedAnim);
			if (playerOff != null) {
				final offsetX = (scalableOffsets ? playerOff[0]*scale.x : playerOff[0]);
				final offsetY = (scalableOffsets ? playerOff[1]*scale.y : playerOff[0]);
				offset.set(playerOff[0] , playerOff[1]);
			}
		}

		if (missShit && useFallbackMiss) {
			var realCurColor:FlxColor = curColor;
			color = CoolUtil.blendColors(curColor, 0xFFCFAFFF);
			curColor = realCurColor;
		} else if (color != curColor && !hasMissAnimations) {
			color = curColor;
		}
	}

	function loadMappedAnims():Void
	{
		try
		{
			var songData:SwagSong = Song.getChart('picospeaker', Paths.formatToSongPath(Song.loadedSongName));
			if(songData != null)
				for (section in songData.notes)
					for (songNotes in section.sectionNotes)
						animationNotes.push(songNotes);

			TankmenBG.animationNotes = animationNotes;
			animationNotes.sort(sortAnims);
		}
		catch(e:Dynamic) {}
	}

	function sortAnims(Obj1:Array<Dynamic>, Obj2:Array<Dynamic>):Int
		return FlxSort.byValues(FlxSort.ASCENDING, Obj1[0], Obj2[0]);

	public function flipAnims(switchOffsets:Bool=false) { // got this from codename
		// Find all "alternate" poses
		var variants = ['']; // Pre-fill with empty string
		var pose = 'singRIGHT'; // Any "sing" animation string could work, really
		for (animation in animations) {
			if (animation.name != pose && StringTools.startsWith(animation.name, pose)) {
				variants.push(animation.name.substring(pose.length));
			}
		}

		for (i in variants) {
			CoolUtil.swapAnims(animation, 'singLEFT$i', 'singRIGHT$i');
		}

		flippedAnims = !flippedAnims;
	}


	inline public function flipCharacter() {
		final flipTarget:Bool = reverseFlipping ? !isPlayer : isPlayer;

		if (flipTarget && (!isPsychPlayer && !flippedAnims || isPsychPlayer && flippedAnims)) flipAnims();
		else if (!flipTarget && !isPsychPlayer && flippedAnims) flipAnims();

		playAnim(getAnimationName(), true);
	}

	override function set_color(Color:FlxColor):Int
		return super.set_color(curColor = Color);

	// should i move this to FunkinSprite?
	/**
   * Returns the screen position of this object.
   *
   * @param   result  Optional arg for the returning point
   * @param   camera  The desired "screen" coordinate space. If `null`, `FlxG.camera` is used.
   * @return  The screen position of this object.
   */
	public override function getScreenPosition(?result:FlxPoint, ?camera:FlxCamera):FlxPoint
	{
		if (result == null) result = FlxPoint.get();
		if (camera == null) camera = FlxG.camera;

		result.set(x, y);

		if (pixelPerfectPosition)
		{
			result.x = Math.round(result.x / scale.x) * scale.x;
			result.y = Math.round(result.y / scale.y) * scale.y;
		}

		return result.subtract(camera.scroll.x * scrollFactor.x, camera.scroll.y * scrollFactor.y);
	}

	override function drawSimple(camera:FlxCamera):Void
	{
		getScreenPosition(_point, camera).subtractPoint(offset);

		if (isPixelPerfectRender(camera))
		{
			_point.x = Math.round(_point.x / scale.x) * scale.x;
			_point.y = Math.round(_point.y / scale.y) * scale.y;
		}

		_point.copyToFlash(_flashPoint);
		camera.copyPixels(_frame, framePixels, _flashRect, _flashPoint, colorTransform, blend, antialiasing);
	}

	override function drawComplex(camera:FlxCamera):Void
	{
		_frame.prepareMatrix(_matrix, FlxFrameAngle.ANGLE_0, checkFlipX(), checkFlipY());
		_matrix.translate(-origin.x, -origin.y);
		_matrix.scale(scale.x, scale.y);

		if (bakedRotationAngle <= 0)
		{
			updateTrig();
			if (angle != 0) _matrix.rotateWithTrig(_cosAngle, _sinAngle);
		}

		getScreenPosition(_point, camera).subtractPoint(offset);
		_point.add(origin.x, origin.y);
		_matrix.translate(_point.x, _point.y);

		if (isPixelPerfectRender(camera))
		{
			_matrix.tx = Math.round(_matrix.tx / scale.x) * scale.x;
			_matrix.ty = Math.round(_matrix.ty / scale.y) * scale.y;
		}

		camera.drawPixels(_frame, framePixels, _matrix, colorTransform, blend, antialiasing, shader);
	}

	public function addPlayerOffset(name:String, x:Float = 0, y:Float = 0)
        animPlayerOffsets[name] = [x, y];

	// get/set and other legacy stuff
	public function setZoom(Zoom:Float) {
		this.scale.set(jsonScale * Zoom, jsonScale * Zoom);
		scalableOffsets = true;
	}

	public var stopIdle(get, set):Bool; // legacy "skipDance"
	function get_stopIdle():Bool return skipDance;
	function set_stopIdle(value:Bool):Bool return skipDance = value;

	public var animationsArray(get, set):Array<AnimationInfo>; // legacy "animations"
	function get_animationsArray():Array<AnimationInfo> return animations;
	function set_animationsArray(value:Array<AnimationInfo>):Array<AnimationInfo> return animations = value;

	public var isAnimateAtlas(get, set):Bool; // legacy "isAnimate"
	function get_isAnimateAtlas():Bool return isAnimate;
	function set_isAnimateAtlas(value:Bool):Bool return isAnimate = value;
}