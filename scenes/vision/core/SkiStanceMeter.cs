using System;
using System.Collections.Generic;
using System.Linq;

// NOTE (mristin):
// The files in core/ must not depend on Godot so that we can unit-test the
// vision outside of the engine. See tests/SkiLioness.Tests.

namespace SkiLioness.Vision
{
    /// <summary>Tell what the player should change so that the stance is read well (DESIGN.md, section 5.4).</summary>
    /// <remarks>Only a hint: the meter reads whatever it sees, it never waits.</remarks>
    public enum StanceStatus
    {
        /// <summary>Nobody is seen: "STEP IN FRONT".</summary>
        Absent = 0,

        /// <summary>The hips are not seen: "STEP BACK".</summary>
        HipsHidden = 1,

        /// <summary>The shoulders are too close to the top of the picture for a jump: "STEP BACK".</summary>
        NoHeadroom = 2,

        /// <summary>The body is too small in the picture: "COME CLOSER".</summary>
        TooFar = 3,

        /// <summary>The knees are seen, and they are too close together: "FEET WIDER".</summary>
        NarrowStance = 4,

        /// <summary>The stance is read well: "READY".</summary>
        Ready = 5,
    }

    /// <summary>
    /// Read the skier's stance of one player, frame by frame, as a joystick:
    /// the middle of the hips moves to the side to steer, and down to tuck; a
    /// quick rise above standing is a jump (DESIGN.md, sections 5.3 and 5.4).
    /// </summary>
    /// <remarks>
    /// <para>
    /// There is no calibration, and the knees are not needed: children do not
    /// stand still for a calibration, and the camera often misses the knees.
    /// The middle of the hips is the joystick: it cannot go to the side nor
    /// down without the legs working (the shoulders could just lean), and the
    /// hips are seen whenever the player is.
    /// </para>
    /// <para>
    /// The neutral of the steer is the middle of the player's reach, how far
    /// they went to the left and to the right lately, as in Baugenossen: a reach
    /// grows within a second when the player goes beyond it, and else shrinks
    /// towards where they stand, slowly, and very slowly while they steer. The
    /// standing height follows the player upwards within a second or two and
    /// downwards only slowly and only near the top, so that a held tuck stays
    /// a tuck. A jump is the hips and the shoulders rising quickly, the hips
    /// above the standing height: standing up out of a tuck stops at the
    /// standing height, so it is no jump.
    /// </para>
    /// <para>
    /// The key points are smoothed with the 1€ filter, with speeds in units of
    /// the player (the shoulder width). Every number marked "(tune)" in
    /// DESIGN.md is a public field here, so that the experiment (dev/stance/)
    /// can try other values. The instance is not thread-safe.
    /// </para>
    /// </remarks>
    public sealed class SkiStanceMeter
    {
        // ---------------------------------------------------------------------
        // The numbers to tune
        // ---------------------------------------------------------------------

        /// <summary>Use only the key points of at least this score.</summary>
        public float KeypointThreshold = 0.3f;

        /// <summary>Keep a lost hip for this many seconds, in case it only blinked out.</summary>
        public double HipHold = 0.3;

        /// <summary>The hips this many units beside the neutral give the full steer.</summary>
        public float SteerRange = 0.5f;

        /// <summary>The steer is zero below this share of the full steer.</summary>
        public float SteerDeadZone = 0.15f;

        /// <summary>The reach to each side is at least this many units beyond where the player stands.</summary>
        public float ReachMin = 0.2f;

        /// <summary>A reach grows to the hips beyond it with this time constant, in seconds.</summary>
        public double ReachRise = 1.0;

        /// <summary>A reach shrinks towards the player with this time constant while they do not steer, in seconds.</summary>
        public double ReachRest = 10.0;

        /// <summary>A reach shrinks towards the player with this time constant while they steer, in seconds.</summary>
        public double ReachSteering = 60.0;

        /// <summary>The hips lower than this many units below standing are no tuck yet.</summary>
        public float TuckDeadZone = 0.15f;

        /// <summary>The hips this many units below standing are the full tuck.</summary>
        public float TuckFull = 0.5f;

        /// <summary>The player stops tucking when the hips are less than this many units below standing.</summary>
        public float TuckOff = 0.1f;

        /// <summary>The standing height follows the hips upwards with this time constant, in seconds.</summary>
        public double StandingUpTau = 1.5;

        /// <summary>The standing height follows the hips downwards with this time constant, in seconds...</summary>
        public double StandingDownTau = 8.0;

        /// <summary>...but only while they are less than this share of <see cref="TuckFull"/> below it.</summary>
        public float StandingDownNear = 0.5f;

        /// <summary>The hips and the shoulders must rise this many units over their lowest point for a jump.</summary>
        public float JumpRise = 0.25f;

        /// <summary>The hips must be this many units above the standing height for a jump.</summary>
        public float JumpAbove = 0.1f;

        /// <summary>The lowest point of a jump is taken over this many seconds before it.</summary>
        public double JumpWindow = 0.5;

        /// <summary>The next jump counts only after the hips came back down within this many units of the take-off.</summary>
        public float JumpRearm = 0.1f;

        /// <summary>A jump that does not come down within this many seconds is over.</summary>
        public double LongestJump = 1.5;

        /// <summary>
        /// Learn the standing height anew when the unit changed by more than this
        /// share (the player stepped closer or back); no jump counts while the
        /// unit changes by this much within <see cref="JumpWindow"/>.
        /// </summary>
        public float UnitChange = 0.15f;

        /// <summary>The knees closer than this many units: "FEET WIDER" (a hint only).</summary>
        public float MinStance = 1.0f;

        /// <summary>The body from the shoulders to the hips takes less of the frame height than this: "COME CLOSER".</summary>
        public float MinBodyHeight = 0.15f;

        /// <summary>The shoulders have less room than this many units above them for a jump: "STEP BACK".</summary>
        public float MinShoulderRoom = 0.6f;

        /// <summary>Both hands are up for this many seconds to call the pause.</summary>
        public double HandsUpHold = 1.0;

        /// <summary>Start over (a new player may have stepped in) after nobody was seen for this many seconds.</summary>
        public double AbsentReset = 2.0;

        /// <summary>Start over when the hips jump by more than this many units from one pose to the next (another person).</summary>
        public float Teleport = 1.5f;

        // ---------------------------------------------------------------------
        // What the meter reads
        // ---------------------------------------------------------------------

        /// <summary>What the player should change so that the stance is read well.</summary>
        public StanceStatus Status { get; private set; } = StanceStatus.Absent;

        /// <summary>The signals on the smoothed key points of the latest pose.</summary>
        public StanceSignals Signals { get; private set; } = StanceSignals.Unknown;

        /// <summary>The middle of the hips (the joystick), in the pixels of the frame (not mirrored); NaN when unknown.</summary>
        public float PointX { get; private set; } = float.NaN;

        /// <summary>See <see cref="PointX"/>.</summary>
        public float PointY { get; private set; } = float.NaN;

        /// <summary>The neutral of the steer, in the pixels of the frame; NaN before the hips were seen.</summary>
        public float NeutralX { get; private set; } = float.NaN;

        /// <summary>The standing height of the hips, in the pixels of the frame; NaN before the hips were seen.</summary>
        public float StandingY { get; private set; } = float.NaN;

        /// <summary>The unit of the player in pixels, as of the latest pose.</summary>
        public float Unit { get; private set; } = float.NaN;

        /// <summary>How far the hips are beside the neutral, in units, to the player's right; NaN when unknown.</summary>
        public float Offset { get; private set; } = float.NaN;

        /// <summary>How far the hips are below standing, in units; NaN when unknown.</summary>
        public float Drop { get; private set; } = float.NaN;

        /// <summary>The steer in [-1, 1], positive to the player's right.</summary>
        public float Steer { get; private set; }

        /// <summary>The tuck in [0, 1].</summary>
        public float Tuck { get; private set; }

        /// <summary>Whether the player tucks (with hysteresis).</summary>
        public bool Tucking { get; private set; }

        /// <summary>How far the hips are above their lowest point of the last <see cref="JumpWindow"/>, in units.</summary>
        public float HipRise { get; private set; } = float.NaN;

        /// <summary>How far the shoulders are above their lowest point of the last <see cref="JumpWindow"/>, in units.</summary>
        public float ShoulderRise { get; private set; } = float.NaN;

        /// <summary>How many jumps the player made so far.</summary>
        public int Jumps { get; private set; }

        /// <summary>When the latest jump was seen, in seconds; NaN before the first.</summary>
        public double LastJumpAt { get; private set; } = double.NaN;

        /// <summary>Whether both hands were held above the head long enough (the pause).</summary>
        public bool HandsUp { get; private set; }

        /// <summary>The names of the values, in the order of <see cref="Values"/>.</summary>
        public static readonly string[] Names = StanceSignals.Names
            .Concat(new[]
            {
                "status",
                "point_x",
                "point_y",
                "neutral_x",
                "standing_y",
                "offset",
                "drop",
                "steer",
                "tuck",
                "tucking",
                "hip_rise",
                "shoulder_rise",
                "jumps",
                "hands_up_held",
            })
            .ToArray();

        /// <summary>The signals and what the meter reads, in the order of <see cref="Names"/>; NaN where unknown.</summary>
        public float[] Values() => Signals.ToArray()
            .Concat(new[]
            {
                (float)Status,
                PointX,
                PointY,
                NeutralX,
                StandingY,
                Offset,
                Drop,
                Steer,
                Tuck,
                Tucking ? 1f : 0f,
                HipRise,
                ShoulderRise,
                Jumps,
                HandsUp ? 1f : 0f,
            })
            .ToArray();

        // ---------------------------------------------------------------------
        // The state
        // ---------------------------------------------------------------------

        private static readonly BodyPart[] _hips = { BodyPart.LeftHip, BodyPart.RightHip };

        private readonly OneEuroFilter2[] _filters =
            Enumerable.Range(0, Pose.KeypointCount).Select(_ => new OneEuroFilter2()).ToArray();

        private readonly Keypoint[] _smoothed = new Keypoint[Pose.KeypointCount];
        private readonly double[] _seenAt = Enumerable.Repeat(double.NegativeInfinity, Pose.KeypointCount).ToArray();

        /// <summary>The heights of the hips and the shoulders lately, in pixels, for the jumps.</summary>
        private readonly Queue<(double T, float Hip, float Shoulder, float Unit)> _heights = new();

        private double _last = double.NaN;
        private double _absentSince = double.NaN;
        private double _handsUpSince = double.NaN;
        private double _hipsSeenAt = double.NegativeInfinity;

        private float _reachLeft = float.NaN;
        private float _reachRight = float.NaN;
        private float _learntUnit = float.NaN;

        private bool _airborne;
        private float _takeOffHipY = float.NaN;

        /// <summary>Observe the pose of the player at the time <paramref name="t"/>.</summary>
        /// <param name="t">the time of the frame in seconds</param>
        /// <param name="pose">the pose in the pixels of the frame, or null if the player is not seen</param>
        /// <param name="unit">the unit of the player in pixels (see <see cref="BodyScale"/>)</param>
        /// <param name="frameHeight">the height of the frame in pixels</param>
        public void Observe(double t, Pose? pose, float unit, int frameHeight)
        {
            double dt = double.IsNaN(_last) ? 0.0 : Math.Max(0.0, t - _last);
            _last = t;

            if (pose == null || float.IsNaN(unit) || unit <= 1f || frameHeight <= 0)
            {
                ObserveAbsent(t);
                return;
            }

            _absentSince = double.NaN;
            Unit = unit;
            Smooth(t, pose, unit);
            Signals = StanceSignals.Measure(_smoothed, unit, frameHeight, KeypointThreshold);
            Status = StatusOf(Signals);

            bool hasHips = !float.IsNaN(Signals.HipY);
            if (hasHips)
            {
                _hipsSeenAt = t;
                float x = (_smoothed[(int)BodyPart.LeftHip].X + _smoothed[(int)BodyPart.RightHip].X) / 2f;
                float y = Signals.HipY;

                // NOTE (mristin):
                // Nobody moves the hips that far between two poses: the vision
                // switched to another person (several people in the room).
                if (!float.IsNaN(PointX) && MathF.Max(MathF.Abs(x - PointX), MathF.Abs(y - PointY)) > Teleport * unit)
                {
                    Forget();
                    _heights.Clear();
                    _airborne = false;
                }

                PointX = x;
                PointY = y;
                ReadJumps(t, unit);
                Follow(dt, unit);
                ReadJoystick(unit);
            }
            else if (t - _hipsSeenAt > HipHold)
            {
                // NOTE (mristin):
                // Without the hips, the skier goes straight on at the normal speed
                // (DESIGN.md, section 5.3).
                LoseHips();
            }

            ObserveHands(t);
        }

        /// <summary>Forget everything, e.g., when the player changes.</summary>
        public void Reset()
        {
            foreach (var filter in _filters)
            {
                filter.Reset();
            }

            Array.Fill(_seenAt, double.NegativeInfinity);
            _last = double.NaN;
            _absentSince = double.NaN;
            _hipsSeenAt = double.NegativeInfinity;
            Forget();
            LoseHips();
            Status = StanceStatus.Absent;
            Signals = StanceSignals.Unknown;
            Unit = float.NaN;
            Jumps = 0;
            LastJumpAt = double.NaN;
            HandsUp = false;
            _handsUpSince = double.NaN;
        }

        private void ObserveAbsent(double t)
        {
            if (double.IsNaN(_absentSince))
            {
                _absentSince = t;
            }

            // NOTE (mristin):
            // A short loss of the tracking keeps what we learnt about the player;
            // a long one may mean another player steps in.
            if (t - _absentSince >= AbsentReset)
            {
                Forget();
            }

            Status = StanceStatus.Absent;
            Signals = StanceSignals.Unknown;
            LoseHips();
            HandsUp = false;
            _handsUpSince = double.NaN;
        }

        /// <summary>Forget what we learnt about the player: the neutral and the standing height.</summary>
        private void Forget()
        {
            NeutralX = float.NaN;
            StandingY = float.NaN;
            _reachLeft = float.NaN;
            _reachRight = float.NaN;
            _learntUnit = float.NaN;
        }

        private void LoseHips()
        {
            PointX = float.NaN;
            PointY = float.NaN;
            Offset = float.NaN;
            Drop = float.NaN;
            Steer = 0f;
            Tuck = 0f;
            Tucking = false;
            HipRise = float.NaN;
            ShoulderRise = float.NaN;
            _heights.Clear();
            _airborne = false;
        }

        /// <summary>Smooth the confident key points; keep a lost hip for a moment.</summary>
        private void Smooth(double t, Pose pose, float unit)
        {
            for (int k = 0; k < Pose.KeypointCount; k++)
            {
                var keypoint = pose.Keypoints[k];
                var filter = _filters[k];
                if (keypoint.Score >= KeypointThreshold && !float.IsNaN(keypoint.X) && !float.IsNaN(keypoint.Y))
                {
                    // NOTE (mristin):
                    // A key point back after a while starts afresh, so that the
                    // filter does not glide from where it was lost.
                    if (t - _seenAt[k] > 0.5)
                    {
                        filter.Reset();
                    }

                    var (x, y) = filter.Filter(t, keypoint.X, keypoint.Y, unit);
                    _smoothed[k] = new Keypoint(x, y, keypoint.Score);
                    _seenAt[k] = t;
                }
                else if (_hips.Contains((BodyPart)k) && t - _seenAt[k] <= HipHold)
                {
                    _smoothed[k] = new Keypoint(_smoothed[k].X, _smoothed[k].Y, KeypointThreshold);
                }
                else
                {
                    _smoothed[k] = new Keypoint(float.NaN, float.NaN, 0f);
                }
            }
        }

        private StanceStatus StatusOf(StanceSignals signals)
        {
            if (float.IsNaN(signals.ShoulderY))
            {
                return StanceStatus.Absent;
            }

            if (float.IsNaN(signals.HipY))
            {
                return StanceStatus.HipsHidden;
            }

            if (!float.IsNaN(signals.ShoulderRoom) && signals.ShoulderRoom < MinShoulderRoom)
            {
                return StanceStatus.NoHeadroom;
            }

            if (!float.IsNaN(signals.BodyHeight) && signals.BodyHeight < MinBodyHeight)
            {
                return StanceStatus.TooFar;
            }

            // NOTE (mristin):
            // Without the knees, there is no hint about the stance: the joystick
            // does not need them.
            if (!float.IsNaN(signals.KneeSpread) && signals.KneeSpread < MinStance)
            {
                return StanceStatus.NarrowStance;
            }

            return StanceStatus.Ready;
        }

        /// <summary>Follow the neutral and the standing height of the player, from the first pose on.</summary>
        private void Follow(double dt, float unit)
        {
            static float Approach(float value, float target, double dt, double tau) =>
                value + (target - value) * (float)Math.Min(1.0, dt / tau);

            float x = PointX;
            float y = PointY;

            if (float.IsNaN(_reachLeft) || float.IsNaN(_reachRight))
            {
                // NOTE (mristin):
                // The player's left is the larger x of the frame (not mirrored).
                _reachLeft = x + ReachMin * unit;
                _reachRight = x - ReachMin * unit;
            }
            else
            {
                double rest = Steer == 0f ? ReachRest : ReachSteering;
                _reachLeft = x > _reachLeft
                    ? Approach(_reachLeft, x, dt, ReachRise)
                    : Approach(_reachLeft, x + ReachMin * unit, dt, rest);
                _reachRight = x < _reachRight
                    ? Approach(_reachRight, x, dt, ReachRise)
                    : Approach(_reachRight, x - ReachMin * unit, dt, rest);
            }

            NeutralX = (_reachLeft + _reachRight) / 2f;

            // NOTE (mristin):
            // Closer to the camera, the hips sit elsewhere in the picture: learn
            // the standing height anew, at once.
            if (float.IsNaN(StandingY) || float.IsNaN(_learntUnit) || MathF.Abs(unit / _learntUnit - 1f) > UnitChange)
            {
                StandingY = y;
                _learntUnit = unit;
                return;
            }

            // NOTE (mristin):
            // Higher is smaller in the frame. Up: the player stood up straighter,
            // within a second or two, but not in a jump. Down: the player's
            // posture (soft knees), slowly, and only near the top, so that a held
            // tuck stays a tuck (DESIGN.md, section 5.3).
            if (y < StandingY)
            {
                if (!_airborne)
                {
                    StandingY = Approach(StandingY, y, dt, StandingUpTau);
                }
            }
            else if ((y - StandingY) / unit < StandingDownNear * TuckFull)
            {
                StandingY = Approach(StandingY, y, dt, StandingDownTau);
            }
        }

        private void ReadJoystick(float unit)
        {
            Offset = (NeutralX - PointX) / unit;
            Steer = DeadZone(Offset / SteerRange, SteerDeadZone);

            Drop = (PointY - StandingY) / unit;
            Tuck = Math.Clamp((Drop - TuckDeadZone) / (TuckFull - TuckDeadZone), 0f, 1f);
            Tucking = Tucking ? Drop >= TuckOff : Drop >= TuckDeadZone;
        }

        /// <summary>Count a jump when the hips and the shoulders rise quickly, the hips above standing.</summary>
        private void ReadJumps(double t, float unit)
        {
            float hipY = Signals.HipY;
            float shoulderY = Signals.ShoulderY;

            while (_heights.Count > 0 && t - _heights.Peek().T > JumpWindow)
            {
                _heights.Dequeue();
            }

            _heights.Enqueue((t, hipY, shoulderY, unit));

            // NOTE (mristin):
            // Lower is larger in the frame.
            float lowestHip = _heights.Max(h => h.Hip);
            float lowestShoulder = _heights.Max(h => h.Shoulder);
            HipRise = (lowestHip - hipY) / unit;
            ShoulderRise = (lowestShoulder - shoulderY) / unit;

            if (_airborne)
            {
                bool landed = hipY >= _takeOffHipY - JumpRearm * unit;
                if (landed || t - LastJumpAt > LongestJump)
                {
                    _airborne = false;
                }

                return;
            }

            // NOTE (mristin):
            // Stepping closer moves everything in the picture: no jump then (the
            // first pose logs counted one).
            float smallest = _heights.Min(h => h.Unit);
            bool stepping = _heights.Max(h => h.Unit) > smallest * (1f + UnitChange);

            // NOTE (mristin):
            // Standing up out of a tuck rises quickly, too, but stops at the
            // standing height. Neither a shrug nor a hip thrust lifts both the
            // hips and the shoulders.
            bool aboveStanding = !float.IsNaN(StandingY) && (StandingY - hipY) / unit >= JumpAbove;
            if (!stepping && aboveStanding && HipRise >= JumpRise && ShoulderRise >= JumpRise)
            {
                Jumps++;
                LastJumpAt = t;
                _airborne = true;
                _takeOffHipY = lowestHip;
            }
        }

        private void ObserveHands(double t)
        {
            if (Signals.HandsUp > 0f)
            {
                if (double.IsNaN(_handsUpSince))
                {
                    _handsUpSince = t;
                }

                HandsUp = t - _handsUpSince >= HandsUpHold;
            }
            else
            {
                _handsUpSince = double.NaN;
                HandsUp = false;
            }
        }

        /// <summary>Map |x| below the dead zone to 0, and the rest onto [0, 1] with the sign of x.</summary>
        private static float DeadZone(float x, float zone)
        {
            if (float.IsNaN(x))
            {
                return 0f;
            }

            float magnitude = Math.Clamp((MathF.Abs(x) - zone) / (1f - zone), 0f, 1f);
            return MathF.Sign(x) * magnitude;
        }
    }
}  // namespace SkiLioness.Vision
