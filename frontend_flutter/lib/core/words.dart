/// Words the server sends as codes, in English and Hindi.
library;

/// What an indicator reads. It says what the price has done, never what to do.
const statusWords = {
  'Up': ('Up', 'ऊपर'),
  'Flat': ('Flat', 'स्थिर'),
  'Down': ('Down', 'नीचे'),
  'Very low': ('Very low', 'बहुत कम'),
  'Low': ('Low', 'कम'),
  'Middle': ('Middle', 'बीच में'),
  'High': ('High', 'ज़्यादा'),
  'Very high': ('Very high', 'बहुत ज़्यादा'),
  'No reading': ('No reading', 'कोई मान नहीं'),
};

/// Readings after which people usually expect a rise, and a fall. The lessons test that belief.
const riseExpected = {'Up', 'Low', 'Very low'};
const fallExpected = {'Down', 'High', 'Very high'};

/// Keyed by trend, then price. A short verdict, then what it usually means.
const verdicts = {
  ('Up', 'Oversold'): (
    ('Rising for months, but fell fast lately.', 'महीनों से चढ़ रहा है, पर हाल में तेज़ी से गिरा।'),
    (
      'People call this a dip. Some dips recover, and some are the start of a longer fall.',
      'लोग इसे “डिप” कहते हैं। कुछ डिप संभल जाते हैं, और कुछ लंबी गिरावट की शुरुआत होते हैं।'
    ),
  ),
  ('Up', 'Normal'): (
    ('Rising for months, at a steady pace.', 'महीनों से चढ़ रहा है, आराम की चाल से।'),
    (
      'Nothing looks stretched. Trends like this end too, usually without a warning.',
      'कुछ भी खिंचा हुआ नहीं लगता। ऐसे रुझान भी ख़त्म होते हैं, अक्सर बिना चेतावनी के।'
    ),
  ),
  ('Up', 'Overbought'): (
    ('Rising for months, and rose fast lately.', 'महीनों से चढ़ रहा है, और हाल में तेज़ी से चढ़ा।'),
    (
      'It is popular right now. A strong stock can stay stretched for weeks, or give it all back.',
      'अभी इसकी बहुत माँग है। मज़बूत शेयर हफ़्तों खिंचा रह सकता है, या सारी बढ़त लौटा सकता है।'
    ),
  ),
  ('Sideways', 'Oversold'): (
    ('Going nowhere for months, but fell fast lately.', 'महीनों से कहीं नहीं गया, पर हाल में तेज़ी से गिरा।'),
    (
      'It is near the low end of its usual range. That range can break.',
      'यह अपने सामान्य दायरे के निचले सिरे के पास है। यह दायरा टूट भी सकता है।'
    ),
  ),
  ('Sideways', 'Normal'): (
    ('Going nowhere in particular.', 'किसी ख़ास दिशा में नहीं जा रहा।'),
    (
      'Buyers and sellers are evenly matched. There is little for these indicators to say.',
      'ख़रीदार और बेचने वाले बराबरी पर हैं। इन संकेतकों के पास कहने को ज़्यादा कुछ नहीं है।'
    ),
  ),
  ('Sideways', 'Overbought'): (
    ('Going nowhere for months, but rose fast lately.', 'महीनों से कहीं नहीं गया, पर हाल में तेज़ी से चढ़ा।'),
    (
      'It could be the start of something, or one good week. It is too early to tell.',
      'यह किसी नई शुरुआत का संकेत हो सकता है, या बस एक अच्छा हफ़्ता। अभी कहना जल्दी है।'
    ),
  ),
  ('Down', 'Oversold'): (
    ('Falling for months, and fell fast lately.', 'महीनों से गिर रहा है, और हाल में तेज़ी से गिरा।'),
    (
      'Cheap can get cheaper. Find out why it is falling first.',
      'सस्ता और सस्ता हो सकता है। पहले पता करें कि यह गिर क्यों रहा है।'
    ),
  ),
  ('Down', 'Normal'): (
    ('Falling for months, at a steady pace.', 'महीनों से गिर रहा है, धीमी चाल से।'),
    (
      'Nothing here says the fall is over. A slow slide is easy to ignore.',
      'ऐसा कुछ नहीं दिखता कि गिरावट ख़त्म हो गई है। धीमी गिरावट को नज़रअंदाज़ करना आसान है।'
    ),
  ),
  ('Down', 'Overbought'): (
    ('Falling for months, but rose fast lately.', 'महीनों से गिर रहा है, पर हाल में तेज़ी से चढ़ा।'),
    (
      'Falling stocks often jump on the way down. One good week does not end a long fall.',
      'गिरते शेयर अक्सर बीच-बीच में उछलते हैं। एक अच्छा हफ़्ता लंबी गिरावट ख़त्म नहीं करता।'
    ),
  ),
};

/// The same two readings in a few words, for lists.
const trendWords = {
  'Up': ('Rising', 'चढ़ रहा है'),
  'Sideways': ('Flat', 'ठहरा हुआ है'),
  'Down': ('Falling', 'गिर रहा है'),
};
const priceWords = {
  'Oversold': ('fell fast lately', 'हाल में तेज़ी से गिरा'),
  'Normal': ('steady lately', 'हाल में स्थिर'),
  'Overbought': ('rose fast lately', 'हाल में तेज़ी से चढ़ा'),
};
