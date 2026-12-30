# Product

<!-- impeccable:product-schema 1 -->

## Platform

android

## Users

Everyday Lemmy readers: people already on Lemmy who want a calmer, more pleasant way to read feeds and join discussions on their phone.

## Product Purpose

Lemmy Paper is an Android client for [Lemmy](https://join-lemmy.org) that looks and feels like a printed paper. It lets people read feeds and threads, vote, save, comment, post and search across Lemmy instances.

## Positioning

The printed-paper character is the point of the app and what sets it apart from other Lemmy clients.

## Capabilities and Constraints

- Sign-in with two-factor support, several accounts, and guest access to any instance.
- Subscribed, Local and All feeds, sorted by Hot, Active, New or Top, with endless scroll.
- Nested, folding comments, with missing branches loaded on demand.
- Voting, saving, commenting, replying and subscribing.
- New posts with text, a link or an uploaded picture, and a Markdown preview.
- Search across posts, communities and people; profiles with posts, comments and saved items.
- An offline copy of the feeds, posts, comments and profiles last opened.
- Android only; no iPhone version is planned.
- Built with Flutter. Needs Lemmy 0.19 or newer.
- Lemmy sends at most 300 comments per request; top-level comments beyond that are not reachable.
- Not included yet: inbox and private messages, editing and deleting, reporting, and moderation tools.

## Brand Commitments

- Keep the name Lemmy Paper.
- Keep the printed-paper identity.

## Evidence on Hand

- Product description and feature list: `README.md`.
- Bundled fonts and their licences: `assets/google_fonts/`.
- Test posts, comments and people are fixtures, not real content: `test/support/fixtures.dart`.
- No testimonials, usage figures or press were found in the repository. Do not invent any.

## Product Principles

1. The paper character comes first; it is the reason to choose this app.
2. Character never costs readability.
3. What someone has recently opened stays readable without a connection.
4. Design for Android alone.

## Accessibility & Inclusion

Keep the support checked by `test/design_test.dart`: text contrast in both themes, and screens that fit small phones, large text and landscape.
