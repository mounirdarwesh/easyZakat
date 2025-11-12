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
