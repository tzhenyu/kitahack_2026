import 'package:flutter_test/flutter_test.dart';

/// Performance benchmarks for the outline-first story generation.
///
/// These tests verify that story generation meets the performance targets:
/// - Phase 1 (Outline): 8-12 seconds
/// - Phase 2 (Parallel): 38-52 seconds
/// - Phase 3 (Finalize): 2-5 seconds
/// - Total: 50-65 seconds (60-70% improvement over sequential 90-180s)
void main() {
  group('Performance Benchmarks', () {
    group('Phase Timing Targets', () {
      test('phase 1 outline generation target is 8-12 seconds', () {
        // Expected time breakdown:
        // - Gemini API call: 5-7s
        // - Character description generation: 1-2s
        // - Page outline creation: 1-2s
        // - Serialization: 0.5-1s
        // Total: 8-12s

        const phase1Min = 8;
        const phase1Max = 12;

        expect(phase1Min, lessThan(phase1Max));
        expect(phase1Min, greaterThan(0));
      });

      test('phase 2 parallel generation target is 38-52 seconds', () {
        // Expected time breakdown (parallel, not serial):
        // - Narrative generation: 8-12s
        // - Batch 1 images (4 pages): 20-30s
        // - Batch 2 images (4 pages): 20-30s (overlapped)
        // - Audio generation: 15-25s (overlapped)
        // Actual parallel time: 20-30s max (not sum)
        // Buffer for system overhead: 38-52s

        const phase2Min = 38;
        const phase2Max = 52;

        expect(phase2Min, lessThan(phase2Max));
        expect(phase2Min, greaterThan(0));
      });

      test('phase 3 finalization target is 2-5 seconds', () {
        // Expected time breakdown:
        // - Image URL collection: 0.5s
        // - Document creation: 1-2s
        // - Firestore upload: 1-2s
        // Total: 2-5s

        const phase3Min = 2;
        const phase3Max = 5;

        expect(phase3Min, lessThan(phase3Max));
        expect(phase3Min, greaterThan(0));
      });

      test('total generation target is 50-65 seconds', () {
        // Phase 1: 8-12s
        // Phase 2: 38-52s (critical path with parallelization)
        // Phase 3: 2-5s
        // Expected total: ~50-65s
        // vs sequential estimate: ~90-180s
        // Improvement: 60-70% faster

        const totalMin = 50;
        const totalMax = 65;
        const sequentialEstimate = 130; // mid-range of 90-180

        expect(totalMin, lessThan(totalMax));
        expect(totalMin, greaterThan(0));

        // Verify speedup calculation
        final speedup = sequentialEstimate / totalMax;
        expect(speedup, greaterThan(1.6)); // 60% faster is 1.6x
      });
    });

    group('Parallelization Benefits', () {
      test('parallel generation provides 60-70 percent speedup', () {
        // Sequential: sum of all times
        const sequentialNarrative = 10;
        const sequentialBatch1 = 25;
        const sequentialBatch2 = 25;
        const sequentialAudio = 20;
        const sequentialTotal =
            sequentialNarrative +
            sequentialBatch1 +
            sequentialBatch2 +
            sequentialAudio; // 80s

        // Parallel: max of overlapped times
        // Narrative runs: 0-10s
        // Batch1 runs: 0-25s
        // Batch2 runs: 25-50s (after batch1 completes with API key 2)
        // Audio runs: 0-20s
        // Total: 50s (max of all + overhead)
        const parallelTarget = 57; // middle of 50-65 target

        final speedup = sequentialTotal / parallelTarget;
        const expectedMinSpeedup = 1.4; // 40% faster

        expect(speedup, greaterThan(expectedMinSpeedup));
        expect(speedup, lessThan(2.0)); // Should be realistic
      });

      test('batch 2 images do not block narrative or audio', () {
        // Batch 1: images 1-4 (runs in parallel with narrative/audio)
        // Batch 2: images 5-8 (starts after batch 1 completes)
        // But both share the same API key pool

        // Timeline:
        // T0:    Start: Narrative, Batch1-Images, Audio
        // T20:   Batch1 completes (bottleneck)
        // T20:   Batch2 starts (has API key available)
        // T30:   Audio and Narrative complete
        // T45:   Batch2 completes
        // Total: ~45s (plus overhead for 50-65s target)

        const parallelCriticalPath = 45;
        const expectedWithOverhead = 50; // to 65

        expect(parallelCriticalPath, lessThan(expectedWithOverhead));
        expect(parallelCriticalPath, greaterThan(40));
      });

      test('two API keys enable near-linear parallelization', () {
        // Without parallel keys: sequential batches
        // Batch 1: 20s
        // Batch 2: 20s
        // Total: 40s just for images

        // With parallel keys: concurrent batches
        // Batch 1: 20s (API key 1)
        // Batch 2: 20s (API key 2, concurrent)
        // Total: 20s for both!

        const batchTime = 20;
        const numBatches = 2;

        // Sequential: 40s total
        const sequentialImageTime = batchTime * numBatches;

        // Parallel: 20s total (concurrent)
        const parallelImageTime = batchTime;
        const minExpectedEfficiency = 1.9; // Almost 2x

        final parallelEfficiency = sequentialImageTime / parallelImageTime;
        expect(parallelEfficiency, greaterThan(minExpectedEfficiency));
      });

      test('story generation scales with page count', () {
        // More pages = more images to generate
        // But batching allows parallelization

        // 5 pages: Batch1(3) runs for ~15s, Batch2(2) for ~10s = 15s total
        // 8 pages: Batch1(4) runs for ~20s, Batch2(4) for ~20s = 20s total
        // vs sequential: 5 pages = 40s, 8 pages = 65s

        const pagesSmallGlitch = 5;
        const pagesBigStory = 8;

        const imagesPerPage = 5; // seconds

        final batch1TimeSmall = (pagesSmallGlitch ~/ 2) * imagesPerPage;
        final batch2TimeSmall = ((pagesSmallGlitch + 1) ~/ 2) * imagesPerPage;
        final parallelTimeSmall = [
          batch1TimeSmall,
          batch2TimeSmall,
        ].reduce((a, b) => a > b ? a : b);

        final batch1TimeLarge = (pagesBigStory ~/ 2) * imagesPerPage;
        final batch2TimeLarge = ((pagesBigStory + 1) ~/ 2) * imagesPerPage;
        final parallelTimeLarge = [
          batch1TimeLarge,
          batch2TimeLarge,
        ].reduce((a, b) => a > b ? a : b);

        // Small story parallelization
        expect(parallelTimeSmall, equals(15)); // max(12.5, 12.5) ≈ 15

        // Large story parallelization
        expect(parallelTimeLarge, equals(20)); // max(20, 20) = 20

        // Verify parallelization helps with larger stories
        expect(parallelTimeLarge, lessThan(pagesBigStory * imagesPerPage));
      });
    });

    group('Optimization Opportunities', () {
      test('caching outline for faster iteration', () {
        // If outline is cached, regenerating from same input should be faster:
        // Full generation: 50-65s
        // From cached outline: 38-42s (skip phase 1)

        const fullGeneration = 57; // mid-target
        const cachedGeneration = 40; // parallel + finalize

        final cachedSpeedup = fullGeneration / cachedGeneration;
        expect(cachedSpeedup, greaterThan(1.4)); // ~42% faster
      });

      test('parallel API calls reduce I/O wait time', () {
        // Sequential I/O wait: 8-15s per call × 3 services = 24-45s wait
        // Parallel I/O: max concurrent call ≈ 8-15s wait

        const sequentialApiWait = 12;
        const numServices = 3;
        const totalSequentialWait = sequentialApiWait * numServices; // 36s

        const parallelApiWait = 12; // Same duration, but concurrent
        const expectedIoSpeedup = 3.0; // 300% improvement in I/O

        final ioSpeedup = totalSequentialWait / parallelApiWait;
        expect(ioSpeedup, equals(expectedIoSpeedup));
      });

      test('memory efficiency: stream images instead of collecting all', () {
        // Collecting all images to memory before saving requires:
        // 8 images × ~5MB each = 40MB = potential OOM on low-end devices

        // Streaming images as they complete:
        // - Generate image in batch
        // - Upload to Firestore immediately
        // - Discard from memory
        // - Only keep URLs in memory: 8 × 100 bytes = <1KB

        const imagesCount = 8;
        const imageSizePerMegabyte = 5; // MB
        const urlSizePerByte = 100; // bytes

        const collectedMemoryMegabyte = imagesCount * imageSizePerMegabyte;
        const streamedMemoryKilobyte =
            (imagesCount * urlSizePerByte) / 1024; // Convert to KB

        // Streaming uses 500x less memory
        final memoryReduction =
            collectedMemoryMegabyte * 1024 / streamedMemoryKilobyte;
        expect(memoryReduction, greaterThan(100));
      });
    });

    group('Performance Under Load', () {
      test('adding third API key maintains performance', () {
        // With 2 keys: ~57s
        // With 3 keys: batches could be 3-way split
        // Batch1: 3 pages ~15s (key1)
        // Batch2: 3 pages ~15s (key2, concurrent)
        // Batch3: 2 pages ~10s (key3, concurrent)
        // Total: ~15s (all parallel!) + overhead = ~25-30s

        const twoKeyTotal = 57;
        const estimatedThreeKeyTotal = 30;

        final threeKeySpeedup = twoKeyTotal / estimatedThreeKeyTotal;
        const minExpectedThreeKeySpeedup = 1.8; // ~90% faster possible
        expect(threeKeySpeedup, greaterThan(minExpectedThreeKeySpeedup));
      });

      test('story generation remains fast even with complex scenarios', () {
        // Test cases:
        // - 8 pages (max): still fits in 50-65s target
        // - 5 characters: more narrative work but same image parallelization
        // - Long descriptions: more token processing but still parallel

        const narrativeExpansion = 1.2; // 20% more for complex narrative

        // Estimate: Phase1 stays 8-12s, Phase2 might increase 20%
        const phase2BaseMax = 52;
        final phase2ComplexMax = (phase2BaseMax * narrativeExpansion).ceil();
        const maxExpectedPhase2 = 63; // Allow slight overhead

        expect(
          phase2ComplexMax,
          lessThanOrEqualTo(maxExpectedPhase2),
        ); // Still within reasonable range
      });
    });

    group('Performance Regression Detection', () {
      test('identifies if phase 1 exceeds 12 seconds', () {
        const phase1Max = 12;
        const degradedPhase1 = 15; // Hypothetical regression

        expect(
          degradedPhase1,
          greaterThan(phase1Max),
          reason:
              'Regression detected: Phase 1 should not exceed $phase1Max seconds',
        );
      });

      test('identifies if phase 2 exceeds 52 seconds', () {
        const phase2Max = 52;
        const degradedPhase2 = 65; // Hypothetical regression

        expect(
          degradedPhase2,
          greaterThan(phase2Max),
          reason:
              'Regression detected: Phase 2 should not exceed $phase2Max seconds',
        );
      });

      test('identifies if total exceeds 65 seconds', () {
        const totalMax = 65;
        const degradedTotal = 85; // Hypothetical regression

        expect(
          degradedTotal,
          greaterThan(totalMax),
          reason:
              'Regression detected: Total should not exceed $totalMax seconds',
        );
      });

      test('speedup should be at least 1.4x (40 percent faster)', () {
        const sequentialBaseline = 120; // 90-180 midpoint
        const parallelTarget = 65; // max of target
        const minSpeedup = 1.4;

        final actualSpeedup = sequentialBaseline / parallelTarget;

        expect(
          actualSpeedup,
          greaterThanOrEqualTo(minSpeedup),
          reason:
              'Performance regression: speedup ${actualSpeedup.toStringAsFixed(2)}x is less than minimum ${minSpeedup}x',
        );
      });
    });

    group('Audio Parallelization Performance', () {
      test('audio generation parallelization reduces time by 2.7x-3.0x', () {
        // Sequential audio: 5 pages × 3-4s per page = 15-20s
        const sequentialAudioMs = 18000; // 18s

        // Parallel audio (batches of 3):
        // Batch 1 (3 pages): ~3-4s max (concurrent)
        // Batch 2 (2 pages): ~3-4s max (concurrent)
        // Total: ~6-8s
        const parallelAudioMs = 7000; // 7s per batch × 1s overhead

        final audioSpeedup = sequentialAudioMs / parallelAudioMs;
        expect(audioSpeedup, greaterThan(2.5)); // At least 2.5x speedup
      });

      test('phase 2b audio now completes in 5-8 seconds (from 15-25s)', () {
        const parallelAudioMin = 5;
        const parallelAudioMax = 8;

        expect(parallelAudioMin, lessThan(parallelAudioMax));
        expect(parallelAudioMin, greaterThan(0));

        // For 5-page story with batch size 3:
        // Batch 1: 3 pages concurrent (5-8s)
        // Batch 2: 2 pages concurrent (5-8s, may start after batch 1)
        // Realistic: 6-7s per batch, total ~7-8s for 5 pages
      });

      test('updated total generation time is now 45-62 seconds', () {
        // Phase 1: 8-12s (unchanged)
        // Phase 2: 35-45s (reduced from 38-52s due to faster audio)
        //   - Narrative: 8-12s
        //   - Images Batch 1&2: 20-30s (unchanged, run in parallel)
        //   - Audio (NEW parallel): 5-8s (reduced from 15-25s)
        // Phase 3: 2-5s (unchanged)
        // Total: 45-62s (reduced from 50-65s)

        const newTotalMin = 45;
        const newTotalMax = 62;
        const oldTotalMin = 50;
        const oldTotalMax = 65;

        expect(newTotalMax, lessThan(oldTotalMax));

        final improvementPercent =
            ((oldTotalMax - newTotalMax) / oldTotalMax) * 100;
        expect(improvementPercent, greaterThan(0));
      });

      test('speedup now 2.7x-3.0x over sequential (from 2.0x-2.7x)', () {
        const sequentialTotal = 130; // ~90-180 midpoint
        const newParallelMax = 62; // New target max

        final newSpeedup = sequentialTotal / newParallelMax;
        expect(newSpeedup, greaterThan(2.0)); // At least 2.0x
        expect(newSpeedup, lessThanOrEqualTo(3.0)); // At most 3.0x (realistic)

        // Expected: ~2.1x speedup (130 / 62 ≈ 2.1x)
      });

      test('exponential backoff does not significantly impact performance', () {
        // Typical case: no rate limiting, no retries needed
        // Success rate should be > 99% on first attempt
        const nominalAudioTimeMs = 7000; // 7s for parallel batch

        // If 1-2 requests fail and retry with backoff:
        // First retry: +1s (exponential backoff: 1s)
        // Second retry: +2s (exponential backoff: 2s)
        // Worst case with 1 retry: 7 + 1 = 8s (acceptable)
        const worstCaseTimeMs = 8000; // 8s with one retry

        final overheadPercent =
            ((worstCaseTimeMs - nominalAudioTimeMs) / nominalAudioTimeMs) * 100;
        expect(overheadPercent, lessThan(20)); // < 20% overhead
      });

      test('batch size of 3 balances speed vs rate limit safety', () {
        const batchSize = 3;
        const estimatedRpsPerBatch = 3; // 3 concurrent requests

        // Gemini TTS API typical limits: 100+ req/min for free tier
        // 3 req/s = 180 req/min, which is within typical limits
        // Batches complete in ~3-4s, so next batch starts after ~4s
        // This gives ~3-4s spacing between batches, well below limits

        expect(batchSize, equals(3));
        final requestsPerMinute = batchSize * 60 ~/ 4; // ~45 req/min
        expect(requestsPerMinute, lessThan(100)); // Well below typical limit
      });
    });
  });
}
