class PodFlowCountry {
  const PodFlowCountry(this.code, this.englishName, this.germanName);

  final String code;
  final String englishName;
  final String germanName;

  String nameForLanguage(String language) =>
      (language == 'Deutsch' || language == 'Säggssch')
          ? germanName
          : englishName;
}

const podFlowCountries = <PodFlowCountry>[
  PodFlowCountry('DE', 'Germany', 'Deutschland'),
  PodFlowCountry('AT', 'Austria', 'Osterreich'),
  PodFlowCountry('CH', 'Switzerland', 'Schweiz'),
  PodFlowCountry('GB', 'United Kingdom', 'Vereinigtes Konigreich'),
  PodFlowCountry('US', 'United States', 'Vereinigte Staaten'),
  PodFlowCountry('FR', 'France', 'Frankreich'),
  PodFlowCountry('ES', 'Spain', 'Spanien'),
  PodFlowCountry('IT', 'Italy', 'Italien'),
  PodFlowCountry('PT', 'Portugal', 'Portugal'),
  PodFlowCountry('BR', 'Brazil', 'Brasilien'),
  PodFlowCountry('NL', 'Netherlands', 'Niederlande'),
  PodFlowCountry('BE', 'Belgium', 'Belgien'),
  PodFlowCountry('DK', 'Denmark', 'Danemark'),
  PodFlowCountry('NO', 'Norway', 'Norwegen'),
  PodFlowCountry('SE', 'Sweden', 'Schweden'),
  PodFlowCountry('FI', 'Finland', 'Finnland'),
  PodFlowCountry('PL', 'Poland', 'Polen'),
  PodFlowCountry('CZ', 'Czechia', 'Tschechien'),
  PodFlowCountry('HU', 'Hungary', 'Ungarn'),
  PodFlowCountry('RO', 'Romania', 'Rumanien'),
  PodFlowCountry('BG', 'Bulgaria', 'Bulgarien'),
  PodFlowCountry('GR', 'Greece', 'Griechenland'),
  PodFlowCountry('TR', 'Turkiye', 'Turkei'),
  PodFlowCountry('UA', 'Ukraine', 'Ukraine'),
  PodFlowCountry('RU', 'Russia', 'Russland'),
  PodFlowCountry('IE', 'Ireland', 'Irland'),
  PodFlowCountry('AU', 'Australia', 'Australien'),
  PodFlowCountry('NZ', 'New Zealand', 'Neuseeland'),
  PodFlowCountry('CA', 'Canada', 'Kanada'),
  PodFlowCountry('MX', 'Mexico', 'Mexiko'),
  PodFlowCountry('AR', 'Argentina', 'Argentinien'),
  PodFlowCountry('CL', 'Chile', 'Chile'),
  PodFlowCountry('CO', 'Colombia', 'Kolumbien'),
  PodFlowCountry('PE', 'Peru', 'Peru'),
  PodFlowCountry('VE', 'Venezuela', 'Venezuela'),
  PodFlowCountry('JP', 'Japan', 'Japan'),
  PodFlowCountry('KR', 'South Korea', 'Sudkorea'),
  PodFlowCountry('CN', 'China', 'China'),
  PodFlowCountry('IN', 'India', 'Indien'),
  PodFlowCountry('ID', 'Indonesia', 'Indonesien'),
  PodFlowCountry('MY', 'Malaysia', 'Malaysia'),
  PodFlowCountry('SG', 'Singapore', 'Singapur'),
  PodFlowCountry('TH', 'Thailand', 'Thailand'),
  PodFlowCountry('VN', 'Vietnam', 'Vietnam'),
  PodFlowCountry('PH', 'Philippines', 'Philippinen'),
  PodFlowCountry('ZA', 'South Africa', 'Sudafrika'),
  PodFlowCountry('EG', 'Egypt', 'Agypten'),
  PodFlowCountry('IL', 'Israel', 'Israel'),
  PodFlowCountry('SA', 'Saudi Arabia', 'Saudi-Arabien'),
  PodFlowCountry('AE', 'United Arab Emirates', 'Vereinigte Arabische Emirate'),
  PodFlowCountry('AL', 'Albania', 'Albanien'),
  PodFlowCountry('DZ', 'Algeria', 'Algerien'),
  PodFlowCountry('AD', 'Andorra', 'Andorra'),
  PodFlowCountry('AO', 'Angola', 'Angola'),
  PodFlowCountry('AM', 'Armenia', 'Armenien'),
  PodFlowCountry('AZ', 'Azerbaijan', 'Aserbaidschan'),
  PodFlowCountry('BH', 'Bahrain', 'Bahrain'),
  PodFlowCountry('BD', 'Bangladesh', 'Bangladesch'),
  PodFlowCountry('BY', 'Belarus', 'Belarus'),
  PodFlowCountry('BJ', 'Benin', 'Benin'),
  PodFlowCountry('BO', 'Bolivia', 'Bolivien'),
  PodFlowCountry('BA', 'Bosnia and Herzegovina', 'Bosnien und Herzegowina'),
  PodFlowCountry('BW', 'Botswana', 'Botswana'),
  PodFlowCountry('BN', 'Brunei', 'Brunei'),
  PodFlowCountry('KH', 'Cambodia', 'Kambodscha'),
  PodFlowCountry('CM', 'Cameroon', 'Kamerun'),
  PodFlowCountry('CV', 'Cape Verde', 'Kap Verde'),
  PodFlowCountry('TD', 'Chad', 'Tschad'),
  PodFlowCountry('CR', 'Costa Rica', 'Costa Rica'),
  PodFlowCountry('HR', 'Croatia', 'Kroatien'),
  PodFlowCountry('CY', 'Cyprus', 'Zypern'),
  PodFlowCountry('DJ', 'Djibouti', 'Dschibuti'),
  PodFlowCountry('DO', 'Dominican Republic', 'Dominikanische Republik'),
  PodFlowCountry('EC', 'Ecuador', 'Ecuador'),
  PodFlowCountry('SV', 'El Salvador', 'El Salvador'),
  PodFlowCountry('EE', 'Estonia', 'Estland'),
  PodFlowCountry('ET', 'Ethiopia', 'Athiopien'),
  PodFlowCountry('GA', 'Gabon', 'Gabun'),
  PodFlowCountry('GE', 'Georgia', 'Georgien'),
  PodFlowCountry('GH', 'Ghana', 'Ghana'),
  PodFlowCountry('GT', 'Guatemala', 'Guatemala'),
  PodFlowCountry('GN', 'Guinea', 'Guinea'),
  PodFlowCountry('HT', 'Haiti', 'Haiti'),
  PodFlowCountry('HN', 'Honduras', 'Honduras'),
  PodFlowCountry('HK', 'Hong Kong', 'Hongkong'),
  PodFlowCountry('IS', 'Iceland', 'Island'),
  PodFlowCountry('IQ', 'Iraq', 'Irak'),
  PodFlowCountry('JM', 'Jamaica', 'Jamaika'),
  PodFlowCountry('JO', 'Jordan', 'Jordanien'),
  PodFlowCountry('KE', 'Kenya', 'Kenya'),
  PodFlowCountry('KW', 'Kuwait', 'Kuwait'),
  PodFlowCountry('KZ', 'Kazakhstan', 'Kasachstan'),
  PodFlowCountry('LB', 'Lebanon', 'Libanon'),
  PodFlowCountry('LT', 'Lithuania', 'Litauen'),
  PodFlowCountry('LU', 'Luxembourg', 'Luxemburg'),
  PodFlowCountry('MK', 'North Macedonia', 'Nordmazedonien'),
  PodFlowCountry('MG', 'Madagascar', 'Madagaskar'),
  PodFlowCountry('MW', 'Malawi', 'Malawi'),
  PodFlowCountry('MV', 'Maldives', 'Malediven'),
  PodFlowCountry('MT', 'Malta', 'Malta'),
  PodFlowCountry('MR', 'Mauritania', 'Mauretanien'),
  PodFlowCountry('MU', 'Mauritius', 'Mauritius'),
  PodFlowCountry('MD', 'Moldova', 'Moldau'),
  PodFlowCountry('MC', 'Monaco', 'Monaco'),
  PodFlowCountry('ME', 'Montenegro', 'Montenegro'),
  PodFlowCountry('MN', 'Mongolia', 'Mongolei'),
  PodFlowCountry('MA', 'Morocco', 'Marokko'),
  PodFlowCountry('MM', 'Myanmar', 'Myanmar'),
  PodFlowCountry('NP', 'Nepal', 'Nepal'),
  PodFlowCountry('NI', 'Nicaragua', 'Nicaragua'),
  PodFlowCountry('NG', 'Nigeria', 'Nigeria'),
  PodFlowCountry('OM', 'Oman', 'Oman'),
  PodFlowCountry('PY', 'Paraguay', 'Paraguay'),
  PodFlowCountry('PG', 'Papua New Guinea', 'Papua-Neuguinea'),
  PodFlowCountry('QA', 'Qatar', 'Katar'),
  PodFlowCountry('RW', 'Rwanda', 'Ruanda'),
  PodFlowCountry('RS', 'Serbia', 'Serbien'),
  PodFlowCountry('SK', 'Slovakia', 'Slowakei'),
  PodFlowCountry('SI', 'Slovenia', 'Slowenien'),
  PodFlowCountry('SO', 'Somalia', 'Somalia'),
  PodFlowCountry('LK', 'Sri Lanka', 'Sri Lanka'),
  PodFlowCountry('SD', 'Sudan', 'Sudan'),
  PodFlowCountry('SR', 'Suriname', 'Suriname'),
  PodFlowCountry('TZ', 'Tanzania', 'Tansania'),
  PodFlowCountry('TW', 'Taiwan', 'Taiwan'),
  PodFlowCountry('TN', 'Tunisia', 'Tunesien'),
  PodFlowCountry('UG', 'Uganda', 'Uganda'),
  PodFlowCountry('UY', 'Uruguay', 'Uruguay'),
  PodFlowCountry('UZ', 'Uzbekistan', 'Usbekistan'),
  PodFlowCountry('ZM', 'Zambia', 'Sambia'),
  PodFlowCountry('ZW', 'Zimbabwe', 'Simbabwe'),
];

const podFlowChartLanguages = <String>[
  'Deutsch',
  'English(UK)',
  'Francais',
  'Español',
  'Italiano',
  'Português',
  'Nederlands',
  '日本語',
  '한국어',
  'Polski',
  'Русский',
  'Türkçe',
  'Svenska',
  'العربية',
  'हिन्दी',
];

const _languageCountryCodes = <String, String>{
  'Deutsch': 'DE',
  'English(UK)': 'GB',
  'Francais': 'FR',
  'Español': 'ES',
  'Italiano': 'IT',
  'Português': 'PT',
  'Nederlands': 'NL',
  '日本語': 'JP',
  '한국어': 'KR',
  'Polski': 'PL',
  'Русский': 'RU',
  'Türkçe': 'TR',
  'Svenska': 'SE',
  'العربية': 'SA',
  'हिन्दी': 'IN',
};

List<String> chartCountryCodesForLanguages(List<String> languages) {
  final codes = <String>[];
  for (final language in languages) {
    final code = _languageCountryCodes[language];
    if (code != null && !codes.contains(code)) codes.add(code);
  }
  return codes;
}

PodFlowCountry? podFlowCountryForCode(String code) {
  final normalized = code.trim().toUpperCase();
  for (final country in podFlowCountries) {
    if (country.code == normalized) return country;
  }
  return null;
}

String chartLanguageForUiLanguage(String language) {
  switch (language) {
    case 'Deutsch':
    case 'Säggssch':
      return 'Deutsch';
    case 'English(UK)':
      return 'English(UK)';
    case 'Francais':
      return 'Francais';
    default:
      return 'Deutsch';
  }
}
