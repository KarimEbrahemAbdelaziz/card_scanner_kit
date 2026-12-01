/// Upper-case words that never appear in a cardholder name.
///
/// A line containing any of them is not considered a name. Common Arabic
/// name particles such as `AL`, `BIN` and `ABU` are deliberately absent.
const Set<String> defaultHolderNameStopWords = {
  // Networks and schemes.
  'VISA', 'MASTERCARD', 'MASTER', 'MAESTRO', 'AMEX', 'AMERICAN', 'EXPRESS',
  'DISCOVER', 'JCB', 'DINERS', 'CLUB', 'UNIONPAY', 'UNION', 'PAY', 'MADA',
  'ELECTRON', 'CIRRUS', 'PLUS', 'MIR', 'RUPAY', 'INTERAC',
  // Card tiers and products.
  'DEBIT', 'CREDIT', 'PREPAID', 'CLASSIC', 'GOLD', 'PLATINUM', 'TITANIUM',
  'SIGNATURE', 'INFINITE', 'WORLD', 'ELITE', 'BLACK', 'SILVER', 'BUSINESS',
  'CORPORATE', 'PREMIER', 'PREMIUM', 'REWARDS', 'STANDARD', 'SELECT',
  'PRIVILEGE', 'PRIORITY', 'PRIVATE', 'CASHBACK', 'MILES', 'PURCHASING',
  'COMMERCIAL', 'VIRTUAL', 'GIFT', 'TRAVEL', 'PLUSCARD',
  // Printed labels and legal text.
  'CARD', 'CARDHOLDER', 'HOLDER', 'NAME', 'MEMBER', 'SINCE', 'VALID', 'THRU',
  'THROUGH', 'GOOD', 'FROM', 'UNTIL', 'EXP', 'EXPIRY', 'EXPIRES',
  'EXPIRATION', 'DATE', 'MONTH', 'YEAR', 'AUTHORISED', 'AUTHORIZED', 'SIGN',
  'SECURITY', 'CODE', 'CVV', 'CVC', 'CUSTOMER', 'SERVICE', 'SERVICES',
  'CALL', 'PHONE', 'TEL', 'HOTLINE', 'CONTACT', 'CONTACTLESS',
  'INTERNATIONAL', 'ELECTRONIC', 'USE', 'ONLY', 'NOT', 'TRANSFERABLE',
  'PROPERTY', 'ISSUED', 'ISSUER', 'RETURN', 'FOUND', 'IF', 'PLEASE', 'THE',
  'OF', 'BY', 'THIS', 'AND', 'TO', 'IS', 'FOR', 'WWW', 'COM', 'NET', 'ATM',
  'POS', 'ONLINE', 'NUMBER', 'ACCOUNT', 'BRANCH', 'SAVINGS', 'CURRENT',
  'VERIFICATION', 'TERMS', 'CONDITIONS', 'SUBJECT', 'AGREEMENT',
  // Banks and issuers (common in Saudi Arabia and the Gulf, plus majors).
  'BANK', 'BANKING', 'NATIONAL', 'RAJHI', 'ALRAJHI', 'ALINMA', 'INMA',
  'ALBILAD', 'BILAD', 'RIYAD', 'SABB', 'SNB', 'NCB', 'ANB', 'FRANSI',
  'JAZIRA', 'ALJAZIRA', 'EMIRATES', 'NBD', 'ENBD', 'MASHREQ', 'QNB', 'NBK',
  'KFH', 'STC', 'URPAY', 'HSBC', 'CITI', 'CITIBANK', 'CHASE', 'BARCLAYS',
  'LLOYDS', 'SANTANDER', 'WELLS', 'FARGO', 'REVOLUT', 'MONZO', 'WISE',
};
