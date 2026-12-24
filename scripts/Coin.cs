using System;
using Godot;

/// <summary>A spinning gold coin that disappears when the cat touches it.</summary>
public partial class Coin : Area2D
{
    public event Action Collected;

    private static SpriteFrames _frames;
    private bool _taken;

    public override void _Ready()
    {
        CollisionLayer = 0;
        CollisionMask = 2;  // the cat

        if (_frames == null)
        {
            _frames = new SpriteFrames();
            Art.AddAnimation(_frames, "spin", "props/gold_coin_", 4, 8, true, 1, "D2");
        }

        var sprite = new AnimatedSprite2D { SpriteFrames = _frames, Scale = new Vector2(0.16f, 0.16f) };
        AddChild(sprite);
        sprite.Play("spin");

        AddChild(new CollisionShape2D { Shape = new CircleShape2D { Radius = 22 } });
        BodyEntered += OnBodyEntered;
    }

    private void OnBodyEntered(Node2D body)
    {
        if (_taken || body is not Cat)
            return;
        _taken = true;
        Sound.Play("coin", -5f);
        Collected?.Invoke();

        var tween = CreateTween().SetParallel();
        tween.TweenProperty(this, "position", Position + new Vector2(0, -60), 0.25);
        tween.TweenProperty(this, "modulate:a", 0f, 0.25);
        tween.Chain().TweenCallback(Callable.From(QueueFree));
    }
}
