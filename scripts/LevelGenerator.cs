using System;
using System.Collections.Generic;

/// <summary>
/// Plain data describing a level, in tile units. "Elevation" counts tiles above
/// the base ground: 0 is the lowest ground, 2 the highest.
/// </summary>
public class LevelPlan
{
    public const int Gap = -1;

    public int Seed;
    public int[] Ground;
    public readonly List<(int Column, float Elevation, int Width)> Platforms = new();
    public readonly List<(float Column, float Elevation)> Coins = new();
    public readonly List<(int Column, int Elevation)> Crates = new();
    public int SpawnColumn;
    public int ChestColumn;
    public int LeftWallColumn;
    public int RightWallColumn;

    public int Width => Ground.Length;

    public int ElevationAt(int column) =>
        column < 0 || column >= Width ? Gap : Ground[column];
}

/// <summary>
/// Builds a level out of short random "chunks". Every chunk respects what the cat
/// can do (climb 1 tile, cross a 2 tile gap), so each level can be finished.
/// </summary>
public static class LevelGenerator
{
    private enum Chunk { Flat, StepUp, StepDown, Water, Island, Crate }

    private const int MiddleLength = 80;
    private const int MaxElevation = 2;

    public static LevelPlan Generate(int seed)
    {
        var random = new Random(seed);
        var plan = new LevelPlan { Seed = seed };
        var ground = new List<int>();
        int height = 1;
        Chunk previous = Chunk.Flat;

        void Fill(int length, int elevation)
        {
            for (int i = 0; i < length; i++)
                ground.Add(elevation);
        }

        // Quiet start: the cat sleeps here.
        Fill(22, height);
        plan.LeftWallColumn = 12;
        plan.SpawnColumn = 16;
        for (int i = 0; i < 3; i++)
            plan.Coins.Add((19 + i, height + 0.5f));

        int middleEnd = ground.Count + MiddleLength;
        while (ground.Count < middleEnd)
        {
            Chunk chunk = Pick(random, height, previous);
            int start = ground.Count;

            switch (chunk)
            {
                case Chunk.Flat:
                {
                    int length = random.Next(4, 7);
                    Fill(length, height);
                    if (random.Next(2) == 0)
                        for (int i = 1; i < length - 1; i++)
                            plan.Coins.Add((start + i, height + 0.5f));
                    break;
                }
                case Chunk.StepUp:
                case Chunk.StepDown:
                {
                    height += chunk == Chunk.StepUp ? 1 : -1;
                    Fill(random.Next(4, 7), height);
                    plan.Coins.Add((start + 1.5f, height + 1.2f));
                    break;
                }
                case Chunk.Water:
                {
                    Fill(2, LevelPlan.Gap);
                    // Coins arc over the water and show the jump to make.
                    plan.Coins.Add((start - 0.5f, height + 1.0f));
                    plan.Coins.Add((start + 0.5f, height + 1.6f));
                    plan.Coins.Add((start + 1.5f, height + 1.0f));
                    // Landing is level or one tile lower, never higher.
                    if (height > 0 && random.Next(3) == 0)
                        height--;
                    Fill(4, height);
                    break;
                }
                case Chunk.Island:
                {
                    Fill(8, height);
                    int width = random.Next(2, 4);
                    float elevation = height + 1.5f;
                    plan.Platforms.Add((start + 3, elevation, width));
                    for (int i = 0; i < width; i++)
                        plan.Coins.Add((start + 3 + i, elevation + 0.5f));
                    break;
                }
                case Chunk.Crate:
                {
                    Fill(7, height);
                    plan.Crates.Add((start + 3, height));
                    plan.Coins.Add((start + 3, height + 2.0f));
                    break;
                }
            }

            previous = chunk;
        }

        // Quiet end with the chest, on the base floor: it cannot be walked under.
        int end = ground.Count;
        Fill(19, 0);
        plan.ChestColumn = end + 6;
        plan.RightWallColumn = end + 10;

        plan.Ground = ground.ToArray();
        return plan;
    }

    private static Chunk Pick(Random random, int height, Chunk previous)
    {
        while (true)
        {
            var chunk = (Chunk)random.Next(6);
            if (chunk == previous)
                continue;
            if (chunk == Chunk.StepUp && height >= MaxElevation)
                continue;
            if (chunk == Chunk.StepDown && height <= 0)
                continue;
            return chunk;
        }
    }
}
