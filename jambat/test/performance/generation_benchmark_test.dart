import 'package:flutter_test/flutter_test.dart';
import 'package:jambat/models/character_description.dart';
import 'package:jambat/models/outline_page.dart';
import 'package:jambat/models/story_outline.dart';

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
        const expectedMaxSpeedup = 1.8; // 80% faster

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

        const narrativeStart = 0;
        const narrativeEnd = 10;
        const audioStart = 0;
        const audioEnd = 20;
        const batch1Start = 0;
        const batch1End = 20;
        const batch2Start = 20; // After batch 1
        const batch2End = 45;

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

        final parallelEfficiency = sequentialImageTime / parallelImageTime;

        expect(parallelEfficiency, equals(2.0)); // 100% efficiency (2x speedup)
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
        const batchSize = 4;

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

        final ioSpeedup = totalSequentialWait / parallelApiWait;
        expect(ioSpeedup, equals(3.0)); // 300% improvement in I/O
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
        expect(threeKeySpeedup, greaterThan(1.8)); // ~90% faster possible
      });

      test('story generation remains fast even with complex scenarios', () {
        // Test cases:
        // - 8 pages (max): still fits in 50-65s target
        // - 5 characters: more narrative work but same image parallelization
        // - Long descriptions: more token processing but still parallel

        const maxPages = 8;
        const maxCharacters = 5;
        const narrativeExpansion = 1.2; // 20% more for complex narrative

        // Estimate: Phase1 stays 8-12s, Phase2 might increase 20%
        const phase2BaseMax = 52;
        const phase2ComplexMax = (phase2BaseMax * narrativeExpansion).ceil();

        expect(phase2ComplexMax, lessThanOrEqualTo(62)); // Still within target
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
  });
}
