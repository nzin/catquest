using System.Collections.Generic;
using Godot;

/// <summary>
/// Music and sound effects. An autoload (see project.godot), so the music keeps
/// playing when a new level is loaded. The files come from tools/make_audio.py.
/// </summary>
public partial class Sound : Node
{
    private const float LoudestMusicDb = -4.6f;    // the 60% default is -9 dB
    private const int Voices = 8;   // effects that can overlap

    private static Sound _instance;

    private readonly Dictionary<string, AudioStream> _effects = new();
    private readonly AudioStreamPlayer[] _voices = new AudioStreamPlayer[Voices];
    private AudioStreamPlayer _music;
    private AudioStreamPlayer _fanfare;
    private int _nextVoice;
    private bool _musicOff;

    public override void _Ready()
    {
        _instance = this;
        Settings.Load();
        ProcessMode = ProcessModeEnum.Always;   // the music goes on in the menu

        var theme = GD.Load<AudioStreamWav>("res://audio/music.wav");
        theme.LoopMode = AudioStreamWav.LoopModeEnum.Forward;
        theme.LoopBegin = 0;
        theme.LoopEnd = Mathf.RoundToInt(theme.GetLength() * theme.MixRate);
        _music = AddPlayer(theme, 0f);
        _fanfare = AddPlayer(GD.Load<AudioStream>("res://audio/victory.wav"), 0f);
        ApplyMusicVolume();

        foreach (string name in new[] { "jump", "land", "coin", "meow", "splash", "chest" })
            _effects[name] = GD.Load<AudioStream>($"res://audio/{name}.wav");
        for (int i = 0; i < Voices; i++)
            _voices[i] = AddPlayer(null, 0f);
    }

    // Stop everything on quit, so Godot does not report sounds still in use.
    public override void _ExitTree()
    {
        foreach (var child in GetChildren())
            if (child is AudioStreamPlayer player)
            {
                player.Stop();
                player.Stream = null;
            }
        _effects.Clear();
    }

    public override void _UnhandledInput(InputEvent input)
    {
        if (input.IsActionPressed("toggle_music"))
        {
            _musicOff = !_musicOff;
            ApplyMusicVolume();
        }
    }

    public static void Play(string effect, float volumeDb = 0f)
    {
        var player = _instance._voices[_instance._nextVoice];
        _instance._nextVoice = (_instance._nextVoice + 1) % Voices;
        player.Stream = _instance._effects[effect];
        player.VolumeDb = volumeDb;
        player.Play();
    }

    /// <summary>The volume was picked in the menu: it also ends a mute.</summary>
    public static void MusicLevelChanged()
    {
        _instance._musicOff = false;
        _instance.ApplyMusicVolume();
    }

    // Muted rather than stopped, so the music can come back at any time.
    private void ApplyMusicVolume()
    {
        float level = _musicOff ? 0 : Settings.MusicPercent / 100f;
        float db = level > 0 ? LoudestMusicDb + Mathf.LinearToDb(level) : -80f;
        _music.VolumeDb = db;
        _fanfare.VolumeDb = level > 0 ? db + 5 : -80f;
    }

    /// <summary>Called when a level starts. Does nothing if already playing.</summary>
    public static void StartMusic()
    {
        _instance._fanfare.Stop();
        if (!_instance._music.Playing)
            _instance._music.Play();
    }

    /// <summary>The level is won: the fanfare replaces the music.</summary>
    public static void Victory()
    {
        _instance._music.Stop();
        _instance._fanfare.Play();
    }

    private AudioStreamPlayer AddPlayer(AudioStream stream, float volumeDb)
    {
        var player = new AudioStreamPlayer { Stream = stream, VolumeDb = volumeDb };
        AddChild(player);
        return player;
    }
}
