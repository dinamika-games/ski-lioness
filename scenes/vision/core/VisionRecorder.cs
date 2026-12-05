using System;
using System.Collections.Generic;
using System.Globalization;
using System.IO;
using System.Text.Json;

// NOTE (mristin):
// The files in core/ must not depend on Godot so that we can unit-test the
// vision outside of the engine. See tests/SkiLioness.Tests.

namespace SkiLioness.Vision
{
    /// <summary>
    /// Record what the vision measured, as JSON lines, to study the stance of
    /// real players (see dev/stance/).
    /// </summary>
    /// <remarks>
    /// <para>
    /// Only numbers are recorded: where the joints are, and the signals of the
    /// stance. The camera pictures are not part of the recording (see the
    /// frames of the vision service, which are saved only on request).
    /// </para>
    /// <para>Every line is one JSON object with its "kind":</para>
    /// <list type="bullet">
    /// <item>"start": the size of the frames, the number of players and the note of the session;</item>
    /// <item>
    /// "pose": for each player (null if not seen), the 17 key points as x, y
    /// and score ("keypoints", in the pixels of the frame, not mirrored), the
    /// model which found them ("source") and the values of the
    /// <see cref="SkiStanceMeter"/> ("signals", by name; null where unknown);
    /// </item>
    /// <item>"frame": a camera frame saved as a picture, with its "index";</item>
    /// <item>"mark": e.g., when the player was called to lunge, with its "name".</item>
    /// </list>
    /// <para>
    /// Each line has the time "t" in seconds and the "label" of what the player
    /// was asked to do. The instance is not thread-safe; use it from a single
    /// thread only.
    /// </para>
    /// </remarks>
    public sealed class VisionRecorder : IDisposable
    {
        private readonly StreamWriter _writer;

        /// <summary>What the player is asked to do now, e.g., "lunge left".</summary>
        public string Label = "";

        /// <summary>How many lines were written.</summary>
        public int Lines { get; private set; }

        public VisionRecorder(string path)
        {
            var directory = Path.GetDirectoryName(Path.GetFullPath(path));
            if (!string.IsNullOrEmpty(directory))
            {
                Directory.CreateDirectory(directory);
            }

            _writer = new StreamWriter(path, append: false) { AutoFlush = false };
        }

        /// <summary>Write the start of the recording.</summary>
        public void RecordStart(double t, int width, int height, int players, string note)
        {
            Write(new Dictionary<string, object?>
            {
                ["kind"] = "start",
                ["t"] = t,
                ["label"] = Label,
                ["width"] = width,
                ["height"] = height,
                ["players"] = players,
                ["note"] = note,
                ["signals"] = SkiStanceMeter.Names,
                ["time"] = DateTime.Now.ToString("yyyy-MM-ddTHH:mm:ss", CultureInfo.InvariantCulture),
            });
        }

        /// <summary>
        /// Write the poses of the players and the values of their meters (see
        /// <see cref="SkiStanceMeter.Values"/>), one array per player.
        /// </summary>
        public void RecordPose(VisionSnapshot snapshot, IReadOnlyList<float[]> values)
        {
            var list = new List<object?>();
            for (int i = 0; i < snapshot.Players.Count; i++)
            {
                var pose = snapshot.Players[i];
                if (pose == null)
                {
                    list.Add(null);
                    continue;
                }

                var points = new float?[Pose.KeypointCount * 3];
                for (int k = 0; k < Pose.KeypointCount; k++)
                {
                    points[k * 3] = Rounded(pose.Keypoints[k].X, 2);
                    points[k * 3 + 1] = Rounded(pose.Keypoints[k].Y, 2);
                    points[k * 3 + 2] = Rounded(pose.Keypoints[k].Score, 3);
                }

                var named = new Dictionary<string, float?>();
                if (i < values.Count)
                {
                    var row = values[i];
                    for (int s = 0; s < row.Length && s < SkiStanceMeter.Names.Length; s++)
                    {
                        named[SkiStanceMeter.Names[s]] = Rounded(row[s], 4);
                    }
                }

                list.Add(new Dictionary<string, object?>
                {
                    ["keypoints"] = points,
                    ["source"] = i < snapshot.Sources.Count ? snapshot.Sources[i].ToString() : "",
                    ["signals"] = named,
                });
            }

            Write(new Dictionary<string, object?>
            {
                ["kind"] = "pose",
                ["t"] = snapshot.Timestamp,
                ["label"] = Label,
                ["ms"] = Math.Round(snapshot.InferenceMs, 2),
                ["players"] = list,
            });
        }

        /// <summary>Write that the camera frame of the time <paramref name="t"/> was saved as the picture <paramref name="index"/>.</summary>
        public void RecordFrame(double t, int index)
        {
            Write(new Dictionary<string, object?> { ["kind"] = "frame", ["t"] = t, ["label"] = Label, ["index"] = index });
        }

        /// <summary>Write a mark at the time <paramref name="t"/>, e.g., when the player was called to lunge.</summary>
        public void RecordMark(double t, string name)
        {
            Write(new Dictionary<string, object?> { ["kind"] = "mark", ["t"] = t, ["label"] = Label, ["name"] = name });
        }

        /// <summary>
        /// Round the value, or return null if it is not finite: JSON knows no
        /// NaN nor infinity, and a recording must never stop the vision.
        /// </summary>
        private static float? Rounded(float value, int digits) =>
            float.IsFinite(value) ? MathF.Round(value, digits) : null;

        private void Write(Dictionary<string, object?> line)
        {
            _writer.WriteLine(JsonSerializer.Serialize(line));
            Lines++;

            // NOTE (mristin):
            // Flush now and then, so that a crash loses at most a few lines.
            if (Lines % 50 == 0)
            {
                _writer.Flush();
            }
        }

        public void Dispose()
        {
            _writer.Flush();
            _writer.Dispose();
        }
    }
}  // namespace SkiLioness.Vision
