using System;

// NOTE (mristin):
// The files in core/ must not depend on Godot so that we can unit-test the
// vision outside of the engine. See tests/SkiLioness.Tests.

namespace SkiLioness.Vision
{
    /// <summary>
    /// Measure the candidate signals of the skier's stance on one pose: where
    /// the hips are between the knees (the steer), how long the thighs look
    /// (the tuck), and how high the hips and the shoulders are (the jump).
    /// </summary>
    /// <remarks>
    /// <para>
    /// The camera sees the player from the head to the knees, never the feet
    /// (DESIGN.md, section 5.1), so nothing here reads the ankles.
    /// </para>
    /// <para>
    /// The lengths are in the unit of the player (the width of the shoulders,
    /// see <see cref="BodyScale"/>), so they do not change with the distance to
    /// the camera. The horizontal offsets are positive to the player's right,
    /// which is to the right of the mirrored picture the players see (and to
    /// the left of the frame, which is not mirrored). Every signal is NaN when
    /// the key points it needs are not confident enough.
    /// </para>
    /// </remarks>
    public readonly struct StanceSignals
    {
        /// <summary>The unit of the player, in frame pixels.</summary>
        public readonly float Unit;

        /// <summary>How far apart the knees are, in units.</summary>
        public readonly float KneeSpread;

        /// <summary>How far the middle of the hips is to the player's right of the middle of the knees, in units.</summary>
        public readonly float HipOffset;

        /// <summary>How far the middle of the shoulders is to the player's right of the middle of the knees, in units.</summary>
        public readonly float ShoulderOffset;

        /// <summary>The length of the left thigh (hip to knee) in the picture, in units.</summary>
        public readonly float ThighLeft;

        /// <summary>The length of the right thigh (hip to knee) in the picture, in units.</summary>
        public readonly float ThighRight;

        /// <summary>The length of the longer thigh, in units (see DESIGN.md, section 5.3: the tuck).</summary>
        public readonly float ThighLong;

        /// <summary>How far the knees are below the hips, in units.</summary>
        public readonly float ThighVertical;

        /// <summary>The height of the middle of the hips in the frame, in pixels from the top.</summary>
        public readonly float HipY;

        /// <summary>The height of the middle of the shoulders in the frame, in pixels from the top.</summary>
        public readonly float ShoulderY;

        /// <summary>The height of the middle of the knees in the frame, in pixels from the top.</summary>
        public readonly float KneeY;

        /// <summary>The room above the middle of the shoulders, in units, up to the top of the frame.</summary>
        /// <remarks>
        /// NOTE (mristin):
        /// Not the head: a laptop camera often cuts the head off, and then the
        /// tracker puts it at the edge of the frame. The controls need only the
        /// shoulders, the hips and the knees, and the shoulders need room for a jump.
        /// </remarks>
        public readonly float ShoulderRoom;

        /// <summary>How much of the frame height the body takes from the shoulders to the hips.</summary>
        public readonly float BodyHeight;

        /// <summary>How far the lower wrist is above the head, in units (positive: both hands up).</summary>
        public readonly float HandsUp;

        /// <summary>The signals where nothing is known.</summary>
        public static readonly StanceSignals Unknown = new(
            float.NaN, float.NaN, float.NaN, float.NaN, float.NaN, float.NaN, float.NaN,
            float.NaN, float.NaN, float.NaN, float.NaN, float.NaN, float.NaN, float.NaN);

        /// <summary>The names of the signals, in the order of <see cref="ToArray"/>.</summary>
        public static readonly string[] Names =
        {
            "unit",
            "knee_spread",
            "hip_offset",
            "shoulder_offset",
            "thigh_left",
            "thigh_right",
            "thigh_long",
            "thigh_vertical",
            "hip_y",
            "shoulder_y",
            "knee_y",
            "shoulder_room",
            "body_height",
            "hands_up",
        };

        public StanceSignals(
            float unit,
            float kneeSpread,
            float hipOffset,
            float shoulderOffset,
            float thighLeft,
            float thighRight,
            float thighLong,
            float thighVertical,
            float hipY,
            float shoulderY,
            float kneeY,
            float shoulderRoom,
            float bodyHeight,
            float handsUp)
        {
            Unit = unit;
            KneeSpread = kneeSpread;
            HipOffset = hipOffset;
            ShoulderOffset = shoulderOffset;
            ThighLeft = thighLeft;
            ThighRight = thighRight;
            ThighLong = thighLong;
            ThighVertical = thighVertical;
            HipY = hipY;
            ShoulderY = shoulderY;
            KneeY = kneeY;
            ShoulderRoom = shoulderRoom;
            BodyHeight = bodyHeight;
            HandsUp = handsUp;
        }

        /// <summary>Whether the hips and the knees are known, which the steer and the tuck need.</summary>
        public bool HasLegs => !float.IsNaN(HipOffset) && !float.IsNaN(ThighLong);

        /// <summary>The signals in the order of <see cref="Names"/>.</summary>
        public float[] ToArray() => new[]
        {
            Unit,
            KneeSpread,
            HipOffset,
            ShoulderOffset,
            ThighLeft,
            ThighRight,
            ThighLong,
            ThighVertical,
            HipY,
            ShoulderY,
            KneeY,
            ShoulderRoom,
            BodyHeight,
            HandsUp,
        };

        /// <summary>
        /// Measure the signals on the key points (in the pixels of the frame,
        /// not mirrored, indexed by <see cref="BodyPart"/>).
        /// </summary>
        /// <param name="points">the 17 key points</param>
        /// <param name="unit">the unit of the player in pixels (NaN if unknown)</param>
        /// <param name="frameHeight">the height of the frame in pixels</param>
        /// <param name="threshold">use only the key points of at least this score</param>
        public static StanceSignals Measure(Keypoint[] points, float unit, int frameHeight, float threshold)
        {
            if (points.Length != Pose.KeypointCount)
            {
                throw new ArgumentException(
                    $"Expected {Pose.KeypointCount} key points, but got {points.Length}.", nameof(points));
            }

            if (float.IsNaN(unit) || unit <= 1f || frameHeight <= 0)
            {
                return Unknown;
            }

            bool Has(BodyPart part) => points[(int)part].Score >= threshold
                && !float.IsNaN(points[(int)part].X) && !float.IsNaN(points[(int)part].Y);

            Keypoint P(BodyPart part) => points[(int)part];

            (float X, float Y)? Middle(BodyPart a, BodyPart b) =>
                Has(a) && Has(b) ? ((P(a).X + P(b).X) / 2f, (P(a).Y + P(b).Y) / 2f) : null;

            float Length(BodyPart a, BodyPart b)
            {
                if (!Has(a) || !Has(b))
                {
                    return float.NaN;
                }

                float dx = P(a).X - P(b).X;
                float dy = P(a).Y - P(b).Y;
                return MathF.Sqrt(dx * dx + dy * dy) / unit;
            }

            var hips = Middle(BodyPart.LeftHip, BodyPart.RightHip);
            var knees = Middle(BodyPart.LeftKnee, BodyPart.RightKnee);
            var shoulders = Middle(BodyPart.LeftShoulder, BodyPart.RightShoulder);

            float kneeSpread = Has(BodyPart.LeftKnee) && Has(BodyPart.RightKnee)
                ? MathF.Abs(P(BodyPart.LeftKnee).X - P(BodyPart.RightKnee).X) / unit
                : float.NaN;

            // NOTE (mristin):
            // The player's right is to the left of the frame (it is not mirrored),
            // so we subtract the hips from the knees.
            float hipOffset = hips != null && knees != null ? (knees.Value.X - hips.Value.X) / unit : float.NaN;
            float shoulderOffset = shoulders != null && knees != null
                ? (knees.Value.X - shoulders.Value.X) / unit
                : float.NaN;

            float thighLeft = Length(BodyPart.LeftHip, BodyPart.LeftKnee);
            float thighRight = Length(BodyPart.RightHip, BodyPart.RightKnee);
            float thighLong = float.IsNaN(thighLeft) || float.IsNaN(thighRight)
                ? float.NaN
                : MathF.Max(thighLeft, thighRight);
            float thighVertical = hips != null && knees != null ? (knees.Value.Y - hips.Value.Y) / unit : float.NaN;

            float headY = float.NaN;
            int headCount = 0;
            float headSum = 0f;
            foreach (var part in new[]
                     {
                         BodyPart.Nose, BodyPart.LeftEye, BodyPart.RightEye, BodyPart.LeftEar, BodyPart.RightEar,
                     })
            {
                if (Has(part))
                {
                    headSum += P(part).Y;
                    headCount++;
                }
            }

            if (headCount > 0)
            {
                headY = headSum / headCount;
            }

            float shoulderRoom = shoulders == null ? float.NaN : shoulders.Value.Y / unit;
            float bodyHeight = shoulders == null || hips == null
                ? float.NaN
                : (hips.Value.Y - shoulders.Value.Y) / frameHeight;

            // NOTE (mristin):
            // Without the head (cut off by the frame), the eyes are about 0.8 units
            // above the shoulders.
            float handsAbove = !float.IsNaN(headY) ? headY : shoulders?.Y - 0.8f * unit ?? float.NaN;
            float handsUp = !float.IsNaN(handsAbove) && Has(BodyPart.LeftWrist) && Has(BodyPart.RightWrist)
                ? (handsAbove - MathF.Max(P(BodyPart.LeftWrist).Y, P(BodyPart.RightWrist).Y)) / unit
                : float.NaN;

            return new StanceSignals(
                unit,
                kneeSpread,
                hipOffset,
                shoulderOffset,
                thighLeft,
                thighRight,
                thighLong,
                thighVertical,
                hips?.Y ?? float.NaN,
                shoulders?.Y ?? float.NaN,
                knees?.Y ?? float.NaN,
                shoulderRoom,
                bodyHeight,
                handsUp);
        }
    }
}  // namespace SkiLioness.Vision
