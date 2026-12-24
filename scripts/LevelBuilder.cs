using System;
using Godot;

/// <summary>Turns a <see cref="LevelPlan"/> into nodes: terrain, props and decoration.</summary>
public static class LevelBuilder
{
    private const int RowsBelowGround = 3;
    private const float FloorThickness = 20;

    public static void Build(Node2D parent, LevelPlan plan, Action onCoin, Action onChest)
    {
        BuildWater(parent, plan);
        BuildTerrain(parent, plan);
        BuildColliders(parent, plan);
        Decorate(parent, plan);

        foreach (var (column, elevation, width) in plan.Platforms)
            BuildPlatform(parent, column, elevation, width);

        foreach (var (column, elevation) in plan.Crates)
            BuildCrate(parent, column, elevation);

        foreach (var (column, elevation) in plan.Coins)
        {
            var coin = new Coin
            {
                Position = new Vector2((column + 0.5f) * Art.Tile, Art.SurfaceY(elevation)),
            };
            coin.Collected += onCoin;
            parent.AddChild(coin);
        }

        var chest = new Chest
        {
            Position = new Vector2((plan.ChestColumn + 0.5f) * Art.Tile,
                Art.SurfaceY(plan.ElevationAt(plan.ChestColumn))),
        };
        chest.Opened += onChest;
        parent.AddChild(chest);
    }

    // Like the pack's example picture, raised ground is a block sitting on the
    // ground below it, with the colour alternating between levels.
    private static void BuildTerrain(Node2D parent, LevelPlan plan)
    {
        for (int layer = 0; layer <= 2; layer++)
        {
            string color = layer == 1 ? "pink" : "purple";

            for (int column = 0; column < plan.Width; column++)
            {
                if (plan.ElevationAt(column) < layer)
                    continue;

                bool left = plan.ElevationAt(column - 1) >= layer;
                bool right = plan.ElevationAt(column + 1) >= layer;

                string top = !left ? "block-outer-corner-with-platform-top-left"
                    : !right ? "block-outer-corner-with-platform-top-right"
                    : "block-top-with-platform-horizontal-repeating";
                float surface = Art.SurfaceY(layer);
                // Raised blocks are stretched a little so they overlap the grass below.
                float height = layer == 0 ? Art.Tile : Art.Tile + 10;
                AddTile(parent, $"tiles/{color}/{top}", column, surface - 4, -10 + layer, height);

                if (layer > 0)
                    continue;

                string body = !left ? "block-left-edge-vertical"
                    : !right ? "block-right-edge-vertical"
                    : "fill-texture";
                for (int row = 1; row <= RowsBelowGround; row++)
                    AddTile(parent, $"tiles/{color}/{body}", column, surface - 4 + row * Art.Tile, -10);
            }
        }
    }

    private static void AddTile(Node2D parent, string path, int column, float top, int z,
        float height = Art.Tile)
    {
        parent.AddChild(new Sprite2D
        {
            Texture = Art.Load(path),
            Centered = false,
            Position = new Vector2(column * Art.Tile, top),
            Scale = new Vector2(Art.TileScale, height / 256f),
            ZIndex = z,
        });
    }

    // The base ground is solid. Every floor above it can be jumped through from
    // below and left with the Down key, so the cat can also walk underneath.
    private static void BuildColliders(Node2D parent, LevelPlan plan)
    {
        for (int layer = 0; layer <= 2; layer++)
        {
            // One box per run of columns, so the cat never snags on tile seams.
            int start = -1;
            for (int column = 0; column <= plan.Width; column++)
            {
                if (column < plan.Width && plan.Ground[column] >= layer)
                {
                    if (start < 0)
                        start = column;
                    continue;
                }
                if (start < 0)
                    continue;

                float top = Art.SurfaceY(layer);
                float height = layer == 0 ? 3 * Art.Tile : FloorThickness;
                AddBox(parent, new Rect2(start * Art.Tile, top,
                    (column - start) * Art.Tile, height), floating: layer > 0);
                start = -1;
            }
        }

        // Invisible walls at both ends.
        foreach (int column in new[] { plan.LeftWallColumn, plan.RightWallColumn })
            AddBox(parent, new Rect2(column * Art.Tile - 10, -600, 20, 1400));
    }

    private static void AddBox(Node2D parent, Rect2 rect, bool floating = false)
    {
        var body = new StaticBody2D { Position = rect.GetCenter() };
        body.AddChild(new CollisionShape2D
        {
            Shape = new RectangleShape2D { Size = rect.Size },
            OneWayCollision = floating,
        });
        if (floating)
            body.AddToGroup(Cat.DroppableGroup);
        parent.AddChild(body);
    }

    private static void BuildPlatform(Node2D parent, int column, float elevation, int width)
    {
        float surface = Art.SurfaceY(elevation);
        for (int i = 0; i < width; i++)
        {
            string tile = i == 0 ? "island-left-end"
                : i == width - 1 ? "island-right-end"
                : "island-center-repeating";
            AddTile(parent, $"tiles/purple/{tile}", column + i, surface - 4, -5);
        }
        AddBox(parent, new Rect2(column * Art.Tile, surface, width * Art.Tile, FloorThickness),
            floating: true);
    }

    private static void BuildCrate(Node2D parent, int column, int elevation)
    {
        const float scale = 0.24f;
        var feet = new Vector2((column + 0.5f) * Art.Tile, Art.SurfaceY(elevation));
        parent.AddChild(Art.Standing("props/crate_01", feet, scale, -1));
        AddBox(parent, new Rect2(feet.X - 42, feet.Y - 80, 84, 80));
    }

    private static void BuildWater(Node2D parent, LevelPlan plan)
    {
        var frames = new SpriteFrames();
        Art.AddAnimation(frames, "flow", "water/water_tile_frame_", 10, 10, true, 1, "D2");

        for (int column = 0; column < plan.Width; column++)
        {
            var water = new AnimatedSprite2D
            {
                SpriteFrames = frames,
                Animation = "flow",
                Centered = false,
                Position = new Vector2(column * Art.Tile, Art.GroundY + 50),
                Scale = new Vector2(Art.TileScale, Art.TileScale),
                ZIndex = -15,
                Autoplay = "flow",
            };
            parent.AddChild(water);
            for (int row = 1; row <= 2; row++)
                AddTile(parent, "water/fill", column, Art.GroundY + 50 + row * Art.Tile - 2, -16);
        }
    }

    private static void Decorate(Node2D parent, LevelPlan plan)
    {
        // Separate random stream: changing decoration never changes the layout.
        var random = new Random(plan.Seed ^ 0x5eed);
        string[] greens = { "dark_green", "light_green", "pink" };
        string[] flowers = { "tulip_red", "tulip_yellow", "tulip_white", "snowdrop_pink", "dogwood_blue" };

        string Any(string[] options) => options[random.Next(options.Length)];

        Vector2 Feet(int column, float dx = 0.5f) =>
            new((column + dx) * Art.Tile, Art.SurfaceY(plan.ElevationAt(column)) + 4);

        bool Solid(int column) =>
            plan.ElevationAt(column) != LevelPlan.Gap
            && plan.ElevationAt(column - 1) == plan.ElevationAt(column)
            && plan.ElevationAt(column + 1) == plan.ElevationAt(column);

        for (int column = 1; column < plan.Width - 1; column++)
        {
            if (!Solid(column) || column == plan.ChestColumn)
                continue;

            if (column % 7 == 3 && random.Next(3) != 0)
            {
                string color = Any(greens);
                int shape = random.Next(1, 4);
                var feet = Feet(column);
                parent.AddChild(Art.Standing("env/tree_trunk_01", feet, 0.3f, -13));
                var crown = Art.Standing($"env/tree_top_0{shape}_{color}",
                    feet - new Vector2(0, 260), 0.26f, -12);
                parent.AddChild(crown);
            }

            float roll = (float)random.NextDouble();
            var spot = Feet(column, (float)random.NextDouble());
            if (roll < 0.15f)
                parent.AddChild(Art.Standing($"env/bush_0{random.Next(1, 4)}_{Any(greens)}", spot, 0.2f, -4));
            else if (roll < 0.35f)
                parent.AddChild(Art.Standing($"env/grass_green_0{random.Next(1, 3)}", spot, 0.25f, -3));
            else if (roll < 0.50f)
                parent.AddChild(Art.Standing($"env/{Any(flowers)}", spot, 0.18f, -3));
            else if (roll < 0.55f)
                parent.AddChild(Art.Standing(random.Next(2) == 0 ? "env/rock_bare" : "env/rock_grass_top", spot, 0.2f, -3));
            else if (roll < 0.60f)
                parent.AddChild(Art.Standing("env/fiddle_head_large_green_01", spot, 0.25f, -4));
        }

        parent.AddChild(Art.Standing("props/sign_post_light_with_paper",
            Feet(plan.SpawnColumn + 2), 0.22f, -2));
    }
}
