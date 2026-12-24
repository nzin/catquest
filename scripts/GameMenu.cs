using System;
using Godot;

/// <summary>
/// Everything that stops the game: the start screen, the Esc menu and the short
/// freeze when the cat dies.
/// </summary>
public partial class GameMenu : CanvasLayer
{
    public event Action CatChanged;
    public event Action Abandoned;      // back to the main menu

    // Survives level reloads, so the start screen only shows at launch.
    private static bool _started;

    private Label _title;
    private Button _play;
    private Button _quit;
    private TextureRect _preview;
    private Button _cat;
    private Button _music;
    private Button _language;
    private Button _mainMenu;
    private bool _paused;   // which of the two menus is showing
    private float _freezeLeft;
    private Action<float> _duringFreeze;
    private Action _afterFreeze;

    public override void _Ready()
    {
        Layer = 10;                             // above the game and its HUD
        ProcessMode = ProcessModeEnum.Always;   // keeps working while paused
        Visible = false;

        var shade = new ColorRect { Color = new Color(0.1f, 0.05f, 0.15f, 0.6f) };
        shade.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
        AddChild(shade);

        var center = new CenterContainer();
        center.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
        AddChild(center);

        var column = new VBoxContainer();
        column.AddThemeConstantOverride("separation", 14);
        center.AddChild(column);

        _title = new Label { HorizontalAlignment = HorizontalAlignment.Center };
        _title.AddThemeFontSizeOverride("font_size", 56);
        column.AddChild(_title);

        _preview = new TextureRect
        {
            ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
            StretchMode = TextureRect.StretchModeEnum.KeepAspectCentered,
            CustomMinimumSize = new Vector2(320, 140),
            FlipH = true,
        };
        column.AddChild(_preview);

        _play = AddButton(column);
        _play.Pressed += Close;
        _cat = AddChoice(column, step =>
        {
            Settings.StepCat(step);
            ShowTexts();
            CatChanged?.Invoke();
        });
        _music = AddChoice(column, step =>
        {
            Settings.StepMusic(step);
            ShowTexts();
            Sound.MusicLevelChanged();
        });
        _language = AddChoice(column, step =>
        {
            Settings.StepLanguage(step);
            ShowTexts();
        });
        _mainMenu = AddButton(column);
        _mainMenu.Pressed += () =>
        {
            _started = false;   // the next level opens on the start screen
            Abandoned?.Invoke();
        };
        _quit = AddButton(column);
        _quit.Pressed += () => GetTree().Quit();

        if (!_started)
            Open();
    }

    /// <summary>
    /// Stops the game for a moment. <paramref name="during"/> gets the time left
    /// on every frame, <paramref name="then"/> runs at the end.
    /// </summary>
    public void Freeze(float seconds, Action<float> during, Action then)
    {
        _freezeLeft = seconds;
        _duringFreeze = during;
        _afterFreeze = then;
        GetTree().Paused = true;
    }

    public override void _Process(double delta)
    {
        // The freeze waits while the Esc menu is open.
        if (_freezeLeft <= 0 || Visible)
            return;
        _freezeLeft -= (float)delta;
        _duringFreeze(_freezeLeft);
        if (_freezeLeft > 0)
            return;
        GetTree().Paused = false;
        _afterFreeze();
    }

    public override void _UnhandledInput(InputEvent input)
    {
        if (!input.IsActionPressed("pause") || !_started)
            return;
        if (Visible)
            Close();
        else
            Open();
        GetViewport().SetInputAsHandled();
    }

    // The start screen at launch, the pause menu afterwards.
    private void Open()
    {
        _paused = _started;
        // The choices belong to the start screen only.
        _preview.Visible = _cat.Visible = _music.Visible = _language.Visible = !_paused;
        _mainMenu.Visible = _paused;
        ShowTexts();
        Visible = true;
        GetTree().Paused = true;
        _play.GrabFocus();  // so arrows and Enter work without a mouse
    }

    private void Close()
    {
        _started = true;
        Visible = false;
        GetTree().Paused = _freezeLeft > 0;
    }

    private void ShowTexts()
    {
        _title.Text = _paused ? Tr("PAUSED") : "Cat Quest";    // the name is not translated
        _play.Text = Tr(_paused ? "CONTINUE" : "START");
        _mainMenu.Text = Tr("MAIN_MENU");
        _quit.Text = Tr("EXIT");

        string cat = Tr(Settings.Cats[Settings.Cat].NameKey);
        string music = Settings.MusicPercent == 0
            ? Tr("OFF")
            : string.Format(Tr("PERCENT"), Settings.MusicPercent);
        _cat.Text = $"<  {string.Format(Tr("CAT"), cat)}  >";
        _music.Text = $"<  {string.Format(Tr("MUSIC"), music)}  >";
        _language.Text = $"<  {Tr("LANGUAGE")}  >";

        _preview.Texture = new AtlasTexture
        {
            Atlas = Art.Load($"cat/{Settings.CatFolder}/idle_000"),
            Region = new Rect2(90, 140, 480, 395),  // the cat without the empty margin
        };
    }

    // Left and right pick a value. Enter or a click goes to the next one.
    private static Button AddChoice(Container parent, Action<int> step)
    {
        var button = AddButton(parent);
        button.Pressed += () => step(1);
        button.GuiInput += input =>
        {
            int direction = input.IsActionPressed("ui_left", true) ? -1
                : input.IsActionPressed("ui_right", true) ? 1
                : 0;
            if (direction == 0)
                return;
            step(direction);
            button.AcceptEvent();
        };
        return button;
    }

    private static Button AddButton(Container parent)
    {
        var button = new Button { CustomMinimumSize = new Vector2(480, 60) };
        button.AddThemeFontSizeOverride("font_size", 30);
        parent.AddChild(button);
        return button;
    }
}
