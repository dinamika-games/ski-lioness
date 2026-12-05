using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Threading.Tasks;

// NOTE (mristin):
// The files in core/ must not depend on Godot so that we can unit-test the
// vision outside of the engine. See tests/SkiLioness.Tests.

namespace SkiLioness.Vision
{
    /// <summary>Tell which model found a pose.</summary>
    public enum PoseSource
    {
        /// <summary>Nobody was found.</summary>
        None,

        /// <summary>RTMO, which looks at the whole picture.</summary>
        Rtmo,

        /// <summary>RTMPose-t, which follows the player in the box of the previous frame.</summary>
        RtmPose,
    }

    /// <summary>Hold what the vision found in one frame; immutable.</summary>
    public sealed class VisionSnapshot
    {
        /// <summary>The time of the frame, on the clock of the vision service.</summary>
        public double Timestamp { get; init; }

        public int Width { get; init; }
        public int Height { get; init; }

        /// <summary>
        /// The pose of each player, or null for a player who is not in the
        /// picture; with two players, each in their own half of the picture (see
        /// <see cref="PlayerSplit"/>).
        /// </summary>
        public IReadOnlyList<Pose?> Players { get; init; } = Array.Empty<Pose?>();

        /// <summary>Which model found the pose of each player.</summary>
        public IReadOnlyList<PoseSource> Sources { get; init; } = Array.Empty<PoseSource>();

        /// <summary>How long the poses took, in milliseconds.</summary>
        public double InferenceMs { get; init; }
    }

    /// <summary>Find the players with RTMO, and follow each with RTMPose-t.</summary>
    /// <remarks>
    /// <para>
    /// RTMPose-t follows a player on every frame, in the box of their previous
    /// pose. RTMO, which is slower, runs only while some player is not followed:
    /// at the start, and when a player was lost or left their half of the
    /// picture. While everybody is followed, RTMO looks for a closer person
    /// now and then in the background, so that following never waits for it
    /// (it took 300 to 400 ms on a laptop, and the player's dot jumped).
    /// </para>
    /// <para>The instance is not thread-safe; use it from a single thread only.</para>
    /// </remarks>
    public sealed class PoseFollower : IDisposable
    {
        /// <summary>RTMO picks the players by the key points of at least this score.</summary>
        public float KeypointThreshold = 0.5f;

        /// <summary>While tracking, look for a closer person this often, in seconds (RTMO is slow).</summary>
        public double RecheckSeconds = 1.5;

        /// <summary>Switch to another person whose unit is at least this many times the tracked one.</summary>
        public float SwitchFactor = 1.3f;

        private double _checkedAt = double.NegativeInfinity;

        /// <summary>RTMO looking for a closer person in the background, or null.</summary>
        private Task<List<Pose>>? _recheck;

        private readonly RtmoPoseEstimator _finder;
        private readonly RtmPoseTracker[] _trackers;
        private readonly List<Pose> _found = new();

        /// <param name="rtmoModel">The bytes of the RTMO model.</param>
        /// <param name="rtmPoseModel">The bytes of the RTMPose-t model.</param>
        public PoseFollower(byte[] rtmoModel, byte[] rtmPoseModel, int threads = 2)
        {
            _finder = new RtmoPoseEstimator(rtmoModel, threads);
            _trackers = new RtmPoseTracker[PlayerSplit.MaxPlayers];
            try
            {
                for (int i = 0; i < _trackers.Length; i++)
                {
                    _trackers[i] = new RtmPoseTracker(rtmPoseModel, 1);
                }
            }
            catch
            {
                Dispose();
                throw;
            }
        }

        /// <summary>Find the poses of the players (1 or 2) in the frame.</summary>
        public VisionSnapshot Process(Frame frame, int playerCount = 1)
        {
            var stopwatch = Stopwatch.StartNew();
            int count = Math.Clamp(playerCount, 1, PlayerSplit.MaxPlayers);
            var players = new Pose?[count];
            var sources = new PoseSource[count];

            bool anyLost = false;
            for (int i = 0; i < count; i++)
            {
                var pose = _trackers[i].Track(frame);
                if (pose != null && !InHalf(pose, frame.Width, i, count))
                {
                    _trackers[i].Lose();
                    pose = null;
                }

                players[i] = pose;
                sources[i] = pose != null ? PoseSource.RtmPose : PoseSource.None;
                anyLost |= pose == null;
            }

            for (int i = count; i < _trackers.Length; i++)
            {
                _trackers[i].Lose();
            }

            // NOTE (mristin):
            // The tracker keeps whom it follows. If it locked onto someone in
            // the background (many people in the room), we look again now and
            // then, and switch to a clearly closer person. The look is a few
            // frames old when it is done, so we only move the tracker there; it
            // follows the closer person from the next frame on.
            if (_recheck != null && _recheck.IsCompleted)
            {
                var found = _recheck.IsCompletedSuccessfully ? _recheck.Result : new List<Pose>();
                _recheck = null;
                for (int i = 0; i < count; i++)
                {
                    var closer = players[i] != null ? Closer(found, players[i]!, frame.Width, i, count) : null;
                    if (closer != null)
                    {
                        _trackers[i].Seed(closer);
                    }
                }
            }

            if (!anyLost && _recheck == null && frame.Timestamp - _checkedAt >= RecheckSeconds)
            {
                _checkedAt = frame.Timestamp;
                _recheck = Task.Run(() =>
                {
                    var found = new List<Pose>();
                    _finder.Estimate(frame, found);
                    return found;
                });
            }

            if (anyLost)
            {
                // NOTE (mristin):
                // RTMO is not thread-safe: let the look in the background end.
                WaitForRecheck();
                _checkedAt = frame.Timestamp;
                _finder.Estimate(frame, _found);
                for (int i = 0; i < count; i++)
                {
                    if (players[i] != null)
                    {
                        continue;
                    }

                    var pose = PlayerSelection.Pick(_found, KeypointThreshold, frame.Width, i, count);
                    if (pose != null && _trackers[i].Seed(pose))
                    {
                        players[i] = pose;
                        sources[i] = PoseSource.Rtmo;
                    }
                }
            }

            return new VisionSnapshot
            {
                Timestamp = frame.Timestamp,
                Width = frame.Width,
                Height = frame.Height,
                Players = players,
                Sources = sources,
                InferenceMs = stopwatch.Elapsed.TotalMilliseconds,
            };
        }

        /// <summary>
        /// Return the person found by RTMO who is clearly closer than the
        /// tracked one, and not the same person; null if there is none.
        /// </summary>
        private Pose? Closer(List<Pose> found, Pose tracked, int frameWidth, int player, int playerCount)
        {
            var best = PlayerSelection.Pick(found, KeypointThreshold, frameWidth, player, playerCount);
            if (best == null)
            {
                return null;
            }

            float? bestUnit = best.Unit(KeypointThreshold);

            // NOTE (mristin):
            // The tracker scores the key points differently from RTMO, so we
            // compare only the units; a tracked person without a unit is lost.
            float? trackedUnit = tracked.Unit(KeypointThreshold);
            bool same = BoundingBox.IntersectionOverUnion(best.Box, tracked.Box) > 0.3f;
            if (same || bestUnit == null)
            {
                return null;
            }

            return trackedUnit == null || bestUnit.Value >= SwitchFactor * trackedUnit.Value ? best : null;
        }

        /// <summary>Whether the pose is still in the half of the player (any pose with one player).</summary>
        private bool InHalf(Pose pose, int frameWidth, int player, int playerCount)
        {
            if (playerCount <= 1)
            {
                return true;
            }

            var head = pose.Head(KeypointThreshold);
            float x = head?.X ?? pose.Box.CenterX;
            return PlayerSplit.PlayerOf(x, frameWidth, playerCount) == player;
        }

        private void WaitForRecheck()
        {
            if (_recheck == null)
            {
                return;
            }

            try
            {
                _recheck.Wait();
            }
            catch (AggregateException)
            {
                // NOTE (mristin):
                // A failed look in the background is only a missed look.
            }

            _recheck = null;
        }

        public void Dispose()
        {
            WaitForRecheck();
            foreach (var tracker in _trackers)
            {
                tracker?.Dispose();
            }

            _finder?.Dispose();
        }
    }
}  // namespace SkiLioness.Vision
