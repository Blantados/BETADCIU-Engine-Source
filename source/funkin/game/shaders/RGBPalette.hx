package funkin.game.shaders;

import flixel.system.FlxAssets.FlxShader;
import funkin.objects.note.Note;

class RGBPalette {
	public var shader(default, null):RGBPaletteShader = new RGBPaletteShader();
	public var r(default, set):FlxColor;
	public var g(default, set):FlxColor;
	public var b(default, set):FlxColor;
	public var mult(default, set):Float;
	public var amount(default, set):Float;
	public var saturation(default, set):Float;
	public var enabled(default, set):Bool;

	public function copyValues(tempShader:RGBPalette)
	{
		if (tempShader != null)
		{
			for (i in 0...3)
			{
				shader.r.value[i] = tempShader.shader.r.value[i];
				shader.g.value[i] = tempShader.shader.g.value[i];
				shader.b.value[i] = tempShader.shader.b.value[i];
			}
			shader.mult.value[0] = tempShader.shader.mult.value[0];
			shader.saturation.value[0] = tempShader.shader.saturation.value[0];
		}
		else shader.mult.value[0] = 0.0;
	}

	private function set_r(color:FlxColor) {
		r = color;
		shader.r.value = [color.redFloat, color.greenFloat, color.blueFloat];
		return color;
	}

	private function set_g(color:FlxColor) {
		g = color;
		shader.g.value = [color.redFloat, color.greenFloat, color.blueFloat];
		return color;
	}

	private function set_b(color:FlxColor) {
		b = color;
		shader.b.value = [color.redFloat, color.greenFloat, color.blueFloat];
		return color;
	}
	
	private function set_mult(value:Float) {
		mult = FlxMath.bound(value, 0, 1);
		shader.mult.value = [mult];
		return mult;
	}
	
	private function set_amount(value:Float) {
		amount = FlxMath.bound(value, 0, 1);
		shader.amount.value = [amount];
		return amount;
	}
	
	private function set_enabled(value:Bool) {
		enabled = value;
		shader.enabled.value = [enabled];
		return enabled;
	}

	private function set_saturation(value:Float) {
		saturation = FlxMath.bound(value, 0, 3);
		shader.saturation.value = [saturation];
		return saturation;
	}

	public function new()
	{
		r = 0xFFFF0000;
		g = 0xFF00FF00;
		b = 0xFF0000FF;
		mult = 1.0;
		amount = 0.0;
		saturation = 1.0;
	}
}

// automatic handler for easy usability
class RGBShaderReference
{
	public var r(default, set):FlxColor;
	public var g(default, set):FlxColor;
	public var b(default, set):FlxColor;
	public var mult(default, set):Float;
	public var amount(default, set):Float;
	public var saturation(default, set):Float;
	public var enabled(default, set):Bool = true;

	public var parent:RGBPalette;
	private var _owner:FlxSprite;
	private var _original:RGBPalette;
	public function new(owner:FlxSprite, ref:RGBPalette)
	{
		parent = ref;
		_owner = owner;
		_original = ref;
		owner.shader = ref.shader;

		@:bypassAccessor
		{
			r = parent.r;
			g = parent.g;
			b = parent.b;
			mult = parent.mult;
		}
	}
	
	private function set_r(value:FlxColor)
	{
		if(allowNew && value != _original.r) cloneOriginal();
		return (r = parent.r = value);
	}
	private function set_g(value:FlxColor)
	{
		if(allowNew && value != _original.g) cloneOriginal();
		return (g = parent.g = value);
	}
	private function set_b(value:FlxColor)
	{
		if(allowNew && value != _original.b) cloneOriginal();
		return (b = parent.b = value);
	}
	private function set_mult(value:Float)
	{
		if(allowNew && value != _original.mult) cloneOriginal();
		return (mult = parent.mult = value);
	}
	private function set_amount(value:Float)
	{
		if(allowNew && value != _original.amount) cloneOriginal();
		return (amount = parent.amount = value);
	}
	private function set_enabled(value:Bool)
	{
		if(allowNew && value != _original.enabled) cloneOriginal();
		return (enabled = parent.enabled = value);
	}
	private function set_saturation(value:Float)
	{
		if(allowNew && value != _original.saturation) cloneOriginal();
		return (saturation = parent.saturation = value);
	}

	public var allowNew = true;
	private function cloneOriginal()
	{
		if(allowNew)
		{
			allowNew = false;
			if(_original != parent) return;

			parent = new RGBPalette();
			parent.r = _original.r;
			parent.g = _original.g;
			parent.b = _original.b;
			parent.mult = _original.mult;
			parent.amount = _original.amount;
			_owner.shader = parent.shader;
			//trace('created new shader');
		}
	}
}

class RGBPaletteShader extends FlxShader {
	@:glFragmentHeader("
		#pragma header
		
		uniform vec3 r;
		uniform vec3 g;
		uniform vec3 b;
		uniform float mult;
		uniform float amount;
		uniform float saturation; // why wansn't this a default thing?

		uniform bool enabled;

		vec3 rgb2hsv(vec3 c)
		{
			vec4 K = vec4(0.0, -1.0 / 3.0, 2.0 / 3.0, -1.0);
			vec4 p = mix(vec4(c.bg, K.wz), vec4(c.gb, K.xy), step(c.b, c.g));
			vec4 q = mix(vec4(p.xyw, c.r), vec4(c.r, p.yzx), step(p.x, c.r));

			float d = q.x - min(q.w, q.y);
			float e = 1.0e-10;
			return vec3(abs(q.z + (q.w - q.y) / (6.0 * d + e)), d / (q.x + e), q.x);
		}

		vec3 hsv2rgb(vec3 c)
		{
			vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
			vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
			return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
		}

		vec4 flixel_texture2DCustom(sampler2D bitmap, vec2 coord) {
			vec4 color = flixel_texture2D(bitmap, coord);
			if (!hasTransform || color.a == 0.0 || mult == 0.0) {
				return color;
			}

			if (enabled) {
				vec4 newColor = color;
				newColor.rgb = min(color.r * r + color.g * g + color.b * b, vec3(1.0));

				vec3 hsv = rgb2hsv(newColor.rgb);
				hsv.y = clamp(hsv.y * saturation, 0.0, 1.0);
				newColor.rgb = hsv2rgb(hsv);

				newColor.a = color.a;
				
				color = mix(color, newColor, mult);
			}
			
			if(color.a > 0.0) {
				return vec4(color.rgb, color.a);
			}
			return vec4(0.0, 0.0, 0.0, 0.0);
		}")

	@:glFragmentSource('
		#pragma header

		void main() {
			vec4 textureColorOrig = flixel_texture2D(bitmap, openfl_TextureCoordv);
			vec4 textureColor = flixel_texture2DCustom(bitmap, openfl_TextureCoordv);

			if (amount != 0.0) {
				textureColor = mix(textureColor, vec4(1.0, 1.0, 1.0, 1.0), amount);	
			}

			textureColor *= textureColorOrig.a;

			gl_FragColor = textureColor;
		}')

	public function new()
	{
		super();
	}
}
