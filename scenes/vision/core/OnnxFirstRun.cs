using System;
using Microsoft.ML.OnnxRuntime;

// NOTE (mristin):
// This file must not depend on Godot so that we can unit-test the vision
// outside of the engine. See tests/SkiLioness.Tests.

namespace SkiLioness.Vision
{
    /// <summary>
    /// Run the first inference of every session one at a time.
    /// </summary>
    /// <remarks>
    /// <para>
    /// ONNX Runtime 1.19 initializes parts of the optimized graphs (the NCHWc
    /// layout of the CPU, its ReorderOutput nodes) lazily on the first run.
    /// When two sessions run for the first time at the same moment on two
    /// threads (the pose and the hands on the screens), both may fail with
    /// "GetElementType is not implemented", and the vision stops. After its
    /// first run, a session runs on its own thread without any lock.
    /// </para>
    /// </remarks>
    public static class OnnxFirstRun
    {
        private static readonly object _lock = new object();

        /// <summary>
        /// Run the session, the first time (<paramref name="warm"/> is false)
        /// under the shared lock; mark it as warm afterwards.
        /// </summary>
        public static IDisposableReadOnlyCollection<OrtValue> Run(
            InferenceSession session,
            RunOptions runOptions,
            string[] inputNames,
            OrtValue[] inputs,
            string[] outputNames,
            ref bool warm)
        {
            if (warm)
            {
                return session.Run(runOptions, inputNames, inputs, outputNames);
            }

            lock (_lock)
            {
                var outputs = session.Run(runOptions, inputNames, inputs, outputNames);
                warm = true;
                return outputs;
            }
        }
    }
}  // namespace SkiLioness.Vision
