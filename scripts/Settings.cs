using System;
using Godot;

/// <summary>The choices made in the start menu, remembered between launches.</summary>
public static class Settings
{
    private const string FilePath = "user://settings.cfg";

    /// <summary>Folder names under art/cat/, with the text key of their name.</summary>
    public static readonly (string Folder, string NameKey)[] Cats =
    {
        ("white_cat", "CAT_WHITE"),
        ("orange_cat", "CAT_ORANGE"),
        ("orange_patch", "CAT_PATCHES"),
        ("black_cat", "CAT_BLACK"),
        ("black_cat_yellow_eyes", "CAT_BLACK_YELLOW"),
        ("black_and_white_cat", "CAT_BLACK_WHITE"),
        ("grey_cat", "CAT_GREY"),
        ("sandy_cat", "CAT_SANDY"),
        ("tan_cat", "CAT_TAN"),
    };

    /// <summary>Music loudness in percent. 0 is off.</summary>
    public static readonly int[] MusicLevels = { 0, 20, 40, 60, 80, 100 };

    /// <summary>The columns of i18n/text.csv.</summary>
    public static readonly string[] Languages = { "en", "fr" };

    public static int Language { get; private set; }         // index in Languages, English first
    public static int Cat { get; private set; }              // index in Cats, white first
    public static int Music { get; private set; } = 3;       // index in MusicLevels

    public static string CatFolder => Cats[Cat].Folder;
    public static int MusicPercent => MusicLevels[Music];

    public static void Load()
    {
        // Loaded here rather than listed in project.godot, which would report
        // missing files the first time the project is imported.
        foreach (string code in Languages)
            TranslationServer.AddTranslation(GD.Load<Translation>($"res://i18n/text.{code}.translation"));

        var file = new ConfigFile();
        if (file.Load(FilePath) != Error.Ok)
        {
            TranslationServer.SetLocale(Languages[Language]);
            return;     // first launch: keep the defaults
        }

        string language = (string)file.GetValue("game", "language", Languages[Language]);
        Language = Math.Max(0, Array.IndexOf(Languages, language));
        TranslationServer.SetLocale(Languages[Language]);

        string folder = (string)file.GetValue("game", "cat", CatFolder);
        Cat = Math.Max(0, Array.FindIndex(Cats, c => c.Folder == folder));

        int percent = (int)file.GetValue("game", "music", MusicPercent);
        int level = Array.IndexOf(MusicLevels, percent);
        if (level >= 0)
            Music = level;
    }

    /// <summary>Next (+1) or previous (-1) color, going round.</summary>
    public static void StepCat(int step)
    {
        Cat = Mathf.PosMod(Cat + step, Cats.Length);
        Save();
    }

    public static void StepMusic(int step)
    {
        Music = Mathf.PosMod(Music + step, MusicLevels.Length);
        Save();
    }

    public static void StepLanguage(int step)
    {
        Language = Mathf.PosMod(Language + step, Languages.Length);
        TranslationServer.SetLocale(Languages[Language]);
        Save();
    }

    private static void Save()
    {
        var file = new ConfigFile();
        file.SetValue("game", "cat", CatFolder);
        file.SetValue("game", "music", MusicPercent);
        file.SetValue("game", "language", Languages[Language]);
        file.Save(FilePath);
    }
}
