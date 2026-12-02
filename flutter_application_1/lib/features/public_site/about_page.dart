part of '../../main.dart';

class EcoSortAboutPage extends StatelessWidget {
  const EcoSortAboutPage({
    super.key,
    this.supabase,
    this.reducedMotion = false,
    this.headline,
    this.introduction,
  });

  final SupabaseClient? supabase;
  final bool reducedMotion;
  final String? headline, introduction;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _publicPaper,
    appBar: AppBar(
      backgroundColor: Colors.white,
      foregroundColor: _publicInk,
      surfaceTintColor: Colors.white,
      leading: Semantics(
        identifier: 'public-about-return',
        child: IconButton(
          tooltip: 'Back to Home',
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
      ),
      title: Row(
        spacing: 14,
        children: [
          const _BrandMark(),
          Flexible(
            child: Text(
              'About EcoSort',
              style: _publicType(21, weight: FontWeight.w800),
            ),
          ),
        ],
      ),
    ),
    body: SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _PublicFrame(
            minimum: 0,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 32,
              children: [
                _PublicHeading(
                  eyebrow: 'THE ECOSORT MISSION',
                  title: headline ?? 'Protecting Tropical Biodiversity Through Game-Based Learning',
                  detail: introduction ?? 'EcoSort helps students, families, and communities practice the everyday decisions that keep recoverable materials out of mixed waste.',
                ),
                _PublicAboutStory(
                  reducedMotion:
                      reducedMotion || MediaQuery.disableAnimationsOf(context),
                  standalone: true,
                ),
              ],
            ),
          ),
          _PublicFrame(
            minimum: 0,
            color: _publicMint,
            child: _PublicLearningGuide(client: supabase),
          ),
          _PublicFrame(
            minimum: 0,
            child: Align(
              alignment: Alignment.centerLeft,
              child: _PublicAction(
                label: 'Return to EcoSort',
                icon: Icons.arrow_back_rounded,
                primary: true,
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
