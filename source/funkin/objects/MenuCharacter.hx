package funkin.objects;

import openfl.utils.Assets;
import haxe.Json;

typedef MenuCharacterFile = {
	var image:String;
	var scale:Float;
	var position:Array<Int>;
	var idle_anim:String;
	var confirm_anim:String;
	var flipX:Bool;
	var antialiasing:Null<Bool>;
}

class MenuCharacter extends FlxSprite
{
	public var character:String;
	public var hasConfirmAnimation:Bool = false;
	private static var DEFAULT_CHARACTER:String = 'bf';

	public function new(x:Float, character:String = 'bf')
	{
		super(x);

		changeCharacter(character);
	}

	public function changeCharacter(?character:String = 'bf') {
		if(character == null) character = '';
		if(character == this.character) return;

		this.character = character;
		visible = true;

		var dontPlayAnim:Bool = false;
		scale.set(1, 1);
		updateHitbox();
		
		color = FlxColor.WHITE;
		alpha = 1;

		hasConfirmAnimation = false;
		switch(character) {
			case '':
				visible = false;
				dontPlayAnim = true;
			default:
				var path:String = findFile(character + '.json');
				if (path == null)
				{
					path = findFile(DEFAULT_CHARACTER + '.json');
					color = FlxColor.BLACK;
					alpha = 0.6;
				}

				var charFile:MenuCharacterFile = null;
				try
				{
					#if MODS_ALLOWED
					charFile = Json.parse(File.getContent(path));
					#else
					charFile = Json.parse(Assets.getText(path));
					#end
				}
				catch(e:Dynamic)
				{
					trace('Error loading menu character file of "$character": $e');
				}

				if (charFile == null)
				{
					visible = false;
					return;
				}

				final imagePath:String = findFile(charFile.image + '.png');
				final imageFolder:String = (imagePath != null && imagePath.indexOf('images/menus/') != -1) ? 'menus/menucharacters/' : 'menucharacters/';
				frames = Paths.getSparrowAtlas(imageFolder + charFile.image);
				animation.addByPrefix('idle', charFile.idle_anim, 24);

				var confirmAnim:String = charFile.confirm_anim;
				if(confirmAnim != null && confirmAnim.length > 0 && confirmAnim != charFile.idle_anim)
				{
					animation.addByPrefix('confirm', confirmAnim, 24, false);
					if (animation.getByName('confirm') != null) //check for invalid animation
						hasConfirmAnimation = true;
				}
				flipX = (charFile.flipX == true);

				if(charFile.scale != 1)
				{
					scale.set(charFile.scale, charFile.scale);
					updateHitbox();
				}
				offset.set(charFile.position[0], charFile.position[1]);
				animation.play('idle');

				antialiasing = (charFile.antialiasing != false && ClientPrefs.data.antialiasing);
		}
	}

	private static function findFile(file:String):String {
		final folders:Array<String> = ['images/menus/menucharacters/', 'images/menucharacters/'];

		#if MODS_ALLOWED
		for (folder in folders)
		{
			final path:String = Paths.modFolders(folder + file);
			if (FileSystem.exists(path)) return path;
		}
		#end

		for (folder in folders)
		{
			final path:String = Paths.getPath(folder + file, null, true);
			if (FunkinAssets.exists(path)) return path;
		}

		return null;
	}
}
