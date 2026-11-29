import 'package:flutter/material.dart';

import '../data/models.dart';
import '../theme/identity.dart';
import '../theme/tokens.dart';
import 'shop.dart';

/// Big, bold shopping-app pieces used on Home (same design as the website and PWA).

/// The season shown in the home headlines and chips. Change it per campaign.
const season = 'Black Friday';

const _sale = Color(0xFFC7183A);

/// Short value for the red label: "70% off", "$50 off", "$29.99", "Deal".
String shortOff(Offer o) {
  final p = savePercent(o);
  if (p > 0) return '$p% off';
  final l = (o.discountLabel ?? '').trim();
  if (l.isNotEmpty) return l.toLowerCase();
  return offerValue(o);
}

bool endsToday(Offer o) => o.expiresAt != null && o.expiresAt!.difference(DateTime.now()).inHours < 24;

/// Red discount label, Amazon-style: "70% off".
class RedLabel extends StatelessWidget {
  const RedLabel(this.text, {super.key, this.size = 17});
  final String text;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.symmetric(horizontal: size * 0.6, vertical: size * 0.28),
        decoration: BoxDecoration(color: _sale, borderRadius: BorderRadius.circular(7)),
        child: Text(text, maxLines: 1, style: DB.body(size, color: Colors.white, weight: FontWeight.w600).copyWith(height: 1.2)),
      );
}

/// Red-to-pink gradient behind the top of Home.
class HomeTopGradient extends StatelessWidget {
  const HomeTopGradient({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFE3263B), Color(0xFFF2444B), Color(0xFFFF7A6B), Color(0xFFFBD3CB), DB.bg],
            stops: [0, 0.18, 0.45, 0.72, 1],
          ),
        ),
        child: child,
      );
}

/// Large rounded search pill with a dark outline.
class BigSearchBar extends StatelessWidget {
  const BigSearchBar({super.key, required this.onTap, this.hint = 'Search stores, brands or deals'});
  final VoidCallback onTap;
  final String hint;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        shape: const StadiumBorder(side: BorderSide(color: DB.ink, width: 2)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: 54,
            child: Row(children: [
              const SizedBox(width: 16),
              const Icon(Icons.search_rounded, size: 26, color: DB.ink),
              const SizedBox(width: 10),
              Expanded(child: Text(hint, maxLines: 1, overflow: TextOverflow.ellipsis, style: DB.body(16.5, color: DB.muted, weight: FontWeight.w500))),
            ]),
          ),
        ),
      );
}

/// Chunky coloured quick-link chip ("Black Friday", "Ending soon", ...).
class QuickChip extends StatelessWidget {
  const QuickChip(this.label, {super.key, required this.bg, this.fg = Colors.white, required this.onTap});
  final String label;
  final Color bg;
  final Color fg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        elevation: 2,
        shadowColor: const Color(0x33000000),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Container(
            height: 46,
            padding: const EdgeInsets.symmetric(horizontal: 18),
            alignment: Alignment.center,
            child: Text(label, style: DB.heading(18, color: fg).copyWith(letterSpacing: -0.4, height: 1)),
          ),
        ),
      );
}

/// Tall campaign card: small kicker, huge headline, big photo, white pill button.
class CampaignCard extends StatelessWidget {
  const CampaignCard({
    super.key,
    required this.kicker,
    required this.headline,
    required this.photo,
    this.photoUrl,
    required this.cta,
    required this.onTap,
    this.colors = const [Color(0xFFFF2E43), Color(0xFFE0102A)],
  });

  final String kicker;
  final String headline;
  final String photo;
  final String? photoUrl;
  final String cta;
  final VoidCallback onTap;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) => Material(
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        elevation: 6,
        shadowColor: const Color(0x55A01024),
        child: InkWell(
          onTap: onTap,
          child: Ink(
            decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors)),
            child: Stack(children: [
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 250,
                child: ShaderMask(
                  shaderCallback: (r) => const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black],
                    stops: [0, 0.3],
                  ).createShader(r),
                  blendMode: BlendMode.dstIn,
                  child: Photo(url: photoUrl, fallback: photo),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 0),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(kicker, style: DB.body(16, color: Colors.white, weight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  Text(headline, maxLines: 3, style: DB.heading(38, color: Colors.white).copyWith(height: 1, letterSpacing: -1.2)),
                ]),
              ),
              Positioned(
                left: 16,
                bottom: 16,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
                  child: Text(cta, style: DB.body(14.5, weight: FontWeight.w800)),
                ),
              ),
            ]),
          ),
        ),
      );
}

/// "Lowest prices of the year" card: two deals on white tiles over sparkly red.
class LowestPricesCard extends StatelessWidget {
  const LowestPricesCard({super.key, required this.offers, required this.onOpen});
  final List<Offer> offers;
  final ValueChanged<Offer> onOpen;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFE41930), Color(0xFFB80E22)]),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Lowest prices of the year', style: DB.heading(32, color: Colors.white).copyWith(height: 1, letterSpacing: -1)),
          const SizedBox(height: 12),
          for (final o in offers.take(2)) ...[
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () => onOpen(o),
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: SizedBox(width: 120, height: 120, child: Photo(url: o.imageUrl, fallback: offerPhoto(o))),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        const SizedBox(height: 6),
                        RedLabel(shortOff(o)),
                        const SizedBox(height: 6),
                        Text(o.storeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: DB.body(12, color: DB.muted)),
                      ]),
                    ),
                  ]),
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ]),
      );
}

/// Tall white card: big title, photo, red label ("Biggest savings today").
class TallDealCard extends StatelessWidget {
  const TallDealCard({super.key, required this.title, this.subtitle, required this.offer, required this.onTap});
  final String title;
  final String? subtitle;
  final Offer offer;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 200,
        child: Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: Color(0xFFE1E5EC), width: 1.5)),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  height: 50,
                  child: Text(title, maxLines: 2, style: DB.heading(22).copyWith(height: 1.08, letterSpacing: -0.6)),
                ),
                if (subtitle != null) Text(subtitle!, maxLines: 1, style: DB.body(14, color: DB.muted)),
                const SizedBox(height: 8),
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox.expand(child: Photo(url: offer.imageUrl, fallback: offerPhoto(offer))),
                  ),
                ),
                const SizedBox(height: 12),
                RedLabel(shortOff(offer)),
              ]),
            ),
          ),
        ),
      );
}

/// Full-width red promo strip with two photos on the right.
class PromoStrip extends StatelessWidget {
  const PromoStrip({super.key, required this.text, required this.photos, required this.onTap});
  final String text;
  final List<String> photos;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(DB.gutter, 18, DB.gutter, 0),
        child: Material(
          color: const Color(0xFFEE3A46),
          borderRadius: BorderRadius.circular(22),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: SizedBox(
              height: 92,
              child: Row(children: [
                const SizedBox(width: 18),
                Expanded(child: Text(text, maxLines: 3, style: DB.heading(22, color: Colors.white).copyWith(height: 1.05, letterSpacing: -0.6))),
                for (final p in photos.take(2)) SizedBox(width: 74, child: Image.asset(p, fit: BoxFit.cover, height: 92)),
              ]),
            ),
          ),
        ),
      );
}

/// Large deal card for the dark green "deals you might like" band.
class BigDealCard extends StatelessWidget {
  const BigDealCard({super.key, required this.offer, required this.onOpen});
  final Offer offer;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: Stack(children: [
                  Positioned.fill(
                    child: ClipRRect(borderRadius: BorderRadius.circular(14), child: Photo(url: offer.imageUrl, fallback: offerPhoto(offer))),
                  ),
                  Positioned(right: 6, top: 6, child: SaveHeart(offer: offer)),
                ]),
              ),
              const SizedBox(height: 8),
              Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                RedLabel(shortOff(offer), size: 15),
                Text(endsToday(offer) ? 'Ends today' : '$season Deal', style: DB.body(14, color: _sale, weight: FontWeight.w700).copyWith(height: 1.1)),
              ]),
              const SizedBox(height: 6),
              Text(offer.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: DB.body(14, weight: FontWeight.w600).copyWith(height: 1.3)),
              Text(offer.storeName, maxLines: 1, overflow: TextOverflow.ellipsis, style: DB.body(12.5, color: DB.muted)),
            ]),
          ),
        ),
      );
}

/// Big bold section heading used on Home ("Shop by category", "Featured stores").
class BigSectionTitle extends StatelessWidget {
  const BigSectionTitle(this.title, {super.key, this.action, this.onAction, this.light = false});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final bool light;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(DB.gutter, 22, DB.gutter, 10),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(
            child: Text(title, style: DB.heading(light ? 29 : 24, color: light ? Colors.white : DB.ink).copyWith(height: 1.05, letterSpacing: light ? -1 : -0.7)),
          ),
          if (action != null)
            light
                ? IconButton(onPressed: onAction, icon: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 32))
                : TextButton(onPressed: onAction, child: Text(action!, style: DB.body(13.5, color: DB.orange, weight: FontWeight.w700))),
        ]),
      );
}
