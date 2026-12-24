using System;
using Godot;

/// <summary>The goal of the level. Opens when the cat reaches it.</summary>
public partial class Chest : Area2D
{
    private const float ArtScale = 0.5f;

    public event Action Opened;

    private Sprite2D _sprite;
    private bool _open;

    public override void _Ready()
    {
        CollisionLayer = 0;
        CollisionMask = 2;  // the cat

        _sprite = Art.Standing("props/chest_closed", Vector2.Zero, ArtScale, 0);
        AddChild(_sprite);
        AddChild(new CollisionShape2D
        {
            // In front of the chest, so the cat stops beside it, and tall, so
            // it cannot be jumped over.
            Position = new Vector2(-80, -300),
            Shape = new RectangleShape2D { Size = new Vector2(20, 600) },
        });
        BodyEntered += OnBodyEntered;
    }

    private void OnBodyEntered(Node2D body)
    {
        if (_open || body is not Cat)
            return;
        _open = true;

        // The open picture is taller: keep its bottom on the ground.
        var texture = Art.Load("props/chest_open");
        _sprite.Texture = texture;
        _sprite.Position = new Vector2(0, -texture.GetHeight() * ArtScale / 2f);

        Sound.Play("chest");
        Burst();
        Opened?.Invoke();
    }

    private void Burst()
    {
        for (int i = 0; i < 7; i++)
        {
            var coin = new Sprite2D
            {
                Texture = Art.Load("props/gold_coin_01"),
                Scale = new Vector2(0.13f, 0.13f),
                Position = new Vector2(0, -60),
                ZIndex = 2,
            };
            AddChild(coin);

            var target = new Vector2((i - 3) * 38, -180 + Mathf.Abs(i - 3) * 22);
            var tween = coin.CreateTween();
            tween.TweenInterval(i * 0.05);
            tween.TweenProperty(coin, "position", target, 0.45)
                .SetTrans(Tween.TransitionType.Quad).SetEase(Tween.EaseType.Out);
            tween.TweenProperty(coin, "modulate:a", 0f, 0.6).SetDelay(0.3);
            tween.TweenCallback(Callable.From(coin.QueueFree));
        }
    }
}
