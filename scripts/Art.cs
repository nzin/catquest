using Godot;

/// <summary>Shared sizes and small helpers to place the artwork.</summary>
public static class Art
{
    public const float Tile = 96f;          // one grid cell on screen
    public const float TileScale = 0.375f;  // 256 px source tile -> 96 px
    public const float GroundY = 528f;      // screen Y of elevation 0

    public static float SurfaceY(float elevation) => GroundY - elevation * Tile;

    public static Texture2D Load(string path) => GD.Load<Texture2D>($"res://art/{path}.png");

    /// <summary>A sprite standing on <paramref name="feet"/> (bottom centre).</summary>
    public static Sprite2D Standing(string path, Vector2 feet, float scale, int z)
    {
        var texture = Load(path);
        return new Sprite2D
        {
            Texture = texture,
            Scale = new Vector2(scale, scale),
            Position = feet - new Vector2(0, texture.GetHeight() * scale / 2f),
            ZIndex = z,
        };
    }

    /// <summary>Looping or one shot animation from numbered files.</summary>
    public static void AddAnimation(SpriteFrames frames, string name, string pathPrefix,
        int count, float fps, bool loop, int firstNumber = 0, string format = "D3")
    {
        frames.AddAnimation(name);
        frames.SetAnimationSpeed(name, fps);
        frames.SetAnimationLoopMode(name,
            loop ? SpriteFrames.LoopMode.Linear : SpriteFrames.LoopMode.None);
        for (int i = 0; i < count; i++)
            frames.AddFrame(name, Load(pathPrefix + (firstNumber + i).ToString(format)));
    }
}
