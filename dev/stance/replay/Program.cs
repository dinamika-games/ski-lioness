// Replay recordings of dev/stance/record_stance.gd (or of tests/data/stance/)
// through the stance meter of the game, cold, and print what it reads now: to
// see what a change of SkiStanceMeter does to real poses before playing.
//
//   dotnet run --project dev/stance/replay -- [--every 6] [--player 0]
//       [--set SpineShare=0 ...] [--no-legs] <recording.jsonl[.gz]>...
//
// --set overrides a public number of the meter (the "(tune)" numbers of
// DESIGN.md), e.g. --set SpineShare=0 --set LeanFrom=1000 to read without the
// lean of the spine. --no-legs drops the knees and the ankles, as a laptop
// camera often misses them. Every line shows the time, the label of the recording, the
// lean of the spine (degrees), the offset of the belly (units), the steer, the
// neutral and the belly (pixels) and the tuck.

using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.IO.Compression;
using System.Text.Json;
using SkiLioness.Vision;

int every = 6;
int player = 0;
bool noLegs = false;
var settings = new List<(string Name, float Value)>();
var paths = new List<string>();
for (int k = 0; k < args.Length; k++)
{
    switch (args[k])
    {
        case "--every":
            every = int.Parse(args[++k], CultureInfo.InvariantCulture);
            break;
        case "--player":
            player = int.Parse(args[++k], CultureInfo.InvariantCulture);
            break;
        case "--no-legs":
            noLegs = true;
            break;
        case "--set":
            var pair = args[++k].Split('=', 2);
            settings.Add((pair[0], float.Parse(pair[1], CultureInfo.InvariantCulture)));
            break;
        default:
            paths.Add(args[k]);
            break;
    }
}

if (paths.Count == 0)
{
    Console.Error.WriteLine("Usage: replay [--every N] [--player K] [--set Name=value]... [--no-legs] <recording.jsonl[.gz]>...");
    return 1;
}

foreach (var path in paths)
{
    var meter = new SkiStanceMeter();
    foreach (var (name, value) in settings)
    {
        var field = typeof(SkiStanceMeter).GetField(name)
            ?? throw new ArgumentException($"The meter has no public number {name}.");
        field.SetValue(meter, field.FieldType == typeof(double) ? (object)(double)value : value);
    }

    var scale = new BodyScale();
    Console.WriteLine(Path.GetFileName(path));
    Stream stream = File.OpenRead(path);
    if (path.EndsWith(".gz", StringComparison.Ordinal))
    {
        stream = new GZipStream(stream, CompressionMode.Decompress);
    }

    using var reader = new StreamReader(stream);
    int height = 480;
    int count = 0;
    string? line;
    while ((line = reader.ReadLine()) != null)
    {
        using var document = JsonDocument.Parse(line);
        var record = document.RootElement;
        string kind = record.GetProperty("kind").GetString() ?? "";
        if (kind == "start")
        {
            height = record.GetProperty("height").GetInt32();
            continue;
        }

        if (kind != "pose")
        {
            continue;
        }

        double t = record.GetProperty("t").GetDouble();
        string label = record.TryGetProperty("label", out var labelElement) ? labelElement.GetString() ?? "" : "";
        var pose = PoseOf(record, player, noLegs);
        float unit = scale.Observe(t, pose, 0.3f);
        meter.Observe(t, pose, unit, height);
        if (count++ % every == 0)
        {
            Console.WriteLine(
                FormattableString.Invariant(
                    $"  t {t,7:F2} {label,-20} spine {meter.Spine,6:F1} offset {meter.Offset,6:F2} steer {meter.Steer,5:F2} neutral {meter.NeutralX,5:F0} belly {meter.PointX,5:F0} tuck {meter.Tuck,4:F2}"
                )
            );
        }
    }
}

return 0;

static Pose? PoseOf(JsonElement record, int player, bool noLegs)
{
    var players = record.GetProperty("players");
    if (players.GetArrayLength() <= player || players[player].ValueKind != JsonValueKind.Object)
    {
        return null;
    }

    var numbers = players[player].GetProperty("keypoints");
    var keypoints = new Keypoint[Pose.KeypointCount];
    float left = float.MaxValue, top = float.MaxValue, right = float.MinValue, bottom = float.MinValue;
    for (int k = 0; k < Pose.KeypointCount; k++)
    {
        float x = numbers[3 * k].GetSingle();
        float y = numbers[3 * k + 1].GetSingle();
        bool leg = k >= (int)BodyPart.LeftKnee;
        keypoints[k] = new Keypoint(x, y, noLegs && leg ? 0f : numbers[3 * k + 2].GetSingle());
        left = Math.Min(left, x);
        top = Math.Min(top, y);
        right = Math.Max(right, x);
        bottom = Math.Max(bottom, y);
    }

    return new Pose(keypoints, new BoundingBox(left, top, right, bottom), 1f);
}
