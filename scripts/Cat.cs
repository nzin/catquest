using Godot;

/// <summary>The player: sleeps, wakes up, runs, jumps and sits down at the end.</summary>
public partial class Cat : CharacterBody2D
{
    public enum Mood { Sleeping, Waking, Playing, Celebrating }

    // Tune these in the inspector (Cat.tscn) to change how the game feels.
    [Export] public float RunSpeed = 380f;
    [Export] public float Acceleration = 2600f;
    [Export] public float Gravity = 2400f;
    [Export] public float JumpSpeed = 950f;     // reaches about 2 tiles high
    [Export] public float SleepSeconds = 3f;

    private const float MaxFallSpeed = 1200f;
    private const float CoyoteTime = 0.1f;      // jump still works just after a ledge
    private const float JumpBuffer = 0.12f;     // jump pressed just before landing

    public Mood State { get; private set; } = Mood.Sleeping;

    private AnimatedSprite2D _sprite;
    private float _sleepLeft;
    private float _coyoteLeft;
    private float _bufferLeft;

    public override void _Ready()
    {
        _sprite = GetNode<AnimatedSprite2D>("Sprite");

        var frames = new SpriteFrames();
        Art.AddAnimation(frames, "sleeping", "cat/sleeping_", 16, 8, true);
        Art.AddAnimation(frames, "wake", "cat/wake_", 10, 9, false);
        Art.AddAnimation(frames, "idle", "cat/idle_", 20, 12, true);
        Art.AddAnimation(frames, "run", "cat/run_", 8, 14, true);
        Art.AddAnimation(frames, "jump", "cat/jump_", 12, 12, false);
        Art.AddAnimation(frames, "sit_down", "cat/sit_down_", 5, 10, false);
        Art.AddAnimation(frames, "sitting", "cat/sitting_", 20, 10, true);
        _sprite.SpriteFrames = frames;
        _sprite.AnimationFinished += OnAnimationFinished;
        _sprite.FlipH = true;   // the artwork faces left, the level goes right
        _sprite.Play("sleeping");

        _sleepLeft = SleepSeconds;
    }

    public void Celebrate()
    {
        State = Mood.Celebrating;
        _sprite.FlipH = true;
    }

    public void TeleportTo(Vector2 position)
    {
        Position = position;
        Velocity = Vector2.Zero;
        ResetPhysicsInterpolation();
    }

    public override void _PhysicsProcess(double delta)
    {
        float dt = (float)delta;
        bool playing = State == Mood.Playing;

        if (State == Mood.Sleeping)
        {
            _sleepLeft -= dt;
            bool poked = Input.IsActionJustPressed("jump")
                || Input.IsActionJustPressed("move_left")
                || Input.IsActionJustPressed("move_right");
            if (_sleepLeft <= 0 || poked)
            {
                State = Mood.Waking;
                _sprite.Play("wake");
                Sound.Play("meow");
            }
        }

        float direction = playing ? Input.GetAxis("move_left", "move_right") : 0f;

        var velocity = Velocity;
        velocity.X = Mathf.MoveToward(velocity.X, direction * RunSpeed, Acceleration * dt);
        velocity.Y = Mathf.Min(velocity.Y + Gravity * dt, MaxFallSpeed);

        _coyoteLeft = IsOnFloor() ? CoyoteTime : _coyoteLeft - dt;
        _bufferLeft = playing && Input.IsActionJustPressed("jump") ? JumpBuffer : _bufferLeft - dt;

        if (playing && _bufferLeft > 0 && _coyoteLeft > 0)
        {
            velocity.Y = -JumpSpeed;
            _bufferLeft = 0;
            _coyoteLeft = 0;
            Sound.Play("jump", -4f);
        }

        // Short tap = small hop, long press = full jump.
        if (Input.IsActionJustReleased("jump") && velocity.Y < -JumpSpeed * 0.45f)
            velocity.Y = -JumpSpeed * 0.45f;

        Velocity = velocity;
        bool wasAirborne = !IsOnFloor();
        float fallSpeed = velocity.Y;
        MoveAndSlide();
        if (wasAirborne && IsOnFloor() && fallSpeed > 300)
            Sound.Play("land", -3f);

        if (playing)
            Animate(direction);
        else if (State == Mood.Celebrating && IsOnFloor()
                 && _sprite.Animation != "sit_down" && _sprite.Animation != "sitting")
            _sprite.Play("sit_down");   // wait for the landing before sitting
    }

    private void Animate(float direction)
    {
        if (direction != 0)
            _sprite.FlipH = direction > 0;

        if (!IsOnFloor())
        {
            // Pick the jump pose from the vertical speed rather than from time.
            _sprite.Animation = "jump";
            _sprite.Pause();
            _sprite.Frame = Velocity.Y < -400 ? 5 : Velocity.Y < 100 ? 6 : Velocity.Y < 500 ? 8 : 9;
        }
        else
        {
            _sprite.Play(Mathf.Abs(Velocity.X) > 20 ? "run" : "idle");
        }
    }

    private void OnAnimationFinished()
    {
        if (_sprite.Animation == "wake")
        {
            State = Mood.Playing;
            _sprite.Play("idle");
        }
        else if (_sprite.Animation == "sit_down")
        {
            _sprite.Play("sitting");
        }
    }
}
