/// The fourteen categories every install starts with (proposal section 4,
/// mockup `CategorySheet.dc.html`): name, colour index (0–24) and icon key.
/// No two share a colour or an icon (owner, 18 Nov 2026). Their names are
/// fixed; only their colour and icon can change (owner, 8 Dec 2026). Fun
/// became Movies, and Insurance and Investments joined, the same day.
const defaultCategories = <(String id, String name, int colour, String icon)>[
  ('category-food', 'Food', 0, 'food'),
  ('category-snacks', 'Snacks', 1, 'snack'),
  ('category-groceries', 'Groceries', 2, 'grocery'),
  ('category-travel', 'Travel', 3, 'bus'),
  ('category-shopping', 'Shopping', 4, 'bag'),
  (billsCategoryId, 'Bills', 5, 'bill'),
  ('category-health', 'Health', 6, 'health'),
  ('category-fuel', 'Fuel', 7, 'fuel'),
  ('category-fun', 'Movies', 12, 'film'),
  ('category-rent', 'Rent', 10, 'home'),
  ('category-subscriptions', 'Subscriptions', 8, 'repeat'),
  ('category-insurance', 'Insurance', 21, 'shield'),
  ('category-investments', 'Investments', 17, 'trend'),
  (miscCategoryId, 'Misc', 24, 'dots'),
];

/// A category that is no longer a default: Gifts (owner, 2 Dec 2026). It can
/// be added like any other.
const formerDefaultCategoryIds = {'category-gifts'};

/// The default Investments category: an APY contribution comes with it
/// (owner, 12 Dec 2026).
const investmentsCategoryId = 'category-investments';

/// The default Insurance category: a Postal Life Insurance premium comes with
/// it (owner, 26 Dec 2026).
const insuranceCategoryId = 'category-insurance';

/// Payments in these categories are left out of Top shops (owner, 20 Dec
/// 2026): a fuel station, rent, a subscription, insurance or an investment
/// is not a shop to compare.
const notShopCategoryIds = {
  'category-fuel',
  investmentsCategoryId,
  'category-subscriptions',
  'category-rent',
  insuranceCategoryId,
};

/// Defaults whose icon changed, and the icon they had: Fun's star, now
/// Movies' film (owner, 8 Dec 2026). The old icon moves to the new one when
/// that is free.
const formerDefaultIcons = {'category-fun': 'star'};

/// Misc, the default home for the expenses of a deleted category.
const miscCategoryId = 'category-misc';

/// Bills: where a card bill adjustment goes (B5), or Misc once deleted.
const billsCategoryId = 'category-bills';

/// The ids of [defaultCategories]; these can never be deleted.
final defaultCategoryIds = {for (final (id, _, _, _) in defaultCategories) id};
