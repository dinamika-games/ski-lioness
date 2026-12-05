using System;

// NOTE (mristin):
// The files in core/ must not depend on Godot so that we can unit-test the
// vision outside of the engine. See tests/SkiLioness.Tests.

namespace SkiLioness.Vision
{
    /// <summary>
    /// Smooth a point with the 1€ filter (Casiez et al., CHI 2012): little
    /// jitter when it moves slowly, little lag when it moves fast.
    /// </summary>
    /// <remarks>
    /// The speed is measured in units of the player per second (see
    /// <see cref="BodyScale"/>), so the filter behaves the same near and far
    /// from the camera. The instance is not thread-safe.
    /// </remarks>
    public sealed class OneEuroFilter2
    {
        /// <summary>The cutoff frequency at rest, in Hz.</summary>
        public double MinCutoff = 1.0;

        /// <summary>How much the cutoff grows with the speed, in Hz per unit per second.</summary>
        public double Beta = 0.7;

        /// <summary>The cutoff frequency of the speed, in Hz.</summary>
        public double DerivativeCutoff = 1.0;

        private double _x = double.NaN;
        private double _y = double.NaN;
        private double _dx;
        private double _dy;
        private double _last = double.NaN;

        /// <summary>The speed of the point, in units per second, as last estimated.</summary>
        public double Speed => Math.Sqrt(_dx * _dx + _dy * _dy);

        /// <summary>Filter the point (<paramref name="x"/>, <paramref name="y"/>) seen at the time <paramref name="t"/>.</summary>
        /// <param name="t">the time in seconds</param>
        /// <param name="x">the horizontal position in pixels</param>
        /// <param name="y">the vertical position in pixels</param>
        /// <param name="unit">the size of the player in pixels (e.g., the width of the shoulders)</param>
        public (float X, float Y) Filter(double t, float x, float y, float unit)
        {
            if (float.IsNaN(x) || float.IsNaN(y))
            {
                return ((float)_x, (float)_y);
            }

            if (double.IsNaN(_last) || double.IsNaN(_x))
            {
                _x = x;
                _y = y;
                _dx = 0.0;
                _dy = 0.0;
                _last = t;
                return (x, y);
            }

            double dt = t - _last;
            if (dt <= 1e-6)
            {
                return ((float)_x, (float)_y);
            }

            _last = t;
            double scale = unit > 1e-3f && !float.IsNaN(unit) ? unit : 1.0;
            double derivativeAlpha = Alpha(DerivativeCutoff, dt);
            _dx += derivativeAlpha * ((x - _x) / dt / scale - _dx);
            _dy += derivativeAlpha * ((y - _y) / dt / scale - _dy);
            double alpha = Alpha(MinCutoff + Beta * Speed, dt);
            _x += alpha * (x - _x);
            _y += alpha * (y - _y);
            return ((float)_x, (float)_y);
        }

        public void Reset()
        {
            _x = double.NaN;
            _y = double.NaN;
            _dx = 0.0;
            _dy = 0.0;
            _last = double.NaN;
        }

        private static double Alpha(double cutoff, double dt)
        {
            double tau = 1.0 / (2.0 * Math.PI * cutoff);
            return 1.0 / (1.0 + tau / dt);
        }
    }
}  // namespace SkiLioness.Vision
