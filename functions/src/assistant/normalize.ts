export function normalizeArabic(s: string) {
  if (!s) return '';
  let t = s.normalize('NFC');
  t = t.replace(/[\u064B-\u0652]/g, ''); // diacritics
  t = t.replace(/[أإآا]/g, 'ا').replace(/ى/g, 'ي').replace(/ؤ/g, 'و').replace(/ئ/g, 'ي').replace(/ة/g, 'ه');
  t = t.replace(/[۰-۹]/g, d => String('٠١٢٣٤٥٦٧٨٩'.indexOf(d)));
  t = t.replace(/[٠-٩]/g, d => String('٠١٢٣٤٥٦٧٨٩'.indexOf(d)));
  return t.trim().replace(/\s+/g, ' ').toLowerCase();
}
