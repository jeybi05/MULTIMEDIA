enum MazeMaterial {
  paper(
    'Paper',
    'Clean and dry paper fibers can be recovered by an accepted paper collection program.',
  ),
  organic(
    'Organic',
    'This food or plant material can break down in an organics program that accepts it.',
  ),
  plastic(
    'Plastic',
    'This rigid plastic can be recovered where its container type is accepted.',
  ),
  glass(
    'Glass',
    'This glass container can go to an accepted glass stream. Follow local guidance for lids and broken glass.',
  ),
  metal(
    'Metal',
    'This metal packaging can be recovered through an accepted metal recycling stream.',
  );

  const MazeMaterial(this.label, this.explanation);
  final String label;
  final String explanation;
}
