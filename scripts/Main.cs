using System;
using Godot;

/// <summary>Creates a level, keeps the cat centred and shows the score.</summary>
public partial class Main : Node2D
{
    private const float DeathFreezeSeconds = 1f;

    // Kept across scene reloads, so "next level" can choose the seed.
    private static int? _nextSeed;

    private LevelPlan _plan;
    private Cat _cat;
    private Camera2D _camera;
    private Label _coinLabel;
    private Label _message;
    private Label _help;
    private Vector2 _checkpoint;
    private int _coins;
    private bool _finished;
    private GameMenu _menu;

    public override void _Ready()
    {
        // Run after the cat has moved, so the camera is never one frame late.
        ProcessPhysicsPriority = 10;

        _plan = LevelGenerator.Generate(_nextSeed ?? SeedFromCommandLine() ?? NewSeed());

        Background.Build(this);
        LevelBuilder.Build(this, _plan, OnCoin, OnChest);

        _cat = GD.Load<PackedScene>("res://scenes/Cat.tscn").Instantiate<Cat>();
        _checkpoint = new Vector2((_plan.SpawnColumn + 0.5f) * Art.Tile,
            Art.SurfaceY(_plan.ElevationAt(_plan.SpawnColumn)));
        _cat.Position = _checkpoint;
        AddChild(_cat);

        _camera = new Camera2D { ProcessCallback = Camera2D.Camera2DProcessCallback.Physics };
        AddChild(_camera);
        FollowCat();
        _camera.ResetPhysicsInterpolation();

        BuildHud();
        _menu = new GameMenu();
        _menu.CatChanged += _cat.LoadColor;
        _menu.Abandoned += NewLevel;
        AddChild(_menu);
        Sound.StartMusic();
    }

    public override void _PhysicsProcess(double delta)
    {
        // Below ground level there is only water: freeze, then come back.
        if (_cat.Position.Y > Art.GroundY + 60)
        {
            Sound.Play("splash");
            _menu.Freeze(DeathFreezeSeconds, _cat.ShowBlink, Respawn);
            return;
        }

        RememberSafeSpot();
        FollowCat();

        if (Input.IsActionJustPressed("new_level") || (_finished && Input.IsActionJustPressed("next_level")))
        {
            NewLevel();
        }
    }

    private void NewLevel()
    {
        _nextSeed = NewSeed();
        GetTree().ReloadCurrentScene();
    }

    // On the last safe spot; collected coins are kept.
    private void Respawn()
    {
        _cat.Respawn(_checkpoint);
        FollowCat();
        _camera.ResetPhysicsInterpolation();
    }

    // The cat is always in the middle of the screen: the world scrolls around it.
    private void FollowCat()
    {
        _camera.Position = new Vector2(_cat.Position.X, 360);
        _camera.ForceUpdateScroll();
    }

    // The last place with floor on both sides, on whichever floor the cat is.
    private void RememberSafeSpot()
    {
        if (!_cat.IsOnFloor())
            return;

        int column = Mathf.FloorToInt(_cat.Position.X / Art.Tile);
        for (int floor = 0; floor <= 2; floor++)
        {
            if (!Mathf.IsEqualApprox(_cat.Position.Y, Art.SurfaceY(floor), 2f))
                continue;

            bool wide = _plan.ElevationAt(column - 1) >= floor
                && _plan.ElevationAt(column) >= floor
                && _plan.ElevationAt(column + 1) >= floor;
            bool crate = _plan.Crates.Exists(c => c.Elevation == floor && Math.Abs(c.Column - column) <= 1);
            if (wide && !crate)
                _checkpoint = new Vector2((column + 0.5f) * Art.Tile, Art.SurfaceY(floor));
        }
    }

    private void OnCoin()
    {
        _coins++;
        UpdateCoinLabel();
    }

    private void OnChest()
    {
        _finished = true;
        _cat.Celebrate();
        Sound.Victory();
        ShowTexts();
    }

    private void BuildHud()
    {
        var hud = new CanvasLayer();
        AddChild(hud);

        hud.AddChild(new Sprite2D
        {
            Texture = Art.Load("props/gold_coin_01"),
            Scale = new Vector2(0.16f, 0.16f),
            Position = new Vector2(44, 44),
        });

        _coinLabel = MakeLabel(32);
        _coinLabel.Position = new Vector2(74, 20);
        hud.AddChild(_coinLabel);
        UpdateCoinLabel();

        _help = MakeLabel(18);
        _help.AnchorTop = _help.AnchorBottom = 1;    // bottom of any screen
        _help.OffsetLeft = 20;
        _help.OffsetTop = -34;
        hud.AddChild(_help);

        _message = MakeLabel(36);
        _message.HorizontalAlignment = HorizontalAlignment.Center;
        _message.AnchorRight = 1;                  // as wide as the screen
        _message.OffsetTop = 40;
        _message.OffsetBottom = 240;
        hud.AddChild(_message);
        ShowTexts();
    }

    // Godot sends this to every node when the language changes.
    public override void _Notification(int what)
    {
        if (what == NotificationTranslationChanged && _message != null)
            ShowTexts();
    }

    private void ShowTexts()
    {
        _help.Text = $"{Tr("HELP")}      {string.Format(Tr("LEVEL"), _plan.Seed)}";
        _message.Text = _finished
            ? string.Format(Tr("WIN"), _coins, _plan.Coins.Count)
            : "";
    }

    private static Label MakeLabel(int size)
    {
        var label = new Label();
        label.AddThemeFontSizeOverride("font_size", size);
        label.AddThemeColorOverride("font_color", Colors.White);
        label.AddThemeColorOverride("font_outline_color", new Color("2a1638"));
        label.AddThemeConstantOverride("outline_size", size / 4);
        return label;
    }

    private void UpdateCoinLabel() => _coinLabel.Text = $"{_coins} / {_plan.Coins.Count}";

    private static int NewSeed() => Random.Shared.Next(1, 100000);

    // Replay a given level with:  godot --path . -- --seed=1234
    private static int? SeedFromCommandLine()
    {
        foreach (string argument in OS.GetCmdlineUserArgs())
            if (argument.StartsWith("--seed=") && int.TryParse(argument["--seed=".Length..], out int seed))
                return seed;
        return null;
    }
}
