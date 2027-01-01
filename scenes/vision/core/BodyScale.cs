using System.Collections.Generic;
using System.Linq;

// NOTE (mristin):
// The files in core/ must not depend on Godot so that we can unit-test the
// vision outside of the engine. See tests/SkiLioness.Tests.

namespace SkiLioness.Vision
{
    /// <summary>
    /// Keep the unit of length of a player: a high percentile of the width of
    /// the shoulders of late, so that neither a twist (which narrows the
    /// shoulders in the picture for a moment) nor a single wrong pose (which
    /// spreads them) changes the unit.
    /// </summary>
    /// <remarks>
    /// The widest of late (the first version) took every wrong pose for 4 s: a
    /// pose log of 2026-12-05 read 200 px instead of 120 px, and the steer went
    /// to the end stop. The width falls back on the ears and the eyes (see
    /// <see cref="Pose.Unit"/>) when a shoulder is missing. The instance is not
    /// thread-safe.
    /// </remarks>
    public sealed class BodyScale
    {
        /// <summary>Keep the widths of the last this many seconds.</summary>
        public double Window = 4.0;

        /// <summary>The unit is this percentile of the widths in the window.</summary>
        public double Percentile = 0.75;

        private readonly Queue<(double T, float Width)> _widths = new();

        /// <summary>The unit in frame pixels, or NaN before the first width.</summary>
        public float Unit { get; private set; } = float.NaN;

        /// <summary>Observe the pose at the time <paramref name="t"/>, in seconds, and return the unit.</summary>
        public float Observe(double t, Pose? pose, float threshold)
        {
            while (_widths.Count > 0 && t - _widths.Peek().T > Window)
            {
                _widths.Dequeue();
            }

            var width = pose?.Unit(threshold);
            if (width != null)
            {
                _widths.Enqueue((t, width.Value));
            }

            if (_widths.Count == 0)
            {
                Unit = float.NaN;
                return Unit;
            }

            // NOTE (mristin):
            // At most a few hundred widths: sorting them is cheap.
            var sorted = _widths.Select(w => w.Width).OrderBy(w => w).ToArray();
            int index = (int)System.Math.Round(Percentile * (sorted.Length - 1));
            Unit = sorted[index];
            return Unit;
        }

        /// <summary>Forget the widths, e.g., when the player changes.</summary>
        public void Reset()
        {
            _widths.Clear();
            Unit = float.NaN;
        }
    }
}  // namespace SkiLioness.Vision
