using Godot;

/// <summary>Sky, clouds and hills. Far layers scroll slower than the level.</summary>
public static class Background
{
    public static void Build(Node parent)
    {
        // The sky never moves.
        var sky = new CanvasLayer { Layer = -10 };
        var gradient = new TextureRect
        {
            Texture = Art.Load("bg/sky_stripe"),
            ExpandMode = TextureRect.ExpandModeEnum.IgnoreSize,
            StretchMode = TextureRect.StretchModeEnum.Scale,
        };
        gradient.SetAnchorsAndOffsetsPreset(Control.LayoutPreset.FullRect);
        sky.AddChild(gradient);
        parent.AddChild(sky);

        var clouds = Layer(parent, 0.1f, 2000, -103);
        Place(clouds, "bg/cloud_03", new Vector2(250, 130), 0.35f);
        Place(clouds, "bg/cloud_04", new Vector2(950, 230), 0.35f);
        Place(clouds, "bg/cloud_02", new Vector2(1600, 90), 0.4f);

        var mountains = Layer(parent, 0.2f, 1356, -102);
        Place(mountains, "bg/background_mountains", new Vector2(678, 450), 0.6f);

        var hills = Layer(parent, 0.4f, 2200, -101);
        Place(hills, "bg/foreground_hill_03_light_pink", new Vector2(250, 620), 0.3f);
        Place(hills, "bg/foreground_hill_01_light_green", new Vector2(820, 720), 0.28f);
        Place(hills, "bg/foreground_hill_02_light_purple", new Vector2(1350, 680), 0.27f);
        Place(hills, "bg/foreground_hill_01_light_green", new Vector2(1850, 820), 0.33f);
    }

    private static Parallax2D Layer(Node parent, float speed, float repeatWidth, int z)
    {
        var layer = new Parallax2D
        {
            ScrollScale = new Vector2(speed, 1),
            RepeatSize = new Vector2(repeatWidth, 0),
            RepeatTimes = 4,
            ZIndex = z,
        };
        parent.AddChild(layer);
        return layer;
    }

    private static void Place(Node parent, string path, Vector2 center, float scale)
    {
        parent.AddChild(new Sprite2D
        {
            Texture = Art.Load(path),
            Position = center,
            Scale = new Vector2(scale, scale),
        });
    }
}
