package funkin.states.stages;

import funkin.states.stages.objects.*;

class Mall extends BaseStage
{
	var upperBoppers:BGSprite;
	var bottomBoppers:MallCrowd;
	var santa:BGSprite;

	override function create()
	{
		if (!PlayState.instance.variables.exists("stageVariables")){
			PlayState.instance.variables.set("stageVariables", new Map<String, FlxSprite>());
		}
		var stageVars = PlayState.instance.variables.get("stageVariables");

		var bg:BGSprite = new BGSprite('christmas/bgWalls', -630, -492, 0.2, 0.2);
		bg.setGraphicSize(Std.int(bg.width * 0.8));
		bg.updateHitbox();
		stageVars.set("bg", bg);
		add(bg);

		if(!ClientPrefs.data.lowQuality) {
			upperBoppers = new BGSprite('christmas/upperBop', -396, -98, 0.28, 0.28, ['Upper Crowd Bob']);
			upperBoppers.setGraphicSize(Std.int(upperBoppers.width * 0.85));
			upperBoppers.updateHitbox();
			stageVars.set("upperBoppers", upperBoppers);
			add(upperBoppers);

			var bgEscalator:BGSprite = new BGSprite('christmas/bgEscalator', -1100, -540, 0.3, 0.3);
			bgEscalator.setGraphicSize(Std.int(bgEscalator.width * 0.9));
			bgEscalator.updateHitbox();
			stageVars.set("bgEscalator", bgEscalator);
			add(bgEscalator);
		}

		var tree:BGSprite = new BGSprite('christmas/christmasTree', 370, -250, 0.4, 0.4);
		stageVars.set("tree", tree);
		add(tree);

		bottomBoppers = new MallCrowd(-300, 120);
		bottomBoppers.scrollFactor.set(0.9, 0.9);
		stageVars.set("bottomBoppers", bottomBoppers);
		add(bottomBoppers);

		var snowUnder:FlxSprite = new FlxSprite(-1200, 800).makeGraphic(5400, 3000, 0xFFF3F4F5);
		stageVars.set("snowUnder", snowUnder);
		add(snowUnder);

		var fgSnow:BGSprite = new BGSprite('christmas/fgSnow', -1150, 680);
		stageVars.set("fgSnow", fgSnow);
		add(fgSnow);

		Paths.sound('Lights_Shut_off');
		setDefaultGF('gf-christmas');

		if(isStoryMode && !seenCutscene)
			setEndCallback(eggnogEndCutscene);
	}

	override function createPost()
	{
		santa = new BGSprite('christmas/santa', -840, 150, 1, 1, ['santa idle in fear']);
		PlayState.instance.variables.get("stageVariables").set("santa", santa);
		add(santa);
	}

	override function countdownTick(count:Countdown, num:Int) everyoneDance();
	override function beatHit() 
	{
		if (curBeat % (gfSpeed * speedBaseMod) == 0) everyoneDance();
	}

	override function eventCalled(eventName:String, value1:String, value2:String, value3:String, flValue1:Null<Float>, flValue2:Null<Float>, flValue3:Null<Float>, strumTime:Float)
	{
		switch(eventName)
		{
			case "Hey!":
				switch(value1.toLowerCase().trim()) {
					case 'bf' | 'boyfriend' | '0':
						return;
				}
				bottomBoppers.animation.play('hey', true);
				bottomBoppers.heyTimer = flValue2;
		}
	}

	function everyoneDance()
	{
		if(!ClientPrefs.data.lowQuality)
			upperBoppers.dance(true);

		bottomBoppers.dance(true);
		santa.dance(true);
	}

	function eggnogEndCutscene()
	{
		if(PlayState.storyPlaylist[1] == null)
		{
			endSong();
			return;
		}

		var nextSong:String = Paths.sanitize(PlayState.storyPlaylist[1]);
		if(nextSong == 'winter-horrorland')
		{
			FlxG.sound.play(Paths.sound('Lights_Shut_off'));

			var blackShit:FlxSprite = new FlxSprite(-FlxG.width * FlxG.camera.zoom,
				-FlxG.height * FlxG.camera.zoom).makeGraphic(FlxG.width * 3, FlxG.height * 3, FlxColor.BLACK);
			blackShit.scrollFactor.set();
			PlayState.instance.variables.get("stageVariables").set("blackShit", blackShit);
			add(blackShit);
			camHUD.visible = false;

			inCutscene = true;
			canPause = false;

			new FlxTimer().start(1.5, function(tmr:FlxTimer) {
				endSong();
			});
		}
		else endSong();
	}
}