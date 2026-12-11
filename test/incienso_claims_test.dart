import 'package:flutter_test/flutter_test.dart';
import 'package:neom_generator/data/incienso_catalog.dart';
import 'package:neom_generator/data/translations/generator_de_translations.dart';
import 'package:neom_generator/data/translations/generator_en_translations.dart';
import 'package:neom_generator/data/translations/generator_es_translations.dart';
import 'package:neom_generator/data/translations/generator_fr_translations.dart';
import 'package:neom_generator/domain/models/incienso.dart';
import 'package:neom_generator/engine/neom_breath_engine.dart';
import 'package:neom_generator/utils/constants/generator_translation_constants.dart';

/// Guards the line between describing a practice and claiming a treatment.
///
/// Audits BOTH titles and descriptions across all four supported locales
/// (`es`, `en`, `fr`, `de`) without exempting `InciensoEvidence.clinical`,
/// checks citation integrity on corrected protocols, and ensures audio-only
/// stereo phase metrics are not presented as brain/EEG hemispheric coherence.
void main() {
  final catalogue = [...InciensoCatalog.free, ...InciensoCatalog.pro];
  const locales = ['es', 'en', 'fr', 'de'];

  /// Wording that asserts an unsupported clinical or molecular claim.
  const forbiddenClaims = [
    'trata',
    'treats',
    'traite',
    'behandelt',
    'cura',
    'cures',
    'guérit',
    'heilt',
    'reparación adn',
    'reparacion adn',
    'dna repair',
    'réparation adn',
    'dna reparatur',
    'neuroprotección',
    'neuroproteccion',
    'neuroprotection',
    'neuroprotektion',
    'amiloide',
    'amyloid',
    'amyloïde',
    'proteínas tóxicas',
    'toxic proteins',
    'protéines toxiques',
    'toxischer proteine',
    'basado en protocolos de neurofeedback',
    'based on clinical neurofeedback',
    'diseñado para personas con',
    'designed for people with',
    'promueven la liberación',
    'promote natural endorphin',
    'complemento para el manejo',
    'complement for chronic pain management',
  ];

  test('the catalogue is not empty', () {
    expect(catalogue, isNotEmpty);
  });

  test(
    'no title or description in any locale asserts a forbidden clinical or molecular claim',
    () {
      final offenders = <String>[];

      for (final incienso in catalogue) {
        for (final locale in locales) {
          final texts = <String, String>{
            'name': incienso.getName(locale).toLowerCase(),
            'description': incienso.getDescription(locale).toLowerCase(),
          };
          for (final entry in texts.entries) {
            for (final claim in forbiddenClaims) {
              // Whole words only so e.g. "trata" does not match "tratamiento"
              // in disclaimers.
              final pattern = RegExp(
                r'(^|[^\p{L}\p{N}])' +
                    RegExp.escape(claim) +
                    r'($|[^\p{L}\p{N}])',
                unicode: true,
              );
              if (pattern.hasMatch(entry.value)) {
                offenders.add('${incienso.id} [${entry.key}/$locale]: "$claim"');
              }
            }
          }
        }
      }

      expect(
        offenders,
        isEmpty,
        reason: 'Forbidden clinical/molecular claim detected:\n'
            '${offenders.join('\n')}',
      );
    },
  );

  test('every protocol declares an evidence level', () {
    for (final incienso in catalogue) {
      expect(incienso.evidence, isA<InciensoEvidence>());
    }
  });

  test('clinical protocols carry human clinical references (not preclinical-only)', () {
    final clinical =
        catalogue.where((i) => i.evidence == InciensoEvidence.clinical);

    expect(clinical, isNotEmpty);
    const humanClinicalStudies = {
      StudyType.metaAnalysis,
      StudyType.rctDoubleBlind,
      StudyType.rct,
    };
    for (final incienso in clinical) {
      expect(
        incienso.references,
        isNotEmpty,
        reason: '${incienso.id} claims clinical support with no citation',
      );
      expect(
        incienso.references.any((r) => humanClinicalStudies.contains(r.studyType)),
        isTrue,
        reason:
            '${incienso.id} is marked clinical without any human RCT or meta-analysis reference',
      );
    }
  });

  test('gammaNeuro uses accurate citations, preliminary evidence, and non-strobe visual', () {
    const gamma = InciensoCatalog.gammaNeuro;
    expect(gamma.evidence, isNot(InciensoEvidence.clinical));
    expect(gamma.defaultVisual, isNot(InciensoVisual.photonicPulse));

    final citations = gamma.references.map((r) => r.citation).toList();
    expect(citations.any((c) => c.startsWith('Ho et al.')), isFalse);
    expect(citations, contains('Murdock et al. (2024)'));

    final murdock = gamma.references.firstWhere(
      (r) => r.citation == 'Murdock et al. (2024)',
    );
    expect(murdock.studyType, StudyType.preclinical);
    expect(murdock.doi, '10.1038/s41586-024-07132-6');

    final chan = gamma.references.firstWhere(
      (r) => r.citation == 'Chan et al. (2022)',
    );
    expect(chan.sampleSize, 15);
    expect(chan.studyType, StudyType.pilotStudy);
  });

  test('Guided Pause (anxietyRelief) aligns title, description, and explicit breath mode', () {
    const pause = InciensoCatalog.anxietyRelief;
    expect(pause.breathMode, NeomBreathMode.free);
    expect(pause.getName('es'), 'Pausa Guiada');
    expect(pause.getName('en'), 'Guided Pause');
    for (final locale in locales) {
      final desc = pause.getDescription(locale).toLowerCase();
      expect(desc.contains('4-7-8'), isFalse, reason: 'Mismatch in $locale');
      expect(desc.contains('theta'), isFalse, reason: 'Brainwave phrasing in $locale');
    }
  });

  test('audio phase meter translations do not label stereo phase as hemispheric coherence', () {
    final maps = {
      'es': GeneratorEsTranslations.values,
      'en': GeneratorEnTranslations.values,
      'fr': GeneratorFrTranslations.values,
      'de': GeneratorDeTranslations.values,
    };
    const bannedLabels = [
      'hemisfér',
      'hemispheric',
      'hémisphér',
      'hemisphär',
    ];
    for (final entry in maps.entries) {
      final label = (entry.value[GeneratorTranslationConstants.hemisfericCoherence] ?? '')
          .toLowerCase();
      final meter = (entry.value[GeneratorTranslationConstants.coherenceMeter] ?? '')
          .toLowerCase();
      expect(label, isNotEmpty, reason: 'Missing phase label for ${entry.key}');
      expect(meter, isNotEmpty, reason: 'Missing meter label for ${entry.key}');
      for (final banned in bannedLabels) {
        expect(
          label.contains(banned),
          isFalse,
          reason: '${entry.key} hemisfericCoherence still says "$label"',
        );
        expect(
          meter.contains(banned),
          isFalse,
          reason: '${entry.key} coherenceMeter still says "$meter"',
        );
      }
    }
  });

  test('binaural parameters stay in a range where the effect exists', () {
    for (final incienso in catalogue) {
      final beat = (incienso.rightFrequencyHz - incienso.leftFrequencyHz).abs();
      final carrier = [incienso.leftFrequencyHz, incienso.rightFrequencyHz]
          .reduce((a, b) => a > b ? a : b);

      // Above ~1000 Hz the binaural percept breaks down.
      expect(
        carrier,
        lessThanOrEqualTo(1000),
        reason: '${incienso.id} carrier too high for a binaural beat',
      );
      // Entrainment is not claimed above the gamma band.
      expect(
        beat,
        lessThanOrEqualTo(50),
        reason: '${incienso.id} beat outside the entrainment range',
      );
    }
  });
}
