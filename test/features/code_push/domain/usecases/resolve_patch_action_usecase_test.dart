import 'package:flutter_test/flutter_test.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_action.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_config.dart';
import 'package:app_starter/features/code_push/domain/entities/patch_severity.dart';
import 'package:app_starter/features/code_push/domain/usecases/resolve_patch_action_usecase.dart';

void main() {
  const useCase = ResolvePatchActionUseCase();

  PatchConfig config(PatchSeverity s, int min) =>
      PatchConfig(severity: s, minPatch: min);

  group('no min_patch → the whole feature is off', () {
    // `min_patch` names the patch level the rollout is driving to, so a config
    // without one describes no rollout. Nothing is fetched and nothing is
    // asked, at any severity and from any status — which is what makes the
    // shipped default and PatchConfig.fallback inert.
    for (final minPatch in [0, -1]) {
      for (final status in UpdateStatus.values) {
        for (final severity in PatchSeverity.values) {
          test(
              'min_patch=$minPatch, status=${status.name}, '
              'severity=${severity.name} → noop', () {
            expect(
              useCase(
                config: config(severity, minPatch),
                status: status,
                currentPatch: const Patch(number: 3),
              ),
              isA<PatchActionNoop>(),
            );
          });
        }
      }
    }

    test('a staged patch is not even prompted for', () {
      // The one lever RC keeps over a patch already on disk. It still boots on
      // the next launch — nothing here can un-stage it — but we stop asking.
      expect(
        useCase(
          config: config(PatchSeverity.critical, 0),
          status: UpdateStatus.restartRequired,
          currentPatch: const Patch(number: 3),
        ),
        isA<PatchActionNoop>(),
      );
    });
  });

  group('nothing to do', () {
    for (final status in [UpdateStatus.unavailable, UpdateStatus.upToDate]) {
      for (final severity in PatchSeverity.values) {
        test('status=${status.name}, severity=${severity.name} → noop', () {
          expect(
            useCase(
              config: config(severity, 5),
              status: status,
              currentPatch: null,
            ),
            isA<PatchActionNoop>(),
          );
        });
      }
    }
  });

  group('outdated → download, whatever the severity says', () {
    // Severity has no say while the patch is still on the server: there is
    // nothing yet to ask the user to apply. Only `min_patch` gates the fetch,
    // and it is set here.
    for (final severity in PatchSeverity.values) {
      test('severity=${severity.name} → download', () {
        expect(
          useCase(
            config: config(severity, 5),
            status: UpdateStatus.outdated,
            currentPatch: null,
          ),
          isA<PatchActionDownload>(),
        );
      });
    }

    test('a user far above min_patch still just downloads', () {
      expect(
        useCase(
          config: config(PatchSeverity.critical, 3),
          status: UpdateStatus.outdated,
          currentPatch: const Patch(number: 42),
        ),
        isA<PatchActionDownload>(),
      );
    });
  });

  group('restartRequired → severity decides whether to interrupt', () {
    test('silent never prompts, even with a floor the user is below', () {
      // Floor set, so the fetch happened and the patch is staged — silent just
      // declines to interrupt. It applies on the next natural launch.
      expect(
        useCase(
          config: config(PatchSeverity.silent, 5),
          status: UpdateStatus.restartRequired,
          currentPatch: const Patch(number: 3),
        ),
        isA<PatchActionNoop>(),
      );
    });

    for (final severity in [
      PatchSeverity.recommended,
      PatchSeverity.critical,
    ]) {
      test('${severity.name} below the floor → prompt(${severity.name})', () {
        final action = useCase(
          config: config(severity, 5),
          status: UpdateStatus.restartRequired,
          currentPatch: const Patch(number: 3),
        );
        expect(action, isA<PatchActionPrompt>());
        expect((action as PatchActionPrompt).severity, severity);
      });

      test('${severity.name} at or above the floor → noop', () {
        expect(
          useCase(
            config: config(severity, 3),
            status: UpdateStatus.restartRequired,
            currentPatch: const Patch(number: 3),
          ),
          isA<PatchActionNoop>(),
        );
      });
    }

    test('null current patch coerced to 0 → below floor → prompt', () {
      expect(
        useCase(
          config: config(PatchSeverity.critical, 1),
          status: UpdateStatus.restartRequired,
          currentPatch: null,
        ),
        isA<PatchActionPrompt>(),
      );
    });

    test('a critical rollout with a real floor blocks, as configured', () {
      // The gate above must not weaken a correctly configured rollout.
      final action = useCase(
        config: config(PatchSeverity.critical, 5),
        status: UpdateStatus.restartRequired,
        currentPatch: const Patch(number: 3),
      );
      expect((action as PatchActionPrompt).severity, PatchSeverity.critical);
    });
  });

  test('a failed download can never become a prompt', () {
    // The whole safety property in one assertion: a fetch that does not land
    // leaves the status at outdated, and outdated has no path to a prompt.
    for (final severity in PatchSeverity.values) {
      expect(
        useCase(
          config: config(severity, 99),
          status: UpdateStatus.outdated,
          currentPatch: const Patch(number: 1),
        ),
        isNot(isA<PatchActionPrompt>()),
        reason: severity.name,
      );
    }
  });
}
