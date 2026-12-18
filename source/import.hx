//todo: revamp this

#if !macro
//Discord API
#if DISCORD_ALLOWED
import funkin.api.DiscordClient;
#end

//Psych
#if LUA_ALLOWED
import llua.*;
import llua.Lua;
#end

#if ACHIEVEMENTS_ALLOWED
import backend.Achievements;
#end

#if sys
import sys.*;
import sys.io.*;
#elseif js
import js.html.*;
#end

import funkin.input.Controls;
import funkin.utils.CoolUtil;
import funkin.backend.MusicBeatState;
import funkin.backend.MusicBeatSubstate;
import funkin.backend.Conductor;
import funkin.states.transitions.CustomFadeTransition;
import funkin.data.ClientPrefs;
import backend.BaseStage;
import funkin.backend.Difficulty;
import funkin.Mods;
import backend.Language;

import backend.ui.*; //Psych-UI

import funkin.FunkinAssets;
import funkin.Paths;
import funkin.backend.FallbackState;
import funkin.states.*;
import funkin.states.substates.StickerSubState;
import funkin.audio.FunkinSound;

import funkin.objects.Alphabet;
import funkin.objects.BGSprite;

import animate.FlxAnimate;
import animate.FlxAnimateFrames;

//Flixel
import flixel.sound.FlxSound;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.FlxCamera;
import flixel.math.FlxMath;
import flixel.math.FlxPoint;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.group.FlxSpriteGroup;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.addons.transition.FlxTransitionableState;

using flixel.util.FlxArrayUtil;
using StringTools;
using haxe.io.Path;
#end
