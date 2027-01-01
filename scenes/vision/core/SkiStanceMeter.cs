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

        /// <summary>The hips are not seen: "STEP BACK" (a hint only).</summary>
        HipsHidden = 1,

        /// <summary>The shoulders are too close to the top of the picture for a jump: "STEP BACK".</summary>
        NoHeadroom = 2,

        /// <summary>The body is too small in the picture: "COME CLOSER".</summary>
        TooFar = 3,

        /// <summary>The knees are seen, and they are too close together: "FEET WIDER".</summary>
        NarrowStance = 4,

        /// <summary>The stance is read well: "READY".</summary>
        Ready = 5,

        /// <summary>The body is too big in the picture: "STEP BACK".</summary>
        TooClose = 6,
    }

    /// <summary>
    /// Read the skier's stance of one player, frame by frame, as a joystick:
    /// the belly moves to the side to steer, and down to tuck; a quick rise
    /// above standing is a jump (DESIGN.md, sections 5.3 and 5.4).
    /// </summary>
    /// <remarks>
    /// <para>
    /// There is no calibration, and the knees are not needed: children do not
    /// stand still for a calibration, and the camera often misses the knees.
    /// The belly (about the navel, between the shoulders and the hips) is the
    /// joystick: it is as steady as the shoulders, which the camera sees most
    /// often, and it moves only part of the way when the shoulders just lean.
    /// </para>
    /// <para>
    /// The neutral of the steer is where the player stands: the middle of the
    /// feet, which the knees point to (see <see cref="Feet"/>), or else the
    /// belly. It follows only while the player does not steer, or once they
    /// stood still aside for a while (a step aside). The standing height follows the
    /// player upwards within a second or two and downwards only slowly and
    /// only near the top, so that a held tuck stays a tuck. A jump is the
    /// shoulders (and the hips, when seen) rising quickly, the belly above the
    /// standing height: standing up out of a tuck stops at the standing
    /// height, so it is no jump.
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

        /// <summary>
        /// The neutral of the steer and the standing height stand still in the
        /// picture: the steer is the belly beside <see cref="CenterShare"/> of
        /// the width, the tuck the belly below <see cref="StandingShare"/> of
        /// the height (2026-12-08: the lines which followed the player drifted,
        /// and the children did not understand them). Off, the meter learns
        /// both from the player, as it did before (for the experiment).
        /// </summary>
        public bool FixedLines = true;

        /// <summary>
        /// The neutral of the steer with <see cref="FixedLines"/>, as a share of
        /// the width of the (not mirrored) frame: the middle of the player's
        /// part of the picture (see <see cref="PlayerSplit.MiddleOf"/>).
        /// </summary>
        public float CenterShare = 0.5f;

        /// <summary>
        /// The standing height of the belly with <see cref="FixedLines"/>, as a
        /// share of the height of the frame. A child with the upper body in the
        /// picture has the belly at about half the height (0.46 to 0.51 with the
        /// shoulders and the hips seen and room above the shoulders); a little
        /// lower, so that standing is no tuck.
        /// </summary>
        public float StandingShare = 0.53f;

        /// <summary>
        /// With <see cref="FixedLines"/>, the steer and the tuck are measured in
        /// this share of the frame height instead of the player's unit (the
        /// shoulder width of a child at the right distance), so that the lines
        /// of the full steer and the full tuck stand still, too (2026-12-08:
        /// in units, they moved whenever the player came closer or stepped
        /// back). The jump stays in the player's unit.
        /// </summary>
        public float FixedUnitShare = 0.18f;

        /// <summary>The unit of the steer and the tuck in pixels: fixed with <see cref="FixedLines"/>, else the player's.</summary>
        public float JoystickUnit(float unit, int frameHeight) =>
            FixedLines && frameHeight > 0 ? FixedUnitShare * frameHeight : unit;

        /// <summary>Use only the key points of at least this score.</summary>
        public float KeypointThreshold = 0.3f;

        /// <summary>Keep a lost shoulder, hip or knee for this many seconds, in case it only blinked out.</summary>
        public double KeepLost = 0.3;

        /// <summary>The belly this many units beside the neutral give the full steer.</summary>
        public float SteerRange = 0.5f;

        /// <summary>
        /// The steer is zero below this share of the full steer (2026-12-08:
        /// 0.25 before; with the square and the dead zone of the abilities on
        /// top, a little steer was impossible: nothing, then a sharp turn).
        /// </summary>
        public float SteerDeadZone = 0.12f;

        /// <summary>
        /// Beyond the dead zone, the steer grows with this power of the way to
        /// the full steer: a little softer than linear, so that the sway of a
        /// player standing (about 0.2 units) steers a little, a lunge fully,
        /// and every step in between a step more (2026-12-08: 2 before).
        /// </summary>
        public float SteerCurve = 1.4f;

        /// <summary>
        /// The spine (from the middle of the hips up to the middle of the
        /// shoulders) leaning this many degrees from the player's upright adds
        /// <see cref="SpineShare"/> of the full steer: a skier leans into the turn.
        /// </summary>
        public float SpineFull = 15f;

        /// <summary>See <see cref="SpineFull"/>.</summary>
        public float SpineShare = 0.5f;

        /// <summary>
        /// The spine leaning this many degrees from the upright is a turn: the
        /// neutral and the upright hold still meanwhile, however long (the
        /// recordings of 2026-12-05: 10 to 16 degrees in a lunge, within 3 of
        /// the upright standing).
        /// </summary>
        public float LeanFrom = 6f;

        /// <summary>The belly is this share of the way from the shoulders down to the hips.</summary>
        public float NavelShare = 0.6f;

        /// <summary>The torso, from the shoulders to the hips, until the hips are seen, in units.</summary>
        public const float TorsoLength = 1.4f;

        /// <summary>
        /// Without the knees, the neutral follows the belly with this time
        /// constant, in seconds, while the player does not steer.
        /// </summary>
        public double NeutralFollow = 2.0;

        /// <summary>
        /// A player who steers and stands still (the belly slower than <see
        /// cref="StillSpeed"/> units a second) for this many seconds stepped
        /// aside: the neutral follows them with <see cref="StepFollow"/>. A turn
        /// is shorter.
        /// </summary>
        public double StepSettle = 2.5;

        public float StillSpeed = 0.3f;

        public double StepFollow = 1.0;

        /// <summary>
        /// With the knees seen, the neutral follows the middle of the feet with
        /// this time constant, in seconds, while the player does not steer (the
        /// knees jitter, doubled).
        /// </summary>
        public double FeetFollow = 0.5;

        /// <summary>
        /// The belly this many units beside the feet is a lunge: the neutral
        /// holds still meanwhile, however long.
        /// </summary>
        public float LungeFrom = 0.2f;

        /// <summary>The belly lower than this many units below standing are no tuck yet.</summary>
        public float TuckDeadZone = 0.15f;

        /// <summary>The belly this many units below standing are the full tuck.</summary>
        public float TuckFull = 0.5f;

        /// <summary>The player stops tucking when the belly are less than this many units below standing.</summary>
        public float TuckOff = 0.1f;

        /// <summary>The standing height follows the belly upwards with this time constant, in seconds.</summary>
        public double StandingUpTau = 1.5;

        /// <summary>The standing height follows the belly downwards with this time constant, in seconds...</summary>
        public double StandingDownTau = 8.0;

        /// <summary>...but only while they are less than this share of <see cref="TuckFull"/> below it.</summary>
        public float StandingDownNear = 0.5f;

        /// <summary>The hips and the shoulders must rise this many units over their lowest point for a jump.</summary>
        public float JumpRise = 0.25f;

        /// <summary>The belly must be this many units above the standing height for a jump.</summary>
        public float JumpAbove = 0.1f;

        /// <summary>The lowest point of a jump is taken over this many seconds before it.</summary>
        public double JumpWindow = 0.5;

        /// <summary>The next jump counts only after the belly came back down within this many units of the take-off.</summary>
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

        /// <summary>
        /// The body from the shoulders to the hips takes more of the frame height
        /// than this: "STEP BACK" (2026-12-08; tune): a child that close cannot
        /// tuck or jump within the picture.
        /// </summary>
        public float MaxBodyHeight = 0.45f;

        /// <summary>The shoulders have less room than this many units above them for a jump: "STEP BACK".</summary>
        public float MinShoulderRoom = 0.6f;

        /// <summary>Both hands are up for this many seconds to call the pause.</summary>
        public double HandsUpHold = 1.0;

        /// <summary>Start over (a new player may have stepped in) after nobody was seen for this many seconds.</summary>
        public double AbsentReset = 2.0;

        /// <summary>Start over when the belly jump by more than this many units from one pose to the next (another person).</summary>
        public float Teleport = 1.5f;

        // ---------------------------------------------------------------------
        // What the meter reads
        // ---------------------------------------------------------------------

        /// <summary>What the player should change so that the stance is read well.</summary>
        public StanceStatus Status { get; private set; } = StanceStatus.Absent;

        /// <summary>The signals on the smoothed key points of the latest pose.</summary>
        public StanceSignals Signals { get; private set; } = StanceSignals.Unknown;

        /// <summary>The middle of the belly (the joystick), in the pixels of the frame (not mirrored); NaN when unknown.</summary>
        public float PointX { get; private set; } = float.NaN;

        /// <summary>See <see cref="PointX"/>.</summary>
        public float PointY { get; private set; } = float.NaN;

        /// <summary>Whether the neutral follows the feet (from the knees) rather than the belly over time.</summary>
        public bool FromKnees { get; private set; }

        /// <summary>The neutral of the steer, in the pixels of the frame; NaN before the player was seen.</summary>
        public float NeutralX { get; private set; } = float.NaN;

        /// <summary>The standing height of the belly, in the pixels of the frame; NaN before the player was seen.</summary>
        public float StandingY { get; private set; } = float.NaN;

        /// <summary>The unit of the player in pixels, as of the latest pose.</summary>
        public float Unit { get; private set; } = float.NaN;

        /// <summary>
        /// How far the spine leans from the player's upright, in degrees, to
        /// the player's right; NaN without the hips.
        /// </summary>
        public float Spine { get; private set; } = float.NaN;

        /// <summary>
        /// The upright of the spine of the player, in degrees in the frame (the
        /// camera may hang askew, the player stand a little crooked); learnt as
        /// the neutral is.
        /// </summary>
        public float UprightSpine { get; private set; } = float.NaN;

        /// <summary>How far the belly are beside the neutral, in units, to the player's right; NaN when unknown.</summary>
        public float Offset { get; private set; } = float.NaN;

        /// <summary>How far the belly are below standing, in units; NaN when unknown.</summary>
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
                "spine",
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
                Spine,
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

        private static readonly BodyPart[] _kept =
        {
            BodyPart.LeftShoulder, BodyPart.RightShoulder, BodyPart.LeftHip, BodyPart.RightHip,
            BodyPart.LeftKnee, BodyPart.RightKnee,
        };

        private readonly OneEuroFilter2[] _filters =
            Enumerable.Range(0, Pose.KeypointCount).Select(_ => new OneEuroFilter2()).ToArray();

        private readonly Keypoint[] _smoothed = new Keypoint[Pose.KeypointCount];
        private readonly double[] _seenAt = Enumerable.Repeat(double.NegativeInfinity, Pose.KeypointCount).ToArray();

        /// <summary>The heights of the hips and the shoulders lately, in pixels, for the jumps.</summary>
        private readonly Queue<(double T, float Hip, float Shoulder, float Belly, float Unit)> _heights = new();

        private int _frameWidth;
        private int _frameHeight;

        private double _last = double.NaN;
        private double _absentSince = double.NaN;
        private double _handsUpSince = double.NaN;
        private double _chestSeenAt = double.NegativeInfinity;

        private float _learntUnit = float.NaN;

        private bool _airborne;
        private float _takeOffY = float.NaN;
        private float _lastX = float.NaN;

        /// <summary>The angle of the spine in the frame, in degrees, to the player's right; NaN without the hips.</summary>
        private float _spineInFrame = float.NaN;
        private double _stillFor;

        /// <summary>From the shoulders to the hips as last seen, in units; straight down at first.</summary>
        private (float X, float Y) _torso = (0f, TorsoLength);

        /// <summary>Observe the pose of the player at the time <paramref name="t"/>.</summary>
        /// <param name="t">the time of the frame in seconds</param>
        /// <param name="pose">the pose in the pixels of the frame, or null if the player is not seen</param>
        /// <param name="unit">the unit of the player in pixels (see <see cref="BodyScale"/>)</param>
        /// <param name="frameHeight">the height of the frame in pixels</param>
        /// <param name="frameWidth">the width of the frame in pixels, for <see cref="FixedLines"/></param>
        public void Observe(double t, Pose? pose, float unit, int frameHeight, int frameWidth = 0)
        {
            _frameWidth = frameWidth;
            _frameHeight = frameHeight;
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

            var belly = Belly(unit);
            if (belly != null)
            {
                _chestSeenAt = t;
                var (x, y) = belly.Value;

                // NOTE (mristin):
                // Nobody moves the belly that far between two poses: the vision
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
            else if (t - _chestSeenAt > KeepLost)
            {
                // NOTE (mristin):
                // Without the shoulders, the skier goes straight on at the normal speed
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
            _chestSeenAt = double.NegativeInfinity;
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
            _lastX = float.NaN;
            _stillFor = 0.0;
            _torso = (0f, TorsoLength);
            NeutralX = float.NaN;
            UprightSpine = float.NaN;
            Spine = float.NaN;
            StandingY = float.NaN;
            _learntUnit = float.NaN;
        }

        /// <summary>
        /// The belly (about the navel), the joystick: <see cref="NavelShare"/> of
        /// the way from the middle of the shoulders down to the middle of the
        /// hips. Without the hips, the shoulders and the torso as last seen.
        /// Null without the shoulders.
        /// </summary>
        /// <remarks>
        /// The shoulders are the steadiest key points and the camera sees them
        /// most often; the hips are guessed under the clothes and jitter more,
        /// and the bottom of the picture or a table hides them. The share of the
        /// hips keeps the steer in the body: a lean of the shoulders alone moves
        /// the belly only part of the way.
        /// </remarks>
        private (float X, float Y)? Belly(float unit)
        {
            Keypoint Kept(BodyPart part) => _smoothed[(int)part];
            bool Has(BodyPart part) => !float.IsNaN(Kept(part).X);

            if (!Has(BodyPart.LeftShoulder) || !Has(BodyPart.RightShoulder))
            {
                return null;
            }

            float sx = (Kept(BodyPart.LeftShoulder).X + Kept(BodyPart.RightShoulder).X) / 2f;
            float sy = (Kept(BodyPart.LeftShoulder).Y + Kept(BodyPart.RightShoulder).Y) / 2f;
            _spineInFrame = float.NaN;
            if (Has(BodyPart.LeftHip) && Has(BodyPart.RightHip))
            {
                float hx = (Kept(BodyPart.LeftHip).X + Kept(BodyPart.RightHip).X) / 2f;
                float hy = (Kept(BodyPart.LeftHip).Y + Kept(BodyPart.RightHip).Y) / 2f;
                _torso = ((hx - sx) / unit, (hy - sy) / unit);

                // NOTE (mristin):
                // The player's right is the smaller x of the frame: the
                // shoulders left of the hips in the frame lean to the right.
                if (hy - sy > 0.2f * unit)
                {
                    _spineInFrame = MathF.Atan2(hx - sx, hy - sy) * 180f / MathF.PI;
                }
            }

            return (sx + NavelShare * _torso.X * unit, sy + NavelShare * _torso.Y * unit);
        }

        /// <summary>
        /// The middle of the feet, in the pixels of the frame: the middle of the
        /// ankles when both are seen, which stay put in a lunge (the recording of
        /// 2026-12-06); else from the knees and the hips; NaN without either.
        /// The legs point to the feet: a straight leg runs on from the hip
        /// through the knee as far again (the shin is about as long as the
        /// thigh), and the thigh of the bent leg in a lunge stands over its foot,
        /// so the same rule puts the foot below the knee. Each foot is 2 knee -
        /// hip.
        /// </summary>
        private float Feet()
        {
            float X(BodyPart part) => _smoothed[(int)part].X;
            if (!float.IsNaN(X(BodyPart.LeftAnkle)) && !float.IsNaN(X(BodyPart.RightAnkle)))
            {
                return (X(BodyPart.LeftAnkle) + X(BodyPart.RightAnkle)) / 2f;
            }

            var parts = new[] { BodyPart.LeftHip, BodyPart.RightHip, BodyPart.LeftKnee, BodyPart.RightKnee };
            if (parts.Any(part => float.IsNaN(X(part))))
            {
                return float.NaN;
            }

            float knees = (X(BodyPart.LeftKnee) + X(BodyPart.RightKnee)) / 2f;
            float hips = (X(BodyPart.LeftHip) + X(BodyPart.RightHip)) / 2f;
            return 2f * knees - hips;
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
                else if (_kept.Contains((BodyPart)k) && t - _seenAt[k] <= KeepLost)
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

            if (!float.IsNaN(signals.BodyHeight) && signals.BodyHeight > MaxBodyHeight)
            {
                return StanceStatus.TooClose;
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

            // NOTE (mristin):
            // The spine leaning to a side is a turn (2026-12-06): while it is
            // diagonal, neither the neutral nor the upright moves, however long
            // the player holds the turn.
            if (!float.IsNaN(_spineInFrame) && float.IsNaN(UprightSpine))
            {
                UprightSpine = _spineInFrame;
            }

            Spine = float.IsNaN(_spineInFrame) ? float.NaN : _spineInFrame - UprightSpine;
            bool leaning = !float.IsNaN(Spine) && MathF.Abs(Spine) >= LeanFrom;

            if (FixedLines && _frameWidth > 0 && _frameHeight > 0)
            {
                NeutralX = CenterShare * _frameWidth;
                StandingY = StandingShare * _frameHeight;
                _learntUnit = unit;
                if (!float.IsNaN(_spineInFrame) && !leaning && Steer == 0f)
                {
                    UprightSpine = Approach(UprightSpine, _spineInFrame, dt, NeutralFollow);
                }

                return;
            }

            // NOTE (mristin):
            // No calibration. Where the player stands is the middle of the feet
            // (from the knees, see Feet), or else the belly. The neutral follows
            // it only while the player does not steer, or once they stood still
            // aside for a while: a step aside. Else it crept after every steer
            // (players shift the whole body, the knees with the hips, so the
            // feet seem to move, too), and standing up straight again turned the
            // skier the other way (2026-12-05). A real lunge, the belly beside the
            // feet, never moves it.
            float feet = Feet();
            FromKnees = !float.IsNaN(feet);
            float stand = FromKnees ? feet : x;
            float speed = float.IsNaN(_lastX) || dt <= 0.0 ? 0f : MathF.Abs(x - _lastX) / unit / (float)dt;
            _lastX = x;
            _stillFor = speed < StillSpeed ? _stillFor + dt : 0.0;
            bool lunging = FromKnees && MathF.Abs(x - feet) / unit >= LungeFrom;
            if (float.IsNaN(NeutralX))
            {
                NeutralX = stand;
            }
            else if (leaning)
            {
                // Hold the neutral: a turn.
            }
            else if (Steer == 0f)
            {
                NeutralX = Approach(NeutralX, stand, dt, FromKnees ? FeetFollow : NeutralFollow);
            }
            else if (!lunging && _stillFor >= StepSettle)
            {
                NeutralX = Approach(NeutralX, stand, dt, StepFollow);
            }

            if (!float.IsNaN(_spineInFrame) && !leaning && Steer == 0f)
            {
                UprightSpine = Approach(UprightSpine, _spineInFrame, dt, NeutralFollow);
            }

            // NOTE (mristin):
            // Closer to the camera, the belly sit elsewhere in the picture: learn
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

        private void ReadJoystick(float playerUnit)
        {
            float unit = JoystickUnit(playerUnit, _frameHeight);
            Offset = (NeutralX - PointX) / unit;

            // NOTE (mristin):
            // A skier leans into the turn: the spine adds to the belly, so that
            // a lean of the upper body steers, too (2026-12-06).
            float lean = float.IsNaN(Spine) ? 0f : SpineShare * Spine / SpineFull;
            float steer = DeadZone(Offset / SteerRange + lean, SteerDeadZone);
            Steer = MathF.Sign(steer) * MathF.Pow(MathF.Abs(steer), SteerCurve);

            Drop = (PointY - StandingY) / unit;
            Tuck = Math.Clamp((Drop - TuckDeadZone) / (TuckFull - TuckDeadZone), 0f, 1f);
            Tucking = Tucking ? Drop >= TuckOff : Drop >= TuckDeadZone;
        }

        /// <summary>Count a jump when the shoulders (and the hips, when seen) rise quickly, the belly above standing.</summary>
        private void ReadJumps(double t, float unit)
        {
            float hipY = Signals.HipY;
            float shoulderY = Signals.ShoulderY;

            while (_heights.Count > 0 && t - _heights.Peek().T > JumpWindow)
            {
                _heights.Dequeue();
            }

            _heights.Enqueue((t, hipY, shoulderY, PointY, unit));

            // NOTE (mristin):
            // Lower is larger in the frame. The hips may be missing.
            float lowestHip = _heights.Where(h => !float.IsNaN(h.Hip)).Select(h => h.Hip).DefaultIfEmpty(float.NaN).Max();
            float lowestShoulder = _heights.Max(h => h.Shoulder);
            HipRise = (lowestHip - hipY) / unit;
            ShoulderRise = (lowestShoulder - shoulderY) / unit;

            if (_airborne)
            {
                bool landed = PointY >= _takeOffY - JumpRearm * unit;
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
            // The hips, when seen, must rise with the shoulders.
            bool aboveStanding = !float.IsNaN(StandingY) && (StandingY - PointY) / unit >= JumpAbove;
            bool hipsRose = float.IsNaN(HipRise) || HipRise >= JumpRise;
            if (!stepping && aboveStanding && hipsRose && ShoulderRise >= JumpRise)
            {
                Jumps++;
                LastJumpAt = t;
                _airborne = true;
                _takeOffY = _heights.Max(h => h.Belly);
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
