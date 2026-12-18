package funkin.video;

import hxvlc_custom.flixel.FlxVideoSprite as VideoSprite;
//Borrowed from Sonic Legacy for Free 4 Pirates

//i wanted a few things -data
//also srs moment fuck hxcodec its given me so many headaches. you was good in the past but we moved on bud!
class PsychVideoSprite extends VideoSprite
{
    public static var heldVideos:Array<PsychVideoSprite> = [];

    //these are loading options that are just easier to understand lol
    public static final looping:String = ':input-repeat=65535';
    public static final muted:String = ':no-audio';

    public var onStartCallback:Void->Void = null;
	public var onFormatCallback:Void->Void = null;
	public var onEndCallback:Void->Void = null;

    public var globalPaused:Bool = false;
    public var manuallyPaused:Bool = false;
    public var destroyOnUse:Bool = false;

    var _heldVideoPath:String = '';

    public function new(destroyOnUse = true) {
        super();
        if (!heldVideos.contains(this))
            heldVideos.push(this);

        this.destroyOnUse = destroyOnUse;
        if (destroyOnUse) bitmap.onEndReached.add(() -> destroy());
    }

    public override function play():Bool {
        if (bitmap == null) return false;

        if (this.manuallyPaused) this.manuallyPaused = false;
        
        return bitmap.play();
    }

    public override function load(location:String, ?options:Array<String>):Bool
    {
        removeSignals();
        bitmap.stop();
        bitmap.dispose();
        var b:Bool = super.load(location,options);
        if (!b) return b;

        _heldVideoPath = location;

        if (FlxG.autoPause) 
        {
            //we dont want these signals due to us using our own setup
            if (FlxG.signals.focusGained.has(resume)) FlxG.signals.focusGained.remove(resume);
            if (FlxG.signals.focusLost.has(pause)) FlxG.signals.focusLost.remove(pause);

            if (!FlxG.signals.focusGained.has(bitmap.resume)) FlxG.signals.focusGained.add(bitmap.resume);
            if (!FlxG.signals.focusLost.has(bitmap.pause)) FlxG.signals.focusLost.add(bitmap.pause);
        }
        
        return b;
    }

    public override function pause() {

        if (!this.globalPaused) this.manuallyPaused = true;
        super.pause();
        if (FlxG.autoPause) 
        {
            removeSignals();
        }
    }

    public override function resume() {

        if (this.manuallyPaused) this.manuallyPaused = false;
        super.resume();
        if (FlxG.autoPause) 
        {
            if (!FlxG.signals.focusGained.has(bitmap.resume)) FlxG.signals.focusGained.add(bitmap.resume);
            if (!FlxG.signals.focusLost.has(bitmap.pause)) FlxG.signals.focusLost.add(bitmap.pause);
        }
    }

    //maybe temp?
    public function addCallback(vidCallBack:String,func:Void->Void) {
        switch (vidCallBack) {
            case 'onEnd':
                if (func != null) bitmap.onEndReached.add(func);
            case 'onStart':
                if (func != null) bitmap.onOpening.add(func);
            case 'onFormat':
                if (func != null) bitmap.onFormatSetup.add(func);
        }
    }

    public override function destroy() {
        if (destroyOnUse && onEndCallback != null) onEndCallback(); 
        bitmap.onEndReached.removeAll();
        bitmap.onOpening.removeAll();
        bitmap.onFormatSetup.removeAll();
        removeSignals();
        heldVideos.remove(this);
        super.destroy();
    }

    override function kill() {
        removeSignals();
        heldVideos.remove(this);
        super.kill();
    }


    public function restart(?options:Array<String>) 
    {
        load(_heldVideoPath, options == null ? [] : options);
        play();
    }

    public static function globalPause() {
        for (i in heldVideos) {
            if (!i.manuallyPaused) {
                i.globalPaused = true;
            }
            
            i.pause();
        }
    }

    public static function globalResume() {
        for (i in heldVideos) {
            if (i.globalPaused && !i.manuallyPaused) {
                i.globalPaused = false;
                i.resume();
            }
        }
    }

    function removeSignals() {
        if (FlxG.autoPause && bitmap != null) {
            if (FlxG.signals.focusGained.has(bitmap.resume)) FlxG.signals.focusGained.remove(bitmap.resume);
            if (FlxG.signals.focusGained.has(bitmap.pause))FlxG.signals.focusLost.remove(bitmap.pause);
        }
    }
}


enum abstract VidCallbacks(String) to String from String {
    public var ONEND:String = 'onEnd';
    public var ONSTART:String = 'onStart';
    public var ONFORMAT:String = 'onFormat';
}