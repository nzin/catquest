using System;
using Godot;

/// <summary>Creates a level, keeps the cat centred and shows the score.</summary>
public partial class Main : Node2D
{
    // Kept across scene reloads, so "next level" can choose the seed.
    private static int? _nextSeed;

    private LevelPlan _plan;
    private Cat _cat;
    private Camera2D _camera;
    private Label _coinLabel;
    private Label _message;
    private Vector2 _checkpoint;
    private int _coins;
    private bool _finished;
    private bool _splashed;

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
        Sound.StartMusic();
    }

    public override void _PhysicsProcess(double delta)
    {
        // Below ground level there is only water.
        if (!_splashed && _cat.Position.Y > Art.GroundY + 60)
        {
            _splashed = true;
            Sound.Play("splash");
        }

        if (_cat.Position.Y > Art.GroundY + 260)
        {
            // Splash: back to the last safe spot, coins are kept.
            _cat.TeleportTo(_checkpoint);
            _splashed = false;
            FollowCat();
            _camera.ResetPhysicsInterpolation();
            return;
        }

        RememberSafeSpot();
        FollowCat();

        if (Input.IsActionJustPressed("new_level") || (_finished && Input.IsActionJustPressed("next_level")))
        {
            _nextSeed = NewSeed();
            GetTree().ReloadCurrentScene();
        }
    }

    // The cat is always in the middle of the screen: the world scrolls around it.
    private void FollowCat()
    {
        _camera.Position = new Vector2(_cat.Position.X, 360);
        _camera.ForceUpdateScroll();
    }

    private void RememberSafeSpot()
    {
        if (!_cat.IsOnFloor())
            return;

        int column = Mathf.FloorToInt(_cat.Position.X / Art.Tile);
        int elevation = _plan.ElevationAt(column);
        bool flat = elevation != LevelPlan.Gap
            && _plan.ElevationAt(column - 1) == elevation
            && _plan.ElevationAt(column + 1) == elevation
            && Mathf.IsEqualApprox(_cat.Position.Y, Art.SurfaceY(elevation), 2f);
        if (flat)
            _checkpoint = new Vector2((column + 0.5f) * Art.Tile, Art.SurfaceY(elevation));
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
        _message.Text = $"Level complete!\n{_coins} / {_plan.Coins.Count} coins\nPress Enter for a new level";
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

        var help = MakeLabel(18);
        help.Text = $"Arrows: move   Space: jump   R: new level   M: music      level #{_plan.Seed}";
        help.Position = new Vector2(20, 686);
        hud.AddChild(help);

        _message = MakeLabel(36);
        _message.HorizontalAlignment = HorizontalAlignment.Center;
        _message.Position = new Vector2(0, 40);
        _message.Size = new Vector2(1280, 200);
        hud.AddChild(_message);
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
