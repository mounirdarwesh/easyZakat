/// Entry type for different income sources
enum EntryType {
  salary('Salary'),
  gift('Gift'),
  profit('Profit'),
  rent('Rent'),
  investment('Investment'),
  other('Other');

  final String label;
  const EntryType(this.label);
}

/// Status of an income entry based on hawl date
enum EntryStatus {
  due('Due', 'Zakat is due now'),
  soon('Due Soon', 'Due within 30 days'),
  notDue('Not Due', 'Hawl not yet complete'),
  partiallyPaid('Partially Paid', 'Part of the zakat has been paid'),
  paid('Paid', 'Zakat has been paid');

  final String label;
  final String description;
  const EntryStatus(this.label, this.description);
}

/// Supported currencies
enum Currency {
  eur('EUR', '€', 'Euro'),
  usd('USD', '\$', 'US Dollar'),
  gbp('GBP', '£', 'British Pound'),
  sar('SAR', '﷼', 'Saudi Riyal');

  final String code;
  final String symbol;
  final String name;
  const Currency(this.code, this.symbol, this.name);
}

/// Types of wealth assets that can be tracked
enum WealthType {
  bankAccount('Bank Account', 'Savings and checking accounts'),
  cash('Cash', 'Physical cash holdings'),
  gold('Gold', 'Gold holdings (jewelry, coins, bars)'),
  silver('Silver', 'Silver holdings (jewelry, coins, bars)'),
  stocks('Stocks & Investments', 'Stock market investments and securities'),
  realEstate('Real Estate Investment', 'Investment properties generating income'),
  crypto('Cryptocurrency', 'Digital currency holdings'),
  other('Other', 'Other zakatable wealth');

  final String label;
  final String description;
  const WealthType(this.label, this.description);
}
