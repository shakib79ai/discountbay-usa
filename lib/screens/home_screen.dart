import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/content.dart';
import '../data/models.dart';
import '../data/repository.dart';
import '../theme/identity.dart';
import '../theme/tokens.dart';
import '../widgets/bold.dart';
import '../widgets/offer_sheet.dart';
import '../widgets/shop.dart';
import 'account_screen.dart';
import 'category_screen.dart';
import 'search_screen.dart';
import 'shell.dart';
import 'store_screen.dart';
import 'top_offers_screen.dart';

/// Home in the big, bold design: red gradient top with search, quick chips and campaign cards,
/// tall deal cards, promo strip, green deals band, category tiles, store banners, FAQ and alerts.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  OfferFilter _filter = OfferFilter.all;
  late Future<List<Store>> _stores;
  late Future<Paged<Offer>> _offers;
  late Future<List<StoreCategory>> _categories;
  late Future<List<Offer>> _hot;
  late Future<Paged<Offer>> _heroOffers;

  Repository get _repo => context.read<Repository>();

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _stores = _repo.popularStores();
    _offers = _repo.topOffers(filter: _filter);
    _categories = _repo.categories();
    _hot = _repo.hotProductDeals();
    _heroOffers = _repo.topOffers();
  }

  Future<void> _refresh() async {
    setState(_load);
    await Future.wait<Object>([_stores, _offers, _categories, _hot]).catchError((_) => <Object>[]);
  }

  void _openStore(String slug) => Navigator.of(context).push(StoreScreen.route(slug));

  void _openOffer(Offer o) => showOfferSheet(context, o);
  void _topDeals(OfferFilter f) => Navigator.of(context).push(TopOffersScreen.route(f));

  /// One offer per store, biggest savings first.
  List<Offer> _distinct(List<Offer> items, int n) {
    final sorted = [...items]..sort((a, b) => savePercent(b).compareTo(savePercent(a)));
    final seen = <String>{};
    return sorted.where((o) => seen.add(o.storeSlug)).take(n).toList();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return RefreshIndicator(
      onRefresh: _refresh,
      child: CustomScrollView(
        slivers: [
          // Red gradient top: search, quick chips, campaign cards.
          SliverToBoxAdapter(
            child: HomeTopGradient(
              child: Padding(
                padding: EdgeInsets.only(top: top + 10, bottom: 4),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: DB.gutter),
                    child: Row(children: [
                      Expanded(child: BigSearchBar(onTap: () => Navigator.of(context).push(SearchScreen.route()))),
                      const SizedBox(width: 10),
                      Material(
                        color: Colors.white.withValues(alpha: 0.92),
                        shape: const CircleBorder(),
                        child: IconButton(
                          tooltip: 'Account',
                          iconSize: 26,
                          padding: const EdgeInsets.all(14),
                          onPressed: () => Navigator.of(context).push(AccountScreen.route()),
                          icon: const Icon(Icons.person_outline_rounded, color: DB.ink),
                        ),
                      ),
                    ]),
                  ),
                  SizedBox(
                    height: 64,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(DB.gutter, 14, DB.gutter, 4),
                      children: [
                        QuickChip(season, bg: const Color(0xFFFF6A00), onTap: () => _topDeals(OfferFilter.all)),
                        const SizedBox(width: 10),
                        QuickChip('Codes', bg: const Color(0xFF5B2BD6), onTap: () => _topDeals(OfferFilter.codes)),
                        const SizedBox(width: 10),
                        QuickChip('Ending soon', bg: DB.ink, onTap: () => _topDeals(OfferFilter.endingSoon)),
                        const SizedBox(width: 10),
                        QuickChip('All stores', bg: Colors.white, fg: const Color(0xFF1D4ED8), onTap: () => Shell.switchTab(context, 1)),
                        const SizedBox(width: 10),
                        QuickChip('Categories', bg: const Color(0xFF0F7B5F), onTap: () => Shell.switchTab(context, 2)),
                      ],
                    ),
                  ),
                  FutureBuilder<Paged<Offer>>(
                    future: _heroOffers,
                    builder: (_, s) {
                      final items = s.data?.items ?? const <Offer>[];
                      if (items.isEmpty) return const SizedBox(height: 440, child: Loading());
                      final best = _distinct(items, 3);
                      final maxSave = items.map(savePercent).fold<int>(0, (a, b) => a > b ? a : b);
                      return _CampaignCarousel(children: [
                        CampaignCard(
                          kicker: '$season deals are here',
                          headline: maxSave > 0 ? 'Save up to $maxSave% at top stores' : 'Top deals at top stores',
                          photo: offerPhoto(best.first),
                          photoUrl: best.first.imageUrl,
                          cta: 'Shop ${items.length} live deals →',
                          onTap: () => _topDeals(OfferFilter.all),
                        ),
                        LowestPricesCard(offers: best.take(2).toList(), onOpen: _openOffer),
                        if (best.length > 2)
                          CampaignCard(
                            kicker: best[2].storeName,
                            headline: offerValue(best[2]) == 'Deal' ? best[2].title : 'Save ${offerValue(best[2])}',
                            photo: offerPhoto(best[2]),
                            photoUrl: best[2].imageUrl,
                            cta: 'Open ${best[2].storeName} →',
                            colors: [StoreLook.forOffer(best[2]).brand, shade(StoreLook.forOffer(best[2]).brand, 0.6)],
                            onTap: () => _openStore(best[2].storeSlug),
                          ),
                      ]);
                    },
                  ),
                ]),
              ),
            ),
          ),

          // Tall cards: one big title, one photo, one red label each.
          SliverToBoxAdapter(
            child: FutureBuilder<Paged<Offer>>(
              future: _heroOffers,
              builder: (_, s) {
                final picks = _distinct(s.data?.items ?? const <Offer>[], 4);
                if (picks.isEmpty) return const SizedBox.shrink();
                const titles = ['Biggest savings today', 'Top picks for you', 'Popular right now', 'Don’t miss these'];
                return SizedBox(
                  height: 346,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(DB.gutter, 16, DB.gutter, 4),
                    itemCount: picks.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => TallDealCard(
                      title: i == 0 ? titles[0] : 'Hot at ${picks[i].storeName}',
                      subtitle: i == 0 ? null : titles[i],
                      offer: picks[i],
                      onTap: () => i == 0 ? _openOffer(picks[i]) : _openStore(picks[i].storeSlug),
                    ),
                  ),
                );
              },
            ),
          ),

          SliverToBoxAdapter(
            child: PromoStrip(
              text: 'New offers added every day',
              photos: [SiteCategory.photoPath('cookware'), SiteCategory.photoPath('watch')],
              onTap: () => _topDeals(OfferFilter.all),
            ),
          ),

          // Dark green band of large deal cards.
          SliverToBoxAdapter(
            child: FutureBuilder<Paged<Offer>>(
              future: _offers,
              builder: (_, s) {
                final offers = (s.data?.items ?? const <Offer>[]).take(6).toList();
                if (s.connectionState != ConnectionState.done) return const SizedBox(height: 200, child: Loading());
                if (offers.isEmpty) return const SizedBox.shrink();
                return Container(
                  margin: const EdgeInsets.only(top: 18),
                  color: const Color(0xFF173C33),
                  padding: const EdgeInsets.only(bottom: 22),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    BigSectionTitle('$season deals you might like', action: 'See all', light: true, onAction: () => _topDeals(_filter)),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: DB.gutter),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, mainAxisExtent: 300),
                      itemCount: offers.length,
                      itemBuilder: (_, i) => BigDealCard(offer: offers[i], onOpen: () => _openOffer(offers[i])),
                    ),
                  ]),
                );
              },
            ),
          ),

          // Category photo tiles: one wide, then a two-column grid.
          SliverToBoxAdapter(child: BigSectionTitle('Shop by category', action: 'See all', onAction: () => Shell.switchTab(context, 2))),
          SliverToBoxAdapter(
            child: FutureBuilder<List<StoreCategory>>(
              future: _categories,
              builder: (_, s) {
                final cats = (s.data ?? const <StoreCategory>[]).take(9).toList();
                if (cats.isEmpty) return const SizedBox(height: 200, child: Loading());
                Widget tile(StoreCategory c, {bool large = false}) => CategoryPhotoTile(
                      label: c.name,
                      meta: c.storeCount > 0 ? '${c.storeCount} stores' : 'Explore stores',
                      photo: SiteCategory.guess([c.name]).photo,
                      url: c.imageUrl,
                      large: large,
                      onTap: () => Navigator.of(context).push(CategoryScreen.route(c)),
                    );
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: DB.gutter),
                  child: Column(children: [
                    SizedBox(height: 210, width: double.infinity, child: tile(cats.first, large: true)),
                    const SizedBox(height: 12),
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.05,
                      padding: EdgeInsets.zero,
                      children: [for (final c in cats.skip(1)) tile(c)],
                    ),
                  ]),
                );
              },
            ),
          ),

          SliverToBoxAdapter(child: BigSectionTitle('Featured stores', action: 'All stores', onAction: () => Shell.switchTab(context, 1))),
          SliverToBoxAdapter(
            child: FutureBuilder<List<Store>>(
              future: _stores,
              builder: (_, s) {
                final stores = s.data ?? const <Store>[];
                if (stores.isEmpty) return const SizedBox(height: 300, child: Loading());
                return SizedBox(
                  height: 310,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(DB.gutter, 0, DB.gutter, 10),
                    itemCount: stores.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => StoreFeatureCard(store: stores[i], onTap: () => _openStore(stores[i].slug)),
                  ),
                );
              },
            ),
          ),

          SliverToBoxAdapter(
            child: FutureBuilder<List<Offer>>(
              future: _hot,
              builder: (_, s) {
                final hot = s.data ?? const <Offer>[];
                if (hot.isEmpty) return const SizedBox.shrink();
                return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const BigSectionTitle('Hot product deals'),
                  SizedBox(
                    height: 230,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: DB.gutter),
                      itemCount: hot.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 12),
                      itemBuilder: (_, i) => _ProductDeal(offer: hot[i], onOpen: () => _openOffer(hot[i])),
                    ),
                  ),
                ]);
              },
            ),
          ),

          SliverToBoxAdapter(child: BigSectionTitle('Popular stores', action: 'See all', onAction: () => Shell.switchTab(context, 1))),
          FutureBuilder<List<Store>>(
            future: _stores,
            builder: (_, s) {
              final stores = (s.data ?? const <Store>[]).take(6).toList();
              if (stores.isEmpty) return const SliverToBoxAdapter(child: SizedBox.shrink());
              return SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: DB.gutter),
                sliver: SliverList.separated(
                  itemCount: stores.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, i) => StoreListCard(store: stores[i], onTap: () => _openStore(stores[i].slug)),
                ),
              );
            },
          ),

          const SliverToBoxAdapter(child: BigSectionTitle('Questions? We’ve got answers')),
          const SliverToBoxAdapter(child: FaqSection()),
          const SliverToBoxAdapter(child: _AlertsBanner()),
          SliverToBoxAdapter(child: SizedBox(height: MediaQuery.paddingOf(context).bottom + 24)),
        ],
      ),
    );
  }
}

/// Swipeable row of tall campaign cards with page dots.
class _CampaignCarousel extends StatefulWidget {
  const _CampaignCarousel({required this.children});
  final List<Widget> children;

  @override
  State<_CampaignCarousel> createState() => _CampaignCarouselState();
}

class _CampaignCarouselState extends State<_CampaignCarousel> {
  final _page = PageController(viewportFraction: 0.88);
  int _index = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (!_page.hasClients || widget.children.length < 2) return;
      _page.animateToPage((_index + 1) % widget.children.length, duration: const Duration(milliseconds: 450), curve: Curves.easeOut);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        SizedBox(
          height: 444,
          child: PageView.builder(
            controller: _page,
            padEnds: false,
            itemCount: widget.children.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => Padding(
              padding: EdgeInsets.fromLTRB(i == 0 ? DB.gutter : 6, 14, 6, 0),
              child: widget.children[i],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (var i = 0; i < widget.children.length; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == _index ? 22 : 7,
              height: 7,
              decoration: BoxDecoration(color: i == _index ? DB.ink : const Color(0xFFC5D1DF), borderRadius: BorderRadius.circular(4)),
            ),
        ]),
      ]);
}

class _ProductDeal extends StatelessWidget {
  const _ProductDeal({required this.offer, required this.onOpen});
  final Offer offer;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      child: Material(
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onOpen,
          child: Stack(fit: StackFit.expand, children: [
            Photo(url: offer.imageUrl, fallback: offerPhoto(offer)),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [Color(0xCC12203A), Color(0x0012203A)],
                  stops: [0, 0.7],
                ),
              ),
            ),
            Positioned(left: 10, top: 10, child: SaleBadge(offerBadge(offer))),
            Positioned(
              left: 14,
              right: 14,
              bottom: 12,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(offer.storeName, style: DB.body(11, color: Colors.white.withValues(alpha: 0.85), weight: FontWeight.w700)),
                Text(offer.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: DB.heading(15, color: Colors.white)),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Frequently asked questions — also shown on the Account screen.
class FaqSection extends StatefulWidget {
  const FaqSection({super.key, this.onInk = false});

  /// Kept for older callers; the new design always draws on white.
  final bool onInk;

  @override
  State<FaqSection> createState() => _FaqSectionState();
}

class _FaqSectionState extends State<FaqSection> {
  int _open = 0;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: DB.gutter),
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: DB.border)),
      child: Column(children: [
        for (var i = 0; i < Content.faqs.length; i++)
          InkWell(
            onTap: () => setState(() => _open = _open == i ? -1 : i),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                border: i < Content.faqs.length - 1 ? const Border(bottom: BorderSide(color: Color(0xFFEEF2F6))) : null,
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(Content.faqs[i].$1, style: DB.body(13.5, weight: FontWeight.w700))),
                  Text(_open == i ? '−' : '+', style: DB.heading(18, color: DB.muted)),
                ]),
                if (_open == i) ...[
                  const SizedBox(height: 6),
                  Text(Content.faqs[i].$2, style: DB.body(12.5, color: DB.body2)),
                ],
              ]),
            ),
          ),
      ]),
    );
  }
}

class _AlertsBanner extends StatefulWidget {
  const _AlertsBanner();
  @override
  State<_AlertsBanner> createState() => _AlertsBannerState();
}

class _AlertsBannerState extends State<_AlertsBanner> {
  final _email = TextEditingController();
  bool _busy = false;
  bool _done = false;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final e = _email.text.trim();
    if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(e)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Enter a valid email address')));
      return;
    }
    setState(() => _busy = true);
    try {
      await context.read<Repository>().subscribeNewsletter(e);
      if (mounted) setState(() => _done = true);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Couldn’t subscribe — try again')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(DB.gutter, 20, DB.gutter, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(colors: [Color(0xFFFFF1E6), Color(0xFFFFE0C7)]),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Never miss a deal', style: DB.headline(20)),
        const SizedBox(height: 4),
        Text('Get an email when new deals from top stores are verified.', style: DB.body(13, color: DB.body2)),
        const SizedBox(height: 12),
        if (_done)
          Text('You’re subscribed — check your inbox.', style: DB.body(14, color: DB.verified, weight: FontWeight.w700))
        else
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
            child: Row(children: [
              Expanded(
                child: TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  style: DB.body(14),
                  decoration: InputDecoration(
                    isCollapsed: true,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    hintText: 'you@email.com',
                    hintStyle: DB.body(14, color: DB.muted),
                  ),
                ),
              ),
              SolidButton(_busy ? 'Sending…' : 'Get alerts', onPressed: _busy ? null : _submit, bg: DB.orange, height: 42),
            ]),
          ),
      ]),
    );
  }
}
